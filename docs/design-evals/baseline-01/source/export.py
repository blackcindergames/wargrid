"""Render the editable HUD overlays over the unaltered match captures."""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def export(overlay, frames):
    with TemporaryDirectory() as temp:
        layer = Path(temp) / "layer.png"
        retina = Path(temp) / "layer-2x.png"
        run(["rsvg-convert", HERE / f"{overlay}.svg", "-o", layer], check=True)
        run(["rsvg-convert", "-z", "2", HERE / f"{overlay}.svg", "-o", retina], check=True)
        for frame, output in frames:
            capture = ROOT / "current" / f"{frame}.png"
            run(["magick", capture, layer, "-composite",
                 ROOT / "targets" / f"{output}.png"], check=True)
            run(["magick", capture, "-sample", "200%", retina, "-composite", "-define",
                 "webp:lossless=true", ROOT / "targets" / f"{output}-2x.webp"], check=True)


if __name__ == "__main__":
    (ROOT / "targets").mkdir(exist_ok=True)
    export("field-and-strip", [("02-loss", "02-loss"), ("03-building", "03-building")])
    export("caption-alternative", [("02-loss", "02-caption-alternative")])
