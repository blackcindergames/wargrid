import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAB = ROOT / "game/scripts/lab"
FORCE = 'SimPump.force_mode_for_test("inline")'
# Scenes that start a match, and the lab scene that starts one inside minimap_lab.gd.
MATCH_SCENES = ("skirmish.tscn", "minimap_lab.tscn")


def initialize_body(text: str) -> str:
    found = re.search(r"^func _initialize\(\).*?\n((?:[ \t].*\n|\n)*)", text, re.M)
    return found.group(1) if found else ""


class CapturesInlineTest(unittest.TestCase):
    def test_match_captures_force_the_inline_pump(self):
        # A windowed run defaults to the worker since the flip; pair-look captures must stay deterministic.
        missing = []
        for path in sorted(LAB.glob("*capture*.gd")):
            text = path.read_text()
            inherits = re.search(r'^extends "res://scripts/lab/\w*capture', text, re.M)
            reaches_match = any(scene in text for scene in MATCH_SCENES) or (inherits and "func _initialize" in text)
            if reaches_match and FORCE not in initialize_body(text):
                missing.append(path.name)
        self.assertEqual(missing, [])


if __name__ == "__main__":
    unittest.main()
