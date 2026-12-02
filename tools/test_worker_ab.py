import contextlib
import io
import json
import re
import sys
import tempfile
import unittest
from collections.abc import Mapping
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).parent))

import worker_ab

BASE = {"skirmish3v3": 10.0, "team": 12.0}


def _row(load: str, export: str, arm: str, i: int, p95: float, **kw: Any) -> dict[str, Any]:
    row: dict[str, Any] = {
        "load": load, "export": export, "arm": arm, "run": i, "build": "b1", "window_ticks": 1800, "start_tick": 600,
        "end_tick": 2400, "failed": "", "isolated": True, "frames": 5000,
        "cpu_ms": {"n": 5000, "p50": 3.0, "p95": p95, "p99": p95 + 1.0, "max": p95 + 3.0},
        "frame_ms": {"n": 5000, "p50": 7.0, "p95": 8.0, "p99": 9.0, "max": 11.0}, "sim_mode": arm,
        "missed_share": 0.0, "quality_used": "high", "depth_at_cap_share": 0.0, "main_per_tick": 15.0, "tick_rate": 30.0, "pace_worst_2s_tps": 29.8,
        "posts_attempted": 1800, "room_refusals": 0, "refusal_streak_max": 0, "depth_max": 1,
        "job_ms": {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 7.0, "max": 8.0},
        "handoff_ms": {"n": 1800, "p50": 0.8, "p95": 1.0, "p99": 1.1, "max": 1.2},
        "age_ms": {"n": 1800, "p50": 30.0, "p95": 32.0, "p99": 33.0, "max": 34.0},
    }  # fmt: skip
    row.update(kw)
    return row


def _page(
    rows: list[dict[str, Any]], *, digest: str = "aa", end: str = "WORKER BENCH DONE", clock: str | None = None
) -> str:
    os_name = "Web" if rows and rows[0].get("web") else "Linux"
    export = rows[0]["export"] if rows else "threads"
    loads = ",".join(dict.fromkeys(r["load"] for r in rows))
    lines = [f"WORKER BENCH engine=x os={os_name} export={export} load={loads}"]
    for r in rows:
        lines.append(f"RUN {r['run']} arm={r['arm']}")
        step = 30 if r.get("online_cadence") else 300
        lines += [f"DIGEST tick={t} {digest}{t}" for t in range(r["start_tick"], r["end_tick"] + 1, step)]
        lines.append("WORKER RUN " + json.dumps(r))
    return "\n".join([*lines, end, *([clock] if clock else [])]) + "\n"


def _write(
    root: Path,
    worker_gain: float = 5.0,
    worker: dict[str, Any] | None = None,
    runs: int = 3,
    loads: dict[str, float] | None = None,
    common: dict[str, Any] | None = None,
    web: bool = False,
) -> None:
    def kw(arm: str) -> dict[str, Any]:
        if not web:
            return dict(common or {})
        extra: dict[str, Any] = {"web": True, "sim_mode": "worker" if arm == "worker" else "inline"}
        return {**extra, **({"start_handshake_ms": 40.0} if arm == "worker" else {}), **(common or {})}

    for load, base in (loads or BASE).items():
        rows = []
        for i in range(1, runs + 1):
            jitter = 0.05 * i
            rows.append(_row(load, "threads", "inline", i, base + jitter, **kw("inline")))
            rows.append(
                _row(load, "threads", "worker", i, base - worker_gain + jitter, **{**kw("worker"), **(worker or {})})
            )
        (root / f"web-{load}-threads.log").write_text(_page(rows))
        nothreads = [
            _row(load, "nothreads", "inline", i, base + 0.5 + 0.05 * i, **kw("inline")) for i in range(1, runs + 1)
        ]
        (root / f"web-{load}-nothreads.log").write_text(_page(nothreads))


def _patch(
    path: Path, *, arm: str = "", run: int = 0, set: dict[str, Any] | None = None, drop: tuple[str, ...] = ()
) -> None:
    out = []
    for line in path.read_text().splitlines():
        if line.startswith("WORKER RUN "):
            row = json.loads(line[len("WORKER RUN ") :])
            if arm in ("", row["arm"]) and run in (0, row["run"]):
                row.update(set or {})
                for key in drop:
                    row.pop(key)
            out.append("WORKER RUN " + json.dumps(row))
        else:
            out.append(line)
    path.write_text("\n".join(out) + "\n")


def _reformatted(page: str, separators: tuple[str, str]) -> str:
    def dump(m: re.Match[str]) -> str:
        return "WORKER RUN " + json.dumps(json.loads(m.group(1)), separators=separators)

    return re.sub(r"WORKER RUN (.*)", dump, page)


def _run_rc(*args: str) -> tuple[str, int]:
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        rc = worker_ab.main(list(args))
    return out.getvalue(), rc


def _run(*args: str) -> str:
    return _run_rc(*args)[0]


class WorkerAbTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def test_a_clean_set_is_go(self) -> None:
        _write(self.root)
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertIn("DIGESTS EQUAL team (9 runs)", text)
        self.assertTrue(text.rstrip().endswith("AB DONE"))

    def test_unset_guards_say_so_and_set_guards_bite(self) -> None:
        _write(self.root, worker={"room_refusals": 90, "pace_worst_2s_tps": 20.0, "tick_rate": 29.8})
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        self.assertIn("guard refusal_share: ok (unset,", _run("decide", str(self.root)))
        for flag, value in (
            ("--max-refusal-share", "0.01"),
            ("--min-worst-pace", "29"),
            ("--tick-rate-tolerance", "0.1"),
        ):
            self.assertIn("VERDICT DROP", _run("decide", flag, value, str(self.root)), flag)

    def test_the_verdict_line_names_the_unset_guards(self) -> None:
        _write(self.root)
        every = "refusal_share, pace_worst_2s_tps, refusal_streak_max, job_ms.p99, tick_rate_tolerance"
        self.assertIn(f"VERDICT GO (unset: {every})", _run("decide", str(self.root)))
        text = _run("decide", "--max-refusal-share", "0.5", "--min-worst-pace", "29", str(self.root))
        self.assertIn("VERDICT GO (unset: refusal_streak_max, job_ms.p99, tick_rate_tolerance)", text)

    def test_a_missing_field_is_no_verdict_and_report_survives(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(path.read_text().replace('"depth_max": 1, ', ""))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("field depth_max missing", text)
        self.assertNotIn("VERDICT GO", text)
        self.assertIn("AB DONE", _run("report", str(self.root)))

    def test_a_row_without_backlog_max_is_fine(self) -> None:
        _write(self.root)
        text = _run("report", str(self.root))
        self.assertNotIn("backlog", text)
        self.assertIn("depth_max", text)
        self.assertNotIn("NOTE", text.replace("not isolated", ""))

    def test_a_one_run_arm_reports_but_has_no_verdict(self) -> None:
        _write(self.root, runs=1)
        self.assertIn("1 runs, needs 3", _run("decide", str(self.root)))
        text = _run("report", str(self.root))
        self.assertIn("team | threads | worker | 1 |", text)
        self.assertIn("[0.00]", text)

    def test_unequal_digests_across_arms(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        rows = [
            json.loads(line[len("WORKER RUN ") :])
            for line in path.read_text().splitlines()
            if line.startswith("WORKER RUN")
        ]
        pages = [_page([r], digest="bb" if r["arm"] == "worker" else "aa") for r in rows]
        path.write_text(pages[0] + "".join(page.split("\n", 1)[1] for page in pages[1:]))
        text = _run("decide", str(self.root))
        self.assertIn("DIGESTS DIFFER team: DIGEST differs at tick 600", text)
        self.assertIn("NO VERDICT", text)
        self.assertNotIn("VERDICT GO", text)

    def test_a_missing_digest_tick(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(path.read_text().replace("DIGEST tick=1200 aa1200\n", "", 1))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("are not 600..2400 every 300", text)

    def test_an_absurd_duration_gives_no_number(self) -> None:
        for bad in (1.8e16, -3.0):
            with self.subTest(bad=bad):
                _write(self.root, worker={"cpu_ms": {"n": 5000, "p50": 3.0, "p95": 7.0, "p99": 8.0, "max": bad}})
                text = _run("decide", str(self.root))
                self.assertIn("NO VERDICT", text)
                self.assertIn("absurd duration cpu_ms.max", text)
                self.assertNotIn("VERDICT GO", text)
                self.assertNotIn("VERDICT DROP", text)
                self.assertIn("absurd duration", _run("report", str(self.root)))

    def test_an_empty_timing_pipeline_is_no_verdict(self) -> None:
        empty = {"n": 0, "p50": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}
        for key in ("job_ms", "age_ms", "handoff_ms"):
            with self.subTest(key=key):
                _write(self.root, worker={key: empty})
                text = _run("decide", str(self.root))
                self.assertIn(f"no {key} samples", text)
                self.assertIn("NO VERDICT", text)
                self.assertNotIn("VERDICT GO", text)
                self.assertIn(f"no {key} samples", _run("report", str(self.root)))

    def test_a_worker_row_without_timing_fields(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(re.sub(r', "age_ms": \{[^}]*\}', "", path.read_text()))
        self.assertIn("field age_ms.p95 missing", _run("decide", str(self.root)))

    def test_a_run_without_digest_lines_or_identity(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        for each in self.root.glob("*.log"):
            lines = each.read_text().splitlines()
            each.write_text("\n".join(line for line in lines if not line.startswith("DIGEST ")) + "\n")
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("DIGESTS DIFFER", text)
        path.write_text(path.read_text().replace('"load": "team", ', "", 1))
        text = _run("decide", str(self.root))
        self.assertIn("lacks ['load']", text)
        self.assertIn("NO VERDICT", text)

    def test_a_failed_or_timed_out_run(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(path.read_text().replace("WORKER BENCH DONE", "WORKER BENCH TIMEOUT"))
        self.assertIn("WORKER BENCH TIMEOUT", _run("decide", str(self.root)))

    def test_bench_logs_in_a_folder_are_read(self) -> None:
        (self.root / "t12-bench-worker.log").write_text(_page([_row("team", "threads", "worker", 1, 9.0)]))
        (self.root / "t12-red1.log").write_text("not a bench log\n")
        text = _run("report", str(self.root))
        self.assertIn("team | threads | worker | 1 |", text)
        self.assertNotIn("t12-red1", text)

    def test_refusal_streak_guard(self) -> None:
        _write(self.root, worker={"refusal_streak_max": 6})
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        self.assertIn("guard refusal_streak_max: ok (unset,", _run("decide", str(self.root)))
        text = _run("decide", "--max-refusal-streak", "5", str(self.root))
        self.assertIn("guard refusal_streak_max: FAIL", text)
        self.assertIn("VERDICT DROP", text)
        self.assertIn("VERDICT GO", _run("decide", "--max-refusal-streak", "6", str(self.root)))

    def test_job_p99_guard(self) -> None:
        loads = {**BASE, "late_game_3v3": 14.0}
        slow = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 33.4, "max": 40.0}
        _write(self.root, loads=loads)
        self.assertIn("VERDICT GO", _run("decide", "--max-job-p99", "33.3", str(self.root)))
        for load in ("team", "late_game_3v3"):
            with self.subTest(load=load):
                path = self.root / f"web-{load}-threads.log"
                original = path.read_text()
                _patch(path, arm="worker", set={"job_ms": slow})
                self.assertIn("VERDICT GO", _run("decide", str(self.root)))
                text = _run("decide", "--max-job-p99", "33.3", str(self.root))
                self.assertIn("guard job_ms.p99: FAIL", text)
                self.assertIn("VERDICT PARK", text)
                path.write_text(original)

    def test_job_p99_boundary_and_worst_run(self) -> None:
        loads = {**BASE, "late_game_3v3": 14.0}
        _write(self.root, loads=loads)
        path = self.root / "web-team-threads.log"
        edge = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 33.3, "max": 40.0}
        _patch(path, arm="worker", set={"job_ms": edge})
        self.assertIn("VERDICT PARK", _run("decide", "--max-job-p99", "33.3", str(self.root)))
        _write(self.root, loads=loads)
        _patch(path, arm="worker", run=3, set={"job_ms": {**edge, "p99": 40.0}})
        self.assertIn("VERDICT PARK", _run("decide", "--max-job-p99", "33.3", str(self.root)))

    def test_job_p99_on_skirmish_is_report_only_and_late_rows_are_required(self) -> None:
        slow = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 40.0, "max": 41.0}
        _write(self.root, loads={**BASE, "late_game_3v3": 14.0})
        _patch(self.root / "web-skirmish3v3-threads.log", arm="worker", set={"job_ms": slow})
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertIn("guard job_ms.p99: ok (report-only, worker worst 40.00)", text)
        for gone in self.root.glob("*late_game*"):
            gone.unlink()
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("late_game_3v3", text)

    def test_tick_rate_floor(self) -> None:
        _write(self.root, worker={"tick_rate": 29.6})
        self.assertIn("VERDICT DROP", _run("decide", str(self.root)))
        for tolerance in ("0.5", "5"):
            self.assertIn("VERDICT DROP", _run("decide", "--tick-rate-tolerance", tolerance, str(self.root)), tolerance)
        self.assertIn("floor 29.70", _run("decide", "--tick-rate-tolerance", "5", str(self.root)))
        _write(self.root, worker={"tick_rate": 29.7})
        self.assertIn("VERDICT GO", _run("decide", "--tick-rate-tolerance", "5", str(self.root)))

    def test_cap3_refuter_line(self) -> None:
        _write(self.root, worker={"depth_at_cap_share": 0.02})
        for mode in ("decide", "report"):
            text = _run(mode, str(self.root))
            self.assertIn("REFUTER cap3 team", text)
            self.assertIn("REFUTER cap3 skirmish3v3", text)
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        _write(self.root, worker={"depth_at_cap_share": 0.01})
        self.assertNotIn("REFUTER", _run("decide", str(self.root)))
        _write(self.root)
        _patch(self.root / "web-team-threads.log", arm="worker", run=3, set={"depth_at_cap_share": 0.02})
        self.assertIn("REFUTER cap3 team", _run("decide", str(self.root)))

    def test_tick_rate_floor_uses_the_threaded_inline_median(self) -> None:
        _write(self.root)
        for each in self.root.glob("*nothreads.log"):
            _patch(each, set={"tick_rate": 32.0})
        self.assertIn("VERDICT GO", _run("decide", "--tick-rate-tolerance", "0.5", str(self.root)))

    def test_a_non_finite_guard_flag_is_refused(self) -> None:
        for flag in (
            "--max-job-p99",
            "--max-refusal-share",
            "--max-refusal-streak",
            "--min-worst-pace",
            "--tick-rate-tolerance",
        ):
            for bad in ("inf", "nan", "-inf"):
                with (
                    self.subTest(flag=flag, bad=bad),
                    contextlib.redirect_stderr(io.StringIO()),
                    self.assertRaises(SystemExit),
                ):
                    worker_ab.main(["decide", flag, bad, str(self.root)])

    def test_a_missing_path_is_named(self) -> None:
        text, rc = _run_rc("report", str(self.root / "gone.log"))
        self.assertEqual(rc, 1)
        self.assertIn("MISSING PATH", text)
        self.assertIn("gone.log", text)

    def test_repeated_paths_and_run_blocks_are_no_verdict(self) -> None:
        _write(self.root)
        text = _run("decide", str(self.root), str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("duplicate run block", text)
        _write(self.root)
        for each in self.root.glob("*.log"):
            page = each.read_text()
            copies = [_reformatted(page, sep) for sep in ((",", ": "), (", ", ":"))]
            each.write_text(page + "".join(copies))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("duplicate run block", text)
        self.assertNotIn("VERDICT GO", text)

    def test_a_neighbour_copied_into_a_hung_pages_place_is_no_verdict(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        copy = self.root / "web-team-threads-copy.log"
        copy.write_text(path.read_text())
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("same measurements as", text)
        self.assertIn("web-team-threads-copy.log", text)

    def test_page_metadata_is_required_and_agrees_with_the_rows(self) -> None:
        for old, new, needle in (
            (" os=Linux", "", "page header lacks ['os']"),
            (" export=threads", "", "page header lacks ['export']"),
            (" load=team", "", "page header lacks ['load']"),
            (" load=team", " load=hordes300", "load 'team' is not in the page's 'hordes300'"),
            (" export=threads", " export=nothreads", "contradicts the page's 'nothreads'"),
            ("os=Linux", "os=Web", "web is None on os Web"),
        ):
            with self.subTest(old=old, new=new):
                _write(self.root)
                path = self.root / "web-team-threads.log"
                path.write_text(path.read_text().replace(old, new, 1))
                text = _run("decide", str(self.root))
                self.assertIn("NO VERDICT", text)
                self.assertIn(needle, text)
                self.assertNotIn("VERDICT GO", text)

    def test_bad_input_is_a_reason_not_an_exception(self) -> None:
        for name, kw, needle in (
            ("tags", {"job_ms_by_tag": {"plain": "pending"}}, "field job_ms_by_tag"),
            ("tags_not_dict", {"job_ms_by_tag": "pending"}, "field job_ms_by_tag"),
            ("refusals", {"room_refusals": 1801}, "room_refusals 1801 exceed posts_attempted 1800"),
        ):
            with self.subTest(name):
                _write(self.root)
                _patch(self.root / "web-team-threads.log", arm="worker", run=2, set=kw)
                text = _run("decide", str(self.root))
                self.assertIn("NO VERDICT", text)
                self.assertIn(needle, text)

    def test_decision_and_scan_job_tags_are_read_like_any_tag(self) -> None:
        tags = {
            "plain": {"n": 1500, "p50": 3.0, "p99": 5.0},
            "decision": {"n": 60, "p50": 9.0, "p99": 12.0},
            "scan": {"n": 200, "p50": 5.0, "p99": 7.0},
        }
        _write(self.root, worker={"job_ms_by_tag": tags})
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        tags = {**tags, "decision": {"n": 60, "p50": 9.0, "p99": -3.0}}
        _write(self.root, worker={"job_ms_by_tag": tags})
        text = _run("decide", str(self.root))
        self.assertIn("absurd duration job_ms_by_tag.decision.p99", text)
        self.assertNotIn("VERDICT GO", text)

    def test_float_ticks_and_a_zero_threaded_inline_p95_do_not_raise(self) -> None:
        _write(self.root)
        for each in self.root.glob("*.log"):
            _patch(each, set={"start_tick": 600.0, "end_tick": 2400.0})
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        for i in (1, 2, 3):
            zero = {"n": 5000, "p50": 0.0, "p95": 0.0, "p99": 0.0, "max": float(i)}
            _patch(self.root / "web-team-threads.log", arm="inline", run=i, set={"cpu_ms": zero})
        text = _run("decide", str(self.root))
        self.assertIn("cpu_ms.p95): n/a", text)
        self.assertIn("AB DONE", text)

    def test_null_and_text_report_fields_do_not_raise(self) -> None:
        _write(self.root)
        for each in self.root.glob("*.log"):
            _patch(each, arm="inline", set={"pace_worst_2s_tps": None, "depth_max": None, "room_refusals": None})
        _patch(self.root / "web-team-threads.log", arm="worker", set={"main_wait_max_ms": "pending"})
        for mode in ("decide", "report"):
            self.assertIn("AB DONE", _run(mode, str(self.root)), mode)
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))

    def test_a_page_without_its_done_line_is_named(self) -> None:
        _write(self.root)
        path = self.root / "web-team-nothreads.log"
        rows = [
            json.loads(x[len("WORKER RUN ") :]) for x in path.read_text().splitlines() if x.startswith("WORKER RUN")
        ]
        path.write_text(_page(rows[:2]) + _page(rows[2:], end=""))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("page 2 has no WORKER BENCH DONE", text)

    def test_an_unreadable_run_line_is_a_problem_not_an_exception(self) -> None:
        _write(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(path.read_text().replace("WORKER RUN {", "WORKER RUN {{", 1))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("unreadable WORKER RUN", text)

    def test_cadence_digests_and_cadence_rows_are_report_only(self) -> None:
        _write(self.root, common={"online_cadence": True})
        text = _run("decide", str(self.root))
        self.assertIn("DIGESTS EQUAL team (9 runs)", text)
        self.assertIn("NO VERDICT", text)
        self.assertIn("online_cadence rows are report-only", text)
        self.assertNotIn("VERDICT GO", text)
        self.assertIn("DIGESTS EQUAL team (9 runs)", _run("report", str(self.root)))
        for each in self.root.glob("*.log"):
            lines = each.read_text().splitlines()
            keep = [x for x in lines if not x.startswith("DIGEST ") or int(x.split("=")[1].split()[0]) % 300 == 0]
            each.write_text("\n".join(keep) + "\n")
        text = _run("decide", str(self.root))
        self.assertIn("DIGESTS DIFFER", text)
        self.assertIn("every 30", text)

    def _mixed_cadence_folder(self) -> None:
        for name, online in (("offline", False), ("online", True)):
            rows = [
                _row("team", "threads", arm, i, 9.0 + i + (0.5 if arm == "worker" else 0.0), online_cadence=online)
                for arm in ("inline", "worker")
                for i in (1, 2)
            ]
            (self.root / f"{name}-bench.log").write_text(_page(rows))

    def test_trace_and_sound_off_rows_are_report_only(self) -> None:
        for extra in ({"trace": "pace"}, {"sound": "off"}):
            _write(self.root, common=extra)
            text = _run("decide", str(self.root))
            self.assertIn("NO VERDICT", text)
            self.assertIn("trace or sound=off rows are diagnostic", text)
            self.assertNotIn("VERDICT GO", text)
        for quiet in ({"sound": "on"}, {"trace": "off"}):
            _write(self.root, common=quiet)
            self.assertNotIn("diagnostic", _run("decide", str(self.root)))

    def test_report_partitions_by_cadence(self) -> None:
        self._mixed_cadence_folder()
        text = _run("report", str(self.root))
        self.assertIn("DIGESTS EQUAL team offline (4 runs)", text)
        self.assertIn("DIGESTS EQUAL team online (4 runs)", text)
        self.assertNotIn("DIGESTS DIFFER", text)
        self.assertIn("team offline | threads | worker | 2 |", text)
        self.assertIn("team online | threads | worker | 2 |", text)
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("online-bench.log: online_cadence rows are report-only", text)
        self.assertNotIn("offline-bench.log: online_cadence", text)
        self.assertNotIn("VERDICT GO", text)

    def test_a_folder_with_one_cadence_prints_unlabelled(self) -> None:
        _write(self.root, common={"online_cadence": True})
        text = _run("report", str(self.root))
        self.assertIn("team | threads | worker | 3 |", text)
        self.assertNotIn("team online", text)

    def test_native_row_needs_sim_mode(self) -> None:
        _write(self.root)
        _patch(self.root / "web-team-threads.log", arm="worker", run=1, drop=("sim_mode",))
        for mode in ("decide", "report"):
            text = _run(mode, str(self.root))
            self.assertIn("worker row: sim_mode missing", text, mode)
        self.assertIn("NO VERDICT", _run("decide", str(self.root)))
        _patch(self.root / "web-team-threads.log", arm="worker", run=1, set={"sim_mode": "inline"})
        self.assertIn("worker row: sim_mode is 'inline'", _run("decide", str(self.root)))

    def test_report_prints_shown_latency(self) -> None:
        shown = {"n": 900, "p50": 30.0, "p95": 41.5, "p99": 50.0, "max": 60.0}
        _write(self.root, common={"shown_latency_ms": shown}, worker={"shown_latency_ms": {**shown, "p95": 77.5}})
        text = _run("report", str(self.root))
        self.assertIn("41.50 [0.00]", text)
        self.assertIn("77.50 [0.00]", text)
        _write(self.root)
        text = _run("report", str(self.root))
        self.assertIn("n/a", text)
        notes = [line for line in text.splitlines() if "NOTE" in line]
        self.assertTrue(all("not isolated" in line for line in notes), notes)
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))

    def test_report_prints_catch_up_counters_and_never_guards_on_them(self) -> None:
        _write(self.root, worker={"catch_up_waits": 4, "catch_up_timeouts": 9, "catch_up_wait_max_ms": 31})
        text = _run("report", str(self.root))
        self.assertIn("catch-up rule fired (n, timeouts, max wait ms)", text)
        self.assertIn("4 [0], 9 [0], 31 [0]", text)
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        _write(self.root)
        self.assertIn("n/a, n/a, n/a", _run("report", str(self.root)))

    def test_report_prints_depth_at_cap_share(self) -> None:
        _write(self.root, worker={"depth_at_cap_share": 0.004})
        text = _run("report", str(self.root))
        self.assertIn("0.0040", text)
        self.assertNotIn("REFUTER", text)

    def test_reasons_name_the_page_folder_and_file(self) -> None:
        page = self.root / "page-7"
        page.mkdir()
        (page / "web-team-threads.log").write_text(_page([_row("team", "threads", "worker", 1, 9.0)]))
        _patch(page / "web-team-threads.log", set={}, drop=("depth_max",))
        text = _run("decide", str(page))
        self.assertIn("page-7/web-team-threads.log team/threads/worker run 1: field depth_max missing", text)

    def test_no_files(self) -> None:
        text, rc = _run_rc("report", str(self.root))
        self.assertEqual(rc, 1)
        self.assertTrue(text.startswith("FILES 0\nNO FILES"))
        self.assertNotIn("AB DONE", text)
        _write(self.root)
        text, rc = _run_rc("decide", str(self.root))
        self.assertEqual(rc, 0)
        self.assertTrue(text.startswith("FILES 4\n"))


LATE = {**BASE, "late_game_3v3": 14.0}


def _write_native(root: Path, loads: dict[str, float] | None = None, quality: str = "high", **kw: Any) -> None:
    common = {"web": False, "isolated": False, "quality_used": quality, "quality_param": quality}
    _write(root, loads=loads or LATE, common={**common, **kw.pop("common", {})}, **kw)
    for gone in root.glob("*nothreads*"):
        gone.unlink()


def _write_native_hordes(root: Path, gain: float) -> None:
    rows = [
        _row("hordes300", "threads", arm, 1, 30.0 - (gain if arm == "worker" else 0.0), web=False, isolated=False,
             quality_param="high")
        for arm in ("inline", "worker")
    ]  # fmt: skip
    (root / "web-hordes300-threads.log").write_text(_page(rows))


def _patch_worker_runs(path: Path, change: dict[str, Any]) -> None:
    """Sets the fields on every worker run; a cpu_ms change keeps each run's own p95 offset, so no row is a copy."""
    for i in (1, 2, 3):
        fields = dict(change)
        if "cpu_ms" in fields:
            cpu = {"n": 5000, "p50": 3.0, "max": 70.0, **fields["cpu_ms"]}
            fields["cpu_ms"] = {**cpu, "p95": cpu["p95"] + 0.05 * i, "p99": cpu["p99"] + 0.05 * i}
        _patch(path, arm="worker", run=i, set=fields)


class NativeDecideTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def test_native_rows_decide_against_threaded_inline_only(self) -> None:
        _write_native(self.root)
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertNotIn("NO VERDICT", text)
        self.assertIn("team vs threads inline: gain", text)
        self.assertNotIn("nothreads", text)
        self.assertNotIn("not isolated", _run("report", str(self.root)))

    def test_native_without_late_game_rows_is_no_verdict(self) -> None:
        _write_native(self.root, loads=BASE)
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT: late_game_3v3: worker rows missing", text)
        self.assertNotIn("nothreads", text)

    def test_native_gain_must_beat_the_spread(self) -> None:
        _write_native(self.root, worker_gain=0.0)
        self.assertIn("VERDICT DROP", _run("decide", str(self.root)))

    def test_native_gain_must_beat_twice_the_spread(self) -> None:
        _write_native(self.root, worker_gain=0.15)
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT DROP", text)

    def test_native_park_comes_from_late_game_only(self) -> None:
        _write_native(self.root)
        slow = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 40.0, "max": 41.0}
        _patch(self.root / "web-team-threads.log", arm="worker", set={"job_ms": slow})
        self.assertIn("VERDICT PARK", _run("decide", "--max-job-p99", "33.3", str(self.root)))

    def test_native_hordes300_never_parks(self) -> None:
        _write_native(self.root, worker_gain=0.0)
        _write_native_hordes(self.root, gain=15.0)
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT DROP", text)
        self.assertNotIn("hordes300 vs threaded inline", text)

    def test_native_job_p99_gates_team_and_late_game_but_not_skirmish(self) -> None:
        slow = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 40.0, "max": 41.0}
        for load, gating in (("team", True), ("late_game_3v3", True), ("skirmish3v3", False)):
            with self.subTest(load=load):
                _write_native(self.root)
                _patch(self.root / f"web-{load}-threads.log", arm="worker", set={"job_ms": slow})
                text = _run("decide", "--max-job-p99", "33.3", str(self.root))
                self.assertEqual("VERDICT GO" in text, not gating, text)
                self.assertEqual("job_ms.p99: FAIL" in text or "job_ms.p99 late_game_3v3: FAIL" in text, gating, text)

    def test_native_harmed_late_game_worker_is_not_go(self) -> None:
        harm: dict[str, dict[str, Any]] = {
            "cpu_ms.p99": {"cpu_ms": {"p95": 13.9, "p99": 62.0}},
            "missed_share": {"missed_share": 0.5},
            "tick_rate": {"tick_rate": 25.0},
            "pace_worst_2s_tps": {"pace_worst_2s_tps": 20.0},
            "refusal_share": {"room_refusals": 900},
            "refusal_streak_max": {"refusal_streak_max": 20},
        }
        flags = (
            "--max-refusal-share",
            "0.1",
            "--max-refusal-streak",
            "5",
            "--min-worst-pace",
            "28.5",
            "--tick-rate-tolerance",
            "0.1",
        )
        for guard, change in harm.items():
            with self.subTest(guard=guard):
                _write_native(self.root)
                _patch_worker_runs(self.root / "web-late_game_3v3-threads.log", change)
                text = _run("decide", *flags, str(self.root))
                self.assertNotIn("VERDICT GO", text, text)
                self.assertIn(f"guard {guard}: FAIL", text)

    def test_late_game_gain_is_reported_not_required(self) -> None:
        for web in (False, True):
            with self.subTest(web=web):
                if web:
                    _write(self.root, loads=LATE, common={"quality_used": "high"}, web=True)
                else:
                    _write_native(self.root)
                _patch_worker_runs(self.root / "web-late_game_3v3-threads.log", {"cpu_ms": {"p95": 13.9, "p99": 14.9}})
                text = _run("decide", str(self.root))
                self.assertIn("VERDICT GO", text, text)
                self.assertIn("late_game_3v3 vs threads inline: gain 0.100 ms", text)
                self.assertIn("gain reported, not required", text)

    def test_web_harmed_late_game_worker_is_not_go(self) -> None:
        _write(self.root, loads=LATE, common={"quality_used": "high"}, web=True)
        _patch_worker_runs(self.root / "web-late_game_3v3-threads.log", {"cpu_ms": {"p95": 13.9, "p99": 62.0}})
        text = _run("decide", str(self.root))
        self.assertNotIn("VERDICT GO", text, text)
        self.assertIn("guard cpu_ms.p99: FAIL", text)

    def test_native_rows_from_two_operating_systems_are_no_verdict(self) -> None:
        _write_native(self.root)
        path = self.root / "web-team-threads.log"
        path.write_text(path.read_text().replace("os=Linux", "os=macOS"))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("native rows come from more than one os", text)
        self.assertIn("REPORT ONLY", _run("report", str(self.root)))

    def test_native_editor_rows_without_a_build_are_no_verdict(self) -> None:
        _write_native(self.root)
        for path in self.root.glob("web-*-threads.log"):
            _patch(path, set={"build": "none"})
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("build is none", text)
        self.assertIn("team | threads | worker | 3 |", _run("report", str(self.root)))

    def test_native_hordes300_is_report_only(self) -> None:
        _write_native(self.root)
        rows = [
            _row("hordes300", "threads", arm, 1, 30.0, web=False, isolated=False, quality_param="high")
            for arm in ("inline", "worker")
        ]
        (self.root / "web-hordes300-threads.log").write_text(_page(rows))
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertIn("hordes300 | threads | worker | 1 |", text)

    def test_native_needs_one_forced_quality(self) -> None:
        _write_native(self.root)
        _patch(self.root / "web-team-threads.log", set={"quality_used": "low", "quality_param": "low"})
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("native rows mix quality_used", text)
        _write_native(self.root)
        _patch(self.root / "web-team-threads.log", set={"quality_param": "auto"})
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("not forced", text)

    def test_native_low_decides_on_its_own(self) -> None:
        _write_native(self.root, quality="low")
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))

    def test_native_and_web_rows_do_not_mix(self) -> None:
        _write_native(self.root)
        web = {"web": True, "quality_param": "high", "build": "b1", "start_handshake_ms": 40.0}
        rows = [_row("hordes300", "threads", arm, 1, 30.0, sim_mode=arm, **web) for arm in ("inline", "worker")]
        (self.root / "web-hordes300-threads.log").write_text(_page(rows))
        text = _run("decide", str(self.root))
        self.assertIn("native and web rows are mixed", text)
        self.assertNotIn("VERDICT GO", text)

    def test_web_rows_still_need_the_nothreads_arm(self) -> None:
        _write(self.root, loads=LATE, common={"quality_used": "high"}, web=True)
        for gone in self.root.glob("*nothreads*"):
            gone.unlink()
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("team/nothreads/inline: 0 runs", text)

    def test_web_rows_still_need_isolation(self) -> None:
        _write(self.root, common={"quality_used": "high"}, web=True)
        _patch(self.root / "web-team-threads.log", arm="inline", run=1, set={"isolated": False})
        text = _run("decide", str(self.root))
        self.assertIn("(not isolated)", text)
        self.assertIn("NO VERDICT", text)

    def test_web_gain_must_also_beat_nothreads_inline(self) -> None:
        _write(self.root, common={"quality_used": "high"}, web=True)
        for i in (1, 2, 3):
            fast = {"n": 5000, "p50": 0.5, "p95": 1.0 + 0.05 * i, "p99": 10.0, "max": 11.0}
            _patch(self.root / "web-team-nothreads.log", run=i, set={"cpu_ms": fast})
        text = _run("decide", str(self.root))
        self.assertNotIn("VERDICT GO", text)
        self.assertIn("team vs nothreads inline: gain", text)


def _clock(ghz: float, boosted: float = 0.0, **extra: float) -> dict[str, float]:
    return {"fastest_ghz": ghz, "boosted_share": boosted, **extra}


def _clocked(root: Path, clocks: Mapping[tuple[str, str], Mapping[str, Any] | str]) -> None:
    """Rewrites each written log as one page per (export, arm), the way the Deck captures them, with a CLOCK line."""
    for path in sorted(root.glob("web-*.log")):
        rows = [
            json.loads(line[len("WORKER RUN ") :])
            for line in path.read_text().splitlines()
            if line.startswith("WORKER RUN ")
        ]
        path.unlink()
        for key in sorted({(r["export"], r["arm"]) for r in rows}):
            mine = [r for r in rows if (r["export"], r["arm"]) == key]
            clock = clocks.get(key)
            line = None if clock is None else clock if isinstance(clock, str) else "CLOCK " + json.dumps(clock)
            (root / f"web-{mine[0]['load']}-{key[0]}-{key[1]}.log").write_text(_page(mine, clock=line))


def _web_clocked(
    root: Path, inline: dict[str, Any], worker: dict[str, Any] | str, nothreads: dict[str, Any] | None = None
) -> None:
    for stale in root.glob("web-*.log"):
        stale.unlink()
    _write(root, common={"quality_used": "high"}, web=True)
    _clocked(
        root,
        {("threads", "inline"): inline, ("threads", "worker"): worker, ("nothreads", "inline"): nothreads or inline},
    )


class ClockRuleTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def test_comparable_clocks_decide_as_before(self) -> None:
        _web_clocked(self.root, _clock(2.59, 0.12), _clock(2.45, 0.01))
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertNotIn("CLOCK MISMATCH", text)

    def test_a_clock_gap_over_ten_percent_is_no_verdict_naming_the_pair(self) -> None:
        _web_clocked(self.root, _clock(2.46, 0.02), _clock(3.32, 0.72))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertNotIn("VERDICT GO", text)
        self.assertIn("team threads/worker vs threads/inline: fastest-core clock 3.32 vs 2.46 GHz", text)
        self.assertIn("boosted share 0.72 vs 0.02", text)
        self.assertTrue(text.rstrip().endswith("AB DONE"))

    def test_the_ten_percent_line_is_inclusive_on_the_passing_side(self) -> None:
        _web_clocked(self.root, _clock(2.0), _clock(2.19))
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        _web_clocked(self.root, _clock(2.0), _clock(2.21))
        self.assertIn("NO VERDICT", _run("decide", str(self.root)))

    def test_a_boosted_share_gap_over_a_quarter_is_no_verdict_even_at_equal_clocks(self) -> None:
        _web_clocked(self.root, _clock(3.2, 0.40), _clock(3.3, 0.74))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("boosted share 0.74 vs 0.40", text)
        _web_clocked(self.root, _clock(3.2, 0.50), _clock(3.3, 0.75))
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))

    def test_a_ten_percent_gap_computed_as_a_float_is_not_over_the_limit(self) -> None:
        _web_clocked(self.root, _clock(2.0), _clock(2.2))
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        _web_clocked(self.root, _clock(2.5, 0.30), _clock(2.5, 0.55))
        self.assertIn("VERDICT GO", _run("decide", str(self.root)))
        _web_clocked(self.root, _clock(2.5, 0.30), _clock(2.5, 0.551))
        self.assertIn("NO VERDICT", _run("decide", str(self.root)))

    def test_a_clock_line_after_a_page_with_both_arms_is_a_problem(self) -> None:
        rows = [_row("team", "threads", arm, 1, 9.0, web=True, sim_mode=arm) for arm in ("inline", "worker")]
        path = self.root / "web-both.log"
        path.write_text(_page(rows, clock="CLOCK " + json.dumps(_clock(2.5))))
        _, problems = worker_ab.parse(str(path))
        self.assertEqual(1, len(problems), problems)
        self.assertIn("more than one arm", problems[0])

    def test_one_boosted_row_prints_the_note_although_the_mean_is_low(self) -> None:
        _web_clocked(self.root, _clock(2.5), _clock(2.5))
        worker = self.root / "web-team-threads-worker.log"
        rows = [
            json.loads(x[len("WORKER RUN ") :]) for x in worker.read_text().splitlines() if x.startswith("WORKER RUN ")
        ]
        worker.unlink()
        for row, share in zip(rows, (0.2, 0.0, 0.0), strict=True):
            clock = "CLOCK " + json.dumps(_clock(2.5, share))
            (self.root / f"web-team-worker-{row['run']}.log").write_text(_page([row], clock=clock))
        self.assertIn("CLOCK BOOSTED team threads/worker: boosted share 0.20", _run("decide", str(self.root)))

    def test_the_nothreads_baseline_is_a_compared_pair_too(self) -> None:
        _web_clocked(self.root, _clock(2.5), _clock(2.5), nothreads=_clock(3.4, 0.9))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("threads/worker vs nothreads/inline", text)

    def test_clocks_are_means_over_the_arms_rows(self) -> None:
        _web_clocked(self.root, _clock(2.5), _clock(2.5))
        extra = [
            _row("team", "threads", "worker", i, 5.0 + i / 10, web=True, sim_mode="worker", start_handshake_ms=40.0)
            for i in (7, 8, 9)
        ]
        (self.root / "web-team-more.log").write_text(_page(extra, clock="CLOCK " + json.dumps(_clock(3.3))))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("fastest-core clock 2.90 vs 2.50 GHz", text)

    def test_rows_without_clock_data_behave_as_today(self) -> None:
        _write(self.root, common={"quality_used": "high"}, web=True)
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertNotIn("CLOCK", text)
        self.assertNotIn("Minstr", _run("report", str(self.root)))

    def test_clock_data_on_one_arm_only_is_no_verdict_and_says_so(self) -> None:
        _write(self.root, common={"quality_used": "high"}, web=True)
        _clocked(self.root, {("threads", "worker"): _clock(3.3, 0.7)})
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertNotIn("VERDICT GO", text)
        self.assertIn("CLOCK MISSING team threads/worker vs threads/inline: clock data on inline 0 of 3 rows", text)

    def test_a_page_without_its_clock_line_among_clocked_pages_is_no_verdict(self) -> None:
        _web_clocked(self.root, _clock(2.5), _clock(2.5))
        rows = [
            _row("team", "threads", "worker", i, 5.0 + i / 10, web=True, sim_mode="worker", start_handshake_ms=40.0)
            for i in (7, 8, 9)
        ]
        (self.root / "web-team-failed-clock.log").write_text(_page(rows))
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("CLOCK MISSING team threads/worker vs threads/inline: clock data on worker 3 of 6 rows", text)

    def test_the_nothreads_pair_is_judged_on_the_goal_loads_only(self) -> None:
        _write(self.root, loads={**BASE, "hordes300": 20.0}, common={"quality_used": "high"}, web=True)
        clocks = {
            ("threads", "inline"): _clock(2.5),
            ("threads", "worker"): _clock(2.5),
            ("nothreads", "inline"): _clock(2.5),
        }
        _clocked(self.root, clocks)
        hordes = self.root / "web-hordes300-nothreads-inline.log"
        hordes.write_text(hordes.read_text().replace(json.dumps(_clock(2.5)), json.dumps(_clock(3.4, 0.9))))
        text = _run("decide", str(self.root))
        self.assertNotIn("CLOCK MISMATCH", text)
        self.assertIn("VERDICT GO", text)
        self.assertIn("hordes300", text)

    def test_one_partly_boosted_row_is_no_verdict_although_the_means_agree(self) -> None:
        _web_clocked(self.root, _clock(2.6, 0.0), _clock(2.5))
        worker = self.root / "web-team-threads-worker.log"
        rows = [
            json.loads(x[len("WORKER RUN ") :]) for x in worker.read_text().splitlines() if x.startswith("WORKER RUN ")
        ]
        worker.unlink()
        for row, clock in zip(rows, (_clock(2.42), _clock(2.42), _clock(3.45, 0.7)), strict=True):
            (self.root / f"web-team-worker-{row['run']}.log").write_text(
                _page([row], clock="CLOCK " + json.dumps(clock))
            )
        text = _run("decide", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("CLOCK MISMATCH team threads/worker vs threads/inline: one row ran at 3.45 GHz", text)

    def test_a_boosted_worker_on_a_goal_load_prints_a_note_even_at_matching_clocks(self) -> None:
        _web_clocked(self.root, _clock(3.3, 0.7), _clock(3.3, 0.7))
        text = _run("decide", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertIn("CLOCK BOOSTED team threads/worker: boosted share 0.70", text)
        _web_clocked(self.root, _clock(2.5), _clock(2.5))
        self.assertNotIn("CLOCK BOOSTED", _run("decide", str(self.root)))

    def test_report_names_the_mismatch_without_failing_the_check_greps(self) -> None:
        _web_clocked(self.root, _clock(2.46, 0.02), _clock(3.32, 0.72))
        text = _run("report", str(self.root))
        self.assertIn("CLOCK MISMATCH team threads/worker vs threads/inline", text)
        self.assertNotIn("NOTE", text.replace("not isolated", ""))
        self.assertNotIn("NO VERDICT", text)

    def test_instructions_per_tick_and_frame_are_printed_when_present(self) -> None:
        perf = {"job_minstr_per_tick": 31.3, "main_minstr_per_frame": 18.1, "main_minstr_per_tick": 77.5}
        _web_clocked(self.root, _clock(2.5, 0.0, **perf), _clock(2.5, 0.0, **perf))
        text = _run("report", str(self.root))
        self.assertIn("Minstr", text)
        self.assertIn("31.30", text)
        self.assertIn("18.10", text)
        self.assertIn("77.50", text)
        self.assertIn("2.50", text)

    def test_an_unreadable_or_absurd_clock_line_is_named(self) -> None:
        for bad in (
            "CLOCK {nope",
            'CLOCK {"fastest_ghz": 0, "boosted_share": 0}',
            'CLOCK {"fastest_ghz": 2.5, "boosted_share": 1.5}',
            'CLOCK {"fastest_ghz": 2.5}',
            'CLOCK {"fastest_ghz": 2.5, "boosted_share": 0, "job_minstr_per_tick": -1}',
        ):
            with self.subTest(bad=bad):
                _web_clocked(self.root, _clock(2.5), bad)
                text = _run("decide", str(self.root))
                self.assertIn("NO VERDICT", text)
                self.assertIn("CLOCK line", text)

    def test_the_clock_does_not_hide_a_copied_capture(self) -> None:
        _web_clocked(self.root, _clock(2.5), _clock(2.5))
        lines = (self.root / "web-team-threads-worker.log").read_text().splitlines()
        copy = "\n".join([*lines[:-1], "CLOCK " + json.dumps(_clock(2.6))]) + "\n"
        (self.root / "web-team-copy.log").write_text(copy)
        self.assertIn("a copied capture", _run("decide", str(self.root)))

    def test_two_pages_in_one_file_keep_their_own_clock(self) -> None:
        first = _page([_row("team", "threads", "inline", 1, 9.0)], clock="CLOCK " + json.dumps(_clock(2.4)))
        second = _page([_row("team", "threads", "inline", 2, 9.1)], clock="CLOCK " + json.dumps(_clock(3.4)))
        path = self.root / "web-two.log"
        path.write_text(first + second)
        runs, problems = worker_ab.parse(str(path))
        self.assertEqual(problems, [])
        self.assertEqual([r["clock"]["fastest_ghz"] for r in runs], [2.4, 3.4])

    def test_native_pairs_are_compared_too(self) -> None:
        _write_native(self.root)
        _clocked(self.root, {("threads", "inline"): _clock(2.42), ("threads", "worker"): _clock(3.5, 1.0)})
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("NO VERDICT", text)
        self.assertIn("team threads/worker vs threads/inline", text)
        self.assertIn("late_game_3v3 threads/worker vs threads/inline", text)

    def test_native_hordes300_is_report_only_for_the_clock_too(self) -> None:
        _write_native(self.root)
        rows = [
            _row("hordes300", "threads", a, 1, 30.0, web=False, isolated=False, quality_param="high")
            for a in ("inline", "worker")
        ]
        clocks = {("threads", "inline"): _clock(2.42), ("threads", "worker"): _clock(2.43)}
        _clocked(self.root, clocks)
        for arm, ghz in (("inline", 2.42), ("worker", 3.5)):
            mine = [r for r in rows if r["arm"] == arm]
            (self.root / f"web-hordes300-{arm}.log").write_text(
                _page(mine, clock="CLOCK " + json.dumps(_clock(ghz, 1.0 if ghz > 3 else 0.0)))
            )
        text = _run("decide", "--max-job-p99", "33.3", str(self.root))
        self.assertIn("VERDICT GO", text)
        self.assertNotIn("hordes300 threads/worker vs", text)


class SelfTest(unittest.TestCase):
    """A complete synthetic control set decides; one field changed at a time names its own rejection."""

    GUARDS = (
        "--max-refusal-share", "0.05", "--min-worst-pace", "29", "--tick-rate-tolerance", "0.5",
        "--max-refusal-streak", "5", "--max-job-p99", "33.3",
    )  # fmt: skip

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        _write(self.root, loads={**BASE, "late_game_3v3": 14.0}, common={"quality_used": "high"}, web=True)
        self.team = self.root / "web-team-threads.log"

    def decide(self) -> str:
        return _run("decide", *self.GUARDS, str(self.root))

    def test_control_set_gives_a_verdict(self) -> None:
        text = self.decide()
        self.assertIn("VERDICT GO", text)
        self.assertNotIn("NO VERDICT", text)
        self.assertIn("guard refusal_streak_max: ok (worker worst", text)
        self.assertNotIn("unset", text)

    def test_an_inline_row_relabelled_worker(self) -> None:
        _patch(self.team, arm="inline", run=3, set={"arm": "worker"})
        text = self.decide()
        self.assertIn("NO VERDICT", text)
        self.assertIn("RUN header (3, 'inline') contradicts the row", text)
        _write(self.root, loads={**BASE, "late_game_3v3": 14.0}, common={"quality_used": "high"}, web=True)
        _patch(self.team, arm="worker", run=3, set={"sim_mode": "inline"})
        text = self.decide()
        self.assertIn("NO VERDICT", text)
        self.assertIn("web worker row: sim_mode is 'inline'", text)

    def test_one_run_at_low_quality(self) -> None:
        _patch(self.team, run=2, set={"quality_used": "low"})
        text = self.decide()
        self.assertIn("NO VERDICT", text)
        self.assertIn("team: quality_used differs", text)

    def test_web_record_validity(self) -> None:
        original = self.team.read_text()
        for field, changes, drop in (
            ("isolated", {"isolated": False}, ()),
            ("build", {"build": "none"}, ()),
            ("sim_mode", {"sim_mode": "inline-fallback"}, ()),
            ("start_handshake_ms", {}, ("start_handshake_ms",)),
        ):
            with self.subTest(field=field):
                _patch(self.team, arm="worker", run=1, set=changes, drop=drop)
                text = self.decide()
                self.assertIn("NO VERDICT", text)
                self.assertIn(f"web worker row: {field} ", text)
                self.assertNotIn("VERDICT GO", text)
                self.team.write_text(original)

    def reject(self, needle: str) -> None:
        text = self.decide()
        self.assertIn("NO VERDICT", text)
        self.assertNotIn("VERDICT GO", text)
        self.assertIn(needle, text)

    def test_a_malformed_measurement_names_its_field(self) -> None:
        job = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 7.0, "max": 8.0}
        original = self.team.read_text()
        for key, value in (
            ("tick_rate", float("inf")), ("tick_rate", float("nan")), ("refusal_streak_max", -8),
            ("refusal_streak_max", True), ("refusal_streak_max", None), ("refusal_streak_max", "5"),
            ("refusal_streak_max", float("nan")), ("frames", -1), ("job_ms", {**job, "p99": True}),
            ("missed_share", 1.5), ("depth_at_cap_share", None),
        ):  # fmt: skip
            with self.subTest(key=key, value=value):
                _patch(self.team, arm="worker", run=1, set={key: value})
                self.reject(key.split(".")[0] if key != "job_ms" else "job_ms.p99")
                self.team.write_text(original)

    def test_a_missing_quality_or_a_bad_handshake(self) -> None:
        original = self.team.read_text()
        for key, bad in (
            ("quality_used", None),
            ("quality_used", "pending"),
            ("build", None),
            ("build", ""),
            ("build", "   "),
        ):
            with self.subTest(key=key, bad=bad):
                for each in self.root.glob("*.log"):
                    _patch(
                        each, set={key: bad}, drop=("quality_used",) if bad is None and key == "quality_used" else ()
                    )
                self.reject(key)
                _write(self.root, loads={**BASE, "late_game_3v3": 14.0}, common={"quality_used": "high"}, web=True)
        for value in (None, float("nan"), float("inf"), -1, "pending", True):
            with self.subTest(value=value):
                _patch(self.team, arm="worker", run=1, set={"start_handshake_ms": value})
                self.reject("web worker row: start_handshake_ms is")
                self.team.write_text(original)

    def test_contradicting_labels_are_named(self) -> None:
        original = self.team.read_text()
        _patch(self.team, arm="inline", set={"sim_mode": "worker"})
        self.reject("web inline row: sim_mode is 'worker'")
        self.team.write_text(original)
        _patch(self.team, arm="worker", run=1, set={"sim_mode": "inline-fallback"}, drop=("web",))
        self.reject("web is None")
        self.team.write_text(original)
        self.team.write_text(original.replace("RUN 1 arm=worker", "RUN 1 arm=inline", 1))
        self.reject("RUN header")
        _patch(self.team, arm="inline", set={"export": "nothreads"})
        self.team.write_text(self.team.read_text().replace("RUN 1 arm=inline", "RUN 1 arm=worker", 1))
        self.reject("export")

    def test_a_window_that_is_not_the_measured_length(self) -> None:
        for each in self.root.glob("*.log"):
            text = re.sub(r"^DIGEST .*\n", "", each.read_text(), flags=re.M)
            each.write_text(text.replace("WORKER RUN ", "DIGEST tick=600 aa600\nWORKER RUN "))
            _patch(each, set={"end_tick": 600})
        self.reject("window")

    def test_one_bad_worker_run_between_healthy_runs_fails_its_guard(self) -> None:
        # Owner rule (user, 2026-11-30): the limit guards judge the worst worker run, not the median.
        stall = {"n": 1800, "p50": 4.0, "p95": 6.0, "p99": 99.0, "max": 100.0}
        for guard, changes in (
            ("refusal_streak_max", {"refusal_streak_max": 900}),
            ("refusal_share", {"room_refusals": 900}),
            ("pace_worst_2s_tps", {"pace_worst_2s_tps": 3.0}),
            ("job_ms.p99", {"job_ms": stall}),
            ("tick_rate", {"tick_rate": 15.0}),
        ):
            with self.subTest(guard=guard):
                original = self.team.read_text()
                _patch(self.team, arm="worker", run=2, set=changes)
                text = self.decide()
                self.assertIn(f"guard {guard}: FAIL", text)
                self.assertNotIn("VERDICT GO", text)
                self.team.write_text(original)


if __name__ == "__main__":
    unittest.main()
