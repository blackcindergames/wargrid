// Command warroom serves the decision rounds and records the owner's picks.
package main

import (
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"
	"time"
	"wargrid/warroom/internal/rounds"
	"wargrid/warroom/internal/store"
	"wargrid/warroom/internal/web"
)

//go:generate go tool templ generate
//go:generate sh -c "go run . schema round > rounds/round.schema.json && go run . schema step > rounds/step.schema.json"
//go:generate sh -c "cd islands && npm ci && npm run build"

const (
	requestTimeout = 15 * time.Second
	// Inside Fly's kill_timeout, so the last picks are written before the machine is killed.
	drainTimeout = 4 * time.Second
	minSecret    = 32
)

type config struct {
	web.Config
	Host, Port string
	// RunAs is the uid to drop to after handing the picks directory over; only the container sets it.
	RunAs string
}

// Paths are relative to the working directory, which is warroom/: the repository root is its parent.
func configFromEnv(getenv func(string) string) config {
	pick := func(name, fallback string) string {
		if v := getenv(name); v != "" {
			return v
		}
		return fallback
	}
	return config{
		Config: web.Config{
			Root:    pick("WARROOM_ROOT", ".."),
			Picks:   pick("WARROOM_PICKS", "picks.json"),
			Rounds:  pick("WARROOM_ROUNDS", "rounds"),
			Secret:  getenv("WARROOM_SECRET"),
			Viewers: viewers(getenv("WARROOM_VIEWERS")),
		},
		Host:  pick("WARROOM_HOST", "127.0.0.1"),
		Port:  pick("WARROOM_PORT", "8780"),
		RunAs: getenv("WARROOM_RUN_AS"),
	}
}

func viewers(list string) []string {
	var out []string
	for name := range strings.SplitSeq(list, ",") {
		if name = strings.TrimSpace(name); name != "" {
			out = append(out, name)
		}
	}
	return out
}

func main() {
	slog.SetDefault(slog.New(slog.NewTextHandler(os.Stderr, nil)))
	err := runCommand(os.Args[1:])
	if err != nil {
		slog.Error("war room", "error", err)
		os.Exit(1)
	}
}

func runCommand(args []string) error {
	if len(args) == 0 {
		return run()
	}
	switch args[0] {
	case "token":
		return printToken(os.Stdout, os.Getenv("WARROOM_SECRET"), args[1:])
	case "schema":
		return printSchema(os.Stdout, args[1:])
	case "open":
		cfg := configFromEnv(os.Getenv)
		return printOpen(os.Stdout, &cfg.Config)
	}
	return fmt.Errorf("unknown command %q (token <round>|admin|viewer:<name>, schema round|step, open)", args[0])
}

func printToken(w io.Writer, secret string, args []string) error {
	if len(args) != 1 || secret == "" {
		return errors.New("usage: WARROOM_SECRET=... go run . token <round>|admin|viewer:<name>")
	}
	scope := web.RoundScope(args[0])
	if args[0] == web.AdminScope {
		scope = web.AdminScope
	}
	if name, ok := strings.CutPrefix(args[0], "viewer:"); ok {
		if !web.ValidViewer(name) {
			return fmt.Errorf("viewer name %q: want 1 to 32 of a-z, 0-9, -", name)
		}
		scope = web.ViewerScope(name)
	}
	_, err := fmt.Fprintln(w, web.Token(secret, scope))
	return err
}

// A fully answered round stays listed until it is closed, so its picks cannot be forgotten unrecorded.
const notRecorded = "not recorded: write the picks into the design answers, then set closed"

// printOpen lists the rounds, demos and closed rounds left out, that still have unanswered steps or unrecorded picks.
func printOpen(w io.Writer, cfg *web.Config) error {
	c := rounds.LoadCatalog(cfg.Rounds)
	entries, err := store.NewStore(cfg.Picks).Entries()
	if err != nil {
		return err
	}
	for _, e := range c.Index {
		r := c.Rounds[e.ID]
		if r == nil || e.Demo || r.Closed != "" {
			continue
		}
		total := 0
		for i := range r.Loaded {
			if r.Loaded[i].AnswerKey() != "" {
				total++
			}
		}
		open := len(r.Open(entries))
		if open == 0 && total > 0 {
			if _, err := fmt.Fprintf(w, "%s\tall answered, %s\n", r.ID, notRecorded); err != nil {
				return err
			}
		}
		if open > 0 {
			note := ""
			if r.Advisory {
				note = "\t" + rounds.AdvisoryNote
			}
			if _, err := fmt.Fprintf(w, "%s\t%d of %d answered%s\n", r.ID, total-open, total, note); err != nil {
				return err
			}
		}
	}
	for _, msg := range c.Errors {
		if _, err := fmt.Fprintln(w, "load error:", msg); err != nil {
			return err
		}
	}
	for _, msg := range c.Warnings {
		if _, err := fmt.Fprintln(w, "warning:", msg); err != nil {
			return err
		}
	}
	return nil
}

func printSchema(w io.Writer, args []string) error {
	if len(args) != 1 {
		return errors.New("usage: go run . schema round|step")
	}
	out, err := rounds.Schema(args[0])
	if err != nil {
		return err
	}
	_, err = w.Write(out)
	return err
}

func run() error {
	cfg := configFromEnv(os.Getenv)
	for _, name := range cfg.Viewers {
		if !web.ValidViewer(name) {
			return fmt.Errorf("WARROOM_VIEWERS: %q is not a valid viewer name", name)
		}
	}
	if cfg.RunAs != "" {
		// A deploy must never go out with every link able to record and read back.
		if cfg.Secret == "" {
			return errors.New("WARROOM_RUN_AS is set (container mode) but WARROOM_SECRET is not")
		}
		// A short secret could be guessed offline from one leaked link's token.
		if len(cfg.Secret) < minSecret {
			return fmt.Errorf("WARROOM_SECRET must be at least %d bytes in container mode", minSecret)
		}
		uid, err := strconv.Atoi(cfg.RunAs)
		if err != nil || uid <= 0 {
			return fmt.Errorf("WARROOM_RUN_AS must be a positive uid, got %q", cfg.RunAs)
		}
		err = dropPrivileges(cfg.Picks, uid)
		if err != nil {
			return err
		}
	}
	slog.Info("running", "uid", os.Geteuid(), "gid", os.Getegid())
	if cfg.Secret == "" {
		slog.Warn("WARROOM_SECRET is not set: every link can record and read back")
	}
	ln, err := net.Listen("tcp", net.JoinHostPort(cfg.Host, cfg.Port))
	if err != nil {
		return err
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() { <-ctx.Done(); stop() }() // a second signal exits at once
	slog.Info("listening", "url", "http://"+ln.Addr().String()+"/")
	app := web.NewServer(&cfg.Config)
	err = serve(ctx, ln, newServer(app.Handler()), drainTimeout)
	// After a drain timeout a handler may still be writing picks.
	app.Close()
	return err
}

func newServer(h http.Handler) *http.Server {
	return &http.Server{
		Handler:     h,
		ReadTimeout: requestTimeout,
		// Generous: the same server streams the repository's large clips and pictures.
		WriteTimeout:   time.Minute,
		MaxHeaderBytes: 16 << 10,
		IdleTimeout:    time.Minute,
	}
}

// serve returns the serve error, or nil after a clean shutdown; Shutdown waits for in-flight handlers, so a pick being written lands first.
func serve(ctx context.Context, ln net.Listener, srv *http.Server, drain time.Duration) error {
	errc := make(chan error, 1)
	go func() { errc <- srv.Serve(ln) }()
	select {
	case err := <-errc:
		return err
	case <-ctx.Done():
	}
	slog.Info("draining", "timeout", drain)
	dctx, cancel := context.WithTimeout(context.Background(), drain)
	defer cancel()
	err := srv.Shutdown(dctx)
	if errors.Is(err, context.DeadlineExceeded) {
		slog.Warn("drain timeout, closing open requests")
		_ = srv.Close()
		return nil
	}
	return err
}
