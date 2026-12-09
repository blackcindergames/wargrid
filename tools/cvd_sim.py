"""Greyscale and colour-vision-deficiency copies of images, for War Room accessibility extras.

Machado, Oliveira and Fernandes 2009, "A Physiologically-based Model for Simulation of Color Vision
Deficiency", Table 1 at severity 1.0 (authors' page:
https://www.inf.ufrgs.br/~oliveira/pubs_files/CVD_Simulation/CVD_Simulation.html), applied on linear
RGB as the War Room numbers panel does (warroom/internal/stage/numbers.go). Greyscale is Rec. 709
luminance on linear RGB. ImageMagick does the pixels.

usage: python3 tools/cvd_sim.py OUT_DIR IMAGE...  ->  OUT_DIR/<stem>-<grey|protan|deutan|tritan><ext>
"""

import shutil
import subprocess
import sys
from pathlib import Path

Matrix = tuple[tuple[float, float, float], tuple[float, float, float], tuple[float, float, float]]

SIMULATIONS: dict[str, Matrix] = {
    "grey": ((0.2126, 0.7152, 0.0722), (0.2126, 0.7152, 0.0722), (0.2126, 0.7152, 0.0722)),
    "protan": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deutan": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "tritan": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


def to_linear(channel: float) -> float:
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def to_srgb(channel: float) -> float:
    channel = min(max(channel, 0.0), 1.0)
    return channel * 12.92 if channel <= 0.0031308 else 1.055 * channel ** (1 / 2.4) - 0.055


def simulate(rgb: tuple[int, int, int], matrix: Matrix) -> tuple[int, int, int]:
    linear = [to_linear(c / 255) for c in rgb]
    out = [round(to_srgb(sum(m * c for m, c in zip(row, linear, strict=True))) * 255) for row in matrix]
    return (out[0], out[1], out[2])


def magick_args(source: Path, target: Path, matrix: Matrix) -> list[str]:
    values = " ".join(f"{v:g}" for row in matrix for v in row)
    return ["magick", str(source), "-colorspace", "RGB", "-color-matrix", values, "-colorspace", "sRGB", str(target)]


def write_all(out_dir: Path, images: list[Path]) -> list[Path]:
    if shutil.which("magick") is None:
        raise SystemExit("cvd_sim: ImageMagick 7 (magick) is not on PATH")
    out_dir.mkdir(parents=True, exist_ok=True)
    written = []
    for image in images:
        for name, matrix in SIMULATIONS.items():
            target = out_dir / f"{image.stem}-{name}{image.suffix}"
            subprocess.run(magick_args(image, target, matrix), check=True)
            written.append(target)
    return written


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__.strip().splitlines()[-1], file=sys.stderr)
        return 2
    written = write_all(Path(argv[0]), [Path(a) for a in argv[1:]])
    print(f"CVD SIM DONE {len(written)} images")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
