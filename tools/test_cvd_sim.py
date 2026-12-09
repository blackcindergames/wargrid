import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import cvd_sim

COLOURS = [(237, 119, 107), (255, 255, 255), (168, 142, 92), (43, 93, 111), (14, 18, 22)]


def _ppm_pixels(path: Path) -> list[tuple[int, int, int]]:
    data = path.read_bytes()
    header = data.split(maxsplit=4)
    assert header[0] == b"P6" and header[3] == b"255", header[:4]
    body = header[4]
    return [(body[i], body[i + 1], body[i + 2]) for i in range(0, len(body), 3)]


class CvdSimTest(unittest.TestCase):
    def test_white_and_grey_stay_neutral(self) -> None:
        for name, matrix in cvd_sim.SIMULATIONS.items():
            for row in matrix:
                self.assertAlmostEqual(sum(row), 1.0, places=4, msg=name)
            self.assertEqual(cvd_sim.simulate((255, 255, 255), matrix), (255, 255, 255), name)

    def test_greyscale_is_luminance(self) -> None:
        r, g, b = cvd_sim.simulate((237, 119, 107), cvd_sim.SIMULATIONS["grey"])
        self.assertTrue(r == g == b and 140 < r < 160, (r, g, b))

    def test_protan_pulls_red_toward_olive(self) -> None:
        r, g, b = cvd_sim.simulate((237, 119, 107), cvd_sim.SIMULATIONS["protan"])
        self.assertLess(abs(r - g), 30, (r, g, b))

    @unittest.skipIf(shutil.which("magick") is None, "ImageMagick not installed")
    def test_magick_matches_the_reference_maths(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "in.png"
            xc = [f"xc:#{r:02x}{g:02x}{b:02x}" for r, g, b in COLOURS]
            subprocess.run(["magick", "-size", "1x1", *xc, "+append", source], check=True)
            for name, matrix in cvd_sim.SIMULATIONS.items():
                target = Path(tmp) / f"{name}.ppm"
                subprocess.run([*cvd_sim.magick_args(source, target, matrix)[:-1], "-depth", "8", target], check=True)
                for colour, got in zip(COLOURS, _ppm_pixels(target), strict=True):
                    want = cvd_sim.simulate(colour, matrix)
                    self.assertTrue(
                        all(abs(a - b) <= 1 for a, b in zip(got, want, strict=True)), (name, colour, got, want)
                    )

    @unittest.skipIf(shutil.which("magick") is None, "ImageMagick not installed")
    def test_write_all_names_four_copies(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "shot.png"
            subprocess.run(["magick", "-size", "2x2", "xc:#ed776b", source], check=True)
            written = cvd_sim.write_all(Path(tmp) / "out", [source])
            self.assertEqual(
                [p.name for p in written], [f"shot-{n}.png" for n in ("grey", "protan", "deutan", "tritan")]
            )
            self.assertTrue(all(p.stat().st_size > 0 for p in written))


if __name__ == "__main__":
    unittest.main()
