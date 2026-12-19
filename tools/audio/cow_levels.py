"""What reaches the player's ear from the cow, measured in the engine (docs/COW_VOICE.md).

Usage: python tools/audio/cow_levels.py GODOT_CONSOLE_EXE OUT_DIR

Runs tools/audio/cow_levels.tscn headless (about a minute) and prints the loudness of every recording and how far it
stands over the night bed. M.max is the loudest 400 ms, K-weighted (LUFS). Needs ffmpeg.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path


def loudness(path: Path) -> float:
    """Loudest 400 ms; short sounds are padded with silence. Godot mixes at 44.1 kHz."""
    text = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", "44100", "-ac", "2", "-i", str(path),
         "-af", "apad=pad_dur=0.6,ebur128", "-f", "null", "-"], capture_output=True, text=True, check=True).stderr
    return max(float(line.split("M:")[1].split()[0]) for line in text.splitlines() if "M:" in line and "nan" not in line)


def main() -> int:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.argv[1], "--headless", "--path", str(Path(__file__).resolve().parents[2]),
                    "res://tools/audio/cow_levels.tscn", "--", out.as_posix()], check=True, timeout=150, capture_output=True)
    files = sorted(out.glob("*.f32"), key=lambda file: file.stat().st_mtime)
    levels = {file.stem: loudness(file) for file in files}
    bed = max(value for name, value in levels.items() if name.startswith("bed_"))
    for name, value in levels.items():
        print(f"{name:28} {value:7.1f} LUFS(M)  {value - bed:+6.1f} dB to the bed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
