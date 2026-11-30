import contextlib
import csv
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).parent))

import perf_chart
import perf_record

HEADLESS_LOG = """\
HEADLESS open tick_ms={"max":3.443,"n":1800,"p50":0.634,"p95":0.707,"p99":0.832} command_tick_ms={"max":3.6,"n":2,"p50":3.443,"p95":3.6,"p99":3.6} queue_peak=292 queue_drain_ticks=38 timed_counts={"arrived":0,"blocked":0,"moving":300,"path_pending":0} completed_legs=2 drain_ticks=231 final_counts={"arrived":300,"blocked":0,"moving":0,"path_pending":0} unique_destinations=300
HEADLESS dense tick_ms={"max":3.471,"n":1800,"p50":0.642,"p95":0.691,"p99":0.893} command_tick_ms={"max":3.471,"n":2,"p50":3.455,"p95":3.471,"p99":3.471} queue_peak=292 queue_drain_ticks=38 timed_counts={"arrived":0,"blocked":0,"moving":300,"path_pending":0} completed_legs=2 drain_ticks=269 final_counts={"arrived":300,"blocked":0,"moving":0,"path_pending":0} unique_destinations=300
BENCHMARK PASSED 2
COMBAT open tick_ms={"max":2.951,"n":1800,"p50":1.221,"p95":1.866,"p99":2.214} warmup_tick_ms={"max":4.644,"n":300,"p50":1.331,"p95":1.409,"p99":1.523} snapshot_ms={"max":1.046,"n":1800,"p50":0.472,"p95":0.852,"p99":0.872} combat_work={"max":8898.0,"n":1800,"p50":193.0,"p95":1381.0,"p99":3585.0} allocation_calls={"max":0.0,"n":1800,"p50":0.0,"p95":0.0,"p99":0.0} shots=5035 deaths=176 first_shot=297 alive_start=300 alive_end=124 scan_chases_warmup=0 scan_chases_window=1425 retaliations_window=4
COMBAT dense tick_ms={"max":3.108,"n":1800,"p50":1.023,"p95":1.805,"p99":2.094} warmup_tick_ms={"max":4.585,"n":300,"p50":1.328,"p95":1.472,"p99":1.704} snapshot_ms={"max":0.973,"n":1800,"p50":0.383,"p95":0.809,"p99":0.86} combat_work={"max":11298.0,"n":1800,"p50":116.0,"p95":1522.0,"p99":4356.0} allocation_calls={"max":0.0,"n":1800,"p50":0.0,"p95":0.0,"p99":0.0} shots=5585 deaths=203 first_shot=271 alive_start=300 alive_end=97 scan_chases_warmup=0 scan_chases_window=1608 retaliations_window=0
COMBAT TRANSPORTS passenger_shots_window=335 passengers=100
COMBAT HORDES300 checks_window=17689 level2_peak_window=288
COMBAT BENCHMARK PASSED 10
LOCKSTEP overhead_ms={"max":0.162,"n":1800,"p50":0.009,"p95":0.016,"p99":0.07} snapshot_ms_on_hash_ticks={"max":0.541,"n":60,"p50":0.127,"p95":0.492,"p99":0.541} hash_ticks=60 busy_30_tick_windows=60 alive_end=30
LOCKSTEP BENCHMARK PASSED 1
"""

RENDERED_PROFILE_LOG = """\
RENDERED SAMPLE ashfall wall_seconds=60.000078 physics_ticks=1800 tick_ms={"max":5.201,"n":1800,"p50":1.591,"p95":1.868,"p99":2.083} frame_interval_ms={"max":11.011,"n":69921,"p50":0.746,"p95":2.317,"p99":3.672} command_tick_ms={"max":5.486,"n":2,"p50":5.201,"p95":5.486,"p99":5.486} draw_calls={"max":45.0,"n":69921,"p50":45.0,"p95":45.0,"p99":45.0}
PROFILE rendered_ashfall zone=draw mean_ms=1.1166 share=100.0% p50=1.1400 p95=1.1620 max=1.196 calls_per_tick=1.00
PROFILE rendered_ashfall zone=draw.units mean_ms=1.0411 share=93.2% p50=1.0650 p95=1.0860 max=1.114 calls_per_tick=1.00
PROFILE rendered_ashfall zone=snapshot mean_ms=0.7354 share=65.9% p50=0.7460 p95=0.7910 max=2.205 calls_per_tick=1.00
PROFILE rendered_ashfall zone=step mean_ms=0.4936 share=44.2% p50=0.5790 p95=0.7970 max=2.367 calls_per_tick=1.00
PROFILE rendered_ashfall zone=view.copy mean_ms=0.0830 share=7.4% p50=0.0840 p95=0.1120 max=0.187 calls_per_tick=1.00
PROFILE rendered_ashfall zone=view.sort mean_ms=0.0525 share=4.7% p50=0.0520 p95=0.0560 max=0.065 calls_per_tick=1.00
RENDERED BENCHMARK PASSED 4
"""

HANDOFF_PROFILE_LOG = """\
PROFILE movement_open.warmup zone=view.batch mean_ms=5.0000 share=1.0% p50=0 p95=0 max=0 calls_per_tick=1.00
PROFILE movement_open zone=view.batch mean_ms=0.9335 share=144.5% p50=0.9440 p95=0.9660 max=1.045 calls_per_tick=1.00
PROFILE movement_open zone=step mean_ms=0.6461 share=100.0% p50=0.6400 p95=0.7000 max=1.000 calls_per_tick=1.00
PROFILE movement_open zone=view_state mean_ms=0.3022 share=46.8% p50=0.3040 p95=0.3120 max=0.378 calls_per_tick=1.00
PROFILE movement_open zone=view_rows mean_ms=0.2500 share=38.0% p50=0.2500 p95=0.2600 max=0.300 calls_per_tick=1.00
PROFILE movement_open zone=view.sort mean_ms=0.0550 share=8.5% p50=0.0550 p95=0.0580 max=0.080 calls_per_tick=1.00
PROFILE COMPLETE 12
"""

TEAM_PROFILE_LOG = """\
PROFILE team_match.warmup zone=step mean_ms=9.0000 share=100.0% p50=9.0000 p95=9.0000 max=9.000 calls_per_tick=1.00
PROFILE team_match.warmup zone=team.tick mean_ms=9.5000 share=105.0% p50=9.5000 p95=9.5000 max=9.500 calls_per_tick=1.00
PROFILE team_match zone=team.tick mean_ms=1.5400 share=114.6% p50=1.3000 p95=2.8610 max=12.000 calls_per_tick=1.00
PROFILE team_match zone=step mean_ms=1.3440 share=100.0% p50=1.2000 p95=2.1760 max=11.000 calls_per_tick=1.00
PROFILE team_match zone=view_state mean_ms=0.4000 share=29.8% p50=0.4000 p95=0.5000 max=1.000 calls_per_tick=1.00
PROFILE team_match zone=view.sort mean_ms=0.0500 share=3.7% p50=0.0500 p95=0.0600 max=0.100 calls_per_tick=1.00
PROFILE team_match zone=view.batch mean_ms=0.6700 share=49.9% p50=0.6700 p95=0.8000 max=1.500 calls_per_tick=1.00
PROFILE team_match_pump zone=step mean_ms=7.0000 share=100.0% p50=7.0000 p95=7.0000 max=7.000 calls_per_tick=1.00
PROFILE team_match_pump zone=team.tick mean_ms=7.5000 share=107.0% p50=7.5000 p95=7.5000 max=7.500 calls_per_tick=1.00
PROFILE COMPLETE 12
"""

HEADLESS_P95_OPEN = 0.707
LOCKSTEP_P99 = 0.07


def read_rows(path: Path) -> list[dict[str, str]]:
    with path.open(newline="") as handle:
        return list(csv.DictReader(handle))


def row(**kw: str) -> dict[str, str]:
    base = {c: "" for c in perf_record.COLUMNS}
    base.update(date="2026-11-09", label="L", machine="dev", run="1", method="P1", load="1.0")
    base.update(kw)
    return base


def mv(label: str, p95: str, **kw: str) -> dict[str, str]:
    return row(label=label, metric="movement_tick", scenario="open", p95_ms=p95, **kw)


def deck(label: str, p95: str, p99: str, **kw: str) -> dict[str, str]:
    return row(label=label, machine="deck-firefox", metric="frame_cpu", scenario="team", p95_ms=p95, p99_ms=p99, **kw)


class PerfChartTest(unittest.TestCase):
    def test_worst_over_runs(self) -> None:
        rows = [mv("a", v, run=str(i + 1)) for i, v in enumerate(["1.0", "1.1", "1.5"])]
        (point,) = perf_chart.series(rows, perf_chart.LINES[0])
        self.assertAlmostEqual(point.worst_pct, 82.4, delta=0.1)

    def summary(self, rows: list[dict[str, str]], prefix: str = "movement p95") -> str:
        return next(s for s in perf_chart.summary_lines(rows) if s.startswith(prefix))

    def test_summary_worst_vs_worst(self) -> None:
        rows = [
            mv("a", "1.00", date="2026-11-01", run="1"),
            mv("a", "0.50", date="2026-11-01", run="2"),
            mv("b", "1.10", date="2026-11-02"),
        ]
        text = self.summary(rows)
        self.assertIn("(b, 2026-11-02), 10% slower than a (worst vs worst); run-to-run spread up to 50%", text)
        self.assertNotIn("noise", text)

    def test_summary_unchanged(self) -> None:
        rows = [mv("a", "1.00", date="2026-11-01"), mv("b", "1.001", date="2026-11-02")]
        self.assertIn("unchanged vs a (worst vs worst)", self.summary(rows))

    def test_summary_rounding_never_hides_exceeded(self) -> None:
        text = self.summary([mv("a", "1.8135")])
        self.assertIn("99% of budget (a, 2026-11-09)", text)
        self.assertNotIn("exceeded", text)
        self.assertIn("100% of budget, exceeded (a, 2026-11-09)", self.summary([mv("a", "1.82")]))

    def test_summary_exceeded(self) -> None:
        self.assertIn("120% of budget, exceeded (a, 2026-11-09)", self.summary([mv("a", "2.184")]))

    def test_summary_without_previous(self) -> None:
        self.assertIn("no previous run", self.summary([mv("a", "1.0")]))

    def test_summary_epoch_change(self) -> None:
        rows = [mv("a", "1.0", date="2026-11-01", method="pre-P1"), mv("b", "1.0", date="2026-11-02")]
        self.assertIn("not comparable (method pre-P1 \u2192 P1)", self.summary(rows))

    def test_summary_skips_label_without_metric(self) -> None:
        gap = row(label="b", date="2026-11-02", metric="plumbing", scenario="horde:profile", mean_ms="0.5")
        rows = [mv("a", "1.00", date="2026-11-01"), gap, mv("c", "1.10", date="2026-11-03")]
        self.assertEqual(
            self.summary(rows),
            "movement p95: 60% of budget (c, 2026-11-03), 10% slower than a (worst vs worst); run-to-run spread up to 50%",
        )
        rows[0] = mv("a", "1.00", date="2026-11-01", method="pre-P1")
        self.assertIn("not comparable (method pre-P1 \u2192 P1)", self.summary(rows))

    def test_summary_noise_not_measured_and_busy(self) -> None:
        rows = [
            row(label="a", date="2026-11-01", metric="plumbing", scenario="horde:profile", mean_ms="0.91"),
            row(label="b", date="2026-11-02", metric="plumbing", scenario="horde:profile", mean_ms="0.91", load="3.1"),
        ]
        text = self.summary(rows, "plumbing, horde")
        self.assertIn("run-to-run spread not measured", text)
        self.assertTrue(text.endswith("busy host (load 3.1)"))

    def test_busy_only_from_rows_feeding_the_line(self) -> None:
        calm = mv("a", "1.0", load="1.0")
        busy_rendered = row(label="a", metric="frame_interval", scenario="open", p95_ms="3.0", load="4.0")
        rows = [calm, busy_rendered]
        self.assertNotIn("busy", self.summary(rows))
        self.assertNotIn("busy host", self.table_row(rows, "Unit movement"))
        self.assertIn("busy host (load 4.0)", self.summary(rows, "rendered tick-frame p95"))

    def test_table_shows_row_date(self) -> None:
        old = self.table_row([mv("a", "1.0", date="2026-10-01")], "Unit movement")
        self.assertTrue(old.endswith("| 2026-10-01 |"))
        self.assertIn("(a, 2026-10-01)", self.summary([mv("a", "1.0", date="2026-10-01")]))

    def make_docs(self, tmp: str, ledger: str, readme: str, data: list[dict[str, str]] | None = None) -> list[str]:
        d = Path(tmp)
        (d / "l.md").write_text(ledger)
        (d / "r.md").write_text(readme)
        with (d / "h.csv").open("w", newline="") as handle:
            w = csv.DictWriter(handle, perf_record.COLUMNS)
            w.writeheader()
            w.writerows(data or [mv("a", "1.0")])
        return [
            "--csv",
            str(d / "h.csv"),
            "--ledger",
            str(d / "l.md"),
            "--readme",
            str(d / "r.md"),
        ]

    def test_ledger_markers_required(self) -> None:
        for bad in (f"x\n{perf_chart.BEGIN}\n", f"{perf_chart.BEGIN}{perf_chart.BEGIN}{perf_chart.END}", ""):
            with self.assertRaises(ValueError):
                perf_chart.update_ledger(bad, "B")
        readme = f"{perf_chart.PT_BEGIN}\n{perf_chart.PT_END}\n"
        with tempfile.TemporaryDirectory() as tmp:
            args = self.make_docs(tmp, f"head\n{perf_chart.BEGIN}\n", readme)
            self.assertEqual(perf_chart.main(args), 1)
            self.assertEqual((Path(tmp) / "l.md").read_text(), f"head\n{perf_chart.BEGIN}\n")
            self.assertEqual((Path(tmp) / "r.md").read_text(), readme)

    def test_missing_readme_marker_leaves_ledger_untouched(self) -> None:
        good = f"{perf_chart.BEGIN}\n{perf_chart.END}\n"
        with tempfile.TemporaryDirectory() as tmp:
            args = self.make_docs(tmp, good, "no markers\n")
            self.assertEqual(perf_chart.main(args), 1)
            self.assertEqual((Path(tmp) / "l.md").read_text(), good)
            self.assertEqual((Path(tmp) / "r.md").read_text(), "no markers\n")

    def test_ledger_block_replaced_idempotent(self) -> None:
        text = f"top\n{perf_chart.BEGIN}\nold\n{perf_chart.END}\nbottom\n"
        once = perf_chart.update_ledger(text, "new")
        self.assertEqual(once, f"top\n{perf_chart.BEGIN}\nnew\n{perf_chart.END}\nbottom\n")
        self.assertEqual(perf_chart.update_ledger(once, "new"), once)

    def test_main_writes_both_blocks_idempotent(self) -> None:
        good = f"{perf_chart.BEGIN}\n{perf_chart.END}\n"
        readme = f"top\n{perf_chart.PT_BEGIN}\n{perf_chart.PT_END}\nbottom\n"
        with tempfile.TemporaryDirectory() as tmp:
            args = self.make_docs(tmp, good, readme)
            self.assertEqual(perf_chart.main(args), 0)
            ledger_text, readme_text = (Path(tmp) / "l.md").read_text(), (Path(tmp) / "r.md").read_text()
            self.assertIn("| Unit movement |", ledger_text)
            self.assertIn("Details:", ledger_text)
            self.assertIn("movement p95:", ledger_text)
            self.assertIn("Performance in milliseconds (generated).", readme_text)
            self.assertIn("| Unit movement |", readme_text)
            self.assertTrue(readme_text.startswith("top\n") and readme_text.endswith("bottom\n"))
            self.assertEqual(perf_chart.main(args), 0)
            self.assertEqual((Path(tmp) / "l.md").read_text(), ledger_text)
            self.assertEqual((Path(tmp) / "r.md").read_text(), readme_text)

    def table_row(self, rows: list[dict[str, str]], name: str) -> str:
        return next(
            r
            for r in perf_chart.status_table(rows).splitlines()
            if r.startswith(f"| {name} |") or r.startswith(f"| **{name}** |")
        )

    def test_table_headline_and_sort(self) -> None:
        rows = [mv("a", "1.0"), row(label="a", metric="combat_tick", scenario="contact", p95_ms="2.0")]
        lines = perf_chart.status_table(rows).splitlines()
        self.assertEqual(lines[0], "**1 of 2 areas over budget**")
        self.assertEqual(lines[2], "| Area | Status | Budget used | vs last run | As of |")
        self.assertTrue(lines[4].startswith("| **Combat, normal fights** |"))
        self.assertTrue(lines[5].startswith("| Unit movement |"))
        self.assertEqual(perf_chart.status_table([mv("a", "1.0")]).splitlines()[0], "**Nothing over budget**")
        self.assertIn(perf_chart.CAPTION, perf_chart.status_table(rows))

    def sim_table(self, rows: list[dict[str, str]]) -> list[str]:
        return self.section(perf_chart._readme_block(rows), perf_chart.SIM_HEAD)

    def section(self, block: str, head: str) -> list[str]:
        parts = block.split("\n\n")
        at = parts.index(head)
        return parts[at + 1].splitlines()

    def cells(self, table_row: str) -> list[str]:
        return [c.strip() for c in table_row.strip("|").split("|")]

    def test_readme_block_is_one_generated_page_in_ms(self) -> None:
        block = perf_chart._readme_block([mv("a", "0.707")])
        self.assertTrue(block.startswith("Performance in milliseconds (generated)."))
        self.assertTrue(block.endswith("Details: [performance ledger](docs/reference/performance.md)."))
        for banned in ("Budget used", "% of budget", "██████████"):
            self.assertNotIn(banned, block)

    def test_intro_never_calls_the_factor_measured_for_drawing(self) -> None:
        self.assertIn("measured for the simulation", perf_chart.INTRO)
        self.assertNotIn("the measured slowdown", perf_chart.INTRO)
        for term in ("p95", "p99", "mean", "noise"):
            self.assertIn(term, perf_chart.KEY)
        self.assertIn(perf_chart.KEY, perf_chart._readme_block([mv("a", "1.0")]))

    def test_budget_cards_show_both_budgets_and_proposals(self) -> None:
        cards = self.section(perf_chart._readme_block([mv("a", "1.0")]), perf_chart.CARDS_HEAD)
        text = "\n".join(cards)
        self.assertIn("33.33 ms", text)
        self.assertIn("16.67 ms", text)
        self.assertIn("under 15 to 20 ms", text)
        self.assertIn("under 12 ms", text)
        self.assertIn("proposal", text.lower())
        self.assertIn("not adopted", text.lower())
        adopted = self.cells(next(r for r in cards if r.startswith("| Adopted limit")))
        self.assertEqual(adopted[1], f"{perf_chart.SIM_P99.target_ms:g} ms")
        self.assertTrue(adopted[2].startswith(f"{perf_chart.DECK_P99.target_ms:g} ms"))
        self.assertEqual((adopted[1], adopted[2][:7]), ("20 ms", "33.3 ms"))
        self.assertIn(perf_chart.LONG_FRAME_NOTE, perf_chart._readme_block([mv("a", "1.0")]))

    def test_component_row_reads_ms_on_this_mac_and_on_target(self) -> None:
        sim = self.sim_table([mv("a", "0.707")])
        self.assertEqual(sim[0], perf_chart._header("Component"))
        self.assertEqual(
            self.cells(sim[2]),
            [
                "Unit movement",
                "0.71 ms",
                "3.88 ms \U0001f7e2",
                "10 ms (p95)",
                "█" * 4 + "░" * 6,
                "▄",
                "\U0001f195 first run",
                "2026-11-09",
            ],
        )

    def test_bar_fills_against_the_limit_its_colour_uses(self) -> None:
        rows = [
            mv("a", "0.91"),
            row(label="a", metric="lockstep_overhead", scenario="contact", p99_ms="0.9"),
        ]
        sim = self.sim_table(rows)
        over = self.cells(next(r for r in sim if "Online play overhead" in r))
        half = self.cells(next(r for r in sim if r.startswith("| Unit movement |")))
        self.assertEqual((over[2][-1], over[4]), ("\U0001f534", "█" * 10 + "▶"))
        self.assertEqual((half[2][-1], half[4]), ("\U0001f7e2", "█" * 5 + "░" * 5))

    def test_value_and_colour_agree_at_the_limit(self) -> None:
        def target(p95: str) -> str:
            return self.cells(self.sim_table([mv("a", p95)])[2])[2]

        self.assertEqual(target("1.8198"), "9.99 ms \U0001f7e1")
        self.assertEqual(target("1.82"), "10.00 ms \U0001f534")
        frame = self.section(perf_chart._readme_block([deck("d", "16.699", "1.0")]), perf_chart.FRAME_HEAD)
        p95 = self.cells(next(r for r in frame if "slowest" not in r and "Steam Deck" in r))
        self.assertEqual(p95[2], "16.69 ms \U0001f7e1 measured")

    def test_checked_rows_sort_by_share_of_limit(self) -> None:
        rows = [
            row(label="a", metric="combat_tick", scenario="contact", p99_ms="3.0"),
            mv("a", "1.70"),
            row(label="a", metric="lockstep_overhead", scenario="contact", p99_ms="0.7"),
        ]
        names = [self.cells(r)[0] for r in self.sim_table(rows)[2:]]
        self.assertEqual(names, ["**Online play overhead**", "Unit movement", "Combat, normal fights, slowest moments"])

    def test_sim_and_frame_rows_are_apart(self) -> None:
        rows = [
            mv("a", "0.707"),
            row(label="a", metric="tick_frame", scenario="open", p95_ms="2.4", method="tick-frame"),
            row(label="a", metric="tick_frame", scenario="ashfall", p95_ms="2.2", method="tick-frame"),
            deck("d", "30.88", "35.86"),
        ]
        block = perf_chart._readme_block(rows)
        sim, frame = "\n".join(self.sim_table(rows)), "\n".join(self.section(block, perf_chart.FRAME_HEAD))
        self.assertIn("Unit movement", sim)
        self.assertNotIn("Drawing the screen", sim)
        self.assertNotIn("Steam Deck", sim)
        self.assertIn("| Drawing the screen | 2.40 ms | not measured | 16.7 ms (p95) | \u2013 |", frame)
        self.assertIn("| Drawing the screen, big map (Ashfall) | 2.20 ms | not measured |", frame)
        self.assertNotIn("Unit movement", frame)

    def test_frame_table_comes_first_under_the_headline(self) -> None:
        parts = perf_chart._readme_block([deck("d", "30.88", "35.86"), mv("a", "1.0")]).split("\n\n")
        head = next(i for i, x in enumerate(parts) if x.startswith("**Checked against the limit"))
        self.assertEqual(parts[head + 1], perf_chart.FRAME_HEAD)
        self.assertLess(parts.index(perf_chart.FRAME_HEAD), parts.index(perf_chart.SIM_HEAD))

    def test_drawing_rows_get_no_verdict(self) -> None:
        rows = [row(label="a", metric="tick_frame", scenario="open", p95_ms="9.0", method="tick-frame")]
        block = perf_chart._readme_block(rows)
        drawing = next(r for r in self.section(block, perf_chart.FRAME_HEAD) if "Drawing" in r)
        for mark in ("\U0001f534", "\U0001f7e1", "\U0001f7e2", "**", "▶"):
            self.assertNotIn(mark, drawing)
        self.assertIn("**Checked against the limit, drawn frame and simulation tables: nothing over budget**", block)

    def test_deck_rows_are_measured_on_the_deck_not_scaled(self) -> None:
        rows = [deck("d", "30.88", "35.86")]
        frame = self.section(perf_chart._readme_block(rows), perf_chart.FRAME_HEAD)
        p95 = next(r for r in frame if "CPU time per frame**" in r and "slowest" not in r)
        cells = self.cells(p95)
        self.assertEqual(cells[1:5], ["\u2013", "30.88 ms \U0001f534 measured", "16.7 ms (p95)", "█" * 10 + "▶"])

    def test_deck_rows_feed_only_the_deck_lines(self) -> None:
        p95, p99 = (next(x for x in perf_chart.LINES if x.title == t) for t in ("deck frame p95", "deck frame p99"))
        rows = [deck("d", "30.88", "35.86"), mv("a", "1.0")]
        self.assertEqual([x.worst_pct for x in perf_chart.series(rows, p95)], [30.88 / 16.7 * 100])
        self.assertEqual([x.worst_pct for x in perf_chart.series(rows, p99)], [35.86 / 33.3 * 100])
        on_dev = row(label="x", metric="frame_cpu", scenario="team", p95_ms="1.0", p99_ms="1.0")
        self.assertEqual(perf_chart.series([on_dev], p95), [])
        on_deck = {**mv("d", "9.0"), "machine": perf_chart.DECK_FF}
        self.assertEqual(perf_chart.series([on_deck], perf_chart.LINES[0]), [])

    def test_answer_line_opens_the_block_from_the_deck_rows(self) -> None:
        rows = [deck("d", "30.88", "35.86", date=perf_chart.DECK_RATES.date), mv("a", "1.0")]
        block = perf_chart._readme_block(rows)
        rates, cpu = block.split("\n\n")[:2]
        answer = f"{rates} {cpu}"
        self.assertTrue(rates.startswith("**Does it run smoothly?**"))
        self.assertTrue(rates.endswith("so both pass."))
        for part in (
            "Steam Deck in Firefox",
            "58 frames per second",
            "0.62 long frames",
            "2026-11-22 build",
            "30.88 ms",
        ):
            self.assertIn(part, answer)
        self.assertIn(perf_chart.DECK_RATES.build, answer)
        self.assertTrue(
            cpu.startswith(
                "Its CPU work is still over both limits: in the worst run the slowest 1 in 20 frames needed "
                "30.88 ms or more (limit 16.7 ms), and the slowest 1 in 100 needed 35.86 ms or more (limit 33.3 ms)."
            )
        )
        self.assertNotIn("19 of 20", answer)
        self.assertIn(perf_chart.PLANNED_FIX, answer)
        self.assertIn("[lever 2](docs/reference/performance.md#decisions-and-proposals)", answer)
        later = perf_chart._readme_block([deck("d", "30.88", "35.86", date="2026-12-05")]).split("\n\n")[0]
        self.assertIn("2026-12-05", later)
        self.assertNotIn("58 frames per second", later)
        self.assertNotIn("Does it run smoothly", perf_chart._readme_block([mv("a", "1.0")]))

    def test_answer_line_judges_the_rates_against_the_ledger_goal(self) -> None:
        ledger = (Path(__file__).parent.parent / "docs/reference/performance.md").read_text(encoding="utf-8")
        goal = next(line for line in ledger.splitlines() if line.startswith("| Steam Deck frame goal"))
        self.assertIn(f"≥ {perf_chart.GOAL_FPS:g} frames per second, ≤ {perf_chart.GOAL_LONG_PER_S:g} long frame", goal)
        rows = [deck("d", "30.88", "35.86", date=perf_chart.DECK_RATES.date)]
        answer = perf_chart._readme_block(rows).split("\n\n")[0]
        self.assertIn(
            "goal asks for at least 57 frames per second and at most 1 long frame a second, so both pass", answer
        )
        inside = perf_chart._readme_block([deck("d", "10.0", "20.0", date=perf_chart.DECK_RATES.date)])
        self.assertIn("Its CPU work stays inside both limits: in the worst run", inside)
        self.assertTrue(inside.startswith("**Does it run smoothly?** Yes:"))
        one = perf_chart._readme_block([deck("d", "10.0", "35.86", date=perf_chart.DECK_RATES.date)])
        self.assertIn("Its CPU work is still over one limit: in the worst run", one)

    def test_ms_bar(self) -> None:
        self.assertEqual(perf_chart.BAR_CELLS, 10)
        self.assertEqual(perf_chart._ms_bar(0.0, 33.33), "░" * 10)
        self.assertEqual(perf_chart._ms_bar(0.1, 33.33), "█" + "░" * 9)
        self.assertEqual(perf_chart._ms_bar(16.665, 33.33), "█" * 5 + "░" * 5)
        self.assertEqual(perf_chart._ms_bar(33.33, 33.33), "█" * 10 + "▶")
        self.assertEqual(perf_chart._ms_bar(80.0, 33.33), "█" * 10 + "▶")

    def test_readme_headline_counts_checked_areas_over(self) -> None:
        rows = [
            mv("a", "2.73"),
            row(label="a", metric="combat_tick", scenario="contact", p95_ms="0.1"),
            row(label="a", metric="combat_tick", scenario="hordes300", p95_ms="9.0"),
            row(label="a", metric="tick_frame", scenario="open", p95_ms="9.0", method="tick-frame"),
        ]
        self.assertIn(
            "**Checked against the limit, drawn frame and simulation tables: 1 of 2 areas over budget** "
            "(the drawing rows have no on-target number yet and are not counted)",
            perf_chart._readme_block(rows),
        )
        self.assertIn("3 of 4 areas over budget** (", perf_chart._readme_block([*rows, deck("d", "30.88", "35.86")]))
        self.assertIn(
            "2 of 3 areas over budget, both Steam Deck rows** (",
            perf_chart._readme_block([mv("a", "0.1"), deck("d", "30.88", "35.86")]),
        )
        self.assertIn(
            "**Checked against the limit, drawn frame and simulation tables: nothing over budget** (",
            perf_chart._readme_block([mv("a", "0.1")]),
        )

    def test_trend_rows_follow_the_owner_rule(self) -> None:
        rows = [
            mv("a", "0.5"),
            row(label="a", metric="combat_tick", scenario="hordes300", p95_ms="2.9"),
            row(label="a", metric="plumbing", scenario="combat_hordes300:profile", mean_ms="1.93"),
        ]
        block = perf_chart._readme_block(rows)
        tracked = self.section(block, perf_chart.TREND_INTRO)
        self.assertEqual(tracked[0], "| Area | Latest on this Mac | Recent runs → | vs median of last 3 runs | As of |")
        self.assertEqual(
            [self.cells(r)[0] for r in tracked[2:]],
            ["Background upkeep, huge crowds (stress)", "Combat, huge battles (stress)"],
        )
        for r in tracked:
            for banned in ("\U0001f534", "\U0001f7e1", "\U0001f7e2", "%  of", "█▶", " ms (p"):
                self.assertNotIn(banned, r)
        self.assertNotIn("huge battles", "\n".join(self.sim_table(rows)))
        self.assertIn("a row gets a pass/fail colour only where a known route to green exists", perf_chart.TREND_INTRO)
        self.assertIn("Stress = far more units than a real match", perf_chart.TREND_INTRO)
        self.assertIn("stress tests and real 3v3 on this Mac", perf_chart.TREND_HEAD)

    def test_readme_names_a_busy_host_once_when_every_row_was_busy(self) -> None:
        busy = [
            mv("a", "1.0", load="3.0"),
            row(label="a", metric="combat_tick", scenario="contact", p95_ms="1.0", load="3.0"),
            row(label="a", metric="combat_tick", scenario="hordes300", p95_ms="2.9", load="3.0"),
        ]
        self.assertEqual(perf_chart._readme_block(busy).count("busy host"), 1)
        mixed = [busy[0], {**busy[1], "load": "1.0"}, busy[2]]
        self.assertGreater(perf_chart._readme_block(mixed).count("busy host"), 1)
        self.assertNotIn(perf_chart.BUSY_NOTE, perf_chart._readme_block(mixed))

    def test_readme_lists_what_is_not_measured(self) -> None:
        block = perf_chart._readme_block([mv("a", "1.0")])
        self.assertIn(perf_chart.UNMEASURED, block)
        self.assertIn("pathfinding", perf_chart.UNMEASURED)

    def test_ledger_keeps_every_verdict(self) -> None:
        rows = [
            mv("a", "2.73"),
            row(label="a", metric="combat_tick", scenario="hordes300", p95_ms="2.9"),
            row(label="a", metric="plumbing", scenario="combat_hordes300:profile", mean_ms="1.93"),
        ]
        block = perf_chart._ledger_block(rows)
        self.assertIn("| **Combat, huge battles** | \U0001f534 Over |", block)
        self.assertIn("combat stress p95: ", block)
        rows.append(row(label="a", metric="team_tick", scenario="team_match:profile", p95_ms="2.861"))
        self.assertIn(
            "| **3v3 match, bots and simulation (real 3v3)** | \U0001f534 Over |", perf_chart._ledger_block(rows)
        )

    def test_table_over_close_ok_rows(self) -> None:
        over = self.table_row([mv("a", "2.73")], "Unit movement")
        self.assertEqual(
            over,
            "| **Unit movement** | \U0001f534 Over | \u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u25b6 150% | \U0001f195 first run | 2026-11-09 |",
        )
        close = self.table_row([mv("a", "1.7")], "Unit movement")
        self.assertEqual(
            close,
            "| Unit movement | \U0001f7e1 Close | \u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2591 93% | \U0001f195 first run | 2026-11-09 |",
        )
        ok = self.table_row([mv("a", "1.13")], "Unit movement")
        self.assertEqual(
            ok,
            "| Unit movement | \U0001f7e2 OK | \u2588\u2588\u2588\u2588\u2588\u2588\u2591\u2591\u2591\u2591 62% | \U0001f195 first run | 2026-11-09 |",
        )

    def test_table_exceeded_never_shown_below_100(self) -> None:
        self.assertIn("\u25b6 100%", self.table_row([mv("a", "1.82")], "Unit movement"))
        self.assertIn("\u2591 99%", self.table_row([mv("a", "1.8135")], "Unit movement"))

    def test_table_85_boundary(self) -> None:
        self.assertIn("Close", self.table_row([mv("a", "1.547")], "Unit movement"))
        self.assertIn("OK", self.table_row([mv("a", "1.5")], "Unit movement"))

    def test_table_vs_last_run(self) -> None:
        def vs(prev: str, latest: str, **kw: str) -> str:
            rows = [mv("a", prev, date="2026-11-01", **kw), mv("b", latest, date="2026-11-02")]
            return self.table_row(rows, "Unit movement").split(" | ")[-2]

        self.assertEqual(vs("1.0", "1.08"), "\U0001f53a 8% worse")
        self.assertEqual(vs("1.0", "0.99"), "\U0001f53b 1% better")
        self.assertEqual(vs("1.0", "1.001"), "\u2796 same")
        self.assertEqual(vs("1.0", "1.0", method="pre-P1"), "\u26a0\ufe0f method changed")

    def test_area_prefers_tick_frame_within_a_label(self) -> None:
        rows = [
            row(label="lab", metric="tick_frame", scenario="open", p95_ms="2.9", method="tick-frame"),
            row(label="lab", metric="frame_interval", scenario="open", p95_ms="0.6", method="tick-frame"),
        ]
        line = next(x for x in perf_chart.LINES if x.name == "Drawing the screen")
        (point,) = perf_chart.series(rows, line)
        self.assertAlmostEqual(point.worst_pct, 2.9 / 3.04 * 100)

    def test_switch_to_tick_frame_reads_as_method_change(self) -> None:
        rows = [
            row(label="a", date="2026-11-01", metric="frame_interval", scenario="open", p95_ms="0.6", method="post-P1"),
            row(label="b", date="2026-11-02", metric="tick_frame", scenario="open", p95_ms="2.9", method="tick-frame"),
        ]
        table = perf_chart.status_table(rows)
        self.assertIn("method changed", next(x for x in table.splitlines() if "Drawing the screen" in x))

    def test_zero_previous_counts_as_new(self) -> None:
        rows = [mv("a", "0", date="2026-11-01"), mv("b", "1.0", date="2026-11-02")]
        self.assertIn("\U0001f195 first run", self.table_row(rows, "Unit movement"))
        self.assertIn("no previous run", next(x for x in perf_chart.summary_lines(rows)))

    def test_replaced_files_keep_mode(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            args = self.make_docs(
                tmp, f"{perf_chart.BEGIN}\n{perf_chart.END}\n", f"{perf_chart.PT_BEGIN}\n{perf_chart.PT_END}\n"
            )
            for name in ("l.md", "r.md"):
                (Path(tmp) / name).chmod(0o644)
            self.assertEqual(perf_chart.main(args), 0)
            for name in ("l.md", "r.md"):
                self.assertEqual((Path(tmp) / name).stat().st_mode & 0o777, 0o644)

    def test_failed_write_leaves_both_files(self) -> None:
        good, readme = f"{perf_chart.BEGIN}\n{perf_chart.END}\n", f"{perf_chart.PT_BEGIN}\n{perf_chart.PT_END}\n"
        with tempfile.TemporaryDirectory() as tmp:
            args = self.make_docs(tmp, good, readme)
            with mock.patch.object(perf_chart.os, "replace", side_effect=OSError("boom")), self.assertRaises(OSError):
                perf_chart.main(args)
            self.assertEqual((Path(tmp) / "l.md").read_text(), good)
            self.assertEqual((Path(tmp) / "r.md").read_text(), readme)
            self.assertEqual(sorted(p.name for p in Path(tmp).iterdir()), ["h.csv", "l.md", "r.md"])

    def test_table_busy_suffix(self) -> None:
        busy = self.table_row([mv("a", "1.0", load="3.1")], "Unit movement")
        self.assertTrue(busy.endswith("\U0001f195 first run (busy host) | 2026-11-09 |"))

    def pl(self, label: str, mean: float, **kw: str) -> dict[str, str]:
        return row(label=label, metric="plumbing", scenario="combat_hordes300:profile", mean_ms=str(mean), **kw)

    def trend_line(self, name: str = "Background upkeep, huge crowds (stress)") -> perf_chart.Line:
        return next(t for t in perf_chart.TRENDS if t.name == name)

    def trend(self, rows: list[dict[str, str]]) -> str | None:
        cells = perf_chart.trend_cells(rows, self.trend_line())
        return None if cells is None else cells[2]

    def vs(self, rows: list[dict[str, str]], line: perf_chart.Line) -> str | None:
        cells = perf_chart.trend_cells(rows, line)
        return None if cells is None else cells[2]

    def trend_all(self, rows: list[dict[str, str]]) -> tuple[str, str, str] | None:
        return perf_chart.trend_cells(rows, self.trend_line())

    def test_trend_against_median_of_last_three(self) -> None:
        rows = [
            self.pl("a", 0.5, date="2026-11-01"),
            self.pl("b", 1.3, date="2026-11-02"),
            self.pl("c", 1.0, date="2026-11-03"),
            self.pl("d", 1.1, date="2026-11-04"),
            self.pl("e", 1.21, date="2026-11-05"),
        ]
        self.assertEqual(self.trend(rows), "\U0001f53a 10% slower")

    def test_trend_skips_other_methods(self) -> None:
        rows = [
            self.pl("b", 1.0, date="2026-11-02"),
            self.pl("c", 9.0, date="2026-11-03", method="pre-P1"),
            self.pl("d", 1.1, date="2026-11-04"),
            self.pl("e", 1.21, date="2026-11-05"),
        ]
        self.assertEqual(self.trend(rows), "\U0001f53a 21% slower")

    def test_trend_inside_noise_reads_same(self) -> None:
        line = self.trend_line("Combat, huge battles (stress)")

        def combat(label: str, p95: str, date: str) -> dict[str, str]:
            return row(label=label, date=date, metric="combat_tick", scenario="hordes300", p95_ms=p95)

        base = [combat("a", "2.90", "2026-11-01"), combat("b", "2.90", "2026-11-02"), combat("c", "2.90", "2026-11-03")]
        self.assertEqual(
            self.vs([*base, combat("d", "3.90", "2026-11-04")], line), "\u2796 same, +34% (noise \u00b141%)"
        )
        self.assertEqual(
            perf_chart.trend_cells([*base, combat("d", "4.21", "2026-11-04")], line),
            ("p95 4.21 ms", "\u2584\u2584\u2584\u2588", "\U0001f53a 45% slower"),
        )

    def test_trend_without_noise_rounds_to_same(self) -> None:
        first = self.pl("a", 1.0, date="2026-11-01")
        same = self.trend([first, self.pl("b", 1.004, date="2026-11-02")])
        self.assertIsNotNone(same)
        assert same is not None
        self.assertEqual(same, "\u2796 same")
        self.assertEqual(self.trend([first, self.pl("b", 0.98, date="2026-11-02")]), "\U0001f53b 2% faster")

    def test_trend_first_runs(self) -> None:
        self.assertEqual(self.trend_all([self.pl("a", 1.0)]), ("mean 1.00 ms", "\u2584", "\U0001f195 first run"))
        rows = [self.pl("a", 5.0, date="2026-11-01", method="pre-P1"), self.pl("b", 1.0, date="2026-11-02")]
        self.assertEqual(self.trend_all(rows), ("mean 1.00 ms", "\u2584", "\u26a0\ufe0f method changed"))
        self.assertIsNone(self.trend([]))

    def test_trend_cells_never_mention_budget_or_limit(self) -> None:
        runs = [
            [self.pl("a", 1.0, date="2026-11-01"), self.pl("b", 1.21, date="2026-11-02")],
            [self.pl("a", 1.0, date="2026-11-01"), self.pl("b", 1.004, date="2026-11-02")],
            [self.pl("a", 1.0)],
            [self.pl("a", 5.0, method="pre-P1", date="2026-11-01"), self.pl("b", 1.0, date="2026-11-02")],
        ]
        for rows in runs:
            cells = self.trend_all(rows)
            assert cells is not None
            for cell in cells:
                self.assertNotRegex(cell.lower(), r"budget|limit|% of")
        busy_runs = [
            [self.pl("a", 1.0, load="3.1")],
            [self.pl("a", 5.0, method="pre-P1", date="2026-11-01"), self.pl("b", 1.0, load="3.1")],
            [self.pl("a", 1.0, date="2026-11-01"), self.pl("b", 1.004, load="3.1")],
            [self.pl("a", 1.0, date="2026-11-01"), self.pl("b", 1.21, load="3.1")],
        ]
        for rows in busy_runs:
            busy = self.trend(rows)
            assert busy is not None
            self.assertTrue(busy.endswith(" (busy host)"), busy)
        self.assertEqual(self.trend([self.pl("a", 1.0)]), "\U0001f195 first run")

    def test_trend_sparkline(self) -> None:
        def spark(values: list[float], methods: dict[int, str] | None = None) -> str:
            rows = [
                self.pl(str(i), v, date=f"2026-11-{i + 1:02d}", method=(methods or {}).get(i, "P1"))
                for i, v in enumerate(values)
            ]
            cells = self.trend_all(rows)
            assert cells is not None
            return cells[1]

        rising = spark([1.0, 2.0, 3.0, 4.0])
        self.assertEqual(rising[0], "\u2581")
        self.assertEqual(rising[-1], "\u2588")
        self.assertEqual(list(rising), sorted(rising))
        self.assertEqual(spark([1.0, 1.0, 1.0]), "\u2584\u2584\u2584")
        self.assertEqual(spark([9.0, 1.0, 2.0], {0: "pre-P1"}), "\u2584\u2588")
        self.assertEqual(spark([100.0, 101.0, 99.0]), "\u2584\u2584\u2584")
        self.assertEqual(spark([100.0, 103.0, 97.0]), "\u2584\u2585\u2583")
        self.assertEqual(len(spark([float(i + 1) for i in range(12)])), 8)

    def test_trend_zero_baseline_is_first_run(self) -> None:
        rows = [self.pl("a", 0.0, date="2026-11-01"), self.pl("b", 1.0, date="2026-11-02")]
        self.assertEqual(self.trend(rows), "\U0001f195 first run")

    def test_trend_at_exactly_the_noise_limit_reads_same(self) -> None:
        line = self.trend_line("Combat, huge battles (stress)")

        def combat(label: str, p95: str, date: str) -> dict[str, str]:
            return row(label=label, date=date, metric="combat_tick", scenario="hordes300", p95_ms=p95)

        base = combat("a", "2.00", "2026-11-01")
        # 2.814 / 2.00 is exactly +40.7 %, the combat stress NOISE_PCT, in floating point too.
        self.assertEqual(
            self.vs([base, combat("b", "2.814", "2026-11-02")], line), "\u2796 same, +41% (noise \u00b141%)"
        )
        self.assertEqual(self.vs([base, combat("b", "2.815", "2026-11-02")], line), "\U0001f53a 41% slower")
        self.assertEqual(self.vs([base, combat("b", "1.185", "2026-11-02")], line), "\U0001f53b 41% faster")

    def team_rows(self) -> list[dict[str, str]]:
        team, pump = "team_match:profile", "team_match_pump:profile"
        return [
            row(label="a", metric="step", scenario=team, p95_ms="2.176", mean_ms="1.344"),
            row(label="a", metric="team_tick", scenario=team, p95_ms="2.861", mean_ms="1.54"),
            row(label="a", metric="plumbing", scenario=team, mean_ms="1.12"),
            row(label="a", metric="step", scenario=pump, p95_ms="7.0", mean_ms="7.0"),
            row(label="a", metric="team_tick", scenario=pump, p95_ms="7.5", mean_ms="7.5"),
            row(label="a", metric="plumbing", scenario=pump, mean_ms="6.0"),
        ]

    def goal_trend(self, title: str) -> str | None:
        cells = perf_chart.trend_cells(self.team_rows(), next(g for g in perf_chart.GOAL if g.title == title))
        return None if cells is None else cells[0]

    def test_goal_sim_line_reads_team_match_step(self) -> None:
        self.assertEqual(self.goal_trend("3v3 sim p95"), "p95 2.18 ms")

    def test_goal_bots_line_reads_team_match_team_tick(self) -> None:
        self.assertEqual(self.goal_trend("3v3 bots + sim p95"), "p95 2.86 ms")

    def test_goal_upkeep_line_reads_team_match_plumbing_mean(self) -> None:
        self.assertEqual(self.goal_trend("3v3 upkeep"), "mean 1.12 ms")

    def test_other_machines_never_feed_the_trend(self) -> None:
        rows = [self.pl("a", 1.0, date="2026-11-01"), self.pl("b", 5.0, date="2026-11-02", machine="deck")]
        self.assertEqual(len(perf_chart.series(rows, self.trend_line())), 1)
        self.assertEqual(self.trend_all(rows), ("mean 1.00 ms", "\u2584", "\U0001f195 first run"))

    def test_goal_lines_judged_against_their_limits(self) -> None:
        rows = [row(label="a", metric="team_tick", scenario="team_match:profile", p95_ms="2.861")]
        self.assertTrue(any(s.startswith("3v3 bots + sim p95: 157% of budget") for s in perf_chart.summary_lines(rows)))
        goal = {g.title: g for g in perf_chart.GOAL}
        self.assertEqual(goal["3v3 bots + sim p95"].budget, perf_chart.SIM_P95)
        self.assertEqual(goal["3v3 sim p95"].budget, perf_chart.SIM_P95)
        self.assertEqual(goal["3v3 upkeep"].budget, perf_chart.PLUMBING)

    def test_limits_unchanged(self) -> None:
        self.assertEqual(perf_chart.SIM_P95, perf_chart.Budget(10.0, 1.82, "p95"))
        self.assertEqual(perf_chart.SIM_P99, perf_chart.Budget(20.0, 3.64, "p99"))
        self.assertEqual(perf_chart.PLUMBING, perf_chart.Budget(5.0, 0.91, "mean"))
        self.assertEqual(perf_chart.FRAME, perf_chart.Budget(16.7, 3.04, "p95"))
        self.assertEqual(perf_chart.LOCKSTEP, perf_chart.Budget(3.3, 0.6, "p99"))
        self.assertEqual(
            perf_chart.NOISE_PCT,
            {
                "movement p95": 50.3,
                "movement p99": 50.3,
                "combat gated p95": 57.5,
                "combat gated p99": 57.5,
                "combat stress p95": 40.7,
            },
        )
        self.assertEqual(perf_chart.BUSY_LOAD, 2.5)
        self.assertEqual(perf_chart.CLOSE_PCT, 85)


class PerfRecordTest(unittest.TestCase):
    def setUp(self) -> None:
        self._dir = tempfile.TemporaryDirectory()
        self.addCleanup(self._dir.cleanup)
        self.dir = Path(self._dir.name)
        self.csv = self.dir / "history.csv"

    def write_log(self, name: str, text: str) -> Path:
        path = self.dir / name
        path.write_text(text)
        return path

    def record(self, log: Path, *extra: str) -> int:
        return perf_record.main([str(log), "--label", "T", "--csv", str(self.csv), *extra])

    def test_parse_headless_log(self) -> None:
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(HEADLESS_LOG)}
        self.assertEqual(s["movement_tick", "open"].p95_ms, HEADLESS_P95_OPEN)
        self.assertEqual(s["lockstep_overhead", "contact"].p99_ms, LOCKSTEP_P99)
        self.assertIn(("combat_tick", "dense"), s)
        self.assertNotIn(("combat_tick", "TRANSPORTS"), s)
        self.assertNotIn(("combat_tick", "HORDES300"), s)

    def test_profiled_rendered_rows_suffixed(self) -> None:
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(RENDERED_PROFILE_LOG)}
        self.assertIn(("frame_interval", "ashfall:profile"), s)
        self.assertIn(("tick_frame", "ashfall:profile"), s)
        self.assertNotIn(("tick_frame", "ashfall"), s)
        self.assertAlmostEqual(s["plumbing", "ashfall:profile"].mean_ms or 0, 0.7354 + 0.0830 + 0.0525)
        self.assertIsNone(s["plumbing", "ashfall:profile"].p95_ms)
        self.assertEqual(s["step", "ashfall:profile"].mean_ms, 0.4936)
        self.assertEqual(s["draw", "ashfall:profile"].mean_ms, 1.1166)  # not draw.units 1.0411

    def test_headless_profile_records_handoff_sum(self) -> None:
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(HANDOFF_PROFILE_LOG)}
        self.assertEqual(set(s), {("plumbing", "movement_open:profile")})
        self.assertAlmostEqual(s["plumbing", "movement_open:profile"].mean_ms or 0, 0.3022 + 0.0550 + 0.9335)

    def test_team_match_profile_records_sim_rows(self) -> None:
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(TEAM_PROFILE_LOG)}
        self.assertIn(("step", "team_match:profile"), s)
        self.assertEqual(s["step", "team_match:profile"].p95_ms, 2.176)
        self.assertEqual(s["step", "team_match:profile"].mean_ms, 1.344)
        self.assertIsNone(s["step", "team_match:profile"].p99_ms)
        self.assertEqual(s["team_tick", "team_match:profile"].p95_ms, 2.861)
        self.assertEqual(s["team_tick", "team_match:profile"].mean_ms, 1.54)
        self.assertNotIn(("step", "team_match_pump:profile"), s)
        self.assertNotIn(("team_tick", "team_match_pump:profile"), s)
        self.assertAlmostEqual(s["plumbing", "team_match:profile"].mean_ms or 0, 0.4 + 0.05 + 0.67)

    def test_team_rows_need_the_profile_marker(self) -> None:
        lines = [x for x in TEAM_PROFILE_LOG.splitlines() if "zone=view" not in x and "COMPLETE" not in x]
        log = "\n".join(lines) + "\n"
        with self.assertRaisesRegex(ValueError, "missing marker: PROFILE COMPLETE 12"):
            perf_record.parse_log(log)

    def test_renamed_team_zone_refused(self) -> None:
        log = TEAM_PROFILE_LOG.replace("team_match zone=team.tick", "team_match zone=bots.tick")
        with self.assertRaisesRegex(ValueError, "missing team_match zones: team_tick"):
            perf_record.parse_log(log)

    def test_team_step_without_p95_refused(self) -> None:
        log = TEAM_PROFILE_LOG.replace("p50=1.2000 p95=2.1760 ", "p50=1.2000 ")
        self.assertNotEqual(log, TEAM_PROFILE_LOG)
        with self.assertRaisesRegex(ValueError, "missing team_match zones: step"):
            perf_record.parse_log(log)

    def test_team_rows_written_with_p95_and_mean(self) -> None:
        self.assertEqual(self.record(self.write_log("t.log", TEAM_PROFILE_LOG), "--method", "P1"), 0)
        rows = [r for r in read_rows(self.csv) if r["metric"] == "team_tick"]
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["scenario"], "team_match:profile")
        self.assertEqual(rows[0]["p95_ms"], "2.861")
        self.assertEqual(rows[0]["mean_ms"], "1.54")
        self.assertEqual(rows[0]["p99_ms"], "")

    def test_rendered_profile_with_view_state_zones(self) -> None:
        log = RENDERED_PROFILE_LOG.replace("zone=snapshot", "zone=view_state").replace(
            "zone=view.copy", "zone=view.batch"
        )
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(log)}
        self.assertAlmostEqual(s["plumbing", "ashfall:profile"].mean_ms or 0, 0.7354 + 0.0830 + 0.0525)

    def test_handoff_rows_feed_the_plumbing_lines(self) -> None:
        moving, crowds = (
            next(x for x in perf_chart.LINES if x.title == n) for n in ("plumbing, movement layouts", "plumbing, horde")
        )
        self.assertTrue({"movement_open:profile", "movement_dense:profile"} <= set(moving.scenarios))
        self.assertTrue({"combat_hordes300:profile", "large_196:profile"} <= set(crowds.scenarios))

    def test_unprofiled_rendered_rows_plain(self) -> None:
        lines = [x for x in RENDERED_PROFILE_LOG.splitlines() if not x.startswith("PROFILE")]
        s = {(x.metric, x.scenario) for x in perf_record.parse_log("\n".join(lines))}
        self.assertEqual(s, {("frame_interval", "ashfall"), ("tick_frame", "ashfall")})

    def test_rendered_sample_records_tick_frame(self) -> None:
        line = (
            'RENDERED SAMPLE open wall_seconds=60.0 physics_ticks=1800 tick_ms={"max":4.0,"n":1800,"p50":1.0,'
            '"p95":2.9,"p99":3.5} frame_interval_ms={"max":9.0,"n":6000,"p50":0.3,"p95":0.6,"p99":1.2}\n'
        )
        log = line + "RENDERED BENCHMARK PASSED 4\n"
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(log)}
        self.assertEqual(s["tick_frame", "open"], perf_record.Sample("tick_frame", "open", 2.9, 3.5, None))
        self.assertEqual(s["frame_interval", "open"].p95_ms, 0.6)

    def test_hud_rows_need_their_own_size_marker(self) -> None:
        line = (
            'RENDERED SAMPLE hud_select_2560x1080 wall_seconds=60.0 physics_ticks=1800 tick_ms={"max":4.0,"n":1800,'
            '"p50":1.0,"p95":2.9,"p99":3.5} frame_interval_ms={"max":9.0,"n":6000,"p50":0.3,"p95":0.6,"p99":1.2}\n'
        )
        s = {(x.metric, x.scenario): x for x in perf_record.parse_log(line + "RENDERED HUD PASSED 2560x1080\n")}
        self.assertEqual(s["tick_frame", "hud_select_2560x1080"].p95_ms, 2.9)
        self.assertEqual(s["frame_interval", "hud_select_2560x1080"].p95_ms, 0.6)
        with self.assertRaisesRegex(ValueError, "missing marker"):
            perf_record.parse_log(line + "RENDERED HUD PASSED 1280x720\n")
        with self.assertRaisesRegex(ValueError, "missing marker"):
            perf_record.parse_log(line + "RENDERED BENCHMARK PASSED 4\n")
        with self.assertRaisesRegex(ValueError, "calibration"):
            perf_record.parse_log(line + "RENDERED HUD CALIBRATION 2560x1080\n")

    def test_hud_and_standard_rows_in_one_log_need_both_markers(self) -> None:
        std = RENDERED_PROFILE_LOG
        hud = (
            'RENDERED SAMPLE hud_select_1280x720 wall_seconds=60.0 physics_ticks=1800 tick_ms={"max":4.0,"n":1800,'
            '"p50":1.0,"p95":2.9,"p99":3.5} frame_interval_ms={"max":9.0,"n":6000,"p50":0.3,"p95":0.6,"p99":1.2}\n'
        )
        with self.assertRaisesRegex(ValueError, "RENDERED HUD PASSED 1280x720"):
            perf_record.parse_log(std + hud)
        s = {x.scenario for x in perf_record.parse_log(std + hud + "RENDERED HUD PASSED 1280x720\n")}
        self.assertIn("hud_select_1280x720", s)

    def test_tick_frame_rows_get_their_own_method(self) -> None:
        log = RENDERED_PROFILE_LOG
        self.assertEqual(self.record(self.write_log("h.log", HEADLESS_LOG), "--method", "P1"), 0)
        self.assertEqual(self.record(self.write_log("a.log", log)), 0)
        by_metric = {r["metric"]: r["method"] for r in read_rows(self.csv)}
        self.assertEqual(by_metric["tick_frame"], "tick-frame")
        self.assertEqual({by_metric["frame_interval"], by_metric["plumbing"]}, {"P1"})
        self.assertEqual(self.record(self.write_log("b.log", log.replace("1.868", "1.9"))), 0)
        self.assertEqual({r["method"] for r in read_rows(self.csv) if r["metric"] != "tick_frame"}, {"P1"})

    def test_explicit_method_also_marks_tick_frame_rows(self) -> None:
        log = RENDERED_PROFILE_LOG
        self.assertEqual(self.record(self.write_log("a.log", log), "--method", "P9"), 0)
        self.assertEqual(self.record(self.write_log("b.log", log.replace("1.868", "1.9"))), 0)
        self.assertEqual({r["method"] for r in read_rows(self.csv)}, {"P9"})

    def test_current_main_log_lines_parse(self) -> None:
        extra = (
            "WORST TICK tests open ms=3.443 tick=412\n"
            "OVER BUDGET dense p95=2.000 p99=3.000 budget=1.82/3.64\n"
            "BUDGET EXCEEDED dense (regression ceilings held)\n"
        )
        lines = HEADLESS_LOG.splitlines(keepends=True)
        log = "".join(lines[:2]) + extra + "".join(lines[2:])
        s = {(x.metric, x.scenario) for x in perf_record.parse_log(log)}
        self.assertEqual(s, {x[:2] for x in perf_record.parse_log(HEADLESS_LOG)})

    def test_incomplete_log_refused(self) -> None:
        truncated = HEADLESS_LOG.replace("COMBAT BENCHMARK PASSED 10\n", "")
        with self.assertRaisesRegex(ValueError, "COMBAT BENCHMARK PASSED 10"):
            perf_record.parse_log(truncated)
        with self.assertRaisesRegex(ValueError, "ERROR: x"):
            perf_record.parse_log(HEADLESS_LOG + "ERROR: x\n")
        self.assertEqual(self.record(self.write_log("t.log", truncated), "--method", "P1"), 1)
        self.assertFalse(self.csv.exists())
        godot = HEADLESS_LOG + "SCRIPT ERROR: Parse Error: y\n"
        with self.assertRaisesRegex(ValueError, "SCRIPT ERROR: Parse Error: y"):
            perf_record.parse_log(godot)
        self.assertEqual(self.record(self.write_log("g.log", godot), "--method", "P1"), 1)
        self.assertFalse(self.csv.exists())

    def test_record_appends_with_load_and_run(self) -> None:
        other = HEADLESS_LOG.replace("0.707", "0.708")
        self.assertEqual(self.record(self.write_log("a.log", HEADLESS_LOG), "--method", "P1"), 0)
        self.assertEqual(self.record(self.write_log("b.log", other)), 0)
        rows = read_rows(self.csv)
        self.assertEqual(sorted({r["run"] for r in rows}), ["1", "2"])
        self.assertEqual(rows[0]["date"], perf_record.today())
        self.assertEqual(list(rows[0]), list(perf_record.COLUMNS))
        float(rows[0]["load"])
        self.assertTrue(rows[0]["commit"])
        self.assertTrue(rows[0]["source"].startswith("log sha256:"))
        self.assertEqual({r["method"] for r in rows}, {"P1"})

    def test_duplicate_log_refused(self) -> None:
        log = self.write_log("a.log", HEADLESS_LOG)
        self.assertEqual(self.record(log, "--method", "P1"), 0)
        count = len(read_rows(self.csv))
        self.assertEqual(self.record(log), 1)
        self.assertEqual(len(read_rows(self.csv)), count)

    def test_method_defaults_to_last_row(self) -> None:
        self.assertEqual(self.record(self.write_log("a.log", HEADLESS_LOG)), 1)
        self.assertFalse(self.csv.exists())
        self.assertEqual(self.record(self.write_log("b.log", HEADLESS_LOG), "--method", "P1"), 0)
        self.assertEqual(self.record(self.write_log("c.log", HEADLESS_LOG.replace("0.707", "0.7"))), 0)
        self.assertEqual({r["method"] for r in read_rows(self.csv)}, {"P1"})

    def test_next_run_is_per_label_and_machine(self) -> None:
        rows = [{"label": "T", "machine": "dev", "run": "2"}, {"label": "U", "machine": "dev", "run": "5"}]
        self.assertEqual(perf_record.next_run(rows, "T", "dev"), 3)
        self.assertEqual(perf_record.next_run(rows, "T", "deck"), 1)


def _git(path: Path, *args: str) -> None:
    env = {
        **os.environ,
        "GIT_AUTHOR_NAME": "t",
        "GIT_AUTHOR_EMAIL": "t@t",
        "GIT_COMMITTER_NAME": "t",
        "GIT_COMMITTER_EMAIL": "t@t",
    }
    subprocess.run(["git", *args], cwd=path, env=env, capture_output=True, check=True)


def _git_repo(path: Path) -> None:
    _git(path, "init", "-q", "-b", "main")
    _git(path, "add", ".")
    _git(path, "commit", "-qm", "init")


class AutoRecordTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.repo = Path(tmp.name)
        self.csv = self.repo / "docs" / "reference" / "perf-history.csv"
        self.csv.parent.mkdir(parents=True)
        with self.csv.open("w", newline="") as handle:
            writer = csv.DictWriter(handle, perf_record.COLUMNS, lineterminator="\n")
            writer.writeheader()
            writer.writerow(row(label="seed", metric="movement_tick", scenario="open", p95_ms="1.0", source="seed"))
        (self.repo / "README.md").write_text("r")
        (self.repo / "docs" / "reference" / "performance.md").write_text("p")
        (self.repo / "game").mkdir()
        (self.repo / "game" / "x").write_text("x")
        self.log = self.repo.parent / f"{self.repo.name}.log"
        self.log.write_text(HEADLESS_LOG)
        self.addCleanup(self.log.unlink)
        _git_repo(self.repo)
        other = tempfile.TemporaryDirectory()
        self.addCleanup(other.cleanup)
        cwd = os.getcwd()
        os.chdir(other.name)
        self.addCleanup(os.chdir, cwd)
        patch = mock.patch.object(perf_record, "REPO", self.repo)
        patch.start()
        self.addCleanup(patch.stop)

    def auto(self, *extra: str) -> tuple[int, str]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = perf_record.main([str(self.log), "--auto", "--csv", str(self.csv), *extra])
        return code, out.getvalue()

    def labels(self) -> set[str]:
        return {r["label"] for r in read_rows(self.csv)}

    def test_records_on_clean_main_with_auto_label(self) -> None:
        self.assertEqual(self.auto()[0], 0)
        self.assertEqual(len([x for x in self.labels() if x.startswith("auto ")]), 1)

    def test_label_is_last_commit_touching_the_benchmark(self) -> None:
        def commit(rel: str) -> str:
            (self.repo / rel).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / rel).write_text(rel + "1")
            env = {
                **os.environ,
                "GIT_AUTHOR_NAME": "t",
                "GIT_AUTHOR_EMAIL": "t@t",
                "GIT_COMMITTER_NAME": "t",
                "GIT_COMMITTER_EMAIL": "t@t",
            }
            subprocess.run(["git", "add", "."], cwd=self.repo, env=env, check=True)
            subprocess.run(["git", "commit", "-qm", rel], cwd=self.repo, env=env, check=True)
            return perf_record._git("rev-parse", "--short", "HEAD")

        init = perf_record._git("rev-parse", "--short", "HEAD")
        commit("README.md")
        commit("docs/a.md")
        self.assertEqual(self.auto()[0], 0)
        self.assertIn(f"auto {init}", self.labels())
        subprocess.run(["git", "checkout", "-q", "--", "."], cwd=self.repo, check=True)
        game = commit("game/x")
        self.assertEqual(self.auto()[0], 0)
        self.assertIn(f"auto {game}", self.labels())

    def test_skips_off_main(self) -> None:
        subprocess.run(["git", "checkout", "-qb", "spike-x"], cwd=self.repo, check=True)
        code, out = self.auto()
        self.assertEqual((code, out), (0, "perf: not recording (branch spike-x, tree clean)\n"))
        self.assertEqual(self.labels(), {"seed"})

    def test_skips_detached_head(self) -> None:
        subprocess.run(["git", "checkout", "-q", "--detach"], cwd=self.repo, check=True)
        code, out = self.auto()
        self.assertEqual((code, out), (0, "perf: not recording (branch HEAD, tree clean)\n"))
        self.assertEqual(self.labels(), {"seed"})

    def test_skips_dirty_main(self) -> None:
        (self.repo / "stray.txt").write_text("x")
        code, out = self.auto()
        self.assertEqual((code, out), (0, "perf: not recording (branch main, tree dirty)\n"))
        self.assertEqual(self.labels(), {"seed"})

    def test_generated_files_do_not_make_tree_dirty(self) -> None:
        (self.repo / "README.md").write_text("changed")
        (self.repo / "docs" / "reference" / "performance.md").write_text("changed")
        self.assertEqual(self.auto()[0], 0)
        self.assertEqual(len(self.labels()), 2)

    def test_label_forces_record_off_main(self) -> None:
        subprocess.run(["git", "checkout", "-qb", "spike-x"], cwd=self.repo, check=True)
        self.assertEqual(self.auto("--label", "M9 gate")[0], 0)
        self.assertIn("M9 gate", self.labels())

    def test_label_or_auto_required(self) -> None:
        with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
            perf_record.main([str(self.log), "--csv", str(self.csv)])

    def test_real_error_exits_one(self) -> None:
        self.assertEqual(self.auto("--label", "dup")[0], 0)
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(self.auto("--label", "dup")[0], 1)


STUB_GODOT = """#!/bin/sh
case "$*" in
*--import*)
	case "$*" in
	*"$STUB_REPO/game"*) ;;
	*)
		[ -z "${STUB_REF_IMPORT_FAIL:-}" ] || exit 1
		[ -z "${STUB_REF_IMPORT_ERROR:-}" ] || echo "ERROR: stub import"
		;;
	esac
	;;
*run_movement*) cat "$STUB_DIR/movement.out" ;;
*run_combat*)
	case "$*" in
	*"$STUB_REPO/game"*)
		[ -z "${STUB_BRANCH_ERROR:-}" ] || echo "ERROR: stub"
		cat "$STUB_DIR/combat.out"
		[ -z "${STUB_BRANCH_EXIT:-}" ] || exit 1
		;;
	*)
		cat "$STUB_DIR/${STUB_REF:-combat}.out"
		[ -z "${STUB_REF_EXIT:-}" ] || exit 1
		;;
	esac
	;;
*run_lockstep*) cat "$STUB_DIR/lockstep.out" ;;
*run_profile*) cat "$STUB_DIR/profile.out" ;;
esac
exit 0
"""


def _stub_outputs() -> dict[str, str]:
    head, rest = HEADLESS_LOG.split("COMBAT open", 1)
    combat, lock = ("COMBAT open" + rest).split("LOCKSTEP overhead_ms", 1)
    combat += "COMBAT STRESS PASS open x\nCOMBAT STRESS PASS dense x\n"
    return {
        "movement": head + "BUDGET PASS a\nBUDGET PASS b\n" + "WORST TICK movement open ms=1.000 tick=1\n" * 2,
        "combat": combat + "COMBAT BUDGET PASS x\n" * 7 + "WORST TICK combat open ms=1.000 tick=1\n" * 10,
        "ref_slow": combat.replace('"p95":1.866', '"p95":1.777', 1)
        + "COMBAT BUDGET PASS x\n" * 7
        + "WORST TICK combat open ms=1.000 tick=1\n" * 10,
        "lockstep": "LOCKSTEP overhead_ms"
        + lock
        + "LOCKSTEP BUDGET PASS y\n"
        + "WORST TICK lockstep contact ms=1.000 tick=1\n",
        "profile": HANDOFF_PROFILE_LOG,
    }


class RunBenchmarkTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.repo = Path(tmp.name) / "repo"
        tools = Path(__file__).parent
        (self.repo / "tools").mkdir(parents=True)
        (self.repo / "game").mkdir()
        (self.repo / "game" / ".keep").write_text("")
        for name in ("run_benchmark.sh", "run_bench_pairs.sh", "perf_pairs.py", "perf_record.py", "perf_chart.py"):
            shutil.copy(tools / name, self.repo / "tools" / name)
        ref = self.repo / "docs" / "reference"
        ref.mkdir(parents=True)
        # Fixtures, not the real files: an edit to README or the ledger must never fail CI.
        (ref / "performance.md").write_text(f"# Ledger\n\n{perf_chart.BEGIN}\n{perf_chart.END}\n\nProse.\n")
        (self.repo / "README.md").write_text(f"# Readme\n\n{perf_chart.PT_BEGIN}\n{perf_chart.PT_END}\n")
        self.csv = ref / "perf-history.csv"
        with self.csv.open("w", newline="") as handle:
            writer = csv.DictWriter(handle, perf_record.COLUMNS, lineterminator="\n")
            writer.writeheader()
            writer.writerow(row(label="seed", metric="movement_tick", scenario="open", p95_ms="1.0", source="seed"))
        self.stub = Path(tmp.name) / "stub"
        self.stub.mkdir()
        for name, text in _stub_outputs().items():
            (self.stub / f"{name}.out").write_text(text)
        godot = self.stub / "godot"
        godot.write_text(STUB_GODOT)
        godot.chmod(0o755)
        _git_repo(self.repo)

    def run_script(self, script: str = "tools/run_benchmark.sh", **env: str) -> subprocess.CompletedProcess[str]:
        full = {k: v for k, v in os.environ.items() if not k.startswith("PERF_")}
        full |= {"GODOT_BIN": str(self.stub / "godot"), "STUB_DIR": str(self.stub), "STUB_REPO": str(self.repo), **env}
        return subprocess.run(["sh", script], check=False, cwd=self.repo, env=full, capture_output=True, text=True)

    def branch_with(self, rel: str, name: str = "spike-x") -> None:
        _git(self.repo, "checkout", "-qb", name)
        target = self.repo / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("extends Node\n")
        _git(self.repo, "add", ".")
        _git(self.repo, "commit", "-qm", "change")

    def test_records_and_regenerates_tables_on_clean_main(self) -> None:
        readme = self.repo / "README.md"
        before = readme.read_bytes()
        self.assertEqual(self.run_script().returncode, 0)
        auto = [r for r in read_rows(self.csv) if r["label"].startswith("auto ")]
        self.assertEqual(len(auto), 6)
        self.assertIn("movement_open:profile", {r["scenario"] for r in auto if r["metric"] == "plumbing"})
        self.assertNotEqual(readme.read_bytes(), before)

    def test_off_main_run_still_regenerates_tables(self) -> None:
        subprocess.run(["git", "checkout", "-qb", "spike-x"], cwd=self.repo, check=True)
        readme = self.repo / "README.md"
        before = readme.read_bytes()
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("not recording", result.stdout)
        self.assertEqual({r["label"] for r in read_rows(self.csv)}, {"seed"})
        self.assertNotEqual(readme.read_bytes(), before)

    def test_chart_failure_after_record_is_warning_only(self) -> None:
        readme = self.repo / "README.md"
        readme.write_text("no markers\n")
        result = self.run_script(PERF_LABEL="m")
        self.assertEqual(result.returncode, 0)
        self.assertIn("perf: WARNING", result.stdout)
        self.assertIn("m", {r["label"] for r in read_rows(self.csv)})

    def test_perf_label_passed_through(self) -> None:
        subprocess.run(["git", "checkout", "-qb", "spike-x"], cwd=self.repo, check=True)
        self.assertEqual(self.run_script(PERF_LABEL="M9 gate").returncode, 0)
        self.assertIn("M9 gate", {r["label"] for r in read_rows(self.csv)})

    def test_disabled_record_leaves_csv_and_status(self) -> None:
        before = self.csv.read_bytes()
        self.assertEqual(self.run_script(PERF_RECORD="0", PERF_LABEL="x").returncode, 0)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_recorder_failure_does_not_fail_gate(self) -> None:
        self.assertEqual(self.run_script(PERF_LABEL="dup").returncode, 0)
        result = self.run_script(PERF_LABEL="dup")
        self.assertEqual(result.returncode, 0)
        self.assertIn("perf: WARNING", result.stdout)

    def test_missing_worst_tick_line_still_fails_the_gate(self) -> None:
        lockstep = self.stub / "lockstep.out"
        lockstep.write_text(lockstep.read_text().replace("WORST TICK lockstep contact ms=1.000 tick=1\n", ""))
        before = self.csv.read_bytes()
        self.assertNotEqual(self.run_script(PERF_LABEL="x").returncode, 0)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_output_is_bracketed_by_uptime_on_pass_and_early_failure(self) -> None:
        load = re.compile(r"load averages?:")
        passed = self.run_script(PERF_RECORD="0").stdout.splitlines()
        self.assertRegex(passed[0], load)
        self.assertRegex(passed[-1], load)
        failed = self.run_script(GODOT_BIN="false").stdout.splitlines()
        self.assertEqual(len([line for line in failed if load.search(line)]), 2)

    def test_failed_benchmark_never_records(self) -> None:
        (self.stub / "combat.out").write_text("ERROR: boom\n")
        before = self.csv.read_bytes()
        self.assertNotEqual(self.run_script(PERF_LABEL="x").returncode, 0)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_clean_main_skips_the_pair_gate(self) -> None:
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("PAIR GATE SKIPPED", result.stdout)
        self.assertEqual(len([r for r in read_rows(self.csv) if r["label"].startswith("auto ")]), 6)

    def test_branch_touching_game_runs_pairs_and_passes(self) -> None:
        self.branch_with("game/x.gd")
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("PAIR GATE PASSED", result.stdout)
        for side in ("ref", "branch"):
            self.assertEqual(len(re.findall(rf"^PAIR {side}-\d ", result.stdout, re.M)), 3, side)

    def test_branch_slower_than_reference_fails_and_never_records(self) -> None:
        self.branch_with("game/x.gd")
        before = self.csv.read_bytes()
        result = self.run_script(STUB_REF="ref_slow", PERF_LABEL="x")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE FAILED open:p95", result.stdout)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_unusable_reference_run_is_inconclusive_and_never_records(self) -> None:
        self.branch_with("game/x.gd")
        (self.stub / "ref_broken.out").write_text("COMBAT BENCHMARK PASSED 10\n")
        before = self.csv.read_bytes()
        result = self.run_script(STUB_REF="ref_broken", PERF_LABEL="x")
        self.assertEqual(result.returncode, 1)
        self.assertIn("INCONCLUSIVE ref run 1 unusable", result.stdout)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_uncommitted_game_file_on_main_runs_pairs(self) -> None:
        (self.repo / "game" / "y.gd").write_text("extends Node\n")
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("PAIR REF", result.stdout)

    def test_reference_import_failure_is_inconclusive(self) -> None:
        before = self.csv.read_bytes()
        result = self.run_script(PERF_REF="HEAD", STUB_REF_IMPORT_FAIL="1", PERF_LABEL="x")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE INCONCLUSIVE import", result.stdout)
        self.assertEqual(self.csv.read_bytes(), before)

    def test_reference_import_error_line_is_inconclusive(self) -> None:
        result = self.run_script(PERF_REF="HEAD", STUB_REF_IMPORT_ERROR="1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE INCONCLUSIVE import", result.stdout)

    def test_docs_only_branch_skips_pairs(self) -> None:
        self.branch_with("docs/note.md")
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("PAIR GATE SKIPPED", result.stdout)

    def test_perf_ref_forces_pairs_on_main(self) -> None:
        result = self.run_script(PERF_REF="HEAD")
        self.assertEqual(result.returncode, 0)
        self.assertIn("PAIR REF", result.stdout)

    def test_missing_main_is_inconclusive(self) -> None:
        _git(self.repo, "branch", "-m", "main", "other")
        result = self.run_script()
        self.assertEqual(result.returncode, 1)
        self.assertIn("INCONCLUSIVE no merge base", result.stdout)

    def test_ceiling_alarm_line_is_report_only(self) -> None:
        combat = self.stub / "combat.out"
        combat.write_text(combat.read_text() + "COMBAT STRESS ALARM dense x\n")
        result = self.run_script()
        self.assertEqual(result.returncode, 0)
        self.assertIn("CEILING ALARM dense (report only)", result.stdout)

    def test_branch_run_without_completion_marker_fails(self) -> None:
        combat = self.stub / "combat.out"
        combat.write_text(combat.read_text().replace("COMBAT BENCHMARK PASSED 10\n", ""))
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE FAILED branch run 1", result.stdout)

    def test_branch_run_with_an_error_line_fails_even_with_the_marker(self) -> None:
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD", STUB_BRANCH_ERROR="1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE FAILED branch run 1", result.stdout)

    def test_branch_run_with_nonzero_exit_fails_even_with_the_marker(self) -> None:
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD", STUB_BRANCH_EXIT="1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE FAILED branch run 1", result.stdout)

    def test_failing_old_reference_run_is_still_compared(self) -> None:
        combat = (self.stub / "combat.out").read_text().replace("COMBAT BENCHMARK PASSED 10\n", "")
        legacy_end = (
            "COMBAT STRESS FAIL dense x\nERROR: Combat stress ceiling exceeded for dense\n"
            "ERROR: Combat benchmark failed for dense\n"
        )
        (self.stub / "ref_legacy.out").write_text(combat + legacy_end)
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD", STUB_REF="ref_legacy", STUB_REF_EXIT="1")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("PAIR GATE PASSED", result.stdout)

    def test_pair_run_leaves_no_temp_dir(self) -> None:
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD")
        self.assertEqual(result.returncode, 0, result.stdout)
        work = re.search(r"^PAIR WORK (\S+)", result.stdout, re.M)
        self.assertIsNotNone(work, result.stdout)
        self.assertFalse(Path(work.group(1)).exists())  # type: ignore[union-attr]

    def test_untracked_game_file_counts_even_when_git_hides_untracked_files(self) -> None:
        _git(self.repo, "config", "status.showUntrackedFiles", "no")
        (self.repo / "game" / "y.gd").write_text("extends Node\n")
        result = self.run_script("tools/run_bench_pairs.sh")
        self.assertIn("PAIR REF", result.stdout)
        self.assertNotIn("PAIR GATE SKIPPED", result.stdout)

    def test_unrunnable_python_fails_fast_before_any_engine_call(self) -> None:
        bin_dir = self.stub / "bin"
        bin_dir.mkdir()
        fake = bin_dir / "python3"
        fake.write_text("#!/bin/sh\nexit 1\n")
        fake.chmod(0o755)
        engine = self.stub / "engine"
        engine.write_text('#!/bin/sh\ntouch "$STUB_DIR/engine-called"\n')
        engine.chmod(0o755)
        result = self.run_script(
            "tools/run_bench_pairs.sh",
            PERF_REF="HEAD",
            PATH=f"{bin_dir}{os.pathsep}{os.environ['PATH']}",
            GODOT_BIN=str(engine),
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE INCONCLUSIVE python3 cannot run perf_pairs.py", result.stdout)
        self.assertFalse((self.stub / "engine-called").exists())

    def test_failed_reference_archive_is_inconclusive(self) -> None:
        _git(self.repo, "rm", "-rq", "game")
        _git(self.repo, "commit", "-qm", "no game")
        result = self.run_script("tools/run_bench_pairs.sh", PERF_REF="HEAD")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PAIR GATE INCONCLUSIVE archive of", result.stdout)


if __name__ == "__main__":
    unittest.main()
