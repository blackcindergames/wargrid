"""Append one benchmark log's timings to docs/reference/perf-history.csv."""

import argparse
import csv
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import NamedTuple

COLUMNS = (
    "date",
    "commit",
    "label",
    "machine",
    "metric",
    "scenario",
    "run",
    "p95_ms",
    "p99_ms",
    "mean_ms",
    "method",
    "load",
    "source",
)
DEFAULT_CSV = Path(__file__).resolve().parent.parent / "docs" / "reference" / "perf-history.csv"

MARKERS = {
    "headless": "BENCHMARK PASSED 2",
    "combat": "COMBAT BENCHMARK PASSED 10",
    "lockstep": "LOCKSTEP BENCHMARK PASSED 1",
    "rendered": "RENDERED BENCHMARK PASSED 4",
    "profile": "PROFILE COMPLETE 12",
}
HEADLESS = re.compile(r"^HEADLESS (\S+) tick_ms=(\{[^}]*\})", re.M)
COMBAT = re.compile(r"^COMBAT ([a-z0-9_]+) tick_ms=(\{[^}]*\})", re.M)
LOCKSTEP = re.compile(r"^LOCKSTEP overhead_ms=(\{[^}]*\})", re.M)
RENDERED = re.compile(r"^RENDERED SAMPLE (\S+) .*? tick_ms=(\{[^}]*\}).*? frame_interval_ms=(\{[^}]*\})", re.M)
PROFILE = re.compile(r"^PROFILE rendered_(\S+) zone=(\S+) mean_ms=([\d.]+)", re.M)
# The worker arm is its own series; inline and older headers without sim= stay the plain layout name.
RENDERED_WORKER = re.compile(r"^M2 RENDERED .* sim=worker\b", re.M)
# Both arms step through the pump since the worker flip (2026-12-09), so their rendered rows do not continue the direct-step series.
RENDERED_PUMPED = re.compile(r"^M2 RENDERED .* sim=(?:worker|inline)\b", re.M)
PUMPED = "-pumped"
# Direct team match only: the trailing space skips team_match.warmup and team_match_pump.
TEAM = re.compile(r"^PROFILE team_match zone=(step|team\.tick) mean_ms=([\d.]+) .*? p95=([\d.]+)", re.M)
TEAM_METRICS = {"step": "step", "team.tick": "team_tick"}
TEAM_LABEL = re.compile(r"^PROFILE team_match ", re.M)
HANDOFF = re.compile(r"^PROFILE (?!rendered_)(\S+) zone=(\S+) mean_ms=([\d.]+)", re.M)
# view_state replaced snapshot and view.batch replaced view.copy on 2026-11-11 (performance next).
HANDOFF_EXTRA = ("view.copy", "view.sort", "view.batch")
TICK_FRAME = "tick_frame"
TICK_FRAME_METHOD = "tick-frame"
# The Ashfall work guards (user, 2026-12-09): G1 tick work p95, G2 worker job p95 (absent on the inline arm), G4 per-frame main-thread CPU p99.
ASHFALL_GUARDS = re.compile(
    r"^ASHFALL .*? g1_tick_work_p95_ms=([\d.eE+-]+) g2_job_p95_ms=([\d.eE+-]+|n/a) g4_frame_cpu_p99_ms=([\d.eE+-]+)",
    re.M,
)
TICK_WORK, WORKER_JOB, MAIN_CPU = "tick_work", "worker_job", "main_cpu"
GUARD_METRICS = (TICK_WORK, WORKER_JOB, MAIN_CPU)
GUARD_METHOD = "work-guards"


class Sample(NamedTuple):
    metric: str
    scenario: str
    p95_ms: float | None
    p99_ms: float | None
    mean_ms: float | None


def _percentiles(metric: str, scenario: str, raw: str) -> Sample:
    d = json.loads(raw)
    return Sample(metric, scenario, d["p95"], d["p99"], None)


def _profile_samples(text: str) -> tuple[list[Sample], set[str]]:
    zones: dict[str, dict[str, float]] = {}
    for layout, zone, mean in PROFILE.findall(text):
        zones.setdefault(layout, {})[zone] = float(mean)
    out: list[Sample] = []
    for layout, z in zones.items():
        scenario = f"{layout}:profile"
        for metric, zone in (("step", "step"), ("draw", "draw")):
            if zone in z:
                out.append(Sample(metric, scenario, None, None, z[zone]))
        if (total := _handoff(z)) is not None:
            out.append(Sample("plumbing", scenario, None, None, total))
    return out, set(zones)


def _handoff(z: dict[str, float]) -> float | None:
    base = z.get("view_state", z.get("snapshot"))
    if base is None or "view.sort" not in z:
        return None
    return round(base + sum(z.get(k, 0.0) for k in HANDOFF_EXTRA), 4)


def _headless_handoff(text: str) -> list[Sample]:
    zones: dict[str, dict[str, float]] = {}
    for label, zone, mean in HANDOFF.findall(text):
        if not label.endswith(".warmup"):
            zones.setdefault(label, {})[zone] = float(mean)
    totals = {label: _handoff(z) for label, z in zones.items()}
    return [Sample("plumbing", f"{label}:profile", None, None, t) for label, t in totals.items() if t is not None]


def _team_samples(text: str) -> list[Sample]:
    samples = [
        Sample(TEAM_METRICS[zone], "team_match:profile", float(p95), None, float(mean))
        for zone, mean, p95 in TEAM.findall(text)
    ]
    missing = sorted(set(TEAM_METRICS.values()) - {s.metric for s in samples})
    if missing and TEAM_LABEL.search(text):
        raise ValueError(f"missing team_match zones: {', '.join(missing)}")
    return samples


def parse_log(text: str) -> list[Sample]:
    error = re.search(r"^.*ERROR:.*$", text, re.M)
    if error:
        raise ValueError(error.group(0))
    calibration = re.search(r"^RENDERED HUD CALIBRATION.*$", text, re.M)
    if calibration:
        raise ValueError(f"calibration log, not a gated run: {calibration.group(0)}")
    samples: list[Sample] = []
    found: set[str] = set()
    for name, raw in HEADLESS.findall(text):
        found.add("headless")
        samples.append(_percentiles("movement_tick", name, raw))
    for name, raw in COMBAT.findall(text):
        found.add("combat")
        samples.append(_percentiles("combat_tick", name, raw))
    for raw in LOCKSTEP.findall(text):
        found.add("lockstep")
        samples.append(_percentiles("lockstep_overhead", "contact", raw))
    profile, profiled = _profile_samples(text)
    hud_markers: list[str] = []
    arm = ":worker" if RENDERED_WORKER.search(text) else ""
    for layout, tick_raw, frame_raw in RENDERED.findall(text):
        if layout.startswith("hud_"):
            hud_markers.append(f"RENDERED HUD PASSED {layout.rsplit('_', 1)[1]}")
        else:
            found.add("rendered")
        suffix = (":profile" if layout in profiled else "") + arm
        samples.append(_percentiles("frame_interval", layout + suffix, frame_raw))
        samples.append(_percentiles(TICK_FRAME, layout + suffix, tick_raw))
    for g1, g2, g4 in ASHFALL_GUARDS.findall(text):
        scenario = "ashfall" + (":profile" if "ashfall" in profiled else "") + arm
        samples.append(Sample(TICK_WORK, scenario, float(g1), None, None))
        if g2 != "n/a":
            samples.append(Sample(WORKER_JOB, scenario, float(g2), None, None))
        samples.append(Sample(MAIN_CPU, scenario, None, float(g4), None))
    samples += profile
    handoff = _headless_handoff(text) + _team_samples(text)
    if handoff:
        found.add("profile")
        samples += handoff
    if not found and not hud_markers:
        raise ValueError("no benchmark samples found")
    for marker in [MARKERS[family] for family in sorted(found)] + sorted(set(hud_markers)):
        if not re.search(rf"^{re.escape(marker)}\b", text, re.M):
            raise ValueError(f"missing marker: {marker}")
    return samples


def next_run(rows: list[dict[str, str]], label: str, machine: str) -> int:
    runs = [int(r["run"]) for r in rows if r["label"] == label and r["machine"] == machine]
    return max(runs, default=0) + 1


def log_source(text: str) -> str:
    return "log sha256:" + hashlib.sha256(text.encode()).hexdigest()[:12]


def today() -> str:
    return datetime.date.today().isoformat()


REPO = Path(__file__).resolve().parent.parent


def _git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(REPO), *args], capture_output=True, text=True, check=True).stdout.strip()


GENERATED = (
    ":!docs/reference/perf-history.csv",
    ":!docs/reference/performance.md",
    ":!docs/reference/performance-archive.md",
    ":!README.md",
    ":!docs/images/perf-overview-*.svg",
)


MEASURED = ("game", "tools/run_benchmark.sh", "tools/perf_record.py", "tools/perf_chart.py")


def commit_id() -> str:
    dirty = _git("status", "--porcelain", "--", ".", *GENERATED)
    return _git("rev-parse", "--short", "HEAD") + ("+dirty" if dirty else "")


def auto_label() -> str | None:
    branch = _git("rev-parse", "--abbrev-ref", "HEAD")
    tree = "dirty" if _git("status", "--porcelain", "--", ".", *GENERATED) else "clean"
    if branch == "main" and tree == "clean":
        return f"auto {_git('log', '-1', '--format=%h', 'HEAD', '--', *MEASURED)}"
    print(f"perf: not recording (branch {branch}, tree {tree})")
    return None


def read_rows(path: Path) -> list[dict[str, str]]:
    if not path.exists():
        return []
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle))


def _cell(value: float | None) -> str:
    return "" if value is None else repr(value)


def _append(path: Path, rows: list[dict[str, str]]) -> None:
    fresh = not path.exists() or path.stat().st_size == 0
    with path.open("a", newline="") as handle:
        writer = csv.DictWriter(handle, COLUMNS, lineterminator="\n")
        if fresh:
            writer.writeheader()
        writer.writerows(rows)


def _method_for(metric: str, method: str, tick_method: str, pumped: str) -> str:
    if metric in GUARD_METRICS:
        return GUARD_METHOD
    if metric == TICK_FRAME:
        return tick_method + pumped
    return method + (pumped if metric == "frame_interval" else "")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("log", type=Path)
    ap.add_argument("--label")
    ap.add_argument("--auto", action="store_true", help="record on a clean main, or with --label; else skip")
    ap.add_argument("--machine", default="dev")
    ap.add_argument("--method")
    ap.add_argument("--csv", type=Path, default=DEFAULT_CSV)
    args = ap.parse_args(argv)
    label = args.label
    if label is None:
        if not args.auto:
            ap.error("--label is required without --auto")
        label = auto_label()
        if label is None:
            return 0
    text = args.log.read_text()
    try:
        samples = parse_log(text)
    except ValueError as err:
        print(f"FAIL: {err}", file=sys.stderr)
        return 1
    existing = read_rows(args.csv)
    source = log_source(text)
    if any(r["source"] == source for r in existing):
        print(f"FAIL: {source} already recorded", file=sys.stderr)
        return 1
    method = args.method or next(
        (
            r["method"]
            for r in reversed(existing)
            if r["machine"] == args.machine
            and r["metric"] != TICK_FRAME
            and not r["method"].endswith(PUMPED)
            and r["method"] != GUARD_METHOD
        ),
        "",
    )
    if not method:
        print("FAIL: no --method and no earlier row to inherit it from", file=sys.stderr)
        return 1
    tick_method = args.method or next(
        (
            r["method"]
            for r in reversed(existing)
            if r["machine"] == args.machine and r["metric"] == TICK_FRAME and not r["method"].endswith(PUMPED)
        ),
        TICK_FRAME_METHOD,
    )
    pumped = PUMPED if RENDERED_PUMPED.search(text) and not args.method else ""
    common = {
        "date": today(),
        "commit": commit_id(),
        "label": label,
        "machine": args.machine,
        "run": str(next_run(existing, label, args.machine)),
        "method": method,
        "load": str(round(os.getloadavg()[0], 2)),
        "source": source,
    }
    _append(
        args.csv,
        [
            {**common, "metric": s.metric, "scenario": s.scenario}
            | {"method": _method_for(s.metric, method, tick_method, pumped)}
            | {"p95_ms": _cell(s.p95_ms), "p99_ms": _cell(s.p99_ms), "mean_ms": _cell(s.mean_ms)}
            for s in samples
        ],
    )
    print(f"recorded {len(samples)} rows, run {common['run']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
