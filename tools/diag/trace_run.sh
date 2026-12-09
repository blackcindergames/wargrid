#!/bin/sh
# Diagnostic: one rendered run with an Instruments capture attached during its sample window.
# usage: [ENGINE_ARGS=...] trace_run.sh <label> <template> <delay s> <length s> [user args...]
label=$1; template=$2; delay=$3; length=$4; shift 4
repo=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
mkdir -p "$repo/build/traces"
sh "$repo/tools/diag/ashfall_run.sh" "$label" "$@" &
runner=$!
sleep "$delay"
pid=$(pgrep -n -f "movement_benchmark.tscn -- --diag-dump=.*/$label")
echo "trace pid=$pid"
xcrun xctrace record --template "$template" --attach "$pid" --time-limit "${length}s" --output "$repo/build/traces/$label.trace" > "$repo/build/traces/$label.xctrace.log" 2>&1
echo "xctrace exit=$?"
wait "$runner"
