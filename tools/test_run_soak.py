import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import soak_report

TOOLS = Path(__file__).parent
HASH = "0123456789abcdef"

# Stands in for gcloud: logs every call, shows the host's code on its second look, and reports a client done on the second poll.
STUB = r"""
import json, re, sys
from pathlib import Path
state = Path(sys.argv[1]); kind = sys.argv[2]; argv = sys.argv[3:]
seen = json.loads(state.read_text()) if state.exists() else {"calls": [], "n": {}}
seen["calls"].append([kind, *argv])
cmd = argv[argv.index("--command") + 1] if "--command" in argv else ""
vm = next(a for a in argv if "@" in a).split("@")[1].split(":")[0]
def count(key):
    seen["n"][key] = seen["n"].get(key, 0) + 1
    return seen["n"][key]
code, out = 0, ""
if "NETCLIENT WELCOME SEAT 1 CODE" in cmd and "grep" in cmd:
    if count("code") >= 2: out = "NETCLIENT WELCOME SEAT 1 CODE QX7K AT 12"
    else: code = 1
elif "grep -m1" in cmd:
    out = "NETCLIENT WELCOME SEAT %s CODE QX7K AT 13" % re.search(r"SEAT (\d)", cmd).group(1)
elif cmd.split("&& ", 1)[-1].startswith("cat ") and cmd.endswith("/done"):
    if "SSHFLAKY" in sys.argv[1] and count("flaky-" + vm) == 1: code = 255
    elif "NEVER_DONE" in sys.argv[1] or count("poll-" + vm) < 2: code = 1
    else: out = "0 1030"
if kind == "scp" and "FAILCOPY" in sys.argv[1] and vm == "iad": code = 1
state.write_text(json.dumps(seen))
print(out)
sys.exit(code)
"""


def telemetry(seat: int, **changes) -> dict:
    return {
        "seat": seat,
        "end": "stopped",
        "reason": "",
        "tick": 900,
        "connected_ms": 90000,
        "command_n": 4,
        "command_p50_ms": 20.0,
        "command_p95_ms": 31.5,
        "rtt_n": 80,
        "rtt_p95_ms": 44.0,
        "waits": 3,
        "longest_wait_ms": 120.0,
        "wait_p95_ms": 90.0,
        "waits_over_100ms": 1,
        "frames_sent": 10,
        "frames_received": 20,
        "map": "ashfall",
        "seed": 7,
        "starts": [4, 5, 3, 8, 1, 7],
        "seats": [1, 2, 3],
        "bots": [{"faction": "china", "player": 4}, {"faction": "frc", "player": 5}, {"faction": "usa", "player": 6}],
        "teams": [1, 1, 1, 2, 2, 2],
        **changes,
    }


class DryRun(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root, True)
        (self.root / "stub.py").write_text(STUB)
        self.state = self.root / "state.json"

    def soak(self, *extra: str, state: Path | None = None) -> subprocess.CompletedProcess:
        stub = f"{sys.executable} {self.root / 'stub.py'} {state or self.state}"
        env = {
            **os.environ,
            "SOAK_SSH": f"{stub} ssh",
            "SOAK_SCP": f"{stub} scp",
            "SOAK_POLL_SEC": "0",
            "SOAK_STEP_SEC": "0",
            "SOAK_REPORT": "echo REPORT",
        }
        return subprocess.run(
            [
                "sh",
                str(TOOLS / "run_soak.sh"),
                "--run",
                "r1",
                "--relay",
                "wss://relay.example/ws",
                "--cap-min",
                "5",
                "--out",
                str(self.root / "out"),
                "--args",
                "--map ashfall --seed 7 --seat-script opponent --stop-at-tick 54000",
                "--host-args",
                "--seats 3 --pump",
                "--guest-args",
                "--faction usa",
                *extra,
            ],
            capture_output=True,
            text=True,
            check=False,
            env=env,
            timeout=60,
        )

    def calls(self) -> list[list[str]]:
        return json.loads(self.state.read_text())["calls"]

    @staticmethod
    def command(call: list[str]) -> str:
        return call[call.index("--command") + 1] if "--command" in call else ""

    def first(self, calls: list[list[str]], kind: str, vm: str, text: str) -> int:
        return next(
            i
            for i, c in enumerate(calls)
            if c[0] == kind and f"agent@{vm}" in " ".join(c) and text in self.command(c) + " ".join(c)
        )

    def test_sequence_host_first_code_guests_wait_copy_back(self):
        run = self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a", "--guest", "hel:europe-north1-a")
        self.assertEqual(run.returncode, 0, run.stderr)
        calls = self.calls()
        order = [
            self.first(calls, "ssh", "fra", "mkdir -p runs/r1/fra"),
            self.first(calls, "ssh", "fra", "SEAT 1 CODE"),
            self.first(calls, "ssh", "iad", "mkdir -p runs/r1/iad"),
            self.first(calls, "ssh", "iad", "SEAT 2"),
            self.first(calls, "ssh", "hel", "mkdir -p runs/r1/hel"),
            self.first(calls, "ssh", "hel", "SEAT 3"),
            self.first(calls, "ssh", "fra", "cat runs/r1/fra/done"),
            self.first(calls, "scp", "fra", "runs/r1/fra"),
        ]
        self.assertEqual(
            order, sorted(order), "host, its code, guest 2, seat 2, guest 3, seat 3, the done polls, then the copies"
        )
        self.assertLess(
            self.first(calls, "ssh", "hel", "cat runs/r1/hel/done"), self.first(calls, "scp", "fra", "runs/r1/fra")
        )
        self.assertLess(self.first(calls, "scp", "fra", "runs/r1/fra"), self.first(calls, "scp", "iad", "runs/r1/iad"))
        self.assertLess(self.first(calls, "scp", "iad", "runs/r1/iad"), self.first(calls, "scp", "hel", "runs/r1/hel"))
        self.assertIn("REPORT " + str(self.root / "out" / "r1"), run.stdout)

    def test_every_call_names_its_zone_and_quiet_and_the_agent_user(self):
        self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        zones = {"fra": "europe-west3-a", "iad": "us-east4-a"}
        for call in self.calls():
            self.assertEqual(call[0] in ("ssh", "scp"), True)
            self.assertIn("--quiet", call)
            vm = next(a for a in call if "@" in a).split("@")[1].split(":")[0]
            self.assertEqual(call[call.index("--zone") + 1], zones[vm])
            self.assertTrue(any(a.startswith("agent@") for a in call))

    def test_client_command_lines(self):
        self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        starts = {c[1].split("@")[1]: self.command(c) for c in self.calls() if "setsid" in self.command(c)}
        self.assertIn("--match new", starts["fra"])
        self.assertIn("--seats 3 --pump", starts["fra"])
        self.assertIn("--match QX7K", starts["iad"])
        self.assertIn("--faction usa", starts["iad"])
        self.assertNotIn("--seats", starts["iad"])
        for line in starts.values():
            self.assertNotIn("--uncapped", line)
            self.assertIn("--relay wss://relay.example/ws", line)
            self.assertIn("--seat-script opponent", line)

    def test_cap_stops_every_client_and_still_copies_back(self):
        state = self.root / "NEVER_DONE.json"
        self.state = state
        run = self.soak("--cap-min", "0", "--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a", state=state)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("cap of 0 min reached", run.stdout)
        calls = self.calls()
        for vm in ("fra", "iad"):
            self.assertLess(self.first(calls, "ssh", vm, "pkill"), self.first(calls, "scp", vm, "runs/r1"))

    def test_no_room_code_stops_the_host_and_starts_no_guest(self):
        stub = self.root / "stub.py"
        stub.write_text(STUB.replace('count("code") >= 2', "False"))
        run = self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        self.assertEqual(run.returncode, 1)
        self.assertIn("no room code", run.stderr)
        calls = self.calls()
        self.assertFalse(any("iad" in " ".join(c) for c in calls))
        self.assertTrue(any("pkill" in self.command(c) and "fra" in " ".join(c) for c in calls))

    def test_client_paths_are_anchored_on_home_not_the_game_dir(self):
        self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        start = next(
            self.command(c) for c in self.calls() if "setsid" in self.command(c) and "agent@fra" in " ".join(c)
        )
        self.assertIn("rm -rf runs/r1/fra && mkdir -p runs/r1/fra", start)
        self.assertIn("d=$HOME/soak/runs/r1/fra;", start)
        for flag in ("--hash-log", "--command-log", "--report-dir"):
            value = start.split(f"{flag} ")[1].split()[0]
            self.assertTrue(value.startswith("$d"), f"{flag} {value} must not be relative to --path game")

    def test_a_run_without_stop_at_tick_is_refused_before_any_call(self):
        run = self.soak(
            "--args",
            "--map ashfall --seat-script opponent",
            "--host",
            "fra:europe-west3-a",
            "--guest",
            "iad:us-east4-a",
        )
        self.assertEqual(run.returncode, 1)
        self.assertIn("--stop-at-tick", run.stderr)
        self.assertFalse(self.state.exists())

    def test_the_cap_stop_kills_only_this_runs_client(self):
        self.state = self.root / "NEVER_DONE.json"
        self.soak("--cap-min", "0", "--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a", state=self.state)
        kills = [self.command(c) for c in self.calls() if "pkill" in self.command(c)]
        self.assertTrue(kills and all("runs/r1/" in kill and "/s.tsv" in kill for kill in kills), kills)

    def test_one_failed_copy_does_not_stop_the_others_or_the_report(self):
        self.state = self.root / "FAILCOPY.json"
        run = self.soak(
            "--host",
            "fra:europe-west3-a",
            "--guest",
            "iad:us-east4-a",
            "--guest",
            "hel:europe-north1-a",
            state=self.state,
        )
        self.assertEqual(run.returncode, 1)
        self.assertIn("no reports from: iad", run.stderr)
        self.assertIn("REPORT", run.stdout)
        self.first(self.calls(), "scp", "hel", "runs/r1/hel")
        self.assertEqual((self.root / "out" / "r1" / "wrapper-exit").read_text().strip(), "1")

    def test_a_rerun_clears_the_old_copy_before_the_scp(self):
        stale = self.root / "out" / "r1" / "fra" / "stale.txt"
        stale.parent.mkdir(parents=True)
        stale.write_text("old")
        self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        self.assertFalse(stale.exists())

    def test_the_vm_client_runs_without_the_thread_override(self):
        self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a")
        start = next(self.command(c) for c in self.calls() if "setsid" in self.command(c))
        self.assertIn("unset WARGRID_SIM_THREAD;", start)

    def test_a_clean_run_leaves_the_exit_marker_and_a_flaky_ssh_is_logged(self):
        self.state = self.root / "SSHFLAKY.json"
        run = self.soak("--host", "fra:europe-west3-a", "--guest", "iad:us-east4-a", state=self.state)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("ssh to fra failed while polling", run.stdout)
        self.assertEqual((self.root / "out" / "r1" / "wrapper-exit").read_text().strip(), "0")


ORACLE_STUB = r"""
import os, sys
from pathlib import Path
args = sys.argv[1:]
Path(os.environ["STUB_ARGV"]).write_text(" ".join(args))
rows = Path(os.environ["STUB_ROWS"]).read_text()
if os.environ["STUB_MODE"] == "ok":
    Path(args[args.index("--hash-log") + 1]).write_text(rows)
    print("NETCLIENT END oracle_overrun TICK", args[args.index("--oracle-ticks") + 1])
else:
    print("NETCLIENT END ended_protocol TICK 0 WINNER - REASON bad roster")
"""


def trace(count: int, *, bad_at: int | None = None) -> str:
    return "".join(f"{i * 30}\t{'f' * 16 if i == bad_at else HASH}\n" for i in range(count))


class Report(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root, True)
        (self.root / "oracle_stub.py").write_text(ORACLE_STUB)
        (self.root / "oracle_rows.tsv").write_text(trace(31))
        self.run_dir = self.root / "run"

    def vm(self, name: str, seat: int | None, rows: int | None = 31, **changes):
        folder = self.run_dir / name
        folder.mkdir(parents=True)
        (folder / "start").write_text("1000\n")
        (folder / "done").write_text("0 1900\n")
        if seat is not None:
            (folder / f"telemetry-seat{seat}.json").write_text(json.dumps(telemetry(seat, **changes)))
        if rows is not None:
            (folder / "s.tsv").write_text(trace(rows))
            (folder / "s.cmd").write_text("")

    def report(self, mode: str = "ok", cwd: Path | None = None) -> tuple[int, str]:
        argv = self.root / "argv.txt"
        client = f"{sys.executable} {self.root / 'oracle_stub.py'}"
        env = {
            "WARGRID_CLIENT": client,
            "STUB_MODE": mode,
            "STUB_ARGV": str(argv),
            "STUB_ROWS": str(self.root / "oracle_rows.tsv"),
        }
        out = io.StringIO()
        old = os.getcwd()
        os.chdir(cwd or old)
        self.addCleanup(os.chdir, old)
        with mock.patch.dict(os.environ, env), contextlib.redirect_stdout(out):
            code = soak_report.main(Path(os.path.relpath(self.run_dir)) if cwd else self.run_dir)
        return code, out.getvalue()

    def test_oracle_replays_the_recorded_setup_to_the_recorded_end(self):
        args = soak_report.oracle_args(telemetry(1, tick=54123), Path("host/s.cmd"), Path("run/oracle.tsv"))
        text = " ".join(args)
        for want in (
            "--replay-log host/s.cmd",
            "--map ashfall",
            "--seed 7",
            "--seats 1,2,3",
            "--bots 4:china,5:frc,6:usa",
            "--teams 1,1,1,2,2,2",
            "--starts 4,5,3,8,1,7",
            "--oracle-ticks 54123",
            "--hash-log run/oracle.tsv",
        ):
            self.assertIn(want, text)
        self.assertNotIn("--oracle-ticks 900", text)
        self.assertNotIn("--starts", " ".join(soak_report.oracle_args(telemetry(1, starts=[]), Path("a"), Path("b"))))

    def test_seat_line_carries_every_number_and_the_tick_rate(self):
        line = soak_report.seat_line({**telemetry(2, reason="player 1 disconnected"), "vm": "iad", "wall_s": 1830})
        for want in (
            "seat 2 iad",
            "end=stopped",
            "reason='player 1 disconnected'",
            "tick=900",
            "tps=10.0",
            "wall_min=30.5",
            "cmd n=4 p50=20.0 p95=31.5",
            "rtt n=80 p95=44.0",
            "waits=3 p95=90.0 longest=120.0 ms over100ms=1",
            "sent=10 received=20",
        ):
            self.assertIn(want, line)

    def test_hashes_compare_up_to_the_shorter_log(self):
        (self.root / "a.tsv").write_text(trace(4))
        (self.root / "b.tsv").write_text(trace(2))
        self.assertEqual(soak_report.compare_prefix(self.root / "a.tsv", self.root / "b.tsv"), (True, 2, ""))
        (self.root / "b.tsv").write_text(trace(2, bad_at=1))
        self.assertEqual(
            soak_report.compare_prefix(self.root / "a.tsv", self.root / "b.tsv"),
            (False, 2, "first difference at tick 30"),
        )

    def test_every_seat_is_compared_with_the_oracle_and_shows_its_rows(self):
        self.vm("fra", 1)
        self.vm("iad", 2, rows=20)
        self.vm("hel", 3)
        code, out = self.report()
        self.assertEqual(code, 0, out)
        self.assertIn("seat 2 hashes equal over 20 rows against the oracle", out)
        self.assertIn("seat 1 hashes equal over 31 rows against the oracle", out)
        self.assertEqual(out.splitlines()[-1], "SOAK OK; uncompared seats: []")

    def test_a_seat_that_differs_or_ended_in_a_desync_fails_the_run(self):
        self.vm("fra", 1)
        self.vm("iad", 2, end="ended_desync")
        code, out = self.report()
        self.assertEqual(code, 1)
        self.assertIn("DESYNC ended seats [2]", out)
        shutil.rmtree(self.run_dir)
        self.vm("fra", 1)
        (self.run_dir / "fra" / "s.tsv").write_text(trace(31, bad_at=7))
        code, out = self.report()
        self.assertEqual(code, 1)
        self.assertIn("seat 1 hashes DIFFERS (first difference at tick 210)", out)

    def test_a_seat_that_ended_before_the_start_fails_the_run_as_uncompared(self):
        self.vm("fra", 1)
        self.vm("iad", 2, rows=None, end="ended_relay", reason="connection to relay lost")
        self.vm("hel", 3)
        code, out = self.report()
        self.assertEqual(code, 1, out)
        self.assertIn("seat 2 iad wrote no hash log (end=ended_relay), not compared", out)
        self.assertEqual(out.splitlines()[-1], "SOAK FAILED; uncompared seats: [2]")
        self.assertEqual(json.loads((self.run_dir / "soak-summary.json").read_text())["uncompared"], [2])

    def test_a_seat_of_the_roster_with_no_folder_is_uncompared_too(self):
        self.vm("fra", 1)
        self.vm("hel", 3)
        code, out = self.report()
        self.assertEqual(code, 1, out)
        self.assertEqual(out.splitlines()[-1], "SOAK FAILED; uncompared seats: [2]")

    def test_an_oracle_that_ends_in_a_protocol_error_is_not_ok_even_at_exit_0(self):
        self.vm("fra", 1)
        code, out = self.report(mode="protocol")
        self.assertEqual(code, 1)
        self.assertIn("oracle replay FAILED", out)
        self.assertIn("seat 1 hashes equal over 31 rows against the host", out)

    def test_a_host_that_ended_before_the_start_has_no_oracle_and_no_crash(self):
        self.vm("fra", 1, rows=None, **{"end": "ended_relay"})
        telemetry_file = self.run_dir / "fra" / "telemetry-seat1.json"
        data = json.loads(telemetry_file.read_text())
        data.pop("map")
        telemetry_file.write_text(json.dumps(data))
        self.vm("iad", 2)
        code, out = self.report()
        self.assertEqual(code, 1)
        self.assertIn("the host ended before the start (ended_relay)", out)

    def test_a_vm_without_telemetry_is_listed_with_its_done_file(self):
        self.vm("fra", 1)
        self.vm("iad", None, rows=None)
        _, out = self.report()
        self.assertIn("SOAK iad wrote no telemetry (done: 0 1900)", out)

    def test_the_oracle_runs_on_absolute_paths_from_any_directory(self):
        self.vm("fra", 1)
        self.report(cwd=self.root)
        argv = (self.root / "argv.txt").read_text().split()
        for flag in ("--replay-log", "--hash-log"):
            self.assertTrue(Path(argv[argv.index(flag) + 1]).is_absolute(), flag)


if __name__ == "__main__":
    unittest.main()
