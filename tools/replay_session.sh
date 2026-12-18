#!/bin/sh
# usage: replay_session.sh SESSION_FILE [--tick N]
# Replays each match of a playtest session headless, comparing recorded tick-hash rows when the session has them; --tick N prints that tick's state and writes snapshots next to the file.
file=$1
[ -f "$file" ] || { echo "usage: replay_session.sh SESSION_FILE [--tick N]"; exit 2; }
tick=""
[ "$2" = "--tick" ] && tick=$3
file=$(CDPATH= cd -- "$(dirname -- "$file")" && pwd)/$(basename -- "$file")
stem=${file%.json}
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
if [ -z "${PYTHON:-}" ] && [ -x "$repo_root/tools/.venv/bin/python3" ]; then
	export PYTHON="$repo_root/tools/.venv/bin/python3"
fi
[ -n "${WARGRID_CLIENT:-}" ] || sh "$repo_root/tools/check_godot.sh" godot || exit 1
# A repository path with spaces breaks word splitting, so the default command is spelled out; WARGRID_CLIENT is split on spaces.
run_client() {
	if [ -n "${WARGRID_CLIENT:-}" ]; then
		# shellcheck disable=SC2086
		$WARGRID_CLIENT -- --netclient "$@"
	else
		godot --headless --path "$repo_root/game" -- --netclient "$@"
	fi
}
log=$(mktemp) || exit 1
ring=$(mktemp) || exit 1
trap 'rm -f "$log" "$ring"' EXIT HUP INT TERM
rows=$("${PYTHON:-python3}" "$repo_root/tools/playtest_session.py" --replay-args "$file") || exit 1
[ -n "$rows" ] || { echo "REPLAY FAILED: the session holds no matches"; exit 1; }
status=0
tab=$(printf '\t')
while IFS=$tab read -r k cmd mode map seed factions end_tick end_digest marker_ticks controller build bots starts teams; do
	set -- --replay-log "$cmd" --map "$map" --seed "$seed" --oracle-ticks "$end_tick"
	[ "$factions" = "-" ] || set -- "$@" --factions "$factions"
	[ "$controller" = "-" ] || set -- "$@" --controller "$controller"
	[ "$bots" = "-" ] || set -- "$@" --bots "$bots"
	[ "$starts" = "-" ] || set -- "$@" --starts "$starts"
	[ "$teams" = "-" ] || set -- "$@" --teams "$teams"
	state_ticks=$marker_ticks
	if [ -n "$tick" ]; then
		state_ticks=$tick
		set -- "$@" --snapshot-dir "$stem-m$k-snapshots"
	fi
	[ "$state_ticks" = "-" ] || set -- "$@" --state-ticks "$state_ticks"
	hashes=${cmd%.cmd}.hashes
	[ ! -f "$hashes" ] || set -- "$@" --ring-log "$ring"
	: >"$ring"
	run_client "$@" >"$log" 2>&1
	client_status=$?
	compare_status=0
	compare=""
	[ ! -f "$hashes" ] || compare=$("${PYTHON:-python3}" "$repo_root/tools/playtest_session.py" --compare-hashes "$hashes" "$ring") || compare_status=$?
	grep '^ORACLE STATE' "$log"
	replayed=$(sed -n 's/^ORACLE FINAL [0-9]* //p' "$log")
	if [ "$client_status" -ne 0 ] || grep -q 'SCRIPT ERROR' "$log"; then
		echo "REPLAY FAILED $k ($mode): client exited $client_status or logged a script error"
		grep -E 'ERROR|SCRIPT|Unknown|needs' "$log" | head -5
		status=1
	elif [ -z "$replayed" ]; then
		echo "REPLAY FAILED $k ($mode): no ORACLE FINAL line"
		grep -E 'ERROR|SCRIPT|Unknown|needs' "$log" | head -5
		status=1
	elif [ "$compare_status" -ne 0 ] && [ -z "$compare" ]; then
		echo "REPLAY FAILED $k: hash compare gave no result (exit $compare_status)"
		status=1
	elif [ "$compare_status" -eq 1 ]; then
		echo "REPLAY DIFFERS $k $compare (recorded on build $build)"
		status=1
	elif [ "$compare_status" -ne 0 ]; then
		echo "REPLAY FAILED $k: $compare"
		status=1
	elif [ "$replayed" = "$end_digest" ]; then
		echo "REPLAY MATCHED $k"
	else
		echo "REPLAY DIFFERS $k recorded=$end_digest replayed=$replayed (recorded on build $build)"
		if [ -s "$hashes" ]; then
			last=$(tail -n 1 "$hashes" | cut -f 1)
			echo "no recorded row differs (last row tick $last); the difference is after tick $last or in unhashed state"
		elif [ -f "$hashes" ]; then
			echo "no hash rows recorded"
		fi
		status=1
	fi
done <<EOF2
$rows
EOF2
exit $status
