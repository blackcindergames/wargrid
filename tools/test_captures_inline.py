import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAB = ROOT / "game/scripts/lab"


class CapturesInlineTest(unittest.TestCase):
    def test_match_captures_force_the_inline_pump(self):
        # A windowed run defaults to the worker since the flip; pair-look captures must stay deterministic.
        missing = []
        for path in sorted(LAB.glob("*capture*.gd")):
            text = path.read_text()
            if "skirmish.tscn" in text and 'force_mode_for_test("inline")' not in text:
                missing.append(path.name)
        self.assertEqual(missing, [])


if __name__ == "__main__":
    unittest.main()
