package web

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// The smallest sitting the game files (playtest_session.gd resume_or_open, format 1).
const sittingBody = `{"format": 1, "build": "0.21.0-dev+abc12345", "focus": "p35-orders", "started": "2026-12-07T07:27:01", "filled": true, "checklist": {}, "answers": {}, "matches": []}`

type sittingRow struct {
	Name    string `json:"name"`
	Bytes   int    `json:"bytes"`
	Build   string `json:"build"`
	Focus   string `json:"focus"`
	Started string `json:"started"`
}

var sittingName = regexp.MustCompile(`^session-[0-9T-]+-[0-9a-f]{8}\.json$`)

func (a *testApp) uploadSitting(body string) *httptest.ResponseRecorder {
	return a.do(http.MethodPost, "/sittings", strings.NewReader(body), "application/json")
}

func mustUpload(t *testing.T, a *testApp, want int) string {
	t.Helper()
	rec := a.uploadSitting(sittingBody)
	if rec.Code != want {
		t.Fatalf("POST /sittings: status %d, want %d (the sitting upload route): %s", rec.Code, want, rec.Body.String())
	}
	var got struct {
		Name string `json:"name"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &got); err != nil {
		t.Fatalf("POST /sittings answer is not {\"name\": ...}: %v: %s", err, rec.Body.String())
	}
	if !sittingName.MatchString(got.Name) {
		t.Fatalf("sitting name %q, want session-<started>-<8 hex of sha256>.json", got.Name)
	}
	return got.Name
}

func listSittings(t *testing.T, a *testApp) []sittingRow {
	t.Helper()
	rec := a.get("/sittings.json")
	if rec.Code != http.StatusOK {
		t.Fatalf("GET /sittings.json: status %d, want 200 (the sitting list route): %s", rec.Code, rec.Body.String())
	}
	var rows []sittingRow
	if err := json.Unmarshal(rec.Body.Bytes(), &rows); err != nil {
		t.Fatalf("GET /sittings.json is not a JSON list: %v: %s", err, rec.Body.String())
	}
	return rows
}

func TestSittingUploadIsStoredAndListed(t *testing.T) {
	a := newApp(t)
	name := mustUpload(t, a, http.StatusCreated)
	if !strings.HasPrefix(name, "session-2026-12-07T07-27-01-") {
		t.Errorf("name %q does not start with the sitting's started time", name)
	}
	rows := listSittings(t, a)
	want := sittingRow{Name: name, Bytes: len(sittingBody), Build: "0.21.0-dev+abc12345", Focus: "p35-orders", Started: "2026-12-07T07:27:01"}
	if len(rows) != 1 || rows[0] != want {
		t.Fatalf("list = %+v, want [%+v]", rows, want)
	}
}

func TestSittingDownloadIsTheUploadedBytes(t *testing.T) {
	a := newApp(t)
	name := mustUpload(t, a, http.StatusCreated)
	rec := a.get("/sittings/" + name)
	wantStatus(t, rec, http.StatusOK)
	if !bytes.Equal(rec.Body.Bytes(), []byte(sittingBody)) {
		t.Errorf("GET /sittings/%s = %q, want the uploaded bytes", name, rec.Body.String())
	}
	if ct, cc := rec.Header().Get("Content-Type"), rec.Header().Get("Cache-Control"); ct != "application/json" || cc != "no-store" {
		t.Errorf("headers Content-Type %q Cache-Control %q, want application/json and no-store", ct, cc)
	}
	for _, bad := range []string{"..%2Fpicks.json", "picks.json", "session-x.json", strings.TrimSuffix(name, ".json")} {
		if rec := a.get("/sittings/" + bad); rec.Code != http.StatusNotFound {
			t.Errorf("GET /sittings/%s: status %d, want 404: %s", bad, rec.Code, rec.Body.String())
		}
	}
}

func TestSameSittingTwiceIsStoredOnce(t *testing.T) {
	a := newApp(t)
	first := mustUpload(t, a, http.StatusCreated)
	// A retried send after a dropped answer must not file the sitting twice.
	if again := mustUpload(t, a, http.StatusOK); again != first {
		t.Errorf("second upload named %q, want %q", again, first)
	}
	if rows := listSittings(t, a); len(rows) != 1 {
		t.Errorf("list has %d sittings after the same upload twice, want 1: %+v", len(rows), rows)
	}
}

func TestNotASittingIsRefusedAndNotStored(t *testing.T) {
	a := newApp(t)
	for name, body := range map[string]string{
		"not JSON":         "session",
		"empty object":     "{}",
		"format 2":         strings.Replace(sittingBody, `"format": 1`, `"format": 2`, 1),
		"matches a string": strings.Replace(sittingBody, `"matches": []`, `"matches": "x"`, 1),
		"no answers":       strings.Replace(sittingBody, `"answers": {}, `, "", 1),
		"started a number": strings.Replace(sittingBody, `"2026-12-07T07:27:01"`, "7", 1),
		// started becomes part of the file name.
		"started climbs out":  strings.Replace(sittingBody, "2026-12-07T07:27:01", "/../../../x", 1),
		"started a parent":    strings.Replace(sittingBody, "2026-12-07T07:27:01", "../x", 1),
		"started a subfolder": strings.Replace(sittingBody, "2026-12-07T07:27:01", "a/b", 1),
	} {
		if rec := a.uploadSitting(body); rec.Code != http.StatusBadRequest {
			t.Errorf("%s: status %d, want 400: %s", name, rec.Code, rec.Body.String())
		}
	}
	if rows := listSittings(t, a); len(rows) != 0 {
		t.Errorf("refused uploads were stored: %+v", rows)
	}
}

func TestSittingOverTheCapIs413AndNotStored(t *testing.T) {
	a := newApp(t)
	const sittingCap = 8 << 20
	template := strings.Replace(sittingBody, `"filled": true`, `"filled": true, "pad": "PAD"`, 1)
	body := strings.Replace(template, "PAD", strings.Repeat("x", sittingCap+1-len(template)+len("PAD")), 1)
	if len(body) != sittingCap+1 {
		t.Fatalf("fixture is %d bytes, want %d", len(body), sittingCap+1)
	}
	if rec := a.uploadSitting(body); rec.Code != http.StatusRequestEntityTooLarge {
		t.Errorf("a sitting of 8 MiB + 1 byte: status %d, want 413: %.200s", rec.Code, rec.Body.String())
	}
	if rows := listSittings(t, a); len(rows) != 0 {
		t.Errorf("an oversized upload was stored: %+v", rows)
	}
}

func TestSittingReadsNeedTheAdminToken(t *testing.T) {
	a := newApp(t)
	name := mustUpload(t, a, http.StatusCreated)
	a.locked()
	for _, route := range []string{"/sittings.json", "/sittings/" + name} {
		for _, q := range []string{"", "?t=nope", "?t=" + roundToken("r"), "?t=" + viewerToken} {
			if rec := a.get(route + q); rec.Code != http.StatusForbidden {
				t.Errorf("GET %s%s: status %d, want 403: %.200s", route, q, rec.Code, rec.Body.String())
			}
		}
		wantStatus(t, a.get(route+"?t="+Token(testSecret, AdminScope)), http.StatusOK)
	}
}

func TestSittingsSurviveARestart(t *testing.T) {
	a := newApp(t)
	name := mustUpload(t, a, http.StatusCreated)
	srv := NewServer(&Config{Root: a.cfg.Root, Picks: a.picks, Rounds: a.cfg.Rounds})
	b := &testApp{Server: srv, h: srv.Routes(), picks: a.picks}
	if rows := listSittings(t, b); len(rows) != 1 || rows[0].Name != name {
		t.Errorf("after a restart the list is %+v, want the one sitting %s", rows, name)
	}
}

func TestSittingWithSameNameOtherBytesIs409(t *testing.T) {
	a := newApp(t)
	name := mustUpload(t, a, http.StatusCreated)
	// Two real bodies cannot be made to share the name's hash prefix, so the other bytes are planted.
	stored := filepath.Join(filepath.Dir(a.picks), "sittings", name)
	other := []byte(strings.Replace(sittingBody, `"filled": true`, `"filled": false`, 1))
	if err := os.WriteFile(stored, other, 0o600); err != nil {
		t.Fatalf("planting other bytes at %s (the sittings folder beside the picks file): %v", stored, err)
	}
	if rec := a.uploadSitting(sittingBody); rec.Code != http.StatusConflict {
		t.Errorf("a send whose name holds other bytes: status %d, want 409: %s", rec.Code, rec.Body.String())
	}
	if got, err := os.ReadFile(stored); err != nil || !bytes.Equal(got, other) {
		t.Errorf("the stored file changed after a 409: %q, %v", got, err)
	}
}
