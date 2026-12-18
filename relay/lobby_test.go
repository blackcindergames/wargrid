package main

import (
	"bytes"
	"fmt"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func seatedLobby(t *testing.T, g *registry, match string, write func([]byte), set func(time.Time)) (*conn, *atomic.Bool) {
	t.Helper()
	c, shut := loopConn(write)
	c.dl.set = set
	e := &envelope{protocol: lobbyProtocol, build: "b", match: match}
	if match == "" {
		e.raw = []byte(`{"map":"a"}`)
	}
	res := g.join(e, c)
	if res.seat == nil {
		t.Fatalf("join %q: %s", match, res.reason)
	}
	bindSeat(c, res.seat)
	return c, shut
}

func lobbyPair(t *testing.T, cfg config) (a, b *conn, fa, fb *frames) {
	t.Helper()
	g := newRegistry(cfg)
	fa, fb = &frames{}, &frames{}
	a, _ = seatedLobby(t, g, "", fa.write, nil)
	b, _ = seatedLobby(t, g, a.room.code, fb.write, nil)
	return a, b, fa, fb
}

func send(c *conn, raw string) { c.room.post(settingsMsg{s: c.seat, raw: []byte(raw)}) }

func sendCapacity(c *conn, capacity int, raw string) {
	c.room.post(settingsMsg{s: c.seat, raw: []byte(raw), capacity: capacity})
}

func rejectedWith(t *testing.T, what string, f *frames, reason string) {
	t.Helper()
	eventually(t, what+": no error "+reason, func() bool { return f.has(`{"type":"error","reason":"` + reason + `"}`) })
}

func TestProtocol2WelcomeBytesUnchanged(t *testing.T) {
	g := newRegistry(testConfig())
	f := &frames{}
	a, _ := seated(t, g, "", f.write)
	if got, want := f.first(), fmt.Sprintf(`{"type":"welcome","seat":1,"match":%q}`, a.room.code); got != want {
		t.Fatalf("welcome %s want %s", got, want)
	}
}

func (f *frames) hasAll(parts ...string) bool {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, b := range f.got {
		if !slices.ContainsFunc(parts, func(p string) bool { return !bytes.Contains(b, []byte(p)) }) {
			return true
		}
	}
	return false
}

func (f *frames) first() string {
	f.mu.Lock()
	defer f.mu.Unlock()
	return string(f.got[0])
}

func TestWelcomeCarriesLatestSettingsAndHostHearsJoined(t *testing.T) {
	cfg := testConfig()
	cfg.seats = 3
	g := newRegistry(cfg)
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a, _ := seatedLobby(t, g, "", fa.write, nil)
	code := a.room.code
	if want := fmt.Sprintf(`{"type":"welcome","seat":1,"match":%q,"settings":{"map":"a"}}`, code); fa.first() != want {
		t.Fatalf("host welcome %s want %s", fa.first(), want)
	}
	seatedLobby(t, g, code, fb.write, nil)
	if want := fmt.Sprintf(`{"type":"welcome","seat":2,"match":%q,"settings":{"map":"a"}}`, code); fb.first() != want {
		t.Fatalf("guest welcome %s want %s", fb.first(), want)
	}
	eventually(t, "no joined", func() bool { return fa.has(`{"type":"joined","seat":2}`) })
	send(a, `{ "map" : "b" }`)
	eventually(t, "settings not forwarded", func() bool { return fb.has(`"type":"settings"`) })
	seatedLobby(t, g, code, fc.write, nil)
	if want := fmt.Sprintf(`{"type":"welcome","seat":3,"match":%q,"settings":{ "map" : "b" }}`, code); fc.first() != want {
		t.Fatalf("late guest welcome %s want %s", fc.first(), want)
	}
	eventually(t, "second joined", func() bool { return fa.has(`{"type":"joined","seat":3}`) && fb.has(`{"type":"joined","seat":3}`) })
	if fb.has(`{"type":"joined","seat":2}`) || fc.has(`"type":"joined"`) {
		t.Fatal("joined went to its own seat")
	}
}

func TestSettingsRefusedInProtocol2Room(t *testing.T) {
	g := newRegistry(testConfig())
	f := &frames{}
	a, _ := seated(t, g, "", f.write)
	send(a, `{"map":"x"}`)
	rejectedWith(t, "protocol 2 room", f, "invalid message")
}

func TestRefusedSettingsNotStoredOrForwarded(t *testing.T) {
	cfg := testConfig()
	cfg.seats = 3
	g := newRegistry(cfg)
	fb := &frames{}
	a, _ := seatedLobby(t, g, "", nop, nil)
	b, _ := seatedLobby(t, g, a.room.code, fb.write, nil)
	send(b, `{"map":"guest"}`)
	eventually(t, "guest not rejected", func() bool { return fb.has(`"error"`) })
	fc := &frames{}
	seatedLobby(t, g, a.room.code, fc.write, nil)
	if want := fmt.Sprintf(`{"type":"welcome","seat":3,"match":%q,"settings":{"map":"a"}}`, a.room.code); fc.first() != want {
		t.Fatalf("welcome %s", fc.first())
	}
}

// Pin of today, kept by either protocol option (P9 one page, Compatibility): rooms without a seat count of their
// own, protocol 2 and 3 side by side on one relay, each refuse a third human at the relay's count.
func TestLegacyRoomsKeepTheRelaySeatCount(t *testing.T) {
	g := newRegistry(testConfig())
	lobby, _ := seatedLobby(t, g, "", nop, nil)
	plain, _ := seated(t, g, "", nop)
	seatedLobby(t, g, lobby.room.code, nop, nil)
	seated(t, g, plain.room.code, nop)
	for _, e := range []*envelope{{protocol: lobbyProtocol, build: "b", match: lobby.room.code}, {protocol: protocol, build: "b", match: plain.room.code}} {
		c, _ := loopConn(nop)
		if res := g.join(e, c); res.seat != nil || res.reason != "match full" {
			t.Fatalf("third join to the protocol %d room: %+v, want match full", e.protocol, res)
		}
	}
}

func TestStartListsOnlyPresentSeats(t *testing.T) {
	r, fs := testRoom(t, 3)
	r.started, r.protocol, r.settings = false, lobbyProtocol, []byte(`{}`)
	delete(r.seats, 2)
	r.start()
	if !fs[0].has(`"seats":[1,3],`) || !fs[2].has(`"seats":[1,3],`) {
		t.Fatalf("start %q", lastFrame(fs[0]))
	}
}

func TestHostLeavingClosesRoom(t *testing.T) {
	a, b, _, fb := lobbyPair(t, testConfig())
	r, code, reg := a.room, a.room.code, a.room.reg
	a.close()
	rejectedWith(t, "host left", fb, "host left")
	if reg.count() != 0 {
		t.Fatal("room still registered")
	}
	c, _ := loopConn(nop)
	if res := reg.join(&envelope{protocol: lobbyProtocol, build: "b", match: code}, c); res.reason != "unknown match" {
		t.Fatalf("join after host left: %+v", res)
	}
	req := joinReq{&envelope{protocol: lobbyProtocol, build: "b", match: code}, c, make(chan joinResult, 1)}
	r.joins <- req
	if res := <-req.reply; res.seat != nil || res.reason != "unknown match" {
		t.Fatalf("join queued at the room after host left: %+v", res)
	}
	b.close()
	ended(t, r)
}

func TestHostLeavingAfterStartKeepsPlainLeft(t *testing.T) {
	a, _, fa, fb := lobbyPair(t, testConfig())
	a.room.post(startRequestMsg{s: a.seat})
	eventually(t, "no start", func() bool { return fa.has(`"type":"start"`) })
	a.close()
	eventually(t, "no left", func() bool { return fb.has(`{"type":"left","seat":1,"after_tick":3}`) })
	if fb.has("host left") {
		t.Fatal("started match got host left")
	}
}

func TestJoinWithOtherProtocolRefused(t *testing.T) {
	g := newRegistry(testConfig())
	a, _ := seatedLobby(t, g, "", nop, nil)
	b, _ := loopConn(nop)
	if res := g.join(&envelope{protocol: protocol, build: "b", match: a.room.code}, b); res.reason != "protocol mismatch" {
		t.Fatalf("protocol 2 into a protocol 3 room: %+v", res)
	}
	a2, _ := seated(t, g, "", nop)
	if res := g.join(&envelope{protocol: lobbyProtocol, build: "b", match: a2.room.code}, b); res.reason != "protocol mismatch" {
		t.Fatalf("protocol 3 into a protocol 2 room: %+v", res)
	}
	if res := g.join(&envelope{protocol: protocol, build: "other", match: a.room.code}, b); res.reason != "build mismatch" {
		t.Fatalf("other protocol and other build: %+v", res)
	}
}

func TestSettingsRefillAcceptsTwoMoreAfterOneSecond(t *testing.T) {
	a, _, fa, fb := lobbyPair(t, testConfig())
	for range settingsBurst {
		send(a, `{"map":"x"}`)
	}
	time.Sleep(1500 * time.Millisecond)
	send(a, `{"map":"y"}`)
	send(a, `{"map":"z"}`)
	eventually(t, "refilled settings not forwarded", func() bool { return fb.count(`"type":"settings"`) == settingsBurst+2 })
	if fa.has(`"error"`) {
		t.Fatal("host rejected after the refill")
	}
}

func TestBucketRefillsTwoPerSecond(t *testing.T) {
	var b bucket
	now := time.Unix(1_000_000, 0)
	for i := range settingsBurst {
		if !b.allow(now, settingsBurst, settingsPeriod) {
			t.Fatalf("take %d refused", i)
		}
	}
	if b.allow(now, settingsBurst, settingsPeriod) {
		t.Fatal("burst exceeded")
	}
	now = now.Add(time.Second)
	got := 0
	for range 5 {
		if b.allow(now, settingsBurst, settingsPeriod) {
			got++
		}
	}
	if got != 2 {
		t.Fatalf("one second refilled %d, want 2", got)
	}
}

func TestSettingsMoveExpiryAndHoldEverySeat(t *testing.T) {
	cfg := testConfig()
	cfg.lobby = time.Hour
	cfg.lobbyCap = 3 * time.Hour
	g := newRegistry(cfg)
	recA, recB := &recorder{}, &recorder{}
	a, _ := seatedLobby(t, g, "", nop, recA.set)
	seatedLobby(t, g, a.room.code, nop, recB.set)
	a.room.expiresAt = time.Now().Add(time.Minute) // a stale expiry that settings must move
	before, beforeB := len(recA.all()), len(recB.all())
	send(a, `{"map":"x"}`)
	eventually(t, "no re-hold", func() bool { return len(recA.all()) > before && len(recB.all()) > beforeB })
	want := time.Now().Add(time.Hour + expiryGrace)
	for i, rec := range []*recorder{recA, recB} {
		if got := rec.last(); !near(got, want) {
			t.Fatalf("seat %d deadline %v want about %v", i+1, got, want)
		}
	}
}

func TestSettingsExpiryStopsAtHardCap(t *testing.T) {
	cfg := testConfig()
	cfg.lobby = time.Hour
	cfg.lobbyCap = 2 * time.Hour
	g := newRegistry(cfg)
	rec := &recorder{}
	a, _ := seatedLobby(t, g, "", nop, rec.set)
	a.room.created = time.Now().Add(-90 * time.Minute)
	before := len(rec.all())
	send(a, `{"map":"x"}`)
	eventually(t, "no re-hold", func() bool { return len(rec.all()) > before })
	if want := time.Now().Add(30*time.Minute + expiryGrace); rec.last().Sub(want).Abs() > time.Minute {
		t.Fatalf("deadline %v want about %v (cap, not a full lobby window)", rec.last(), want)
	}
}

func TestParseLobbyMessages(t *testing.T) {
	cases := map[string]bool{
		`{"type":"settings","settings":{"map":"x"}}`:                                  true,
		`{"type":"settings","settings":{ "map" : "x" }}`:                              true,
		`{"type":"settings"}`:                                                         false,
		`{"type":"settings","settings":null}`:                                         false,
		`{"type":"settings","settings":[1]}`:                                          false,
		`{"type":"settings","settings":"x"}`:                                          false,
		`{"type":"settings","settings":{"k":"` + fmt.Sprintf("%4091s", "") + `"}}`:    false,
		`{"type":"start_request"}`:                                                    true,
		`{"type":"start_request"} x`:                                                  false,
		`{"type":"start_request","seats":[1,3]}`:                                      true,
		`{"type":"start_request","seats":[1.0,2]}`:                                    true,
		`{"type":"start_request","seats":[]}`:                                         false,
		`{"type":"start_request","seats":[1,1]}`:                                      false,
		`{"type":"start_request","seats":[2,1]}`:                                      false,
		`{"type":"start_request","seats":[0,1]}`:                                      false,
		`{"type":"start_request","seats":[1,9]}`:                                      false,
		`{"type":"start_request","seats":[1.5]}`:                                      false,
		`{"type":"start_request","seats":"1,3"}`:                                      false,
		`{"type":"start_request","seats":null}`:                                       false,
		`{"type":"joined","seat":2}`:                                                  false,
		`{"type":"hello","protocol":3,"build":"a","match":"","settings":{"map":"x"}}`: true,
	}
	for in, want := range cases {
		if (parseEnvelope([]byte(in)) != nil) != want {
			t.Errorf("%.80s: want valid=%v", in, want)
		}
	}
	if e := parseEnvelope([]byte(`{"type":"settings","settings":{ "a" : 1 }}`)); e == nil || string(e.raw) != `{ "a" : 1 }` {
		t.Errorf("settings bytes %+v", e)
	}
}

func TestPickReachesOnlyTheHostAndKeepsExpiry(t *testing.T) {
	cfg := testConfig()
	cfg.seats = 3
	g := newRegistry(cfg)
	rec := &recorder{}
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a, _ := seatedLobby(t, g, "", fa.write, rec.set)
	b, _ := seatedLobby(t, g, a.room.code, fb.write, nil)
	seatedLobby(t, g, a.room.code, fc.write, nil)
	holds := len(rec.all())
	b.room.post(pickMsg{b.seat, []byte(`{ "faction" : "usa" }`)})
	eventually(t, "pick not forwarded", func() bool { return fa.has(`{"type":"pick","seat":2,"pick":{ "faction" : "usa" }}`) })
	a.room.post(settingsMsg{s: a.seat, raw: []byte(`{"map":"x"}`)})
	b.room.post(pickMsg{b.seat, []byte(`{"faction":"china"}`)}) // queued behind the settings: both picks are in before holds are counted
	eventually(t, "settings or second pick not forwarded", func() bool { return fc.has(`"type":"settings"`) && fa.count(`"type":"pick"`) == 2 })
	if fb.has(`"type":"pick"`) || fc.has(`"type":"pick"`) {
		t.Fatal("pick reached a guest")
	}
	if len(rec.all()) != holds+1 {
		t.Fatalf("deadline holds %d, want %d: pick must not extend the lobby, settings must", len(rec.all()), holds+1)
	}
}

func TestPickInProtocol2RoomRefused(t *testing.T) {
	cfg := testConfig()
	cfg.seats = 3
	g := newRegistry(cfg)
	fa, fb := &frames{}, &frames{}
	a, _ := seated(t, g, "", fa.write)
	b, _ := seated(t, g, a.room.code, fb.write)
	b.room.post(pickMsg{b.seat, []byte(`{"faction":"usa"}`)})
	rejectedWith(t, "protocol 2 pick", fb, "invalid message")
	if fa.has(`"type":"pick"`) {
		t.Fatal("pick reached seat 1 of a protocol 2 room")
	}
}

const rules = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

func seatedCapacity(t *testing.T, g *registry, match string, write func([]byte), capacity int) *conn {
	t.Helper()
	c, _ := loopConn(write)
	e := &envelope{fingerprint: rules, protocol: seatProtocol, build: "b", match: match}
	if match == "" {
		e.raw, e.capacity, e.hasCapacity = []byte(`{"map":"a"}`), capacity, true
	}
	res := g.join(e, c)
	if res.seat == nil {
		t.Fatalf("join %q: %s", match, res.reason)
	}
	bindSeat(c, res.seat)
	return c
}

func TestRoomsOfDifferentCapacitySideBySide(t *testing.T) {
	g := newRegistry(testConfig())
	two, _ := seatedLobby(t, g, "", nop, nil)
	seatedLobby(t, g, two.room.code, nop, nil)
	fs := []*frames{{}, {}, {}}
	three := seatedCapacity(t, g, "", fs[0].write, 3)
	seatedCapacity(t, g, three.room.code, fs[1].write, 0)
	third := seatedCapacity(t, g, three.room.code, fs[2].write, 0)
	c, _ := loopConn(nop)
	if res := g.join(&envelope{protocol: lobbyProtocol, build: "b", match: two.room.code}, c); res.seat != nil || res.reason != "match full" {
		t.Fatalf("third join to the protocol 3 room: %+v", res)
	}
	three.room.post(pickMsg{third.seat, []byte(`{"faction":"usa"}`)})
	eventually(t, "pick not forwarded", func() bool { return fs[0].has(`"type":"pick","seat":3`) })
	if fs[0].has(`"type":"start"`) {
		t.Fatal("a protocol 4 room started on fill, before start_request")
	}
	three.room.post(startRequestMsg{three.seat, []int{1, 2, 3}})
	for i, f := range fs {
		eventually(t, fmt.Sprintf("seat %d: no start of three", i+1), func() bool { return f.has(`"type":"start","seats":[1,2,3],`) })
	}
}

func TestCapacityTwoRoomRefusesThirdAndWaitsForTheHost(t *testing.T) {
	cfg := testConfig()
	cfg.seats = 3
	g := newRegistry(cfg)
	fa := &frames{}
	a := seatedCapacity(t, g, "", fa.write, 2)
	seatedCapacity(t, g, a.room.code, nop, 0)
	c, _ := loopConn(nop)
	if res := g.join(&envelope{fingerprint: rules, protocol: seatProtocol, build: "b", match: a.room.code}, c); res.seat != nil || res.reason != "match full" {
		t.Fatalf("third join to a capacity 2 room: %+v", res)
	}
	time.Sleep(50 * time.Millisecond)
	if fa.has(`"type":"start"`) {
		t.Fatal("a protocol 4 room started on fill")
	}
}

func TestCapacityRefusals(t *testing.T) {
	g := newRegistry(testConfig())
	code := seatedCapacity(t, g, "", nop, 3).room.code
	create := func(p, capacity int, has bool) *envelope {
		return &envelope{fingerprint: rules, protocol: p, build: "b", raw: []byte(`{}`), capacity: capacity, hasCapacity: has}
	}
	cases := []struct {
		name   string
		e      *envelope
		reason string
	}{
		{"protocol 4 create without capacity", create(seatProtocol, 0, false), "invalid message"},
		{"protocol 4 create with capacity 1", create(seatProtocol, 1, true), "invalid message"},
		{"protocol 4 create with capacity 4", create(seatProtocol, 4, true), "invalid message"},
		{"protocol 4 create with malformed capacity", create(seatProtocol, 0, true), "invalid message"},
		{"protocol 3 create with capacity", create(lobbyProtocol, 3, true), "invalid message"},
		{"protocol 2 create with capacity", create(protocol, 2, true), "invalid message"},
		{"join with capacity", &envelope{fingerprint: rules, protocol: seatProtocol, build: "b", match: code, capacity: 3, hasCapacity: true}, "invalid message"},
		{"unsupported protocol with malformed capacity", create(99, 0, true), "protocol mismatch"},
	}
	for _, c := range cases {
		conn, _ := loopConn(nop)
		if res := g.join(c.e, conn); res.seat != nil || res.reason != c.reason {
			t.Errorf("%s: %+v want %q", c.name, res, c.reason)
		}
	}
	if g.count() != 1 {
		t.Errorf("%d rooms, want only the one set up", g.count())
	}
}

func TestCapacityThreeRoomRunsTheLobby(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	sendCapacity(a, 3, `{"map":"x"}`)
	b.room.post(pickMsg{b.seat, []byte(`{"faction":"usa"}`)})
	eventually(t, "settings not forwarded", func() bool { return fb.has(`"type":"settings"`) && fc.has(`"type":"settings"`) })
	eventually(t, "pick not forwarded", func() bool { return fa.has(`"type":"pick","seat":2`) })
	a.close()
	rejectedWith(t, "host left, seat 2", fb, "host left")
	rejectedWith(t, "host left, seat 3", fc, "host left")
}

func TestCapacityWelcomeListsSeatsWithTheJoiner(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc, fd := &frames{}, &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	code := a.room.code
	b := seatedCapacity(t, g, code, fb.write, 0)
	seatedCapacity(t, g, code, fc.write, 0)
	for f, want := range map[*frames]string{
		fa: `{"type":"welcome","seat":1,"match":%q,"settings":{"map":"a"},"capacity":3,"seats":[1]}`,
		fb: `{"type":"welcome","seat":2,"match":%q,"settings":{"map":"a"},"capacity":3,"seats":[1,2]}`,
		fc: `{"type":"welcome","seat":3,"match":%q,"settings":{"map":"a"},"capacity":3,"seats":[1,2,3]}`,
	} {
		if got := f.first(); got != fmt.Sprintf(want, code) {
			t.Errorf("welcome %s want %s", got, fmt.Sprintf(want, code))
		}
	}
	b.close()
	eventually(t, "no left", func() bool { return fa.has(`"type":"left","seat":2`) })
	seatedCapacity(t, g, code, fd.write, 0)
	if want := fmt.Sprintf(`{"type":"welcome","seat":2,"match":%q,"settings":{"map":"a"},"capacity":3,"seats":[1,2,3]}`, code); fd.first() != want {
		t.Errorf("refill welcome %s want %s", fd.first(), want)
	}
}

func startCount(fs ...*frames) int {
	n := 0
	for _, f := range fs {
		n += f.count(`"type":"start"`)
	}
	return n
}

func hostHears(t *testing.T, guest *conn, f *frames) {
	t.Helper()
	guest.room.post(pickMsg{guest.seat, []byte(`{"faction":"usa"}`)})
	eventually(t, "pick not forwarded", func() bool { return f.has(`"type":"pick","seat":2`) })
}

func TestStartWaitsForRoomCapacity(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	a.room.post(startRequestMsg{a.seat, []int{1, 2}})
	hostHears(t, b, fa)
	if startCount(fa, fb) != 0 {
		t.Fatal("two seats started a capacity 3 room")
	}
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	a.room.post(startRequestMsg{a.seat, []int{1, 2, 3}})
	for i, f := range []*frames{fa, fb, fc} {
		eventually(t, fmt.Sprintf("seat %d: no start of three", i+1), func() bool { return f.has(`"type":"start","seats":[1,2,3],`) })
	}
}

func TestCapacityBelowPresentIsIgnored(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	sendCapacity(a, 2, `{"map":"low"}`)
	hostHears(t, b, fa)
	if fa.has(`"error"`) || fb.has(`"error"`) || fc.has(`"error"`) {
		t.Fatal("the lowering ended the lobby")
	}
	if fb.has(`"capacity":2`) || fc.has(`"capacity":2`) || fb.has(`"type":"settings"`) {
		t.Fatal("an ignored lowering reached the guests")
	}
}

func TestIgnoredLoweringBlocksStart(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	sendCapacity(a, 2, `{"map":"low"}`)
	a.room.post(startRequestMsg{a.seat, []int{1, 2, 3}})
	hostHears(t, b, fa)
	if startCount(fa, fb, fc) != 0 {
		t.Fatal("a start followed an ignored lowering")
	}
	sendCapacity(a, 3, `{"map":"again"}`)
	a.room.post(startRequestMsg{a.seat, []int{1, 2, 3}})
	for i, f := range []*frames{fa, fb, fc} {
		eventually(t, fmt.Sprintf("seat %d: no start frame with both the seats and the settings", i+1), func() bool {
			return f.hasAll(`"type":"start","seats":[1,2,3],"delay":4,"seed":`, `"map":"again"`)
		})
	}
}

// lobbyRoom is a full capacity-3 lobby that is never run(), so a test drives the handlers in order on one goroutine.
func lobbyRoom(t *testing.T) (*room, []*frames) {
	t.Helper()
	r, fs := testRoom(t, 3)
	r.started, r.protocol, r.settings = false, seatProtocol, []byte(`{"map":"a"}`)
	return r, fs
}

func TestRefusedGuestBlocksStartUntilReplaced(t *testing.T) {
	refusals := map[string]func(*room){
		"dead by the room": func(r *room) {
			for range settingsBurst + 1 {
				r.onPick(r.seats[3], []byte(`{"faction":"usa"}`))
			}
		},
		"rejected by the reader": func(r *room) { r.seats[3].c.reject("invalid message") },
	}
	for name, refuse := range refusals {
		t.Run(name, func(t *testing.T) {
			r, fs := lobbyRoom(t)
			refuse(r)
			r.onStartRequest(r.seats[1], []int{1, 2, 3})
			if startCount(fs...) != 0 {
				t.Fatal("a refused guest still held its seat and the room started")
			}
			r.leave(r.seats[3])
			fd := &frames{}
			r.admit(&conn{sender: sender{write: fd.write, shut: func() {}}})
			r.onStartRequest(r.seats[1], []int{1, 2, 3})
			for i, f := range append(fs[:2:2], fd) {
				if n := f.count(`"type":"start","seats":[1,2,3],`); n != 1 {
					t.Fatalf("seat %d got %d starts with [1,2,3], want 1", i+1, n)
				}
			}
		})
	}
}

func TestCapacityRefusedOnProtocol3AndRequiredOnProtocol4(t *testing.T) {
	g := newRegistry(testConfig())
	f3, f4 := &frames{}, &frames{}
	a3, _ := seatedLobby(t, g, "", f3.write, nil)
	sendCapacity(a3, 3, `{"map":"x"}`)
	rejectedWith(t, "protocol 3 settings with capacity", f3, "invalid message")
	a4 := seatedCapacity(t, g, "", f4.write, 3)
	send(a4, `{"map":"x"}`)
	rejectedWith(t, "protocol 4 settings without capacity", f4, "invalid message")
}

func TestStartRequestSeatsRefusedOnProtocol3AndRequiredOnProtocol4(t *testing.T) {
	g := newRegistry(testConfig())
	f3, f4 := &frames{}, &frames{}
	a3, _ := seatedLobby(t, g, "", f3.write, nil)
	a3.room.post(startRequestMsg{a3.seat, []int{1}})
	rejectedWith(t, "protocol 3 start_request with seats", f3, "invalid message")
	a4 := seatedCapacity(t, g, "", f4.write, 2)
	a4.room.post(startRequestMsg{s: a4.seat})
	rejectedWith(t, "protocol 4 start_request without seats", f4, "invalid message")
}

func TestStartRequestForOtherSeatsIsIgnoredUntilTheSeatsMatch(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb := &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 2)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	a.room.post(startRequestMsg{a.seat, []int{1, 3}})
	hostHears(t, b, fa)
	if startCount(fa, fb) != 0 || fa.has(`"type":"error"`) {
		t.Fatal("a start_request for other seats started the room or was refused")
	}
	a.room.post(startRequestMsg{a.seat, []int{1, 2}})
	eventually(t, "no start with the matching seats", func() bool {
		return fa.count(`"type":"start","seats":[1,2],`) == 1 && fb.count(`"type":"start","seats":[1,2],`) == 1
	})
}

// The host sent settings for capacity 2 and seats [1,3]; a replacement took seat 2 before the relay read them.
func TestStartRequestOrderedBeforeReplacementStartsNothing(t *testing.T) {
	r, fs := lobbyRoom(t)
	r.created, r.expiresAt, r.expiry = time.Now(), time.Now().Add(time.Hour), time.NewTimer(time.Hour)
	defer r.expiry.Stop()
	raw := []byte(`{"map":"a"}`)
	r.leave(r.seats[2])
	r.leave(r.seats[3])
	fd := &frames{}
	r.admit(&conn{sender: sender{write: fd.write, shut: func() {}}})
	r.onSettings(r.seats[1], raw, 2)
	r.onStartRequest(r.seats[1], []int{1, 3})
	if startCount(append(fs[:1:1], fd)...) != 0 {
		t.Fatal("a start_request for seats [1,3] started a room holding [1,2]")
	}
	r.onSettings(r.seats[1], raw, 2)
	r.onStartRequest(r.seats[1], []int{1, 2})
	for i, f := range []*frames{fs[0], fd} {
		if n := f.count(`"type":"start","seats":[1,2],`); n != 1 {
			t.Fatalf("seat %d got %d starts with [1,2], want 1", i+1, n)
		}
	}
}

func TestCapacityChangeLetsAThirdJoin(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 2)
	seatedCapacity(t, g, a.room.code, fb.write, 0)
	c, _ := loopConn(nop)
	if res := g.join(&envelope{fingerprint: rules, protocol: seatProtocol, build: "b", match: a.room.code}, c); res.seat != nil {
		t.Fatal("a third seat joined a capacity 2 room")
	}
	sendCapacity(a, 3, `{"map":"x"}`)
	eventually(t, "guest missed the capacity", func() bool { return fb.has(`{"type":"settings","capacity":3,"settings":{"map":"x"}}`) })
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	if want := fmt.Sprintf(`{"type":"welcome","seat":3,"match":%q,"settings":{"map":"x"},"capacity":3,"seats":[1,2,3]}`, a.room.code); fc.first() != want {
		t.Fatalf("welcome %s", fc.first())
	}
}

func TestProtocol3SettingsKeepP20Bytes(t *testing.T) {
	a, _, _, fb := lobbyPair(t, testConfig())
	send(a, `{ "map" : "b" }`)
	eventually(t, "no settings", func() bool { return fb.has(`{"type":"settings","settings":{ "map" : "b" }}`) })
}

func TestStartAfterLoweringListsOnlyPresentSeats(t *testing.T) {
	g := newRegistry(testConfig())
	fa, fb, fc := &frames{}, &frames{}, &frames{}
	a := seatedCapacity(t, g, "", fa.write, 3)
	b := seatedCapacity(t, g, a.room.code, fb.write, 0)
	seatedCapacity(t, g, a.room.code, fc.write, 0)
	b.close()
	eventually(t, "no left", func() bool { return fa.has(`"type":"left","seat":2`) && fc.has(`"type":"left","seat":2`) })
	sendCapacity(a, 2, `{"map":"x"}`)
	a.room.post(startRequestMsg{a.seat, []int{1, 3}})
	eventually(t, "no start of seats 1 and 3", func() bool { return fa.has(`"seats":[1,3],`) && fc.has(`"seats":[1,3],`) })
}

func TestIgnoredLoweringExtendsTheLobby(t *testing.T) {
	g := newRegistry(testConfig())
	rec, fa := &recorder{}, &frames{}
	c, _ := loopConn(fa.write)
	c.dl.set = rec.set
	res := g.join(&envelope{fingerprint: rules, protocol: seatProtocol, build: "b", raw: []byte(`{"map":"a"}`), capacity: 3, hasCapacity: true}, c)
	if res.seat == nil {
		t.Fatal(res.reason)
	}
	bindSeat(c, res.seat)
	b := seatedCapacity(t, g, c.room.code, nop, 0)
	seatedCapacity(t, g, c.room.code, nop, 0)
	holds := len(rec.all())
	sendCapacity(c, 2, `{"map":"low"}`)
	hostHears(t, b, fa)
	if len(rec.all()) != holds+1 {
		t.Fatalf("deadline holds %d, want %d: an ignored lowering still restarts the lobby clock", len(rec.all()), holds+1)
	}
}

func TestProtocol4HelloNeedsAFingerprint(t *testing.T) {
	g := newRegistry(testConfig())
	host := seatedCapacity(t, g, "", nop, 2)
	for _, match := range []string{"", host.room.code} {
		for _, bad := range []string{"", "bad", strings.Repeat("0", 64), strings.Repeat("A", 64)} {
			h := &envelope{protocol: seatProtocol, build: "b", match: match, fingerprint: bad}
			if match == "" {
				h.raw, h.capacity, h.hasCapacity = []byte("{}"), 2, true
			}
			c, _ := loopConn(nop)
			if res := g.join(h, c); res.reason != "invalid message" {
				t.Fatalf("match %q, fingerprint %q: %+v", match, bad, res)
			}
		}
	}
}

func TestFingerprintMismatchRefusesTheJoin(t *testing.T) {
	g := newRegistry(testConfig())
	code := seatedCapacity(t, g, "", nop, 2).room.code
	for build, want := range map[string]string{"b": "fingerprint mismatch", "other": "build mismatch"} {
		c, _ := loopConn(nop)
		h := &envelope{protocol: seatProtocol, build: build, match: code, fingerprint: strings.Repeat("b", 64)}
		if got := g.join(h, c); got.reason != want {
			t.Fatalf("got %q want %q", got.reason, want)
		}
	}
	seatedCapacity(t, g, code, nop, 2)
}
