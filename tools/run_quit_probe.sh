#!/bin/sh
# Usage: run_quit_probe.sh [runs]. The F62 quit probe: each case that quits with a worker alive, `runs` times (default 10), through run_pump_faults.sh.
# WARGRID_FAULTS_EXE=<an exported "<OS> Faults" build> probes that build instead of the editor.
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || exit 1
runs=${1:-10}
bad=0
for name in stall_restart stall_leave stall_stop stall_query quit_in_start; do
	ok=0
	i=0
	while [ "$i" -lt "$runs" ]; do
		if WARGRID_FAULT_HOLD_AT_EXIT=1 sh "$dir/run_pump_faults.sh" "$name" >"${TMPDIR:-/tmp}/quit-probe-$$.log" 2>&1; then ok=$((ok + 1)); else echo "QUIT PROBE $name run $((i + 1)) failed:"; cat "${TMPDIR:-/tmp}/quit-probe-$$.log"; fi
		i=$((i + 1))
	done
	rm -f "${TMPDIR:-/tmp}/quit-probe-$$.log"
	echo "QUIT PROBE $name $ok of $runs"
	[ "$ok" -eq "$runs" ] || bad=1
done
[ "$bad" -eq 0 ] && echo "QUIT PROBE PASSED"
