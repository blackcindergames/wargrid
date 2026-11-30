#!/bin/sh
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
log_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$log_dir"' EXIT HUP INT TERM
engine=${GODOT_BIN:-godot}
"$engine" --headless --path "$repo_root/game" --import >"$log_dir/import.log" 2>&1 || { cat "$log_dir/import.log"; exit 1; }
"$engine" --headless --path "$repo_root/game" --script res://benchmarks/run_team_match.gd >"$log_dir/match.log" 2>&1
code=$?
cat "$log_dir/match.log"
[ "$code" -eq 0 ] || exit 1
if grep -E 'ERROR:|SCRIPT ERROR:' "$log_dir/match.log"; then exit 1; fi
# Pinned outcome: equal team mirror under fog, re-pinned after P15's heavy buildings (the bots now spend 2000 on one before their first tank, and the match runs to the cap).
grep -Eq '^TEAM MATCH cap tick=45000 winner=null units_peak=252$' "$log_dir/match.log" || exit 1
grep -Eq '^TEAM PATHS PASS ' "$log_dir/match.log" || exit 1
