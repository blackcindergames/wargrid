#!/bin/sh
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
uptime
log_dir=$(mktemp -d) || exit 1
trap 'uptime; rm -rf "$log_dir"' EXIT
trap 'exit 1' HUP INT TERM
engine=${GODOT_BIN:-godot}
sh "$repo_root/tools/check_godot.sh" "$engine" || exit 1
if [ -n "${WARGRID_GODOT_OVERRIDE:-}" ] && [ "$("$engine" --version)" = "$WARGRID_GODOT_OVERRIDE" ]; then
	PERF_RECORD=0 # the ledger never mixes engines
	echo "run_benchmark: WARGRID_GODOT_OVERRIDE admits $WARGRID_GODOT_OVERRIDE, so no ledger row" >&2
fi
run() { # LOG ARGS...: one headless Godot run; its log is printed, a non-zero exit or an ERROR line fails the script
	log=$log_dir/$1; shift
	"$engine" --headless --path "$repo_root/game" "$@" >"$log" 2>&1
	code=$?
	cat "$log"
	[ "$code" -eq 0 ] || exit 1
	if grep -E 'ERROR:|SCRIPT ERROR:' "$log"; then exit 1; fi
}
run import.log --import
run tests.log --script res://benchmarks/run_movement.gd
grep -Eq '^BENCHMARK PASSED 2$' "$log_dir/tests.log" || exit 1
[ "$(grep -c '^BUDGET PASS ' "$log_dir/tests.log")" -eq 2 ] || exit 1
[ "$(grep -c '^WORST TICK ' "$log_dir/tests.log")" -eq 2 ] || exit 1
run combat.log --script res://benchmarks/run_combat.gd
grep -Eq '^COMBAT BENCHMARK PASSED 10$' "$log_dir/combat.log" || exit 1
[ "$(grep -c '^COMBAT BUDGET PASS ' "$log_dir/combat.log")" -eq 7 ] || exit 1
[ "$(grep -c '^WORST TICK ' "$log_dir/combat.log")" -eq 10 ] || exit 1
# Report-only: a 3v3 late game where two seats are defeated in one tick; its p95 / p99 carry the late game's own load.
run defeat.log --script res://benchmarks/run_defeat.gd
grep -Eq '^DEFEAT BENCHMARK DONE$' "$log_dir/defeat.log" || exit 1
[ "$(grep -c '^WORST TICK ' "$log_dir/defeat.log")" -eq 1 ] || exit 1
sh "$repo_root/tools/run_bench_pairs.sh" || exit 1
run lockstep.log --script res://benchmarks/run_lockstep.gd
grep -Eq '^LOCKSTEP BENCHMARK PASSED 1$' "$log_dir/lockstep.log" || exit 1
[ "$(grep -c '^LOCKSTEP BUDGET PASS ' "$log_dir/lockstep.log")" -eq 1 ] || exit 1
[ "$(grep -c '^WORST TICK ' "$log_dir/lockstep.log")" -eq 1 ] || exit 1
# Hand-off cost (view_state + view.sort + view.batch) for the plumbing rows; profiled, so never a tick budget.
run profile.log --script res://benchmarks/run_profile.gd
grep -Eq '^PROFILE COMPLETE 12$' "$log_dir/profile.log" || exit 1
over=$(cat "$log_dir"/*.log | sed -n 's/^OVER BUDGET \([^ ]*\) .*/\1/p' | tr '\n' ' ')
[ -z "$over" ] || echo "BUDGET EXCEEDED ${over% }"
alarm=$(sed -n 's/^COMBAT STRESS ALARM \([^ ]*\) .*/\1/p' "$log_dir/combat.log" | tr '\n' ' ')
[ -z "$alarm" ] || echo "CEILING ALARM ${alarm% } (report only)"

record_perf() {
	cat "$log_dir/tests.log" "$log_dir/combat.log" "$log_dir/lockstep.log" "$log_dir/profile.log" >"$log_dir/all.log"
	cd "$repo_root" || return 1
	[ "${PERF_RECORD:-1}" = 0 ] && return 0
	python3 tools/perf_record.py "$log_dir/all.log" --auto ${PERF_LABEL:+--label "$PERF_LABEL"} || return 1
	python3 tools/perf_chart.py
}
record_perf || echo "perf: WARNING recording or charts failed (benchmark result unaffected)"
exit 0
