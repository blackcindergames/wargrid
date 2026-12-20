"""Render docs/reference/perf-history.csv as a status table in the ledger and a Steam Deck overview in the README."""

import argparse
import csv
import html
import math
import os
import shutil
import statistics
import sys
import tempfile
from pathlib import Path
from typing import NamedTuple

BUSY_LOAD = 2.5
DEV = "dev"
DECK_NATIVE = "deck-native"
DECK_FF = "deck-firefox-threaded"


class Budget(NamedTuple):
    target_ms: float
    dev_ms: float
    stat: str
    inclusive: bool = False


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
    over: bool
    load: float

    @property
    def busy(self) -> bool:
        return self.load > BUSY_LOAD


SIM_P95 = Budget(10.0, 2.86, "p95", inclusive=True)
SIM_P99 = Budget(20.0, 5.71, "p99", inclusive=True)
PLUMBING = Budget(5.0, 0.91, "mean")
FRAME = Budget(16.7, 3.04, "p95")
DECK_P95 = Budget(16.7, 16.7, "p95", inclusive=True)
DECK_P99 = Budget(33.3, 33.3, "p99", inclusive=True)
WORKER_DEADLINE = Budget(33.3, 33.3, "p99")
DECK_LOADS = ("team", "skirmish3v3")
LOCKSTEP = Budget(3.3, 0.6, "p99")
# Ashfall work guards on the worker arm (user, 2026-12-09); the limits are the dev-machine gates themselves.
ASHFALL_TICK_WORK = Budget(2.2, 2.2, "p95")
ASHFALL_JOB = Budget(1.85, 1.85, "p95")
ASHFALL_FRAME_CPU = Budget(2.25, 2.25, "p99")
GATED = ("contact", "skirmish3v3", "transports", "defences", "docks", "ramp", "frc")

RENDERED_METRICS = ("tick_frame", "frame_interval")
GOAL = (
    Line("3v3 upkeep", ("plumbing",), PLUMBING, ("team_match:profile",), "3v3 match, background upkeep (real 3v3)"),
    Line("3v3 sim p95", ("step",), SIM_P95, ("team_match:profile",), "3v3 match, simulation (real 3v3)"),
    Line(
        "3v3 bots + sim p95",
        ("team_tick",),
        Budget(10.0, 1.82, "p95"),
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
    Line(
        "Ashfall tick work p95",
        ("tick_work",),
        ASHFALL_TICK_WORK,
        ("ashfall:worker",),
        "Drawing the screen, big map (Ashfall): main-thread work per simulation tick",
    ),
    Line(
        "Ashfall worker job p95",
        ("worker_job",),
        ASHFALL_JOB,
        ("ashfall:worker",),
        "Drawing the screen, big map (Ashfall): simulation job on the worker",
    ),
    Line(
        "Ashfall frame CPU p99",
        ("main_cpu",),
        ASHFALL_FRAME_CPU,
        ("ashfall:worker",),
        "Drawing the screen, big map (Ashfall): main-thread CPU per frame, slowest moments",
    ),
    Line("lockstep p99", ("lockstep_overhead",), LOCKSTEP, ("contact",), "Online play overhead"),
    Line(
        "deck frame p95",
        ("frame_cpu",),
        DECK_P95,
        DECK_LOADS,
        "Steam Deck native, 3v3 match: CPU time per frame",
        DECK_NATIVE,
    ),
    Line(
        "deck frame p99",
        ("frame_cpu",),
        DECK_P99,
        DECK_LOADS,
        "Steam Deck native, 3v3 match: CPU time per frame, slowest moments",
        DECK_NATIVE,
    ),
    Line(
        "Firefox CPU p95",
        ("frame_cpu",),
        Budget(33.3, 33.3, "p95", inclusive=True),
        DECK_LOADS,
        "Steam Deck Firefox, frame CPU p95",
        DECK_FF,
    ),
    Line(
        "Firefox CPU p99",
        ("frame_cpu",),
        Budget(66.7, 66.7, "p99", inclusive=True),
        DECK_LOADS,
        "Steam Deck Firefox, frame CPU p99",
        DECK_FF,
    ),
    Line(
        "Firefox interval p99",
        ("frame_start",),
        Budget(66.7, 66.7, "p99", inclusive=True),
        DECK_LOADS,
        "Steam Deck Firefox, frame start interval p99",
        DECK_FF,
    ),
    Line(
        "native worker p99",
        ("worker_job",),
        WORKER_DEADLINE,
        DECK_LOADS,
        "Steam Deck native, worker job p99",
        DECK_NATIVE,
    ),
    Line(
        "Firefox worker p99",
        ("worker_job",),
        WORKER_DEADLINE,
        DECK_LOADS,
        "Steam Deck Firefox, worker job p99",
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
        worst = max(values)
        limit = line.budget.dev_ms
        points.append(
            Point(
                label,
                min(r["date"] for r in group),
                group[0]["method"],
                worst / limit * 100,
                worst > limit if line.budget.inclusive else worst >= limit,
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
    if latest.over:
        return f"{latest.worst_pct:.0f}% of budget, exceeded {stamp}"
    return f"{math.floor(latest.worst_pct)}% of budget {stamp}"


def summary_lines(rows: list[dict[str, str]]) -> list[str]:
    out = []
    for line, latest, change in areas(rows):
        noise = NOISE_PCT.get(line.title)
        spread = f"run-to-run spread up to {noise:.0f}%" if noise is not None else "no historical spread estimate"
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


def _used(point: Point) -> str:
    n = round(point.worst_pct) if point.over else int(point.worst_pct)
    if point.over:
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


def _status(point: Point) -> str:
    if point.over:
        return "\U0001f534 Over"
    return "\U0001f7e1 Close" if point.worst_pct >= CLOSE_PCT else "\U0001f7e2 OK"


def _sorted_entries(rows: list[dict[str, str]], lines: tuple[Line, ...]) -> list[tuple[Line, Point, Change]]:
    return sorted(areas(rows, lines), key=lambda e: e[1].worst_pct, reverse=True)


def _over(entries: list[tuple[Line, Point, Change]]) -> int:
    return sum(1 for _, latest, _ in entries if latest.over)


def _table_rows(entries: list[tuple[Line, Point, Change]]) -> list[str]:
    table = ["| Area | Status | Budget used | vs last run | As of |", "| --- | --- | --- | --- | --- |"]
    for line, latest, change in entries:
        name = f"**{line.name}**" if latest.over else line.name
        vs = _vs_last(change) + (" (busy host)" if latest.busy else "")
        table.append(f"| {name} | {_status(latest)} | {_used(latest)} | {vs} | {latest.date} |")
    return table


def status_table(rows: list[dict[str, str]]) -> str:
    entries = _sorted_entries(rows, LINES)
    over = _over(entries)
    head = f"**{over} of {len(entries)} areas over budget**" if over else "**Nothing over budget**"
    return "\n".join([head, "", *_table_rows(entries), "", CAPTION])


def _ledger_block(rows: list[dict[str, str]]) -> str:
    details = "\n".join(f"- {s}" for s in summary_lines(rows))
    return f"{status_table(rows)}\n\nDetails:\n\n{details}"


DECK_GOAL_FPS = 57.0
DECK_GOAL_LONG_PER_S = 1.0
IMAGES = Path("docs/images")


class DeckRates(NamedTuple):
    fps: float
    long_per_s: float
    units: int


# shortcut: the CSV holds milliseconds only, so frames per second, long frames per second (medians over the label's pages) and the unit count come from the label's History row in the archive; add an entry per new Deck label, move them into the CSV if a second non-millisecond metric appears.
DECK_RATES = {
    "Deck frame goal main P15": DeckRates(61.72, 0.40, 250),
    "Deck frame goal worker-go-blockers": DeckRates(60.11, 0.67, 250),
    "Deck frame goal P27": DeckRates(57.61, 0.52, 250),
    "Deck frame goal P28": DeckRates(56.83, 0.46, 250),
    "Deck frame goal P26": DeckRates(54.81, 0.43, 250),
    "Deck frame goal day-2026-12-05": DeckRates(52.05, 1.25, 250),
    "Deck frame goal P25": DeckRates(58.38, 0.45, 250),
    "Deck frame goal P31": DeckRates(52.34, 1.27, 250),
    "Deck frame goal P32": DeckRates(50.74, 1.39, 250),
    "Deck frame goal P33": DeckRates(51.34, 1.36, 250),
    "Deck frame goal P37": DeckRates(60.16, 0.44, 250),
    "Deck frame goal P40": DeckRates(61.60, 0.44, 250),
    "Deck frame goal P35": DeckRates(61.40, 0.47, 250),
    "Deck frame goal F96": DeckRates(54.18, 0.83, 250),
    "Deck frame goal P2.3a2": DeckRates(60.20, 0.48, 250),
    "Deck frame goal P39": DeckRates(53.92, 0.83, 250),
    "Deck frame goal F81": DeckRates(85.05, 0.00, 148),
}


class Overview(NamedTuple):
    fps: float
    long_per_s: float
    cpu_p95: float
    units: int
    runs: int
    date: str
    commit: str


def deck_overview(rows: list[dict[str, str]]) -> Overview:
    deck = [r for r in rows if r["machine"] == DECK_NATIVE and r["metric"] == "frame_cpu" and r["scenario"] == "team"]
    if not deck:
        raise ValueError("no Steam Deck frame_cpu row in the CSV")
    newest = max(r["date"] for r in deck)
    label = [r for r in deck if r["date"] == newest][-1]["label"]
    if label not in DECK_RATES:
        raise ValueError(f"DECK_RATES has no frames per second for Deck label {label!r}")
    latest = [r for r in deck if r["label"] == label]
    rates = DECK_RATES[label]
    p95 = statistics.median(float(r["p95_ms"]) for r in latest)
    return Overview(
        rates.fps, rates.long_per_s, p95, rates.units, len(latest), latest[-1]["date"], latest[-1]["commit"]
    )


class Bar(NamedTuple):
    name: str
    hint: str
    value: float
    goal: float
    floor: float
    higher_is_better: bool
    value_text: str
    goal_text: str

    @property
    def passed(self) -> bool:
        return self.value >= self.goal if self.higher_is_better else self.value <= self.goal

    @property
    def scale(self) -> float:
        # Never clip: a bar far over its goal stays proportional.
        return max(self.floor, self.value * 1.15)


def bars(view: Overview) -> tuple[Bar, ...]:
    return (
        Bar(
            "Frame rate",
            "higher is better",
            view.fps,
            DECK_GOAL_FPS,
            90.0,
            True,
            f"{view.fps:.0f} FPS",
            f"goal \u2265 {DECK_GOAL_FPS:.0f}",
        ),
        Bar(
            "Stutters (over 33.3 ms)",
            "lower is better",
            view.long_per_s,
            DECK_GOAL_LONG_PER_S,
            2.0,
            False,
            f"{view.long_per_s:.1f}/s",
            f"goal \u2264 {DECK_GOAL_LONG_PER_S:.0f} per second",
        ),
        Bar(
            "CPU, slowest frames",
            "slowest 1 in 20, lower is better",
            view.cpu_p95,
            DECK_P95.target_ms,
            40.0,
            False,
            f"{view.cpu_p95:.1f} ms",
            f"limit {DECK_P95.target_ms} ms",
        ),
    )


THEMES = {
    "light": {
        "card": "#f6f8fa",
        "line": "#d1d9e0",
        "fg": "#1f2328",
        "muted": "#59636e",
        "track": "#e6eaef",
        "good": "#1a7f37",
        "bad": "#cf222e",
    },
    "dark": {
        "card": "#151b23",
        "line": "#3d444d",
        "fg": "#f0f6fc",
        "muted": "#9198a1",
        "track": "#262c36",
        "good": "#3fb950",
        "bad": "#f85149",
    },
}
TITLE = "Steam Deck OLED \u00b7 Native Linux \u00b7 3v3 match with six bots"
BAR_X, BAR_W = 220, 400


def overview_alt(view: Overview) -> str:
    parts = [f"{b.name} {b.value_text}, {b.goal_text}: {'met' if b.passed else 'not met'}" for b in bars(view)]
    return html.escape(f"{TITLE}, High graphics settings, {view.units} visible units. " + ". ".join(parts) + ".")


def _bar_svg(bar: Bar, y: int, c: dict[str, str]) -> list[str]:
    fill = c["good"] if bar.passed else c["bad"]
    width = BAR_W * bar.value / bar.scale
    mark = BAR_X + BAR_W * bar.goal / bar.scale
    glyph = "\u2713" if bar.passed else "\u2717"
    return [
        f'<text x="28" y="{y + 12}" font-size="14" fill="{c["fg"]}">{bar.name}</text>',
        f'<text x="28" y="{y + 29}" font-size="11" fill="{c["muted"]}">{bar.hint}</text>',
        f'<rect x="{BAR_X}" y="{y}" width="{BAR_W}" height="22" rx="3" fill="{c["track"]}"/>',
        f'<rect x="{BAR_X}" y="{y}" width="{width:.1f}" height="22" rx="3" fill="{fill}"/>',
        f'<line x1="{mark:.1f}" y1="{y - 8}" x2="{mark:.1f}" y2="{y + 30}" stroke="{c["fg"]}" stroke-width="2" stroke-dasharray="4 3"/>',
        f'<text x="{mark:.1f}" y="{y + 44}" font-size="11" fill="{c["muted"]}" text-anchor="middle">{bar.goal_text}</text>',
        f'<text x="632" y="{y + 16}" font-size="15" font-weight="600" fill="{c["fg"]}">{bar.value_text} {glyph}</text>',
    ]


def overview_svg(view: Overview, theme: str) -> str:
    c = THEMES[theme]
    body = [
        f'<rect x="0.5" y="0.5" width="719" height="289" rx="10" fill="{c["card"]}" stroke="{c["line"]}"/>',
        f'<text x="28" y="40" font-size="17" font-weight="600" fill="{c["fg"]}">{TITLE}</text>',
        f'<text x="28" y="60" font-size="13" fill="{c["muted"]}">High graphics settings \u00b7 Ashfall map, mid-fight, {view.units} visible units</text>',
    ]
    for i, bar in enumerate(bars(view)):
        body += _bar_svg(bar, 92 + 64 * i, c)
    body.append(
        f'<text x="28" y="282" font-size="12" fill="{c["muted"]}">Measured {html.escape(view.date)} \u00b7 build {html.escape(view.commit)} \u00b7 median of {view.runs} runs</text>'
    )
    font = (
        "-apple-system, BlinkMacSystemFont, &quot;Segoe UI&quot;, &quot;Noto Sans&quot;, Helvetica, Arial, sans-serif"
    )
    return "\n".join(
        [
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 290" font-family="{font}" role="img">',
            f"<title>{overview_alt(view)}</title>",
            *body,
            "</svg>",
            "",
        ]
    )


def readme_block(view: Overview) -> str:
    return "\n".join(
        [
            "<picture>",
            f'  <source media="(prefers-color-scheme: dark)" srcset="{IMAGES}/perf-overview-dark.svg">',
            f'  <img alt="{overview_alt(view)}" src="{IMAGES}/perf-overview-light.svg" width="720">',
            "</picture>",
            "",
            "[Performance details](docs/reference/performance.md)",
        ]
    )


def write_all(files: list[tuple[Path, str]]) -> None:
    temps = []
    try:
        for path, text in files:
            with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False, suffix=".tmp") as handle:
                handle.write(text)
            if path.exists():
                shutil.copymode(path, handle.name)
            else:
                os.chmod(handle.name, 0o644)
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
        readme_text = args.readme.read_text()
        update_ledger(readme_text, "", PT_BEGIN, PT_END)
    except ValueError as err:
        print(err, file=sys.stderr)
        return 1
    try:
        view = deck_overview(rows)
    except ValueError as err:
        # The ledger is the record; a README-only gap must not freeze it.
        write_all([(args.ledger, ledger)])
        print(err, file=sys.stderr)
        return 1
    readme = update_ledger(readme_text, readme_block(view), PT_BEGIN, PT_END)
    images = args.readme.parent / IMAGES
    images.mkdir(parents=True, exist_ok=True)
    svgs = [(images / f"perf-overview-{theme}.svg", overview_svg(view, theme)) for theme in THEMES]
    write_all([(args.ledger, ledger), (args.readme, readme), *svgs])
    return 0


if __name__ == "__main__":
    sys.exit(main())
