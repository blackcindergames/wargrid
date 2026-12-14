"""Renders the p9-defeat-tone previews: today's ping, 1 s of silence, then the ping resampled like Godot's pitch_scale (pitch and length both change)."""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile

PITCHES = {"0.67": 0.67, "0.8": 0.8, "1.25": 1.25, "1.5": 1.5}
GAP_SEC = 1.0


def shifted(x: np.ndarray, pitch: float) -> np.ndarray:
    n = int(len(x) / pitch)
    return np.interp(np.arange(n) * pitch, np.arange(len(x)), x)


def save(path: Path, rate: int, x: np.ndarray) -> None:
    wavfile.write(path, rate, np.round(x).astype(np.int16))
    print(f"{path.name}: {len(x) / rate:.2f} s")


def main(ping: Path, out: Path) -> None:
    rate, x = wavfile.read(ping)
    x = x.astype(np.float64)
    gap = np.zeros(int(GAP_SEC * rate))
    for name, p in PITCHES.items():
        save(out / f"in-context-{name}.wav", rate, np.concatenate([x, gap, shifted(x, p)]))


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
