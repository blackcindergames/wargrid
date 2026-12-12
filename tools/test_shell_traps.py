import os
import re
import shutil
import signal
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

TOOLS = Path(__file__).parent
# A gate or shard whose grandchild is orphaned at once: only a process group still reaches it.
# The mv makes the pid file appear complete.
STUB = '#!/bin/sh\n(sleep 300 & echo $! > "$PIDS/$$.tmp" && mv "$PIDS/$$.tmp" "$PIDS/$$.pid")\nsleep 300\n'
GATES = ("ensure_venv", "run_lint", "run_warnings", "run_python_checks", "run_shell_checks", "check_public")


def alive(pid: int) -> bool:
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    return True


def reap(pids: list[int]) -> None:
    for pid in pids:
        if alive(pid):
            os.kill(pid, signal.SIGKILL)


class TrapsKillGrandchildren(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root, True)
        (self.root / "tools").mkdir()
        self.pids = self.root / "pids"
        self.pids.mkdir()

    def stub(self, name: str, body: str = STUB) -> Path:
        path = self.root / "tools" / name
        path.write_text(body)
        path.chmod(0o755)
        return path

    def run_and_term(self, script: str, expected: int, env: dict[str, str]):
        shutil.copy(TOOLS / script, self.root / "tools" / script)
        with (self.root / "out.log").open("w") as out:
            proc = subprocess.Popen(
                ["sh", f"tools/{script}"],
                cwd=self.root,
                env={**os.environ, "PIDS": str(self.pids), **env},
                stdout=out,
                stderr=subprocess.DEVNULL,
            )
        self.addCleanup(proc.kill)
        deadline = time.monotonic() + 10
        while len(list(self.pids.glob("*.pid"))) < expected and time.monotonic() < deadline:
            time.sleep(0.05)
        grandchildren = [int(p.read_text()) for p in self.pids.glob("*.pid")]
        self.assertEqual(len(grandchildren), expected, "stubs did not all start")
        self.addCleanup(reap, grandchildren)
        proc.send_signal(signal.SIGTERM)
        self.assertEqual(proc.wait(10), 1)
        deadline = time.monotonic() + 3
        while any(alive(p) for p in grandchildren) and time.monotonic() < deadline:
            time.sleep(0.05)
        self.assertEqual([p for p in grandchildren if alive(p)], [], "grandchildren outlived the trap")

    def test_run_checks(self):
        self.stub("ensure_venv.sh", "#!/bin/sh\n")
        for gate in GATES[1:]:
            self.stub(f"{gate}.sh")
        self.run_and_term("run_checks.sh", len(GATES) - 1, {})

    def test_run_bench_pairs(self):
        engine = self.stub(
            "fake_godot",
            '#!/bin/sh\n[ "$1" = --version ] && { echo 1.0.official.0; exit 0; }\n' + STUB.removeprefix("#!/bin/sh\n"),
        )
        for rel in ("perf_pairs.py", "perf_record.py", "check_godot.sh"):
            shutil.copy(TOOLS / rel, self.root / "tools" / rel)
        (self.root / ".github/workflows").mkdir(parents=True)
        (self.root / ".github/workflows/ci.yml").write_text("  GODOT_VERSION: 1.0\n")
        (self.root / "game").mkdir()
        (self.root / "game" / ".keep").write_text("")
        git_env = {
            **os.environ,
            "GIT_AUTHOR_NAME": "t",
            "GIT_AUTHOR_EMAIL": "t@t",
            "GIT_COMMITTER_NAME": "t",
            "GIT_COMMITTER_EMAIL": "t@t",
        }
        for args in (("init", "-q"), ("add", "game"), ("commit", "-qm", "init")):
            subprocess.run(["git", *args], cwd=self.root, env=git_env, capture_output=True, check=True)
        self.run_and_term("run_bench_pairs.sh", 1, {"PERF_REF": "HEAD", "GODOT_BIN": str(engine)})
        work = re.search(r"^PAIR WORK (\S+)", (self.root / "out.log").read_text(), re.M)
        self.assertIsNotNone(work)
        self.assertFalse(Path(work.group(1)).exists(), "the work directory outlived the trap")  # type: ignore[union-attr]

    def test_run_tests(self):
        engine = self.stub("fake_tests")
        godot = self.stub("fake_godot", "#!/bin/sh\necho 1.0.official.0\n")
        shutil.copy(TOOLS / "check_godot.sh", self.root / "tools" / "check_godot.sh")
        (self.root / ".github/workflows").mkdir(parents=True)
        (self.root / ".github/workflows/ci.yml").write_text("  GODOT_VERSION: 1.0\n")
        env = {
            "WARGRID_TEST_EXE": str(engine),
            "WARGRID_TEST_SHARDS": "2",
            "WARGRID_TEST_ONLY": "",
            "GODOT_BIN": str(godot),
        }
        self.run_and_term("run_tests.sh", 2, env)


class RunTestsOutput(unittest.TestCase):
    def test_per_match_pump_lines_stay_out_of_the_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tools").mkdir()
            (root / ".github/workflows").mkdir(parents=True)
            (root / ".github/workflows/ci.yml").write_text("  GODOT_VERSION: 1.0\n")
            shutil.copy(TOOLS / "run_tests.sh", root / "tools" / "run_tests.sh")
            shutil.copy(TOOLS / "check_godot.sh", root / "tools" / "check_godot.sh")
            exe = root / "fake_tests"
            exe.write_text(
                "#!/bin/sh\necho 'SIM PUMP worker'\necho 'SIM PUMP inline: the Settings row is off'\n"
                "echo 'SIM PUMP inline-fallback: the worker stopped this session'\necho 'SIM PUMP FAILED boom'\n"
                "echo 'CASES 1 CHECKS 1 FAILURES 0'\necho 'SIM PUMPS worker=1 forced=0 fallback=0 inline=0'\n"
            )
            exe.chmod(0o755)
            godot = root / "fake_godot"
            godot.write_text("#!/bin/sh\necho 1.0.official.0\n")
            godot.chmod(0o755)
            env = {
                **os.environ,
                "WARGRID_TEST_EXE": str(exe),
                "WARGRID_TEST_SHARDS": "1",
                "WARGRID_TEST_ONLY": "",
                "GODOT_BIN": str(godot),
            }
            out = subprocess.run(
                ["sh", "tools/run_tests.sh"], check=False, cwd=root, env=env, capture_output=True, text=True
            ).stdout
            self.assertNotRegex(out, r"(?m)^SIM PUMP (worker|inline)")
            self.assertIn("SIM PUMP FAILED boom", out)
            self.assertIn("SIM PUMPS worker=1", out)


class ImportStamp(unittest.TestCase):
    def test_another_engine_imports_again(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tools").mkdir()
            (root / "game").mkdir()
            (root / ".github/workflows").mkdir(parents=True)
            (root / ".github/workflows/ci.yml").write_text("  GODOT_VERSION: 1.0\n")
            shutil.copy(TOOLS / "run_tests.sh", root / "tools" / "run_tests.sh")
            shutil.copy(TOOLS / "check_godot.sh", root / "tools" / "check_godot.sh")
            godot = root / "fake_godot"
            godot.write_text(
                '#!/bin/sh\ncase "$*" in\n--version) echo "$FAKE_VERSION" ;;\n*--import*) echo import >> "$IMPORTS" ;;\n'
                "*) echo 'CASES 1 CHECKS 1 FAILURES 0' ;;\nesac\n"
            )
            godot.chmod(0o755)
            imports = root / "imports"
            env = {**os.environ, "GODOT_BIN": str(godot), "WARGRID_TEST_SHARDS": "1", "IMPORTS": str(imports)}
            env.pop("WARGRID_TEST_EXE", None)
            for version in ("1.0.official.a", "1.0.official.a", "1.0.official.b"):
                result = subprocess.run(
                    ["sh", "tools/run_tests.sh"],
                    check=False,
                    cwd=root,
                    env={**env, "FAKE_VERSION": version},
                    capture_output=True,
                )
                self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(imports.read_text().count("import"), 2, "one engine reuses its import, another does not")


if __name__ == "__main__":
    unittest.main()
