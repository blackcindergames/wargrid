#!/usr/bin/env python3
"""Summarise a soak run that tools/run_soak.sh copied back: one line per seat, then the host's log replayed as the oracle.

usage: soak_report.py RUN_DIR   (one folder per VM, each with telemetry-seatN.json, s.tsv, s.cmd, start, done)
The oracle replays up to the host's recorded end tick with its recorded map, seed, starts and roster, so an early end is
compared as played, never padded. WARGRID_CLIENT overrides the godot command, as in run_netplay.sh.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

from compare_replays import first_divergence, read_trace

ROOT = Path(__file__).resolve().parent.parent
ORACLE_TIMEOUT_S = 1800


def oracle_args(host: dict, replay_log: Path, hash_log: Path) -> list[str]:
    args = ["--netclient", "--replay-log", str(replay_log), "--map", str(host["map"]), "--seed", str(int(host["seed"]))]
    args += ["--seats", ",".join(str(int(seat)) for seat in host["seats"])]
    if host.get("bots"):
        args += ["--bots", ",".join(f"{int(bot['player'])}:{bot['faction']}" for bot in host["bots"])]
    args += ["--teams", ",".join(str(int(team)) for team in host["teams"])]
    if host.get("starts"):
        args += ["--starts", ",".join(str(int(start)) for start in host["starts"])]
    return [*args, "--oracle-ticks", str(int(host["tick"])), "--hash-log", str(hash_log)]


def wall_seconds(folder: Path) -> int | None:
    try:
        begin = int((folder / "start").read_text().split()[0])
        end = int((folder / "done").read_text().split()[1])
    except (OSError, IndexError, ValueError):
        return None
    return end - begin


def seat_rows(run: Path) -> list[dict]:
    rows = []
    for folder in sorted(path for path in run.iterdir() if path.is_dir()):
        for file in sorted(folder.glob("telemetry-seat*.json")):
            row = {**json.loads(file.read_text()), "vm": folder.name, "wall_s": wall_seconds(folder), "dir": folder}
            rows.append(row)
    return sorted(rows, key=lambda row: row["seat"])


def silent_vms(run: Path) -> list[str]:
    """One line per VM folder that wrote no telemetry, with what its done file says."""
    lines = []
    for folder in sorted(path for path in run.iterdir() if path.is_dir()):
        if not any(folder.glob("telemetry-seat*.json")):
            done = (folder / "done").read_text().strip() if (folder / "done").exists() else "no done file"
            lines.append(f"SOAK {folder.name} wrote no telemetry (done: {done}); see {folder / 'client.log'}")
    return lines


def seat_line(row: dict) -> str:
    wall = "?" if row["wall_s"] is None else f"{row['wall_s'] / 60:.1f}"
    seconds = row["connected_ms"] / 1000
    tps = row["tick"] / seconds if seconds > 0 else 0.0
    why = f" reason={row['reason']!r}" if row["reason"] else ""
    return (
        f"SOAK seat {row['seat']} {row['vm']} end={row['end']}{why} tick={row['tick']} tps={tps:.1f} wall_min={wall} "
        f"connected_min={row['connected_ms'] / 60000:.1f} cmd n={row['command_n']} p50={row['command_p50_ms']:.1f} "
        f"p95={row['command_p95_ms']:.1f} ms rtt n={row['rtt_n']} p95={row['rtt_p95_ms']:.1f} ms "
        f"waits={row['waits']} p95={row.get('wait_p95_ms', 0.0):.1f} longest={row['longest_wait_ms']:.1f} ms "
        f"over100ms={row.get('waits_over_100ms', 0)} "
        f"frames sent={row['frames_sent']} received={row['frames_received']}"
    )


def compare_prefix(reference: Path, log: Path) -> tuple[bool, int, str]:
    """Rows are compared up to the shorter log: a seat that ends earlier shares a prefix."""
    traces = [read_trace(path, 30, 0)[0] for path in (reference, log)]
    rows = min(len(trace) for trace in traces)
    at = first_divergence([trace[:rows] for trace in traces])
    return at is None, rows, "" if at is None else f"first difference at tick {at * 30}"


def run_oracle(host: dict, folder: Path, out: Path) -> bool:
    """True only when the replay reached the host's recorded end tick and wrote its hash rows."""
    client = os.environ.get("WARGRID_CLIENT", f"godot --headless --path {ROOT / 'game'}").split()
    out.unlink(missing_ok=True)
    try:
        run = subprocess.run(
            [*client, "--", *oracle_args(host, folder / "s.cmd", out)],
            capture_output=True,
            text=True,
            check=False,
            timeout=ORACLE_TIMEOUT_S,
        )
    except subprocess.TimeoutExpired:
        return False
    (out.parent / "oracle.log").write_text(run.stdout + run.stderr)
    ended = re.search(
        rf"^NETCLIENT END (oracle_overrun|match_over) TICK {int(host['tick'])}\b", run.stdout, re.MULTILINE
    )
    return run.returncode == 0 and ended is not None and out.exists()


def oracle_for(host: dict | None, out: Path) -> tuple[bool, str]:
    if host is None:
        return False, "no host telemetry"
    if "map" not in host:
        return False, f"the host ended before the start ({host['end']})"
    if not (host["dir"] / "s.cmd").exists():
        return False, "the host wrote no command log"
    return run_oracle(host, host["dir"], out), "the replay did not reach the recorded end tick (see oracle.log)"


def main(run: Path) -> int:
    run = run.resolve()
    rows = seat_rows(run)
    for line in silent_vms(run):
        print(line)
    if not rows:
        print(f"SOAK no telemetry under {run}")
        return 1
    for row in rows:
        print(seat_line(row))
    host = next((row for row in rows if row["seat"] == 1), None)
    oracle_log = run / "oracle.tsv"
    oracle_ok, why = oracle_for(host, oracle_log)
    print(
        f"SOAK oracle to tick {host['tick']}: replayed" if oracle_ok and host else f"SOAK oracle replay FAILED: {why}"
    )
    logged = [row for row in rows if (row["dir"] / "s.tsv").exists()]
    for row in rows:
        if row not in logged:
            print(f"SOAK seat {row['seat']} {row['vm']} wrote no hash log (end={row['end']}), not compared")
    expected = (
        [int(seat) for seat in host["seats"]] if host is not None and "seats" in host else [row["seat"] for row in rows]
    )
    uncompared = [seat for seat in expected if seat not in {row["seat"] for row in logged}]
    reference = oracle_log if oracle_ok else (host["dir"] / "s.tsv" if host is not None and host in logged else None)
    verdicts: dict[int, bool] = {}
    for row in logged:
        if reference is None:
            break
        try:
            equal, count, where = compare_prefix(reference, row["dir"] / "s.tsv")
        except (OSError, ValueError) as error:
            equal, count, where = False, 0, str(error)
        verdicts[row["seat"]] = equal and row["end"] != "ended_desync"
        flag = "equal" if equal else f"DIFFERS ({where})"
        print(
            f"SOAK seat {row['seat']} hashes {flag} over {count} rows against {'the oracle' if reference == oracle_log else 'the host'}"
        )
    desynced = [row["seat"] for row in rows if row["end"] == "ended_desync"]
    if desynced:
        print(f"SOAK DESYNC ended seats {desynced}")
    ok = oracle_ok and bool(verdicts) and all(verdicts.values()) and not uncompared
    summary = {
        "seats": [{k: v for k, v in row.items() if k != "dir"} for row in rows],
        "verdicts": verdicts,
        "oracle_ok": oracle_ok,
        "uncompared": uncompared,
    }
    (run / "soak-summary.json").write_text(json.dumps(summary, indent=1))
    print(f"SOAK {'OK' if ok else 'FAILED'}; uncompared seats: {uncompared}")
    return 0 if ok else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(Path(sys.argv[1])))
