"""Measure the sounds of the jump scares: attack, peak, loudness, tremor, low body, loop seams, and what stands over what.

Usage:
    python tools/audio/check_scare_sounds.py                the files themselves
    python tools/audio/check_scare_sounds.py LEVELS_DIR     also what reaches the ear in the engine, and how far each stands over
                                                            the beds of the shop, the corn and the farm; LEVELS_DIR is written by
                                                            godot --headless --path . res://tools/audio/scare_levels.tscn -- LEVELS_DIR

Columns: s, ch, tp (true peak dBTP), M (loudest 400 ms, K-weighted), quiet (ms before the sound begins, 40 dB under its peak),
attack (ms from there to 6 dB under the peak, in steps of 1 ms), Hz (spectral centroid), shake (the strongest beat of the loudness
between 40 and 150 Hz and how deep it is), low (share of 45-90 Hz, dB), left (the last 100 ms against the loudest, dB),
seam (loops: the step over the join against the usual step, and the change of level over it, dB).
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from audio_measure import momentary_max  # noqa: E402

FOLDER = ROOT / "assets/audio/sfx/scares"
RATE = 44100


def _db(value: float) -> float:
    return float(20 * np.log10(max(value, 1e-7)))


def _load(path: Path) -> np.ndarray:
    channels = int(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", str(path)],
                                  capture_output=True, text=True, check=True).stdout.split()[0].strip(","))
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(data, np.float32).astype(np.float64).reshape(-1, channels).T


def _steps(sound: np.ndarray, seconds: float) -> np.ndarray:
    hop = max(int(seconds * RATE), 1)
    return np.sqrt(np.mean(sound[: len(sound) // hop * hop].reshape(-1, hop) ** 2, axis=1))


def attack(sound: np.ndarray) -> tuple[float, float]:
    peak = np.abs(sound).max()
    begins = int(np.argmax(np.abs(sound) > peak * 0.01))
    loud = _steps(sound[begins:], 0.001)
    return begins / RATE * 1000, float(np.argmax(loud > loud.max() * 0.5) + 1)


def tremor(sound: np.ndarray) -> tuple[float, float]:
    """The beat of the loudness between 40 and 150 Hz in the first 0.6 s, and its depth (share of the mean)."""
    loud = np.abs(sound[: int(0.6 * RATE)])
    loud = _steps(loud, 0.002)
    loud = loud - np.convolve(np.pad(loud, 25, "edge"), np.ones(51) / 51, "valid")
    turns = np.abs(np.fft.rfft(loud * np.hanning(len(loud)), 4096)) / len(loud) * 4
    hertz = np.fft.rfftfreq(4096, 0.002)
    inside = (hertz > 40) & (hertz < 150)
    best = int(np.argmax(turns * inside))
    return float(hertz[best]), float(turns[best] / (np.mean(_steps(sound[: int(0.6 * RATE)], 0.002)) + 1e-9))


def row(path: Path) -> tuple[str, list[str]]:
    ears = _load(path)
    sound = ears.mean(axis=0)
    flags: list[str] = []
    peak = _db(max(np.abs(resample_poly(ear, 8, 1)).max() for ear in ears))
    loud = momentary_max(resample_poly(sound, 160, 147))
    quiet, rise = attack(sound)
    spectrum = np.abs(np.fft.rfft(sound)) ** 2
    hertz = np.fft.rfftfreq(len(sound), 1 / RATE)
    centre = float(np.sum(hertz * np.sqrt(spectrum)) / np.sum(np.sqrt(spectrum)))
    under = 10 * np.log10(spectrum[(hertz >= 45) & (hertz <= 90)].sum() / spectrum.sum() + 1e-9)
    beat, depth = tremor(sound)
    windows = _steps(sound, 0.1)
    left = _db(windows[-1] / windows.max()) if len(windows) else 0.0
    seam = ""
    if path.stem.endswith("_loop"):
        usual = np.percentile(np.abs(np.diff(sound)), 99) + 1e-9
        step = abs(sound[0] - sound[-1]) / usual
        change = _db(np.sqrt(np.mean(sound[:2205] ** 2)) / (np.sqrt(np.mean(sound[-2205:] ** 2)) + 1e-9))
        seam = f"{step:.1f}x {change:+.1f}"
        if step > 1.5:
            flags.append("SEAM")
    if peak > -1:
        flags.append("PEAK")
    if path.stem.startswith("hit") and (quiet > 5 or rise > 10):
        flags.append("SLOW")
    text = (f"{path.stem:24}{ears.shape[1] / RATE:6.2f}{len(ears):3d}{peak:7.1f}{loud:7.1f}{quiet:7.1f}{rise:7.0f}{centre:7.0f}"
            f"{beat:6.0f}/{depth:.2f}{under:7.1f}{left:7.0f}  {seam:12}")
    return text, flags


def in_engine(out: Path) -> dict[str, float]:
    levels: dict[str, float] = {}
    for file in out.glob("*.f32"):
        text = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", "44100", "-ac", "2", "-i", str(file), "-af",
                               "apad=pad_dur=0.6,ebur128", "-f", "null", "-"], capture_output=True, text=True, check=True).stderr
        levels[file.stem] = max(float(line.split("M:")[1].split()[0]) for line in text.splitlines() if "M:" in line and "nan" not in line)
    return levels


def main(arguments: list[str]) -> int:
    levels = in_engine(Path(arguments[0])) if arguments else {}
    if levels:
        print("in the engine, LUFS(M):", {name: value for name, value in levels.items() if name.startswith(("bed_", "game_"))})
    places = [name for name in ("bed_shop", "bed_corn", "bed_farm") if name in levels]
    print(f"{'':24}{'s':>6}{'ch':>3}{'tp':>7}{'M':>7}{'quiet':>7}{'attack':>7}{'Hz':>7}{'shake':>11}{'low':>7}{'left':>7}  {'seam':12}  ear  " + " ".join(places))
    faults = 0
    for path in sorted(FOLDER.glob("*.ogg")):
        text, flags = row(path)
        faults += len(flags)
        if path.stem in levels:
            text += f"{levels[path.stem]:7.1f} " + " ".join(f"{levels[path.stem] - levels[place]:+8.1f}" for place in places)
        print(text, " ".join(flags))
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
