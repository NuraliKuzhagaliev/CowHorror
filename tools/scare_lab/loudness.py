"""How loud a scare is: the curve of the seconds round the hit, out of a film of the lab.

Usage:
    python tools/scare_lab/loudness.py FILM.avi HIT_SECONDS [OUT_FOLDER]

FILM is what `--write-movie` made of tools/scare_lab/scare_lab.tscn, HIT_SECONDS the number in its line "LAB hit at".
Prints the loudness (dBFS, RMS of 50 ms, mono) in the bed, in the hush and at the hit, the leap between them and the true
peak of the whole film, and draws the curve to OUT_FOLDER/loudness.png.

What it cannot say: how it feels, and anything about the player's own speakers. The film holds the mix with all sliders at
the settings of the lab (a test run: the defaults).

Needs ffmpeg on PATH, NumPy and Matplotlib.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

RATE = 48000
WINDOW = 0.05
FLOOR = -90.0
BEFORE, AFTER = 5.5, 3.5


def read_sound(film: Path) -> np.ndarray:
    command = ["ffmpeg", "-v", "error", "-i", str(film), "-vn", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"]
    raw = subprocess.run(command, check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2)


def true_peak(film: Path) -> float:
    command = ["ffmpeg", "-hide_banner", "-i", str(film), "-vn", "-af", "ebur128=peak=true", "-f", "null", "-"]
    text = subprocess.run(command, check=True, capture_output=True, text=True).stderr
    found = re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", text)
    return float(found[-1]) if found else float("nan")


def curve(sound: np.ndarray) -> np.ndarray:
    size = int(RATE * WINDOW)
    whole = sound.mean(axis=1)[: len(sound) // size * size].reshape(-1, size)
    return np.maximum(20.0 * np.log10(np.sqrt((whole**2).mean(axis=1)) + 1e-9), FLOOR)


def between(levels: np.ndarray, start: float, end: float) -> np.ndarray:
    return levels[max(int(start / WINDOW), 0) : max(int(end / WINDOW), 1)]


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    film, hit = Path(sys.argv[1]), float(sys.argv[2])
    out = Path(sys.argv[3]) if len(sys.argv) > 3 else film.parent
    levels = curve(read_sound(film))
    bed = float(np.median(between(levels, hit - BEFORE, hit - 4.6)))
    hush = float(np.median(between(levels, hit - 0.7, hit - 0.1)))
    peak = float(between(levels, hit, hit + 0.6).max())
    print(f"bed {bed:.1f} dBFS, hush before the hit {hush:.1f}, hit {peak:.1f}")
    print(f"leap out of the hush {peak - hush:.1f} dB, over the bed {peak - bed:.1f} dB, true peak {true_peak(film):.1f} dBTP")
    seconds = np.arange(len(levels)) * WINDOW - hit
    shown = (seconds >= -BEFORE) & (seconds <= AFTER)
    figure, axes = plt.subplots(figsize=(10, 4))
    axes.plot(seconds[shown], levels[shown], color="#222222")
    axes.axvline(0.0, color="#b02020", linewidth=1.0)
    axes.set(xlabel="seconds from the hit", ylabel="dBFS, RMS of 50 ms", ylim=(FLOOR, 0.0), title=film.stem)
    axes.grid(alpha=0.3)
    figure.tight_layout()
    figure.savefig(out / "loudness.png", dpi=110)
    return 0


if __name__ == "__main__":
    sys.exit(main())
