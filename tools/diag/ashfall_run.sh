#!/bin/sh
# Diagnostic (ashfall-modes investigation): one rendered run, log and per-frame dumps under $DATA/runs/<label>.
# usage: [ENGINE_ARGS="--max-fps 120"] ashfall_run.sh <label> [user args...]
label=$1; shift
repo=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
data=${DATA:-$HOME/projects/wargrid-private/docs/research/perf/ashfall-modes-2026-12-09/data}
out="$data/runs/$label"
mkdir -p "$out"
{
	echo "RUN label=$label date=$(date '+%Y-%m-%dT%H:%M:%S') sha=$(git -C "$repo" rev-parse --short HEAD) dirty=$(git -C "$repo" status --porcelain | wc -l | tr -d ' ')"
	echo "LOAD_BEFORE $(sysctl -n vm.loadavg)"
	echo "ARGS engine=[$ENGINE_ARGS] user=[$*]"
} > "$out/run.log"
start=$(date +%s)
# shellcheck disable=SC2086 # ENGINE_ARGS is a word list on purpose
"${GODOT_BIN:-godot}" --path "$repo/game" $ENGINE_ARGS res://scenes/movement_benchmark.tscn -- --diag-dump="$out" "$@" >> "$out/run.log" 2>&1
code=$?
{
	echo "EXIT $code seconds=$(( $(date +%s) - start ))"
	echo "LOAD_AFTER $(sysctl -n vm.loadavg)"
} >> "$out/run.log"
echo "$label exit=$code"
