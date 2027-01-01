"""How loud a place of the game is over five minutes, before and after (docs/AUDIO_PASS.md, section 9).

Usage: python tools/audio/sound_curve.py OUT.png TITLE=RECORDING.flac [TITLE=RECORDING.flac ...]

The recordings are made with tools/audio/sound_curve.tscn and the movie writer:
    godot --path . --fixed-fps 20 --disable-vsync --resolution 320x180 --write-movie X.avi res://tools/audio/sound_curve.tscn
        -- out=X.csv part=farm_yard move=stand seconds=300
    ffmpeg -ss <frame in X_events.csv / 20> -i X.avi -vn X.flac

Each strip is the loudness of every half second (K-weighted, LUFS); under it the numbers: the middle level, the share of the
time under -45 LUFS (one hears one's own steps and nothing else) and the longest such stretch. Needs ffmpeg and matplotlib.
"""

from __future__ import annotations

import subprocess
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from scipy.signal import lfilter  # noqa: E402

RATE = 48000
QUIET = -45.0


def strip(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    sound = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)
    sound = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585], sound, axis=0)
    sound = lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], sound, axis=0)
    half = RATE // 2
    count = len(sound) // half
    return -0.691 + 10 * np.log10((sound[:count * half].reshape(count, half, 2) ** 2).mean(axis=1).sum(axis=1) + 1e-9)


def main() -> int:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    jobs = [one.split("=", 1) for one in sys.argv[2:]]
    _, axes = plt.subplots(len(jobs), 1, figsize=(15, 2.5 * len(jobs)), squeeze=False)
    for axis, (title, path) in zip(axes[:, 0], jobs, strict=True):
        level = strip(path)
        time = np.arange(len(level)) / 2
        quiet = level < QUIET
        longest = max((len(run) for run in "".join("q" if one else " " for one in quiet).split()), default=0) / 2
        says = f"{title}: middle {np.median(level):.0f} LUFS, quiet {quiet.mean():.0%} of the time, longest {longest:.0f} s, loudest {level.max():.0f}"
        print(says)
        axis.fill_between(time, -80, level, where=~quiet, color="#a83232", step="mid", linewidth=0)
        axis.fill_between(time, -80, level, where=quiet, color="#3c5a78", step="mid", linewidth=0)
        axis.axhline(QUIET, color="#888888", linewidth=0.6)
        axis.set(xlim=(0, time[-1]), ylim=(-80, 0))
        axis.set_title(says, fontsize=9, loc="left")
    plt.tight_layout()
    plt.savefig(sys.argv[1], dpi=65)
    return 0


if __name__ == "__main__":
    sys.exit(main())
