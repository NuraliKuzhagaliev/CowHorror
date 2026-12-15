"""Draw a sheet of spectrograms (with the waveform on top) for audio files, to look at sounds you cannot hear.

Usage:
    python tools/audio_spectrogram.py OUT.png FILE [FILE ...] [--max-hz 12000] [--cols 3] [--log]

Each panel: waveform (top), spectrogram in dB (bottom), title = file name, M.max loudness and true duration.
Needs ffmpeg, NumPy, SciPy and Matplotlib.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from scipy.signal import spectrogram  # noqa: E402

sys.path.insert(0, str(Path(__file__).parent))
from audio_measure import momentary_max  # noqa: E402
from make_audio_pass import RATE, load  # noqa: E402


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out", type=Path)
    parser.add_argument("files", nargs="+", type=Path)
    parser.add_argument("--max-hz", type=float, default=12000.0)
    parser.add_argument("--cols", type=int, default=3)
    parser.add_argument("--log", action="store_true", help="logarithmic frequency axis (for low sounds)")
    args = parser.parse_args()
    rows = (len(args.files) + args.cols - 1) // args.cols
    fig = plt.figure(figsize=(5.2 * args.cols, 3.6 * rows), dpi=90)
    grid = fig.add_gridspec(rows * 2, args.cols, height_ratios=[1, 3] * rows, hspace=0.55, wspace=0.25)
    for index, path in enumerate(args.files):
        x = load(path)
        r, c = divmod(index, args.cols)
        t = np.arange(x.size) / RATE
        wave_ax = fig.add_subplot(grid[r * 2, c])
        wave_ax.plot(t, x, linewidth=0.5, color="#2b6cb0")
        wave_ax.set_xlim(0, max(t[-1] if t.size else 0.01, 0.01))
        wave_ax.set_ylim(-1, 1)
        wave_ax.set_xticks([])
        wave_ax.set_yticks([-1, 0, 1])
        wave_ax.set_title(f"{path.name}  {momentary_max(x):.1f} LUFS(M)  {x.size / RATE:.2f}s", fontsize=8)
        spec_ax = fig.add_subplot(grid[r * 2 + 1, c])
        nper = 1024 if x.size > 4096 else 256
        f, tt, s = spectrogram(x, RATE, nperseg=min(nper, x.size), noverlap=min(nper, x.size) * 3 // 4)
        db = 10 * np.log10(s + 1e-12)
        spec_ax.pcolormesh(tt, f, db, shading="auto", cmap="magma", vmin=db.max() - 80, vmax=db.max())
        spec_ax.set_ylim(20 if args.log else 0, args.max_hz)
        if args.log:
            spec_ax.set_yscale("log")
        spec_ax.tick_params(labelsize=7)
        spec_ax.set_ylabel("Hz", fontsize=7)
        spec_ax.set_xlabel("s", fontsize=7)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(args.out, bbox_inches="tight")
    print(args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
