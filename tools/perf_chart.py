"""Render docs/reference/perf-history.csv as a status table in the ledger and the README."""

import argparse
import csv
import math
import os
import shutil
import sys
import tempfile
from pathlib import Path
from typing import NamedTuple

BUSY_LOAD = 2.5
DEV = "dev"
DECK_FF = "deck-firefox"


class Budget(NamedTuple):
    target_ms: float
    dev_ms: float
    stat: str


class Line(NamedTuple):
    title: str
    metrics: tuple[str, ...]
    budget: Budget
    scenarios: tuple[str, ...]
    name: str
    machine: str = DEV


class Point(NamedTuple):
    label: str
    date: str
    method: str
    worst_pct: float
    load: float

    @property
    def busy(self) -> bool:
        return self.load > BUSY_LOAD


SIM_P95 = Budget(10.0, 1.82, "p95")
SIM_P99 = Budget(20.0, 3.64, "p99")
PLUMBING = Budget(5.0, 0.91, "mean")
FRAME = Budget(16.7, 3.04, "p95")
DECK_P95 = Budget(16.7, 16.7, "p95")
DECK_P99 = Budget(33.3, 33.3, "p99")
LOCKSTEP = Budget(3.3, 0.6, "p99")
GATED = ("contact", "skirmish3v3", "transports", "defences", "docks", "ramp", "frc")

RENDERED_METRICS = ("tick_frame", "frame_interval")
GOAL = (
    Line("3v3 upkeep", ("plumbing",), PLUMBING, ("team_match:profile",), "3v3 match, background upkeep (real 3v3)"),
    Line("3v3 sim p95", ("step",), SIM_P95, ("team_match:profile",), "3v3 match, simulation (real 3v3)"),
    Line(
        "3v3 bots + sim p95",
        ("team_tick",),
        SIM_P95,
        ("team_match:profile",),
        "3v3 match, bots and simulation (real 3v3)",
    ),
)
LINES = (
    Line("movement p95", ("movement_tick",), SIM_P95, ("open", "dense"), "Unit movement"),
    Line("movement p99", ("movement_tick",), SIM_P99, ("open", "dense"), "Unit movement, slowest moments"),
    Line("combat gated p95", ("combat_tick",), SIM_P95, GATED, "Combat, normal fights"),
    Line("combat gated p99", ("combat_tick",), SIM_P99, GATED, "Combat, normal fights, slowest moments"),
    Line("combat stress p95", ("combat_tick",), SIM_P95, ("open", "dense", "hordes300"), "Combat, huge battles"),
    Line(
        "plumbing, movement layouts",
        ("plumbing",),
        PLUMBING,
        ("ashfall:profile", "open:profile", "dense:profile", "movement_open:profile", "movement_dense:profile"),
        "Background upkeep, armies on the move",
    ),
    Line(
        "plumbing, horde",
        ("plumbing",),
        PLUMBING,
        ("horde:profile", "large_196:profile", "combat_hordes300:profile"),
        "Background upkeep, huge crowds",
    ),
    Line("rendered tick-frame p95", RENDERED_METRICS, FRAME, ("open", "dense"), "Drawing the screen"),
    Line("Ashfall tick-frame p95", RENDERED_METRICS, FRAME, ("ashfall",), "Drawing the screen, big map (Ashfall)"),
    Line("lockstep p99", ("lockstep_overhead",), LOCKSTEP, ("contact",), "Online play overhead"),
    # shortcut: only the two CPU limits of the Deck frame goal are charted; frames per second and long frames per second live in the ledger, upgrade when a line can hold a non-millisecond limit.
    Line(
        "deck frame p95",
        ("frame_cpu",),
        DECK_P95,
        ("team",),
        "Steam Deck in Firefox, 3v3 match: CPU time per frame",
        DECK_FF,
    ),
    Line(
        "deck frame p99",
        ("frame_cpu",),
        DECK_P99,
        ("team",),
        "Steam Deck in Firefox, 3v3 match: CPU time per frame, slowest moments",
        DECK_FF,
    ),
    *GOAL,
)
_REF = Path(__file__).resolve().parent.parent / "docs" / "reference"
DEFAULT_CSV = _REF / "perf-history.csv"
DEFAULT_LEDGER = _REF / "performance.md"
DEFAULT_README = _REF.parent.parent / "README.md"


def load_rows(path: Path) -> list[dict[str, str]]:
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle))


def _value(rows: list[dict[str, str]], line: Line) -> float | None:
    values = [
        float(r[line.budget.stat + "_ms"])
        for r in rows
        if r["scenario"] in line.scenarios and r[line.budget.stat + "_ms"]
    ]
    return max(values) if values else None


def _preferred(group: list[dict[str, str]], line: Line) -> list[dict[str, str]]:
    for metric in line.metrics:
        rows = [r for r in group if r["metric"] == metric]
        if rows:
            return rows
    return []


def series(rows: list[dict[str, str]], line: Line) -> list[Point]:
    groups: dict[str, list[dict[str, str]]] = {}
    for r in rows:
        if r["machine"] == line.machine and r["metric"] in line.metrics and r["scenario"] in line.scenarios:
            groups.setdefault(r["label"], []).append(r)
    points = []
    for label, all_rows in groups.items():
        group = _preferred(all_rows, line)
        runs: dict[str, list[dict[str, str]]] = {}
        for r in group:
            runs.setdefault(r["run"], []).append(r)
        values = [v for v in (_value(run, line) for run in runs.values()) if v is not None]
        if not values:
            continue
        load = max((float(r["load"]) for r in group if r["load"]), default=0.0)
        points.append(
            Point(
                label,
                min(r["date"] for r in group),
                group[0]["method"],
                max(values) / line.budget.dev_ms * 100,
                load,
            )
        )
    return sorted(points, key=lambda p: p.date)


BEGIN = "<!-- perf-charts:begin -->"
END = "<!-- perf-charts:end -->"
PT_BEGIN = "<!-- perf-table:begin -->"
PT_END = "<!-- perf-table:end -->"
_MOVEMENT_SPREAD, _GATED_SPREAD, _STRESS_SPREAD = 50.3, 57.5, 40.7
NOISE_PCT: dict[str, float] = {
    "movement p95": _MOVEMENT_SPREAD,
    "movement p99": _MOVEMENT_SPREAD,
    "combat gated p95": _GATED_SPREAD,
    "combat gated p99": _GATED_SPREAD,
    "combat stress p95": _STRESS_SPREAD,
}

# A trend line keeps its source line's title, so its NOISE_PCT entry applies unchanged.
TRENDS = (
    Line(
        "plumbing, horde",
        ("plumbing",),
        PLUMBING,
        ("combat_hordes300:profile",),
        "Background upkeep, huge crowds (stress)",
    ),
    Line("combat stress p95", ("combat_tick",), SIM_P95, ("hordes300",), "Combat, huge battles (stress)"),
    Line(
        "plumbing, movement layouts",
        ("plumbing",),
        PLUMBING,
        ("movement_dense:profile",),
        "Background upkeep, armies on the move (stress)",
    ),
    Line("combat stress p95", ("combat_tick",), SIM_P95, ("open",), "Combat, big armies in the open (stress)"),
    Line("combat stress p95", ("combat_tick",), SIM_P95, ("dense",), "Combat, big armies packed close (stress)"),
    *GOAL,
)


class Change(NamedTuple):
    kind: str  # "new", "method" or "pct"
    pct: float = 0.0
    prev: Point | None = None


def _change(latest: Point, prev: Point | None) -> Change:
    if prev is None or prev.worst_pct == 0:
        return Change("new")
    if prev.method != latest.method:
        return Change("method", prev=prev)
    return Change("pct", (latest.worst_pct / prev.worst_pct - 1) * 100, prev)


SPARKS = "\u2581\u2582\u2583\u2584\u2585\u2586\u2587\u2588"
SPARK_RUNS = 8


def _sparkline(points: list[Point]) -> str:
    values = [p.worst_pct for p in points[-SPARK_RUNS:]]
    mid = sorted(values)[(len(values) - 1) // 2]
    # Fixed steps of 5 % around the median: stretching each row to its own range made noise look like a spike.
    return "".join(SPARKS[min(7, max(0, 3 + round((v / mid - 1) * 20)))] if mid else SPARKS[3] for v in values)


def _trend_vs(points: list[Point], line: Line) -> str:
    latest = points[-1]
    earlier = [p for p in points[:-1] if p.method == latest.method][-3:]
    if len(points) == 1:
        return "\U0001f195 first run"
    if not earlier:
        return "\u26a0\ufe0f method changed"
    base = sorted(earlier, key=lambda p: p.worst_pct)[(len(earlier) - 1) // 2]
    if base.worst_pct == 0:
        return "\U0001f195 first run"
    pct = (latest.worst_pct / base.worst_pct - 1) * 100
    noise = NOISE_PCT.get(line.title)
    if f"{abs(pct):.0f}" == "0":
        return "\u2796 same"
    if noise is not None and abs(pct) <= noise:
        return f"\u2796 same, {pct:+.0f}% (noise \u00b1{noise:.0f}%)"
    return f"\U0001f53a {abs(pct):.0f}% slower" if pct > 0 else f"\U0001f53b {abs(pct):.0f}% faster"


def trend_cells(rows: list[dict[str, str]], line: Line) -> tuple[str, str, str] | None:
    points = series(rows, line)
    if not points:
        return None
    latest = points[-1]
    value = f"{line.budget.stat} {latest.worst_pct * line.budget.dev_ms / 100:.2f} ms"
    same_method = [p for p in points if p.method == latest.method]
    busy = " (busy host)" if latest.busy else ""
    return value, _sparkline(same_method), _trend_vs(points, line) + busy


def areas(rows: list[dict[str, str]], lines: tuple[Line, ...] = LINES) -> list[tuple[Line, Point, Change]]:
    out = []
    for line in lines:
        dev = series(rows, line)
        if dev:
            out.append((line, dev[-1], _change(dev[-1], dev[-2] if len(dev) > 1 else None)))
    return out


def _compare(latest: Point, change: Change) -> str:
    if change.kind == "new":
        return "no previous run"
    prev = change.prev
    assert prev is not None
    if change.kind == "method":
        return f"not comparable (method {prev.method} \u2192 {latest.method})"
    if f"{abs(change.pct):.0f}" == "0":
        return f"unchanged vs {prev.label} (worst vs worst)"
    return f"{abs(change.pct):.0f}% {'slower' if change.pct > 0 else 'faster'} than {prev.label} (worst vs worst)"


def _budget_text(latest: Point) -> str:
    stamp = f"({latest.label}, {latest.date})"
    if latest.worst_pct >= 100:
        return f"{latest.worst_pct:.0f}% of budget, exceeded {stamp}"
    return f"{math.floor(latest.worst_pct)}% of budget {stamp}"


def summary_lines(rows: list[dict[str, str]]) -> list[str]:
    out = []
    for line, latest, change in areas(rows):
        noise = NOISE_PCT.get(line.title)
        spread = f"run-to-run spread up to {noise:.0f}%" if noise is not None else "run-to-run spread not measured"
        text = f"{line.title}: {_budget_text(latest)}, {_compare(latest, change)}; {spread}"
        if latest.busy:
            text += f", busy host (load {latest.load:.1f})"
        out.append(text)
    return out


def update_ledger(text: str, block: str, begin: str = BEGIN, end: str = END) -> str:
    if text.count(begin) != 1 or text.count(end) != 1 or text.index(begin) > text.index(end):
        raise ValueError(f"needs exactly one {begin} before one {end}")
    head, rest = text.split(begin)
    return f"{head}{begin}\n{block}\n{end}{rest.split(end)[1]}"


CAPTION = (
    "Percent of the limit for a low-end device, estimated from this Mac, except the Steam Deck rows, which are measured on the Deck (see the ledger for how). "
    "\U0001f53a = used more of the limit than last run. Small changes can be run-to-run noise. "
    "As of = when that area was last measured; areas drawn from rendered runs update only at milestone gates."
)
BAR_CELLS = 10
CLOSE_PCT = 85


def _used(worst_pct: float) -> str:
    n = int(worst_pct) if worst_pct < 100 else round(worst_pct)
    if worst_pct >= 100:
        return f"{'\u2588' * BAR_CELLS}\u25b6 {n}%"
    filled = n // BAR_CELLS
    return f"{'\u2588' * filled}{'\u2591' * (BAR_CELLS - filled)} {n}%"


def _vs_last(change: Change) -> str:
    if change.kind == "new":
        return "\U0001f195 first run"
    if change.kind == "method":
        return "\u26a0\ufe0f method changed"
    if f"{abs(change.pct):.0f}" == "0":
        return "\u2796 same"
    n = f"{abs(change.pct):.0f}"
    return f"\U0001f53a {n}% worse" if change.pct > 0 else f"\U0001f53b {n}% better"


def _status(worst_pct: float) -> str:
    if worst_pct >= 100:
        return "\U0001f534 Over"
    return "\U0001f7e1 Close" if worst_pct >= CLOSE_PCT else "\U0001f7e2 OK"


def _sorted_entries(rows: list[dict[str, str]], lines: tuple[Line, ...]) -> list[tuple[Line, Point, Change]]:
    return sorted(areas(rows, lines), key=lambda e: e[1].worst_pct, reverse=True)


def _over(entries: list[tuple[Line, Point, Change]]) -> int:
    return sum(1 for _, latest, _ in entries if latest.worst_pct >= 100)


def _table_rows(entries: list[tuple[Line, Point, Change]]) -> list[str]:
    table = ["| Area | Status | Budget used | vs last run | As of |", "| --- | --- | --- | --- | --- |"]
    for line, latest, change in entries:
        name = f"**{line.name}**" if latest.worst_pct >= 100 else line.name
        vs = _vs_last(change) + (" (busy host)" if latest.busy else "")
        table.append(f"| {name} | {_status(latest.worst_pct)} | {_used(latest.worst_pct)} | {vs} | {latest.date} |")
    return table


def status_table(rows: list[dict[str, str]]) -> str:
    entries = _sorted_entries(rows, LINES)
    over = _over(entries)
    head = f"**{over} of {len(entries)} areas over budget**" if over else "**Nothing over budget**"
    return "\n".join([head, "", *_table_rows(entries), "", CAPTION])


def _ledger_block(rows: list[dict[str, str]]) -> str:
    details = "\n".join(f"- {s}" for s in summary_lines(rows))
    return f"{status_table(rows)}\n\nDetails:\n\n{details}"


F = 5.5
TICK_MS, FRAME_MS = 33.33, 16.67
FRAME_TITLES = frozenset({"rendered tick-frame p95", "Ashfall tick-frame p95", "deck frame p95", "deck frame p99"})
# F was measured for the simulation only, so the README gives drawing rows no target estimate and no verdict.
DRAWING_TITLES = frozenset({"rendered tick-frame p95", "Ashfall tick-frame p95"})
PASS_FAIL = tuple(x for x in LINES if x.title not in {t.title for t in TRENDS})
CHECKED = tuple(x for x in PASS_FAIL if x.title not in DRAWING_TITLES)


class DeckRates(NamedTuple):
    date: str
    fps: float
    long_per_s: float
    build: str


# shortcut: perf-history.csv has no column for frames per second, so the median of 3 from the archive History row
# (main d5a60035) is kept here and shown only while the latest Deck row has its date; upgrade with a CSV column.
DECK_RATES = DeckRates("2026-11-22", 58.15, 0.62, "before fog of war and the new camera")
# The Steam Deck frame goal row of the ledger's Budgets table; a test keeps the two in step.
GOAL_FPS = 57.0
GOAL_LONG_PER_S = 1.0
PLANNED_FIX = (
    "the simulation on its own thread, off the drawing thread "
    "([lever 2](docs/reference/performance.md#decisions-and-proposals) in the ledger)"
)
INTRO = (
    "Performance in milliseconds (generated). This Mac is the developer's Mac (Apple M6). "
    f'"On target" is the Mac time times about {F:g}, the slowdown measured for the simulation in Firefox on a Steam Deck, '
    "the low-end device, so an estimate; no factor was measured for drawing, so drawing rows show the Mac time only. "
    "The Steam Deck rows are measured on the Deck. Simulation and the drawn frame are listed apart and never added up. "
    "\U0001f7e2 under 85% of the limit, \U0001f7e1 close, \U0001f534 over; the bar fills against the same limit, ▶ = over."
)
KEY = (
    "p95: 19 of 20 ticks or frames are faster than this; p99: 99 of 100; mean: the average. "
    "Table values are the worst of the latest runs. "
    "Recent runs: one bar per run, oldest first, each step about 5%. "
    '"Same" means the change against the median of the last 3 runs is inside the usual run-to-run spread (noise ±%).'
)
CARDS_HEAD = "**Budgets**"
CARDS = "\n".join(
    [
        "| | Simulation tick | Drawn frame |",
        "| --- | --- | --- |",
        f"| Time available | {TICK_MS:g} ms (30 ticks a second) | {FRAME_MS:g} ms (60 frames a second) |",
        f"| Adopted limit for the slowest 1 in 100 (p99), on target | {SIM_P99.target_ms:g} ms | {DECK_P99.target_ms:g} ms (Steam Deck, CPU time) |",
        "| Proposed p99 target (a proposal, not adopted) | under 15 to 20 ms | under 12 ms |",
    ]
)
LONG_FRAME_NOTE = (
    f"The frame's p99 limit is two frames ({DECK_P99.target_ms:g} ms): a frame slower than that is a long frame, "
    f"a visible hitch, while 19 of 20 frames must fit in one ({DECK_P95.target_ms:g} ms)."
)
SIM_HEAD = f"**Simulation, one tick ({TICK_MS:g} ms available)**"
TREND_HEAD = "**Trend only, no verdict yet (stress tests and real 3v3 on this Mac)**"
TREND_INTRO = (
    "These rows have no known route to green yet, so by the owner's rule they show their trend only, no colour and no percent "
    "([D1](docs/reference/design-answers-2026-11-08.md#low-end-report-loose-ends-user-2026-11-20), user, 2026-11-21: "
    '"a row gets a pass/fail colour only where a known route to green exists"). '
    "Stress = far more units than a real match; real 3v3 = a 3v3 team match measured on this Mac. Their limits are in the ledger."
)
FRAME_HEAD = f"**Drawn frame ({FRAME_MS:g} ms available)**"
UNMEASURED = (
    "Not measured yet: how one tick splits into pathfinding, movement, bot decisions, combat and the rest; "
    "it needs new benchmark output and is listed in the ledger."
)
BUSY_NOTE = "The latest run of every area above was on a busy host."
NONE = "\u2013"


def _ms_bar(ms: float, span_ms: float) -> str:
    if ms >= span_ms:
        return f"{'█' * BAR_CELLS}▶"
    filled = round(ms / span_ms * BAR_CELLS)
    filled = max(1, filled) if ms > 0 else 0
    return f"{'█' * filled}{'░' * (BAR_CELLS - filled)}"


def _truncated(ms: float) -> str:
    # Truncated, never rounded up, so a value printed at the limit is always over it, as its colour says.
    return f"{math.floor(ms * 100 + 1e-6) / 100:.2f}"


def _header(first: str) -> str:
    return (
        f"| {first} | This Mac | On target | Limit | Of the limit | Recent runs → | vs median of last 3 runs | As of |"
    )


def _component_row(rows: list[dict[str, str]], line: Line) -> tuple[float, str] | None:
    points = series(rows, line)
    cells = trend_cells(rows, line)
    if not points or cells is None:
        return None
    pct = points[-1].worst_pct
    on_deck = line.machine == DECK_FF
    limit = f"{line.budget.target_ms:g} ms ({line.budget.stat})"
    mac_cell = NONE if on_deck else f"{pct * line.budget.dev_ms / 100:.2f} ms"
    if line.title in DRAWING_TITLES:
        cols = [line.name, mac_cell, "not measured", limit, NONE]
        key = -1.0
    else:
        target = pct * line.budget.target_ms / 100
        mark = _status(pct)[0] + (" measured" if on_deck else "")
        name = f"**{line.name}**" if pct >= 100 else line.name
        cols = [name, mac_cell, f"{_truncated(target)} ms {mark}", limit, _ms_bar(target, line.budget.target_ms)]
        key = pct
    return key, f"| {' | '.join([*cols, cells[1], cells[2], points[-1].date])} |"


def _component_table(rows: list[dict[str, str]], lines: list[Line], first: str) -> list[str]:
    built = [b for b in (_component_row(rows, line) for line in lines) if b is not None]
    return [
        _header(first),
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
        *(r for _, r in sorted(built, key=lambda b: b[0], reverse=True)),
    ]


def _tracked_table(rows: list[dict[str, str]]) -> list[str]:
    out = [
        "| Area | Latest on this Mac | Recent runs → | vs median of last 3 runs | As of |",
        "| --- | --- | --- | --- | --- |",
    ]
    for line in TRENDS:
        cells = trend_cells(rows, line)
        if cells is not None:
            out.append(f"| {line.name} | {' | '.join(cells)} | {series(rows, line)[-1].date} |")
    return out


def _rates(date: str, cpu_over: int) -> str:
    where = "on a Steam Deck in Firefox, the low-end target, a 3v3 match"
    if date != DECK_RATES.date:
        return f"{where[0].upper()}{where[1:]} was measured on {date}; its frames per second are in the ledger."
    meets = DECK_RATES.fps >= GOAL_FPS and DECK_RATES.long_per_s <= GOAL_LONG_PER_S
    lead = ("Mostly" if cpu_over else "Yes") if meets else "Not yet"
    return (
        f"{lead}: {where} ran at {DECK_RATES.fps:.0f} frames per second with "
        f"{DECK_RATES.long_per_s:g} long frames a second, a visible hitch over {DECK_P99.target_ms:g} ms about every "
        f"{1 / DECK_RATES.long_per_s:.1f} seconds; the frame goal asks for at least {GOAL_FPS:g} frames per second and "
        f"at most {GOAL_LONG_PER_S:g} long frame a second, so {'both pass' if meets else 'they miss it'}."
    )


def _answer(rows: list[dict[str, str]]) -> str | None:
    p95, p99 = (next(x for x in LINES if x.title == t) for t in ("deck frame p95", "deck frame p99"))
    points = series(rows, p95)
    if not points:
        return None
    latest = points[-1]
    pairs = (("the slowest 1 in 20 frames", p95, points), ("the slowest 1 in 100", p99, series(rows, p99)))
    runs = [(who, line, run[-1]) for who, line, run in pairs if run]
    over = sum(point.worst_pct >= 100 for _, _, point in runs)
    cpu = {0: "stays inside both limits", 1: "is still over one limit"}.get(over, "is still over both limits")
    # p95 and p99 are the floor of the slowest frames, so the answer states them as lower bounds.
    needed = ", and ".join(
        f"{who} needed {_truncated(point.worst_pct * line.budget.target_ms / 100)} ms or more "
        f"(limit {line.budget.target_ms:g} ms)"
        for who, line, point in runs
    )
    built = f"on the {latest.date} build, {DECK_RATES.build}" if latest.date == DECK_RATES.date else f"on {latest.date}"
    return (
        f"**Does it run smoothly?** {_rates(latest.date, over)}\n\n"
        f"Its CPU work {cpu}: in the worst run {needed}. "
        f"Measured {built} (median of 3 runs; CPU: worst of 3). Proposed fix, not decided: {PLANNED_FIX}."
    )


def _readme_block(rows: list[dict[str, str]]) -> str:
    entries = _sorted_entries(rows, CHECKED)
    over = _over(entries)
    over_lines = [line for line, latest, _ in entries if latest.worst_pct >= 100]
    deck_only = bool(over_lines) and all(line.machine == DECK_FF for line in over_lines)
    which = ({1: ", a Steam Deck row", 2: ", both Steam Deck rows"}.get(over, "")) if deck_only else ""
    head = (
        f"**Checked against the limit, drawn frame and simulation tables: {over} of {len(entries)} areas over budget{which}**"
        if over
        else "**Checked against the limit, drawn frame and simulation tables: nothing over budget**"
    ) + " (the drawing rows have no on-target number yet and are not counted)"
    sim = _component_table(rows, [x for x in CHECKED if x.title not in FRAME_TITLES], "Component")
    tracked = _tracked_table(rows)
    frame = _component_table(rows, [x for x in PASS_FAIL if x.title in FRAME_TITLES], "Area")
    body = [*sim[2:], *tracked[2:], *frame[2:]]
    busy = bool(body) and all(" (busy host) |" in r for r in body)
    answer = _answer(rows)
    parts = [
        *([answer] if answer else []),
        INTRO,
        KEY,
        CARDS_HEAD,
        CARDS,
        LONG_FRAME_NOTE,
        head,
        FRAME_HEAD,
        "\n".join(frame),
        SIM_HEAD,
        "\n".join(sim),
        *([TREND_HEAD, TREND_INTRO, "\n".join(tracked)] if tracked[2:] else []),
        UNMEASURED,
        *([BUSY_NOTE] if busy else []),
        "Details: [performance ledger](docs/reference/performance.md).",
    ]
    text = "\n\n".join(parts)
    return text.replace(" (busy host) |", " |") if busy else text


def write_all(files: list[tuple[Path, str]]) -> None:
    temps = []
    try:
        for path, text in files:
            with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False, suffix=".tmp") as handle:
                handle.write(text)
            shutil.copymode(path, handle.name)
            temps.append((Path(handle.name), path))
        for tmp, path in temps:
            os.replace(tmp, path)
    finally:
        for tmp, _ in temps:
            tmp.unlink(missing_ok=True)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", type=Path, default=DEFAULT_CSV)
    ap.add_argument("--ledger", type=Path, default=DEFAULT_LEDGER)
    ap.add_argument("--readme", type=Path, default=DEFAULT_README)
    args = ap.parse_args(argv)
    rows = load_rows(args.csv)
    try:
        ledger = update_ledger(args.ledger.read_text(), _ledger_block(rows))
        readme = update_ledger(args.readme.read_text(), _readme_block(rows), PT_BEGIN, PT_END)
    except ValueError as err:
        print(err, file=sys.stderr)
        return 1
    write_all([(args.ledger, ledger), (args.readme, readme)])
    return 0


if __name__ == "__main__":
    sys.exit(main())
