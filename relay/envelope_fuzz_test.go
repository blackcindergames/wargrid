package main

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
)

func FuzzParseEnvelope(f *testing.F) {
	files, err := filepath.Glob("../protocol/vectors/*.json")
	if err != nil || len(files) == 0 {
		f.Fatalf("protocol vectors: %v", err)
	}
	for _, path := range files {
		raw, err := os.ReadFile(path)
		if err != nil {
			f.Fatal(err)
		}
		var v struct{ Text string }
		if err := json.Unmarshal(raw, &v); err != nil {
			f.Fatal(err)
		}
		f.Add([]byte(v.Text))
	}
	f.Fuzz(func(t *testing.T, data []byte) {
		if e := parseEnvelope(data); e != nil {
			switch e.typ {
			case "hello", "tick", "ping", "over", "again", "settings", "start_request", "pick":
			default:
				t.Fatalf("unexpected client type %q", e.typ)
			}
		}
	})
}
