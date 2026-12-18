package main

import (
	"bytes"
	"encoding/json"
	"io"
	"math"
	"regexp"
)

const (
	maxMessageBytes  = 65536
	maxSettingsBytes = 4096
	maxPickBytes     = 512
	maxSeatNumber    = 8 // MAX_SEATS in game/scripts/net/wire.gd
)

var (
	fingerprintRe = regexp.MustCompile("^[0-9a-f]{64}$")
	hashRe        = regexp.MustCompile(`^[0-9a-f]{16}$`)
)

type envelope struct {
	typ         string
	seat        int
	tick        int
	hash        hashMsg
	protocol    int
	build       string
	fingerprint string
	match       string
	capacity    int // a creating hello or a settings message; 0 when none
	hasCapacity bool
	seats       []int  // a start_request's human seats; nil when none
	t           string // raw JSON number token, echoed byte-exact
	raw         []byte // raw JSON object of a hello, settings or pick; nil when absent
	// badSettings is kept off the parse so join can answer protocol mismatch first.
	badSettings bool
}

func asInt(v any) (int, bool) {
	n, ok := v.(json.Number)
	if !ok {
		return 0, false
	}
	f, err := n.Float64()
	if err != nil || math.IsInf(f, 0) || f != math.Floor(f) || math.Abs(f) > math.MaxInt32 {
		return 0, false
	}
	return int(f), true
}

// asSeats: a non-empty ascending list of distinct seat numbers.
func asSeats(v any) ([]int, bool) {
	list, ok := v.([]any)
	if !ok || len(list) == 0 {
		return nil, false
	}
	seats := make([]int, len(list))
	for i, item := range list {
		n, ok := asInt(item)
		if !ok || n < 1 || n > maxSeatNumber || (i > 0 && n <= seats[i-1]) {
			return nil, false
		}
		seats[i] = n
	}
	return seats, true
}

func asString(v any) (string, bool) { s, ok := v.(string); return s, ok }

var (
	laneNames = [...]string{"units", "buildings", "players", "world"}
	laneRe    = regexp.MustCompile("^[0-9a-f]{8}$")
)

type hashMsg struct {
	cmds  string
	lanes *[len(laneNames)]string
	tick  int
	value string
	ok    bool // present and valid
}

// parseHash: valid is false only for a hash with the wrong shape; no hash is valid and zero.
func parseHash(o map[string]any, key string) (h hashMsg, valid bool) {
	raw, present := o[key]
	if !present {
		return hashMsg{}, true
	}
	m, isMap := raw.(map[string]any)
	if !isMap {
		return hashMsg{}, false
	}
	h.tick, valid = asInt(m["tick"])
	h.value, _ = asString(m["value"])
	if !valid || !hashRe.MatchString(h.value) {
		return hashMsg{}, false
	}
	if raw, has := m["cmds"]; has || key == "final" {
		h.cmds, _ = asString(raw)
		if !hashRe.MatchString(h.cmds) {
			return hashMsg{}, false
		}
	}
	if raw, has := m["lanes"]; has {
		lanes, ok := raw.(map[string]any)
		if !ok || len(lanes) != len(laneNames) {
			return hashMsg{}, false
		}
		h.lanes = new([len(laneNames)]string)
		for i, name := range laneNames {
			h.lanes[i], _ = asString(lanes[name])
			if !laneRe.MatchString(h.lanes[i]) {
				return hashMsg{}, false
			}
		}
	}
	h.ok = true
	return h, true
}

func rawSettings(text []byte) ([]byte, bool) { return rawObject(text, "settings", maxSettingsBytes) }

// rawObject returns the exact bytes of the top-level key's value (nil when absent) and whether it is a valid one:
// a JSON object within limit bytes.
func rawObject(text []byte, key string, limit int) ([]byte, bool) {
	var raw map[string]json.RawMessage
	if json.Unmarshal(text, &raw) != nil {
		return nil, false
	}
	v, present := raw[key]
	if !present {
		return nil, true
	}
	var obj map[string]json.RawMessage
	return v, len(v) <= limit && json.Unmarshal(v, &obj) == nil && obj != nil
}

// parseEnvelope returns nil for anything a client may not send.
func parseEnvelope(text []byte) *envelope {
	if len(text) > maxMessageBytes {
		return nil
	}
	dec := json.NewDecoder(bytes.NewReader(text))
	dec.UseNumber()
	var o map[string]any
	if dec.Decode(&o) != nil || o == nil || dec.Decode(new(json.RawMessage)) != io.EOF {
		return nil
	}
	typ, _ := asString(o["type"])
	switch typ {
	case "hello":
		p, ok1 := asInt(o["protocol"])
		b, ok2 := asString(o["build"])
		fingerprint, _ := asString(o["fingerprint"])
		m, ok3 := asString(o["match"])
		capacity, hasCapacity := o["capacity"]
		n, _ := asInt(capacity)
		settings, ok4 := rawSettings(text)
		if !ok4 {
			settings = nil
		}
		if ok1 && ok2 && ok3 {
			return &envelope{typ: typ, protocol: p, build: b, fingerprint: fingerprint, match: m, raw: settings, badSettings: !ok4, capacity: n, hasCapacity: hasCapacity}
		}
	case "tick":
		s, ok1 := asInt(o["seat"])
		t, ok2 := asInt(o["tick"])
		_, ok3 := o["commands"].([]any)
		if h, ok4 := parseHash(o, "hash"); ok1 && ok2 && ok3 && ok4 {
			return &envelope{typ: typ, seat: s, tick: t, hash: h}
		}
	case "over":
		if h, ok := parseHash(o, "final"); ok {
			return &envelope{typ: typ, hash: h}
		}
	case "again":
		return &envelope{typ: typ}
	case "start_request":
		seats, has := o["seats"]
		list, ok := asSeats(seats)
		if has && !ok {
			return nil
		}
		return &envelope{typ: typ, seats: list}
	case "settings":
		n, ok := 0, true
		if c, has := o["capacity"]; has {
			n, ok = asInt(c)
			ok = ok && n >= 2 && n <= 3
		}
		if v, okRaw := rawSettings(text); ok && okRaw && v != nil {
			return &envelope{typ: typ, raw: v, capacity: n}
		}
	case "pick":
		if v, ok := rawObject(text, "pick", maxPickBytes); ok && v != nil {
			return &envelope{typ: typ, raw: v}
		}
	case "ping":
		if n, ok := o["t"].(json.Number); ok {
			if _, err := n.Float64(); err == nil {
				return &envelope{typ: typ, t: n.String()}
			}
		}
	}
	return nil
}
