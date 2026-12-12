#!/bin/sh
# Usage: run_pump_faults.sh [case [bound_seconds]]. One godot process per fault case, each bounded without `timeout`.
# WARGRID_FAULTS_EXE=<an exported "<OS> Faults" build> runs that instead of the editor; WARGRID_FAULT_HOLD_AT_EXIT=1 is the F62 quit probe.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
log_dir=$(mktemp -d) || exit 1
trap 'rm -rf "$log_dir"' EXIT HUP INT TERM
engine=${GODOT_BIN:-godot}
bound=${2:-300}
exe=${WARGRID_FAULTS_EXE:-}
[ -n "$exe" ] || sh "$repo_root/tools/check_godot.sh" "$engine" || exit 1
# OS.kill ends the process by SIGKILL on macOS and Linux, by TerminateProcess(0) on Windows.
kill_code=137
case $(uname -s) in MINGW* | MSYS* | CYGWIN*) kill_code=0 ;; esac
cases=${1:-"logged_error main_error_control wrong_thread fault_in_query start_fallback_error_is_no_fault quit_in_start stall_restart stall_leave stall_stop stall_query dead_thread next_match_inline stall_offline stall_online"}
[ -n "$exe" ] || "$engine" --headless --path "$repo_root/game" --import >"$log_dir/import.log" 2>&1 || { cat "$log_dir/import.log"; exit 1; }
passed=0
failed=0
for name in $cases; do
	log="$log_dir/$name.log"
	# No crash handler: a crash then always exits by its signal, where the handler's backtrace race could let it exit 0.
	if [ -n "$exe" ]; then
		WARGRID_SIM_THREAD=1 "$exe" --headless --disable-crash-handler -- "--case=$name" >"$log" 2>&1 &
	else
		WARGRID_SIM_THREAD=1 "$engine" --headless --disable-crash-handler --path "$repo_root/game" --script res://tests/pump_faults.gd -- "--case=$name" >"$log" 2>&1 &
	fi
	pid=$!
	waited=0
	while kill -0 "$pid" 2>/dev/null && [ "$waited" -lt "$bound" ]; do
		sleep 1
		waited=$((waited + 1))
	done
	if kill -0 "$pid" 2>/dev/null; then
		kill -KILL "$pid"
		echo "FAILED $name: still running after $bound s"
		failed=$((failed + 1))
		wait "$pid" 2>/dev/null
		continue
	fi
	wait "$pid"
	code=$?
	marker=$(grep -E "^FAULT CASE $name (PASSED|FAILED)" "$log")
	crashes=$(grep -c -E "Program crashed|handle_crash|being destroyed without its completion|Internal script error|^SimPump: kill failed" "$log")
	echo "$marker exit=$code crash_lines=$crashes $(grep -m1 '^FAULT BUILD' "$log")"
	# The quit helper kills the process, so these cases must end by the kill line and the kill's own exit status, nothing else.
	want=0
	case "${WARGRID_FAULT_HOLD_AT_EXIT:-}:$name" in
	1:stall_restart | 1:stall_leave | 1:stall_stop | 1:stall_query | *:quit_in_start)
		want=-1
		if grep -q "^SimPump: killing the process at quit" "$log"; then want=$kill_code; fi ;;
	esac
	if [ "$crashes" -eq 0 ] && [ "$code" -eq "$want" ] && echo "$marker" | grep -q "^FAULT CASE $name PASSED"; then
		passed=$((passed + 1))
	else
		echo "FAILED $name: marker, crash text or exit status wrong"
		tail -n 5 "$log"
		failed=$((failed + 1))
	fi
done
[ "$failed" -eq 0 ] && [ "$passed" -gt 0 ] || exit 1
echo "PUMP FAULTS PASSED $passed"
