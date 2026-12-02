"""Worker-thread A/B extractor, from the spike's. usage: worker_ab.py decide|report [guards] PATH...

Reads the match bench's logs (WORKER RUN, DIGEST lines, and a page's optional CLOCK line from the Deck runner). Folders give their web-*.log and *bench*.log, not
recursive. Rows with web=false are native (Deck desktop build): decide judges them against the threaded inline arm
only, on one forced quality per run of the tool, and they skip the isolation rule (no cross-origin isolation off Web).
The refusal, refusal-streak, worst-pace, job-p99 and tick-rate-tolerance guards are unset by default: their values are
the owner's before SB6. The tick-rate floor is never below the spec's 29.7.

Limit guards judge the worst worker run, not the median (user, 2026-11-30). Threat model: accidents in our own
captures (a stalled run, a copied folder), not forged logs.
"""

import argparse
import contextlib
import glob
import json
import math
import re
import statistics
import sys
from collections import defaultdict
from collections.abc import Iterable
from pathlib import Path
from typing import Any

Row = dict[str, Any]

GOAL = ("skirmish3v3", "team")
LATE_WORKER = ("late_game_3v3", "threads", "worker")
PARK_LOADS = ("hordes300", "late_game_3v3")
NATIVE_LOADS = (*GOAL, "late_game_3v3")
MIN_WINDOW = 1800
DIGEST_EVERY = 300
ONLINE_DIGEST_EVERY = 30
TICK_RATE_REFERENCE = 29.7
MAX_DURATION_MS = 600_000.0
CAP3_SHARE = 0.01
NO_VERDICT = "NO VERDICT"
DURATIONS = ("cpu_ms", "frame_ms", "start_ms", "refresh_ms", "job_ms", "age_ms", "handoff_ms")
REQUIRED = (
    "cpu_ms.p95", "cpu_ms.p99", "missed_share", "main_per_tick", "tick_rate", "frames", "window_ticks", "build",
    "quality_used",
)  # fmt: skip
REQUIRED_WORKER = (
    "depth_max", "room_refusals", "posts_attempted", "pace_worst_2s_tps", "job_ms.p95", "job_ms.p99", "age_ms.p95",
    "handoff_ms.p95", "refusal_streak_max", "depth_at_cap_share",
)  # fmt: skip
COUNTS = ("frames", "window_ticks", "depth_max", "room_refusals", "posts_attempted", "refusal_streak_max")
SHARES = ("missed_share", "depth_at_cap_share")
IDENTITY = ("load", "arm", "export", "run", "start_tick", "end_tick", "isolated")
TIMED = ("job_ms", "age_ms", "handoff_ms")
ROW_ORIGIN = ("run", "file", "digests", "head", "run_header", "clock")
CLOCK_MAX_GAP = 0.10
CLOCK_MAX_BOOST_GAP = 0.25
CLOCK_EDGE = 1e-9  # a gap of exactly the limit must not read as over it through float error
BOOST_NOTE_SHARE = 0.10
CLOCK_REQUIRED = ("fastest_ghz", "boosted_share")
CLOCK_RANGE = {
    "fastest_ghz": (0.1, 10.0),
    "boosted_share": (0.0, 1.0),
    "job_minstr_per_tick": (0.0, 1e6),
    "main_minstr_per_frame": (0.0, 1e6),
    "main_minstr_per_tick": (0.0, 1e6),
}
CADENCE = {False: "offline", True: "online"}


def files_of(paths: Iterable[str]) -> list[str]:
    out: list[str] = []
    for p in map(Path, paths):
        if p.is_dir():
            found = [glob.glob(str(p / pattern)) for pattern in ("web-*.log", "*bench*.log")]
            out += sorted({name for names in found for name in names})
        else:
            out.append(str(p))
    return out


def read_clock(text: str) -> tuple[Row | None, str]:
    """A CLOCK line's JSON: (clock, "") or (None, why not)."""
    try:
        clock = json.loads(text)
    except ValueError:
        return None, "unreadable"
    if not isinstance(clock, dict):
        return None, "is not an object"
    for key, (low, high) in CLOCK_RANGE.items():
        if key not in clock:
            if key in CLOCK_REQUIRED:
                return None, f"lacks {key}"
        elif not _num(clock[key]) or not low <= clock[key] <= high:
            return None, f"field {key} is {clock[key]!r}"
    return clock, ""


def parse(path: str) -> tuple[list[Row], list[str]]:
    """Returns (runs, problems). A run is the WORKER RUN dict plus its digests and file."""
    runs: list[Row] = []
    problems: list[str] = []
    digests: dict[int, str] = {}
    ended = failed = False
    page, head, header, page_first = 0, {}, None, 0
    for line in Path(path).read_text(errors="replace").splitlines():
        if line.startswith("RUN "):
            digests = {}
            m = re.match(r"RUN (\d+) arm=(\S+)", line)
            header = (int(m.group(1)), m.group(2)) if m else None
        elif line.startswith("WORKER BENCH engine="):
            if page and not (ended or failed):
                problems.append(f"{path}: page {page} has no WORKER BENCH DONE line")
            page, head, ended, failed = page + 1, dict(re.findall(r"\b(os|export|load)=(\S+)", line)), False, False
            page_first = len(runs)
        elif line.startswith("CLOCK "):
            clock, why = read_clock(line[len("CLOCK ") :])
            if clock is None:
                problems.append(f"{path}: CLOCK line {why}")
            page_runs = runs[page_first:] if clock else []
            if len({r["arm"] for r in page_runs}) > 1:
                problems.append(
                    f"{path}: CLOCK line after a page with more than one arm, one line cannot describe both"
                )
            for row in page_runs:
                row["clock"] = clock
        elif line.startswith("DIGEST "):
            m = re.match(r"DIGEST tick=(\d+) (\S+)", line)
            if m:
                digests[int(m.group(1))] = m.group(2)
        elif line.startswith("WORKER RUN "):
            try:
                row = json.loads(line[len("WORKER RUN ") :])
            except ValueError:
                row = None
            if not isinstance(row, dict):
                problems.append(f"{path}: unreadable WORKER RUN line")
                continue
            row.update(digests=digests, file=path, head=head, run_header=header)
            header = None
            absent = [key for key in IDENTITY if key not in row]
            if absent:
                problems.append(f"{path}: WORKER RUN lacks {absent}")
            else:
                runs.append(row)
        elif re.match(r"WORKER BENCH (FAILED|TIMEOUT)", line):
            problems.append(f"{path}: {line.strip()}")
            failed = True
        elif line.startswith("WORKER BENCH DONE"):
            ended = True
    if not (ended or failed):
        problems.append(f"{path}: page {page} has no WORKER BENCH DONE line")
    return runs, problems


def get(row: Row, key: str) -> Any:
    cur: Any = row
    for part in key.split("."):
        cur = cur[part]
    return cur


class Group:
    def __init__(self, runs: list[Row]) -> None:
        self.runs = runs

    def vals(self, key: str) -> list[Any]:
        out: list[Any] = []
        for r in self.runs:
            with contextlib.suppress(KeyError, TypeError):
                if _num(value := get(r, key)):
                    out.append(value)
        return out

    def med(self, key: str) -> float:
        return statistics.median(self.vals(key))

    def worst(self, key: str, *, high: bool) -> float:
        return (max if high else min)(self.vals(key))

    def rng(self, key: str) -> float:
        vals = self.vals(key)
        return max(vals) - min(vals)

    def fmt(self, key: str, nd: int = 2, missing: str = "-") -> str:
        if not self.vals(key):
            return missing
        return f"{self.med(key):.{nd}f} [{self.rng(key):.{nd}f}]"


Groups = dict[tuple[str, str, str], Group]


def group_runs(runs: list[Row]) -> Groups:
    g: dict[tuple[str, str, str], list[Row]] = defaultdict(list)
    for r in runs:
        g[(r["load"], r["export"], r["arm"])].append(r)
    return {k: Group(v) for k, v in g.items()}


def _online(r: Row) -> bool:
    return bool(r.get("online_cadence"))


def _native(r: Row) -> bool:
    return r.get("web") is False


def _cadence_name(load: str, online: bool, runs: list[Row]) -> str:
    return f"{load} {CADENCE[online]}" if len({_online(r) for r in runs}) > 1 else load


def digest_notes(runs: list[Row]) -> tuple[list[str], list[str]]:
    """Per load and cadence: DIGESTS EQUAL, or the first problem. Returns (lines, bad_reasons)."""
    lines: list[str] = []
    bad: list[str] = []
    for load, online in sorted({(r["load"], _online(r)) for r in runs}):
        rs = [r for r in runs if r["load"] == load and _online(r) == online]
        name = _cadence_name(load, online, runs)
        problem = None
        for r in rs:
            step = ONLINE_DIGEST_EVERY if r.get("online_cadence") else DIGEST_EVERY
            start, end = int(r["start_tick"]), int(r["end_tick"])
            want = list(range(start // DIGEST_EVERY * DIGEST_EVERY, end + 1, step))
            if sorted(r["digests"]) != want:
                span = f"{want[0]}..{want[-1]}" if want else "none"
                problem = f"{name}: DIGEST ticks of {r['file']} run {r['run']} are not {span} every {step}"
                break
        if not problem:
            ref = rs[0]["digests"]
            for r in rs[1:]:
                differs = [t for t in sorted(set(ref) | set(r["digests"])) if ref.get(t) != r["digests"].get(t)]
                if differs:
                    problem = f"{name}: DIGEST differs at tick {differs[0]} ({r['file']} run {r['run']} arm {r['arm']})"
                    break
        if problem:
            bad.append(problem)
            lines.append("DIGESTS DIFFER " + problem)
        else:
            lines.append(
                f"DIGESTS EQUAL {name} ({len(rs)} runs)"
                if len(rs) > 1
                else f"DIGESTS ALONE {name} (1 run, nothing to compare)"
            )
    return lines, bad


def _absurd(value: Any) -> bool:
    return not _num(value) or value < 0 or value > MAX_DURATION_MS


def _durations(r: Row) -> Iterable[tuple[str, Any]]:
    for name in DURATIONS:
        if isinstance(r.get(name), dict):
            yield from ((f"{name}.{k}", v) for k, v in r[name].items() if k != "n")
    for tag, summary in r.get("job_ms_by_tag", {}).items():
        yield from ((f"job_ms_by_tag.{tag}.{k}", v) for k, v in summary.items() if k != "n")
    if "main_per_tick" in r:
        yield "main_per_tick", r["main_per_tick"]


def _num(value: Any) -> bool:
    return isinstance(value, int | float) and not isinstance(value, bool) and math.isfinite(value)


def _count(value: Any) -> bool:
    return _num(value) and value >= 0 and value == int(value)


def _valid(key: str, value: Any) -> bool:
    if key == "build":
        return isinstance(value, str) and value.strip() != ""
    if key == "quality_used":
        return value in ("high", "low")
    if key in COUNTS:
        return _count(value)
    if key in SHARES:
        return _num(value) and 0 <= value <= 1
    return not _absurd(value)


def _where(file: str) -> str:
    return f"{Path(file).parent.name}/{Path(file).name}"


def _tag(r: Row) -> str:
    return f"{_where(r['file'])} {r.get('load')}/{r.get('export')}/{r.get('arm')} run {r.get('run')}"


def _label_faults(r: Row) -> list[str]:
    faults: list[str] = []
    head = r["head"]
    if missing := [key for key in ("os", "export", "load") if key not in head]:
        faults.append(f"page header lacks {missing}")
    if "load" in head and r["load"] not in head["load"].split(","):
        faults.append(f"load {r['load']!r} is not in the page's {head['load']!r}")
    if r["run_header"] != (r["run"], r["arm"]):
        faults.append(f"RUN header {r['run_header']} contradicts the row")
    if head.get("export", r["export"]) != r["export"]:
        faults.append(f"export {r['export']!r} contradicts the page's {head['export']!r}")
    if r["arm"] == "worker" and r["export"] != "threads":
        faults.append("a worker row needs the threads export")
    page_web = head.get("os") == "Web"
    if ("web" in r and not isinstance(r["web"], bool)) or ("os" in head and (r.get("web") is True) != page_web):
        faults.append(f"web is {r.get('web')!r} on os {head.get('os')}")
    return faults


def _web_faults(r: Row) -> list[str]:
    web = r.get("web") is True
    worker = r["arm"] == "worker"
    checks = [("sim_mode", r.get("sim_mode") == r["arm"])]
    if web:
        checks.append(("build", r["build"] != "none"))
    if web and worker:
        checks.append(("isolated", r["isolated"]))
        checks.append(("start_handshake_ms", not _absurd(r.get("start_handshake_ms"))))
    prefix = f"web {r['arm']} row" if web else f"{r['arm']} row"
    return [
        f"{prefix}: {key} " + ("missing" if key not in r else f"is {r[key]!r}")
        for key, ok in checks
        if not ok
    ]  # fmt: skip


def row_faults(r: Row) -> list[str]:
    """Everything wrong with one parsed row; a row with a fault is left out of the groups."""
    ok = isinstance(r["load"], str) and r["export"] in ("threads", "nothreads") and r["arm"] in ("inline", "worker")
    ok = ok and all(_count(r[k]) for k in ("run", "start_tick", "end_tick")) and isinstance(r["isolated"], bool)
    if not ok:
        return [f"{r['file']}: malformed identity {_tag(r)}"]
    tag = _tag(r)
    bad: list[str] = []
    for key in REQUIRED + (REQUIRED_WORKER if r["arm"] == "worker" else ()):
        try:
            value = get(r, key)
        except (KeyError, TypeError):
            bad.append(f"{tag}: field {key} missing")
            continue
        if not _valid(key, value):
            bad.append(f"{tag}: field {key} is {value!r}")
    bad += [f"{tag}: {why}" for why in _label_faults(r)]
    if bad:
        return bad
    tags = r.get("job_ms_by_tag", {})
    if not isinstance(tags, dict) or not all(isinstance(summary, dict) for summary in tags.values()):
        return [f"{tag}: field job_ms_by_tag is {tags!r}"]
    if r["arm"] == "worker" and r["room_refusals"] > r["posts_attempted"]:
        bad.append(f"{tag}: room_refusals {r['room_refusals']} exceed posts_attempted {r['posts_attempted']}")
    for name in DURATIONS:
        if isinstance(r.get(name), dict) and "n" in r[name] and not _count(r[name]["n"]):
            bad.append(f"{tag}: field {name}.n is {r[name]['n']!r}")
    if r["arm"] == "worker":
        bad += [f"{tag}: no {key} samples" for key in TIMED if r.get(key, {}).get("n", 0) == 0]
    bad += [f"{tag}: {why}" for why in _web_faults(r)]
    if r.get("failed"):
        bad.append(f"{tag}: failed={r['failed']!r}")
    if r["window_ticks"] < MIN_WINDOW:
        bad.append(f"{tag}: window {r['window_ticks']} ticks < {MIN_WINDOW}")
    if r["end_tick"] - r["start_tick"] != r["window_ticks"]:
        bad.append(f"{tag}: window {r['window_ticks']} ticks but ticks {r['start_tick']}..{r['end_tick']}")
    if r["frames"] == 0 or r["cpu_ms"].get("n", 0) == 0:
        bad.append(f"{tag}: zero frame samples")
    for key, value in _durations(r):
        if _absurd(value):
            bad.append(f"{tag}: absurd duration {key}={value!r}")
            break
    return bad


def validity(runs: list[Row], problems: list[str]) -> tuple[list[Row], list[str]]:
    """Returns (rows without a fault, every reason the set cannot decide)."""
    bad, good = list(problems), []
    seen: set[Any] = set()
    payloads: dict[str, str] = {}
    for r in runs:
        faults = row_faults(r)
        key = (r["file"], r["load"], r["export"], r["arm"], r["run"])
        payload = json.dumps({k: v for k, v in r.items() if k not in ROW_ORIGIN}, sort_keys=True)
        if not faults and key in seen:
            faults = [f"{_tag(r)}: duplicate run block in {r['file']}"]
        elif not faults and payload in payloads:
            faults = [f"{_tag(r)}: same measurements as {payloads[payload]}, a copied capture"]
        if faults:
            bad += faults
        else:
            seen.add(key)
            payloads[payload] = _tag(r)
            good.append(r)
    for load in {r["load"] for r in good}:
        builds = {r["build"] for r in good if r["load"] == load}
        if len(builds) > 1:
            bad.append(f"{load}: more than one build value {sorted(builds)}")
        qualities = {r["quality_used"] for r in good if r["load"] == load}
        if len(qualities) > 1:
            bad.append(f"{load}: quality_used differs {sorted(qualities)}")
    return good, bad + digest_notes(good)[1]


def native_reasons(runs: list[Row]) -> list[str]:
    native = [r for r in runs if _native(r)]
    if not native:
        return []
    bad: list[str] = []
    if len(native) != len(runs):
        bad.append("native and web rows are mixed; decide them separately")
    systems = sorted({r["head"].get("os", "?") for r in native})
    if len(systems) > 1:
        bad.append(f"native rows come from more than one os {systems}; decide each machine separately")
    if any(r["build"] == "none" for r in native):
        bad.append("native rows with build is none are editor captures, not an export")
    qualities = sorted({r["quality_used"] for r in native})
    if len(qualities) > 1:
        bad.append(f"native rows mix quality_used {qualities}; decide each forced quality separately")
    bad += [
        f"{_tag(r)}: quality_param {r.get('quality_param')!r} is not forced"
        for r in native
        if r.get("quality_param") != r["quality_used"]
    ]
    return bad


def run_requirements(groups: Groups, args: argparse.Namespace, native: bool = False) -> list[str]:
    bad: list[str] = []
    loads = {k[0] for k in groups}
    needs = "native mode" if native else "--max-job-p99"
    if (native or args.max_job_p99 is not None) and LATE_WORKER not in groups:
        bad.append(f"late_game_3v3: worker rows missing, {needs} needs them")
    for load in GOAL:
        if load not in loads:
            bad.append(f"{load}: goal load missing")
    for load in sorted(loads & set(NATIVE_LOADS) if native else loads):
        arms = {("threads", "inline"), ("threads", "worker")}
        arms |= {("nothreads", "inline")} if load in GOAL and not native else set()
        n = 3 if load in GOAL else 2
        for exp, arm in sorted(arms):
            have = len(groups.get((load, exp, arm), Group([])).runs)
            if have < n:
                bad.append(f"{load}/{exp}/{arm}: {have} runs, needs {n}")
    return bad


def not_isolated(runs: list[Row]) -> list[str]:
    return [f"{_tag(r)} not isolated" for r in runs if not r["isolated"] and not _native(r)]


def _limit_guard(
    value: float, limit: float | None, *, below: bool, strict: bool = False, nd: int = 2
) -> tuple[bool, str]:
    if limit is None:
        return True, f"unset, worker worst {value:.{nd}f}"
    ok = (value < limit if strict else value <= limit) if below else value >= limit
    return ok, f"worker worst {value:.{nd}f} vs {limit}"


def job_p99_guard(w: Group, limit: float | None, gating: bool) -> tuple[bool, str]:
    p99 = w.worst("job_ms.p99", high=True)
    if limit is not None and not gating:
        return True, f"report-only, worker worst {p99:.2f}"
    return _limit_guard(p99, limit, below=True, strict=True)


def refuter_lines(runs: list[Row]) -> list[str]:
    shares: dict[str, float] = {}
    for r in runs:
        if r["arm"] == "worker":
            shares[r["load"]] = max(shares.get(r["load"], 0.0), r["depth_at_cap_share"])
    return [
        f"REFUTER cap3 {load}: depth_at_cap_share {share:.3f} > {CAP3_SHARE}, the owner's cap-2 rule decides"
        for load, share in sorted(shares.items())
        if share > CAP3_SHARE
    ]


def compare(
    groups: Groups, load: str, base_key: tuple[str, str, str], args: argparse.Namespace
) -> tuple[float, float, dict[str, tuple[bool, str]]]:
    """Gain, spread and guards of the threaded worker against one baseline."""
    w, b = groups[(load, "threads", "worker")], groups[base_key]
    spread = max(b.rng("cpu_ms.p95"), w.rng("cpu_ms.p95"))
    gain = b.med("cpu_ms.p95") - w.med("cpu_ms.p95")
    guards: dict[str, tuple[bool, str]] = {}
    for k in ("cpu_ms.p99", "missed_share"):
        lim = b.med(k) + max(b.rng(k), w.rng(k))
        guards[k] = (w.med(k) <= lim, f"worker {w.med(k):.3f} vs limit {lim:.3f}")
    worst_share = max(r["room_refusals"] / max(1, r["posts_attempted"]) for r in w.runs)
    guards["refusal_share"] = _limit_guard(worst_share, args.max_refusal_share, below=True, nd=4)
    guards["pace_worst_2s_tps"] = _limit_guard(
        w.worst("pace_worst_2s_tps", high=False), args.min_worst_pace, below=False
    )
    guards["refusal_streak_max"] = _limit_guard(
        w.worst("refusal_streak_max", high=True), args.max_refusal_streak, below=True
    )
    guards["job_ms.p99"] = job_p99_guard(w, args.max_job_p99, load in ("team", "late_game_3v3"))
    tolerance = args.tick_rate_tolerance
    inline = groups[(load, "threads", "inline")].med("tick_rate")
    floor = TICK_RATE_REFERENCE if tolerance is None else max(inline - tolerance, TICK_RATE_REFERENCE)
    rate = w.worst("tick_rate", high=False)
    guards["tick_rate"] = (rate >= floor, f"worker worst {rate:.2f} vs floor {floor:.2f}")
    return gain, spread, guards


def unset_guards(args: argparse.Namespace) -> list[str]:
    flags = (
        ("refusal_share", args.max_refusal_share),
        ("pace_worst_2s_tps", args.min_worst_pace),
        ("refusal_streak_max", args.max_refusal_streak),
        ("job_ms.p99", args.max_job_p99),
        ("tick_rate_tolerance", args.tick_rate_tolerance),
    )
    return [name for name, value in flags if value is None]


def cadence_reasons(runs: list[Row]) -> list[str]:
    files = sorted({_where(r["file"]) for r in runs if r.get("online_cadence")})
    return [f"{f}: online_cadence rows are report-only" for f in files]


def probe_reasons(runs: list[Row]) -> list[str]:
    files = sorted({_where(r["file"]) for r in runs if r.get("trace", "off") != "off" or r.get("sound") == "off"})
    return [f"{f}: trace or sound=off rows are diagnostic, report-only" for f in files]


def _clock_mean(clocks: list[Row], key: str) -> float:
    return statistics.mean(c[key] for c in clocks)


def _clock_pairs(groups: Groups, native: bool) -> Iterable[tuple[str, tuple[str, str, str], tuple[str, str, str]]]:
    for load in sorted({k[0] for k in groups}):
        worker = (load, "threads", "worker")
        if worker not in groups or (native and load not in NATIVE_LOADS):
            continue
        for exp in ("threads",) if native or load not in GOAL else ("threads", "nothreads"):
            if (base := (load, exp, "inline")) in groups:
                yield f"{load} threads/worker vs {exp}/inline", worker, base


def _clock_gaps(ghz: float, share: float, ref_ghz: float, ref_share: float) -> tuple[float, float]:
    return abs(ghz - ref_ghz) / min(ghz, ref_ghz), abs(share - ref_share)


def _clock_limits_hit(gaps: tuple[float, float]) -> bool:
    return gaps[0] > CLOCK_MAX_GAP + CLOCK_EDGE or gaps[1] > CLOCK_MAX_BOOST_GAP + CLOCK_EDGE


def _pair_clock_problem(name: str, wrows: list[Row], brows: list[Row]) -> str | None:
    w, b = _clock_mean(wrows, "fastest_ghz"), _clock_mean(brows, "fastest_ghz")
    ws, bs = _clock_mean(wrows, "boosted_share"), _clock_mean(brows, "boosted_share")
    limits = f"limits {CLOCK_MAX_GAP:.0%} and {CLOCK_MAX_BOOST_GAP}"
    if _clock_limits_hit(gaps := _clock_gaps(w, ws, b, bs)):
        return (
            f"{name}: fastest-core clock {w:.2f} vs {b:.2f} GHz ({gaps[0]:.0%}), boosted share {ws:.2f} vs {bs:.2f}, "
            f"the arms ran at different clocks ({limits})"
        )
    for rows, ref, ref_share in ((wrows, b, bs), (brows, w, ws)):
        for c in rows:
            if _clock_limits_hit(_clock_gaps(c["fastest_ghz"], c["boosted_share"], ref, ref_share)):
                return (
                    f"{name}: one row ran at {c['fastest_ghz']:.2f} GHz (boosted share {c['boosted_share']:.2f}) "
                    f"against the other arm's mean {ref:.2f} GHz ({ref_share:.2f}), a row ran at a different clock "
                    f"({limits})"
                )
    return None


def _boost_notes(groups: Groups) -> list[str]:
    notes: list[str] = []
    for load in (*GOAL, "late_game_3v3"):
        rows = _clock_rows(groups.get((load, "threads", "worker")))
        if rows and (share := max(c["boosted_share"] for c in rows)) > BOOST_NOTE_SHARE:
            notes.append(
                f"CLOCK BOOSTED {load} threads/worker: boosted share {share:.2f} (worst row), fastest core "
                f"{_clock_mean(rows, 'fastest_ghz'):.2f} GHz; the job p99 and pace guards may pass on the boost "
                "alone, while players without the boost run slower"
            )
    return notes


def _clock_rows(g: Group | None) -> list[Row]:
    return [r["clock"] for r in g.runs if "clock" in r] if g else []


def clock_findings(groups: Groups, native: bool) -> tuple[list[str], list[str]]:
    """Returns (reasons, notes). Once any row has clock data, each judged pair needs it on every row of both arms."""
    if not any("clock" in r for g in groups.values() for r in g.runs):
        return [], []
    reasons: list[str] = []
    for name, wk, bk in _clock_pairs(groups, native):
        short = [
            f"{key[2]} {len(_clock_rows(groups[key]))} of {len(groups[key].runs)} rows"
            for key in (wk, bk)
            if len(_clock_rows(groups[key])) < len(groups[key].runs)
        ]
        if short:
            reasons.append(f"CLOCK MISSING {name}: clock data on " + ", ".join(short))
        elif problem := _pair_clock_problem(name, _clock_rows(groups[wk]), _clock_rows(groups[bk])):
            reasons.append(f"CLOCK MISMATCH {problem}")
    return reasons, _boost_notes(groups)


def verdict_lines(groups: Groups, args: argparse.Namespace, native: bool = False) -> tuple[str, list[str]]:
    out: list[str] = []
    go = True
    for load in GOAL:
        for exp in ("threads",) if native else ("threads", "nothreads"):
            base_key = (load, exp, "inline")
            gain, spread, guards = compare(groups, load, base_key, args)
            ok = gain > 2 * spread and all(g[0] for g in guards.values())
            go &= ok
            out.append(
                f"{load} vs {exp} inline: gain {gain:.3f} ms, spread {spread:.3f} ms, "
                f"need gain > {2 * spread:.3f}: {'ok' if gain > 2 * spread else 'NO'}"
            )
            for k, (good, txt) in guards.items():
                out.append(f"  guard {k}: {'ok' if good else 'FAIL'} ({txt})")
            w, ni = groups[(load, "threads", "worker")], groups[base_key]
            out.append(
                f"  main_per_tick worker {w.med('main_per_tick'):.2f}, {exp} inline {ni.med('main_per_tick'):.2f}"
            )
        if native:
            continue
        threaded = groups[(load, "threads", "inline")].med("cpu_ms.p95")
        tax = f"{groups[(load, 'nothreads', 'inline')].med('cpu_ms.p95') / threaded:.3f}" if threaded else "n/a"
        out.append(f"  tax (nothreads inline / threaded inline, cpu_ms.p95): {tax}")
    if LATE_WORKER in groups:
        gain, spread, guards = compare(groups, "late_game_3v3", ("late_game_3v3", "threads", "inline"), args)
        out.append(
            f"late_game_3v3 vs threads inline: gain {gain:.3f} ms, spread {spread:.3f} ms, "
            "gain reported, not required; the no-harm guards must pass"
        )
        out += [f"  guard {k}: {'ok' if good else 'FAIL'} ({txt})" for k, (good, txt) in guards.items()]
        go &= all(g[0] for g in guards.values())
    if go:
        return "GO", out
    park = False
    for load in NATIVE_LOADS[-1:] if native else PARK_LOADS:
        if (load, "threads", "worker") in groups:
            gain, spread, _ = compare(groups, load, (load, "threads", "inline"), args)
            out.append(f"{load} vs threaded inline: gain {gain:.3f} ms, spread {spread:.3f} ms")
            park |= gain > 2 * spread
    return ("PARK" if park else "DROP"), out


def _table_groups(runs: list[Row]) -> Groups:
    groups: Groups = {}
    for online in (False, True):
        part = [r for r in runs if _online(r) == online]
        for (load, exp, arm), g in group_runs(part).items():
            groups[(_cadence_name(load, online, runs), exp, arm)] = g
    return groups


def clock_table(runs: list[Row]) -> None:
    if not any("clock" in r for r in runs):
        return
    print(
        "clock: load | export | arm | rows with clock | fastest-core GHz | boosted share | "
        "job Minstr/tick | main Minstr/frame | main Minstr/tick"
    )
    for (load, exp, arm), g in sorted(_table_groups(runs).items()):
        print(
            f"{load} | {exp} | {arm} | {len(g.vals('clock.fastest_ghz'))} | {g.fmt('clock.fastest_ghz')} | "
            f"{g.fmt('clock.boosted_share')} | {g.fmt('clock.job_minstr_per_tick')} | "
            f"{g.fmt('clock.main_minstr_per_frame')} | {g.fmt('clock.main_minstr_per_tick')}"
        )


def table(runs: list[Row]) -> None:
    groups = _table_groups(runs)
    print(
        "load | export | arm | n | cpu p95 | cpu p99 | cpu max | missed_share | main_per_tick | tick_rate | "
        "worst 2s tps | depth_max | room_refusals | frame p50/p95/p99/max (report-only) | isolated | "
        "shown latency p95 (report-only)"
    )
    for (load, exp, arm), g in sorted(groups.items()):
        fr = "/".join(
            f"{g.med('frame_ms.' + k):.2f}" if g.vals("frame_ms." + k) else "-" for k in ("p50", "p95", "p99", "max")
        )
        print(
            f"{load} | {exp} | {arm} | {len(g.runs)} | {g.fmt('cpu_ms.p95')} | {g.fmt('cpu_ms.p99')} | {g.fmt('cpu_ms.max')} | "
            f"{g.fmt('missed_share', 4)} | {g.fmt('main_per_tick')} | {g.fmt('tick_rate')} | {g.fmt('pace_worst_2s_tps')} | "
            f"{max(g.vals('depth_max'), default='-')} | {max(g.vals('room_refusals'), default='-')} | {fr} | "
            f"{all(r['isolated'] for r in g.runs)} | {g.fmt('shown_latency_ms.p95', missing='n/a')}"
        )
    print(
        "worker: load | export | job p50/p95/max | handoff p50/p95 | age p50/p95/max | refusal streak max | "
        "depth at cap share | main waits (n, max ms) | catch-up rule fired (n, timeouts, max wait ms) (report-only)"
    )
    for (load, exp, arm), g in sorted(groups.items()):
        if arm != "worker":
            continue
        waits = f"{g.fmt('main_wait_count', 0)}, {g.fmt('main_wait_max_ms', 0)}"
        catch_up = ", ".join(
            g.fmt(k, 0, "n/a") for k in ("catch_up_waits", "catch_up_timeouts", "catch_up_wait_max_ms")
        )
        print(
            f"{load} | {exp} | {g.fmt('job_ms.p50')} / {g.fmt('job_ms.p95')} / {g.fmt('job_ms.max')} | "
            f"{g.fmt('handoff_ms.p50')} / {g.fmt('handoff_ms.p95')} | "
            f"{g.fmt('age_ms.p50')} / {g.fmt('age_ms.p95')} / {g.fmt('age_ms.max')} | {g.fmt('refusal_streak_max', 0)} | "
            f"{g.fmt('depth_at_cap_share', 4)} | {waits} | {catch_up}"
        )


def _finite(text: str) -> float:
    value = float(text)
    if not math.isfinite(value):
        raise argparse.ArgumentTypeError(f"{text!r} is not a finite number")
    return value


def _parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="worker_ab.py", description=__doc__.splitlines()[0] if __doc__ else "")
    p.add_argument("mode", choices=("decide", "report"))
    p.add_argument("paths", nargs="+")
    p.add_argument("--max-refusal-share", type=_finite, help="worker room_refusals / posts_attempted, worst run")
    p.add_argument("--max-refusal-streak", type=_finite, help="worker refusal_streak_max, worst run, at most this")
    p.add_argument("--max-job-p99", type=_finite, help="worker job_ms.p99, worst run, below this (team, late_game_3v3)")
    p.add_argument("--min-worst-pace", type=_finite, help="worker pace_worst_2s_tps, worst run")
    p.add_argument(
        "--tick-rate-tolerance",
        type=_finite,
        help="worst worker tick_rate may trail the threaded inline median by this",
    )
    return p


def main(argv: list[str]) -> int:
    args = _parser().parse_args(argv)
    all_runs: list[Row] = []
    problems: list[str] = []
    files = files_of(args.paths)
    print(f"FILES {len(files)}")
    missing = [f for f in files if not Path(f).is_file()]
    for f in missing:
        print(f"MISSING PATH {f}")
    if missing or not files:
        if not files:
            print("NO FILES")
        return 1
    for f in files:
        r, p = parse(f)
        all_runs += r
        problems += p
    runs, reasons = validity(all_runs, problems)
    reasons += native_reasons(runs)
    native = any(_native(r) for r in runs)
    groups = group_runs([r for r in runs if not _online(r)])
    clock_bad, clock_notes = clock_findings(groups, native)
    if args.mode == "report":
        print("REPORT ONLY")
        for note in reasons + not_isolated(runs):
            print("NOTE", note)
        for line in digest_notes(runs)[0] + refuter_lines(runs) + clock_notes:
            print(line)
        for line in clock_bad:
            print(line)
        if runs:
            table(runs)
            clock_table(runs)
        print("AB DONE")
        return 0
    reasons += run_requirements(groups, args, native) + cadence_reasons(runs) + probe_reasons(runs)
    reasons += clock_bad
    if not reasons:
        reasons = [f"{x} (not isolated)" for x in not_isolated(runs)]
    for line in digest_notes(runs)[0] + refuter_lines(runs) + clock_notes:
        print(line)
    if reasons:
        print(f"{NO_VERDICT}: " + "; ".join(reasons))
        print("AB DONE")
        return 0
    table(runs)
    clock_table(runs)
    verdict, lines = verdict_lines(groups, args, native)
    print("\n".join(lines))
    if native:
        print(f"NATIVE rows, forced {runs[0]['quality_used']}: gain judged against threaded inline only")
    else:
        print("no-threads inline runs are not interleaved with the threaded page")
    unset = unset_guards(args)
    print(f"VERDICT {verdict}" + (f" (unset: {', '.join(unset)})" if verdict == "GO" and unset else ""))
    print("AB DONE")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
