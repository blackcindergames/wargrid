#!/bin/sh
# usage: run_soak.sh --run NAME --relay URL --cap-min N --host VM:ZONE --guest VM:ZONE [--guest VM:ZONE ...]
#          [--args "CLIENT ARGS FOR EVERY SEAT"] [--host-args "..."] [--guest-args "..."] [--remote-dir DIR] [--out DIR]
# The host's client starts first on its VM, its room code is read from its log, then each guest joins with it.
# Clients run at real time (no --uncapped). The tree (DIR, default ~/soak) and ~/bin/godot are already on every VM (docs/development.md "Cloud lab").
# --args must hold --stop-at-tick: a cap stop kills a client with SIGTERM, which writes no telemetry or logs (only the wall time
# survives), so the cap is a margin above the match, not the way it ends. TERM or INT to this script stops the clients it started.
# Client args hold no quotes or spaces inside a value. Overrides for a dry run: SOAK_SSH, SOAK_SCP (default gcloud compute ssh|scp),
# SOAK_POLL_SEC (300, the gap between done-file polls), SOAK_STEP_SEC (2, the gap while waiting for a log line), SOAK_REPORT, SOAK_OUT.
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
ssh_cmd=${SOAK_SSH:-gcloud compute ssh}
scp_cmd=${SOAK_SCP:-gcloud compute scp}
poll_sec=${SOAK_POLL_SEC:-300}
step_sec=${SOAK_STEP_SEC:-2}
report_cmd=${SOAK_REPORT:-python3 "$repo_root/tools/soak_report.py"}
run=""; relay=""; cap_min=""; host=""; guests=""; args=""; host_args=""; guest_args=""
remote_dir=soak
out=${SOAK_OUT:-$repo_root/build/soak}

die() { echo "SOAK FAILED: $*" >&2; exit 1; }
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || die "$1 needs a value"
  case $1 in
    --run) run=$2 ;; --relay) relay=$2 ;; --cap-min) cap_min=$2 ;; --host) host=$2 ;;
    --guest) guests="$guests $2" ;; --args) args=$2 ;; --host-args) host_args=$2 ;; --guest-args) guest_args=$2 ;;
    --remote-dir) remote_dir=$2 ;; --out) out=$2 ;;
    *) die "unknown option $1" ;;
  esac
  shift 2
done
[ -n "$run" ] && [ -n "$relay" ] && [ -n "$cap_min" ] && [ -n "$host" ] && [ -n "$guests" ] || die "need --run, --relay, --cap-min, --host and at least one --guest"
case $cap_min in *[!0-9]*) die "--cap-min is a whole number of minutes" ;; esac
case " $args " in *" --stop-at-tick "*) ;; *) die "--args needs --stop-at-tick N: a capped client leaves no data" ;; esac

name_of() { echo "${1%%:*}"; }
zone_of() { echo "${1#*:}"; }
# The client's files, relative to the tree on its VM.
rdir_of() { echo "runs/$run/$(name_of "$1")"; }

# on VM:ZONE COMMAND: one remote command as agent, run inside the tree
on() {
  # shellcheck disable=SC2086 # the prefix is a word list on purpose
  $ssh_cmd "agent@$(name_of "$1")" --zone "$(zone_of "$1")" --quiet --command "cd $remote_dir && $2"
}

# start_client VM:ZONE MATCH EXTRA_ARGS: detached on the VM; its done file holds "EXIT EPOCH" when the client ends.
# Godot's --path changes its working directory, so the client's own paths are anchored on $HOME.
start_client() {
  d=$(rdir_of "$1")
  # shellcheck disable=SC2088,SC2016 # the VM's shell expands ~, $HOME and the client's exit code
  inner=$(printf 'unset WARGRID_SIM_THREAD; d=$HOME/%s/%s; ~/bin/godot --headless --path game -- --netclient --relay %s %s --hash-log $d/s.tsv --command-log $d/s.cmd --report-dir $d --match %s > $d/client.log 2>&1; echo "$? $(date +%%s)" > $d/done' \
    "$remote_dir" "$d" "$relay" "$args $3" "$2")
  on "$1" "rm -rf $d && mkdir -p $d && date +%s > $d/start && (setsid nohup sh -c '$inner' > /dev/null 2>&1 < /dev/null &)" || die "could not start the client on $(name_of "$1")"
  started="$started $1"
}

# wait_log VM:ZONE PATTERN: prints the first matching client.log line, fails after 60 tries
wait_log() {
  i=0
  while :; do
    line=$(on "$1" "grep -m1 '$2' $(rdir_of "$1")/client.log") && [ -n "$line" ] && { echo "$line"; return 0; }
    i=$((i + 1)); [ $i -lt 60 ] || return 1
    sleep "$step_sec"
  done
}

# Only this run's client on that VM: B4 runs several matches on one VM.
stop_client() {
  d=$(rdir_of "$1")
  on "$1" "pkill -f '[g]odot --headless .*$d/s.tsv'; sleep 1; [ -s $d/done ] || echo \"stopped \$(date +%s)\" > $d/done" >/dev/null 2>&1
}

started=""
finished=0
failed=""
# The exit status lands in a local file, the marker a waiting runner looks for.
# shellcheck disable=SC2329 # run by the EXIT trap
cleanup() {
  status=$?
  if [ "$finished" != 1 ]; then
    for vm in $started; do stop_client "$vm"; done
  fi
  mkdir -p "$out/$run" && echo "$status" > "$out/$run/wrapper-exit"
}
trap cleanup EXIT
trap 'exit 130' HUP INT TERM

start_client "$host" new "$host_args"
code=$(wait_log "$host" '^NETCLIENT WELCOME SEAT 1 CODE ' | awk '{print $6}')
[ -n "$code" ] || die "no room code in the host's log on $(name_of "$host")"
seat=2
for vm in $guests; do
  start_client "$vm" "$code" "$guest_args"
  wait_log "$vm" "^NETCLIENT WELCOME SEAT $seat " >/dev/null || die "$(name_of "$vm") never took seat $seat"
  seat=$((seat + 1))
done
echo "SOAK started run $run, room $code, clients$started"

# Done files are polled once per $poll_sec, never faster; a run that outlasts the cap is stopped and reported as such.
begin=$(date +%s)
pending="$host$guests"
while [ -n "$pending" ]; do
  left=$((cap_min * 60 - ($(date +%s) - begin)))
  if [ "$left" -le 0 ]; then
    echo "SOAK cap of $cap_min min reached, stopping:$pending"
    for vm in $pending; do stop_client "$vm"; done
    break
  fi
  if [ "$poll_sec" -lt "$left" ]; then sleep "$poll_sec"; else sleep "$left"; fi
  still=""
  for vm in $pending; do
    on "$vm" "cat $(rdir_of "$vm")/done" >/dev/null 2>&1
    status=$?
    [ "$status" = 0 ] && continue
    [ "$status" != 255 ] || echo "SOAK ssh to $(name_of "$vm") failed while polling, will retry"
    still="$still $vm"
  done
  pending=${still# }
done
finished=1

mkdir -p "$out/$run" || die "cannot create $out/$run"
for vm in $host $guests; do
  rm -rf "${out:?}/$run/$(name_of "$vm")"
  $scp_cmd --recurse "agent@$(name_of "$vm"):$remote_dir/$(rdir_of "$vm")" "$out/$run/" --zone "$(zone_of "$vm")" --quiet || {
    echo "SOAK copy from $(name_of "$vm") failed" >&2
    failed="$failed $(name_of "$vm")"
  }
done
echo "SOAK reports in $out/$run"
# shellcheck disable=SC2086 # a word list on purpose
$report_cmd "$out/$run"
status=$?
[ -z "$failed" ] || die "no reports from:$failed"
exit "$status"
