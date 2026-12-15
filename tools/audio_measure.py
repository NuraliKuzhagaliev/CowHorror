"""Measure loudness of game audio files (before/after numbers for docs/AUDIO_PASS.md).

Usage:
    python tools/audio_measure.py [FOLDER_OR_FILE ...] [--csv OUT.csv] [--ffmpeg PATH]

For every .wav/.ogg it prints: duration, channels, sample rate, sample peak (dBFS), true peak
(dBTP, from ffmpeg's ebur128), integrated loudness (LUFS; nan for files shorter than 0.4 s),
the loudest 400 ms window (M.max, K-weighted LUFS: the number to compare one-shots by), RMS (dBFS), the share of clipped samples, and the spectral centroid in Hz
(a single number for "how bright or tinny" a sound is).

Needs ffmpeg on PATH (or --ffmpeg) NumPy and SciPy. Reads files only.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import shutil
import subprocess
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

import numpy as np
from scipy.signal import lfilter

AUDIO_EXT = {".wav", ".ogg"}
RATE = 48000


@dataclass
class Measure:
    file: str
    seconds: float
    channels: int
    rate: int
    peak_dbfs: float
    true_peak_dbtp: float
    lufs: float
    lufs_m_max: float
    rms_dbfs: float
    clipped_pct: float
    centroid_hz: float


def _db(value: float) -> float:
    return float(20.0 * np.log10(max(value, 1e-9)))


def _probe(ffmpeg: str, path: Path) -> tuple[int, int]:
    probe = shutil.which("ffprobe") or str(Path(ffmpeg).with_name("ffprobe.exe"))
    out = subprocess.run(
        [probe, "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels,sample_rate",
         "-of", "json", str(path)],
        capture_output=True, text=True, check=True,
    ).stdout
    stream = json.loads(out)["streams"][0]
    return int(stream["channels"]), int(stream["sample_rate"])


def _decode(ffmpeg: str, path: Path) -> np.ndarray:
    raw = subprocess.run(
        [ffmpeg, "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
        capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.float32)


def _ebur128(ffmpeg: str, path: Path) -> tuple[float, float, float]:
    """Integrated LUFS, true peak dBTP and max momentary LUFS."""
    err = subprocess.run(
        [ffmpeg, "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true:framelog=verbose",
         "-f", "null", "-"],
        capture_output=True, text=True,
    ).stderr
    integrated = re.findall(r"I:\s+(-?[\d.]+|-inf) LUFS", err)
    peak = re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", err)
    momentary = [float(m) for m in re.findall(r" M:\s*(-?[\d.]+)", err)]
    lufs = float(integrated[-1]) if integrated and integrated[-1] != "-inf" else -70.0
    tp = float(peak[-1]) if peak and peak[-1] != "-inf" else -120.0
    m_max = max(momentary) if momentary else -70.0
    return lufs, tp, m_max


def momentary_max(samples: np.ndarray) -> float:
    """Loudest 400 ms window (hop 100 ms), K-weighted as in ITU-R BS.1770, in LUFS. A sound shorter
    than the window is measured whole, so one-shots (steps, clicks) get a comparable number."""
    if samples.size == 0:
        return -70.0
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585], samples)
    y = lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], y)
    window = int(0.4 * RATE)
    hop = int(0.1 * RATE)
    if y.size <= window:
        powers = [float(np.mean(y * y))]
    else:
        powers = [float(np.mean(y[i : i + window] ** 2)) for i in range(0, y.size - window + 1, hop)]
    return float(-0.691 + 10.0 * np.log10(max(max(powers), 1e-12)))


def measure(ffmpeg: str, path: Path, root: Path) -> Measure:
    channels, rate = _probe(ffmpeg, path)
    samples = _decode(ffmpeg, path)
    seconds = samples.size / RATE
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    rms = float(np.sqrt(np.mean(samples.astype(np.float64) ** 2))) if samples.size else 0.0
    clipped = float(np.mean(np.abs(samples) >= 0.999) * 100.0) if samples.size else 0.0
    spectrum = np.abs(np.fft.rfft(samples * np.hanning(samples.size))) if samples.size > 16 else np.zeros(2)
    freqs = np.fft.rfftfreq(max(samples.size, 2), 1.0 / RATE)[: spectrum.size]
    centroid = float(np.sum(freqs * spectrum) / np.sum(spectrum)) if np.sum(spectrum) > 0 else 0.0
    lufs, true_peak, _ = _ebur128(ffmpeg, path)
    if seconds < 0.4 or lufs <= -69.0:
        lufs = float("nan")
    try:
        name = str(path.relative_to(root)).replace("\\", "/")
    except ValueError:
        name = str(path)
    return Measure(name, round(seconds, 3), channels, rate, round(_db(peak), 1), round(true_peak, 1),
                   round(lufs, 1), round(momentary_max(samples), 1), round(_db(rms), 1), round(clipped, 3), round(centroid))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="*", default=["assets/audio"])
    parser.add_argument("--csv", type=Path)
    parser.add_argument("--ffmpeg", default=shutil.which("ffmpeg") or "ffmpeg")
    args = parser.parse_args()
    files: list[Path] = []
    for item in args.paths:
        p = Path(item)
        files.extend(sorted(f for f in p.rglob("*") if f.suffix.lower() in AUDIO_EXT) if p.is_dir() else [p])
    root = Path.cwd()
    rows = [measure(args.ffmpeg, f, root) for f in files]
    header = f"{'file':58} {'sec':>6} {'ch':>2} {'peak':>6} {'tp':>6} {'LUFS':>6} {'M.max':>6} {'rms':>6} {'clip%':>6} {'cent':>6}"
    print(header)
    for r in rows:
        print(f"{r.file[-58:]:58} {r.seconds:6.2f} {r.channels:2d} {r.peak_dbfs:6.1f} {r.true_peak_dbtp:6.1f} "
              f"{r.lufs:6.1f} {r.lufs_m_max:6.1f} {r.rms_dbfs:6.1f} {r.clipped_pct:6.2f} {r.centroid_hz:6d}")
    if args.csv:
        with args.csv.open("w", newline="", encoding="utf-8") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(asdict(rows[0]).keys()) if rows else ["file"])
            writer.writeheader()
            for r in rows:
                writer.writerow(asdict(r))
    return 0


if __name__ == "__main__":
    sys.exit(main())
