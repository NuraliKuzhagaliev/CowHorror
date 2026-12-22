"""The stray dog's whine (own work, synthesised): two short whimpers through the nose.

Run from the repository root: python tools/make_dog_sounds.py
Writes assets/audio/sfx/dog/dog_whine_{1,2}.wav (mono, 48 kHz, seeded).
"""

from __future__ import annotations

from pathlib import Path

import numpy as np

from make_audio_pass import contour, filt, level_to, noise, place, write

OUT = Path("assets/audio/sfx/dog")
RATE = 48000
TARGET_LUFS = -20.0


def whimper(rng: np.random.Generator, length: float, pitch: list[tuple[float, float]]) -> np.ndarray:
    """One breath: a thin tone that slides and trembles, a few weak harmonics, air through the nose."""
    n = int(round(length * RATE))
    t = np.arange(n) / RATE
    tremble = 1.0 + 0.018 * np.sin(2 * np.pi * 7.5 * t + rng.uniform(0, 6)) * np.clip(t / 0.15, 0, 1)
    drift = filt(noise(rng, length), "lowpass", 12.0, 2)[:n]
    freq = contour(pitch, length)[:n] * tremble * (1.0 + 0.012 * drift / (np.abs(drift).max() + 1e-9))
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    tone = sum(gain * np.sin(k * phase) for k, gain in ((1, 1.0), (2, 0.32), (3, 0.12), (4, 0.05)))
    shape = contour([(0.0, 0.0), (0.05, 0.7), (length * 0.45, 1.0), (length * 0.8, 0.5), (length, 0.0)], length)[:n]
    air = filt(noise(rng, length), "bandpass", (900.0, 3600.0))[:n]
    return filt((tone + 0.10 * air) * shape, "bandpass", (350.0, 5200.0), 2)


def main() -> None:
    one = np.random.default_rng(2301)
    first = place(
        1.35,
        (whimper(one, 0.62, [(0.0, 620.0), (0.2, 980.0), (0.62, 640.0)]), 0.0, 0.0),
        (whimper(one, 0.42, [(0.0, 700.0), (0.12, 900.0), (0.42, 560.0)]), 0.80, -5.0),
    )
    two = np.random.default_rng(2302)
    second = place(1.1, (whimper(two, 0.95, [(0.0, 540.0), (0.35, 860.0), (0.6, 820.0), (0.95, 520.0)]), 0.0, 0.0))
    for index, (sound, rng) in enumerate(((first, one), (second, two)), start=1):
        write(OUT / f"dog_whine_{index}.wav", level_to(sound, TARGET_LUFS), rng)


if __name__ == "__main__":
    main()
