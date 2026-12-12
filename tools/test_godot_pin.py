import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CI = (ROOT / ".github/workflows/ci.yml").read_text()
RELEASE = (ROOT / ".github/workflows/release.yml").read_text()


def env_value(text: str, key: str) -> str:
    found = re.search(rf"^  {key}: *(\S+)$", text, re.M)
    assert found, key
    return found.group(1)


VERSION = env_value(CI, "GODOT_VERSION")  # the release tag, like 4.8-stable
DOTTED = VERSION.replace("-", ".")  # what --version starts with and the templates folder is named


class EveryCopyFollowsThePin(unittest.TestCase):
    """An engine upgrade that misses one copy of the pin fails here, not in a later run on the old engine."""

    def test_ci_archives_and_templates(self) -> None:
        for key in ("zip", "executable"):
            names = re.findall(rf"^ +{key}: (\S+)$", CI, re.M)
            self.assertEqual(len(names), 2, key)
            for name in names:
                self.assertTrue(name.startswith(f"Godot_v{VERSION}_"), name)
        folders = re.findall(r"^ +templates: (\S+)$", CI, re.M)
        self.assertEqual(len(folders), 2)
        for folder in folders:
            self.assertTrue(folder.endswith(f"/export_templates/{DOTTED}"), folder)

    def test_release_uses_the_ci_linux_archive(self) -> None:
        linux = re.search(r"platform: linux\n(?: +\w+: .*\n)*? +zip: (\S+)\n +executable: (\S+)\n +sha256: (\S+)\n", CI)
        assert linux
        self.assertEqual(env_value(RELEASE, "GODOT_VERSION"), VERSION)
        self.assertEqual(env_value(RELEASE, "TEMPLATES_SHA256"), env_value(CI, "TEMPLATES_SHA256"))
        self.assertEqual(
            (
                env_value(RELEASE, "GODOT_ZIP"),
                env_value(RELEASE, "GODOT_EXECUTABLE"),
                env_value(RELEASE, "GODOT_SHA256"),
            ),
            linux.groups(),
        )
        self.assertIn(f"path: ~/.local/share/godot/export_templates/{DOTTED}\n", RELEASE)

    def test_capture_image_and_docs(self) -> None:
        dockerfile = (ROOT / "tools/capture/Dockerfile").read_text()
        self.assertIn(f"ARG GODOT_VERSION={VERSION}\n", dockerfile)
        human = VERSION.replace("-", " ")
        self.assertIn(f"Godot {human}", (ROOT / "README.md").read_text())
        self.assertIn(f"Use Godot **{human}**", (ROOT / "docs/development.md").read_text())
        self.assertIn(f"wargrid-capture:{VERSION}` today", (ROOT / "docs/guide/13-testing-and-tooling.md").read_text())


class CheckGodot(unittest.TestCase):
    def check(self, reported: str, override: str = "") -> int:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tools").mkdir()
            shutil.copy(ROOT / "tools/check_godot.sh", root / "tools")
            (root / ".github/workflows").mkdir(parents=True)
            (root / ".github/workflows/ci.yml").write_text("  GODOT_VERSION: 4.8-stable\n")
            engine = root / "godot"
            engine.write_text(f"#!/bin/sh\necho {reported}\n")
            engine.chmod(0o755)
            env = {k: v for k, v in os.environ.items() if k != "WARGRID_GODOT_OVERRIDE"}
            if override:
                env["WARGRID_GODOT_OVERRIDE"] = override
            return subprocess.run(
                ["sh", str(root / "tools/check_godot.sh"), str(engine)], check=False, env=env, capture_output=True
            ).returncode

    def test_only_the_official_pinned_build_passes(self) -> None:
        self.assertEqual(self.check("4.8.stable.official.6b1d9928d"), 0)
        for other in (
            "4.8.rc2.official.5ba7e0ac4",
            "4.8.stable.custom_build.6b1d9928d",
            "4.8.stable.mono.official.6b1d9928d",
            "4.8.1.stable.official.0",
        ):
            self.assertEqual(self.check(other), 1, other)

    def test_an_override_admits_only_the_build_it_names(self) -> None:
        rc2 = "4.8.rc2.official.5ba7e0ac4"
        self.assertEqual(self.check(rc2, override=rc2), 0)
        self.assertEqual(self.check(rc2, override="4.8.rc3.official.3977c58c2"), 1)


if __name__ == "__main__":
    unittest.main()
