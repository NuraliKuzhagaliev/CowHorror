"""Sounds of a flat tyre and its repair (own work, synthesised): the hiss, the tape, the lighter and the pump.

Run from the repository root: python tools/make_repair_sounds.py
Writes assets/audio/sfx/vehicles/{tyre_hiss,tape_rip,lighter_flick,pump_stroke}.wav (mono, 48 kHz, seeded).
"""

from __future__ import annotations

from pathlib import Path

import numpy as np

from make_audio_pass import contour, envelope, filt, level_to, noise, place, soft_clip, write

OUT = Path("assets/audio/sfx/vehicles")


def tyre_hiss(rng: np.random.Generator) -> np.ndarray:
    """Two thorns go in one after the other, then the air runs out and flutters at the end."""
    length = 1.9
    air = filt(noise(rng, length), "bandpass", (2600.0, 9500.0))
    air *= contour([(0.0, 0.0), (0.03, 1.0), (0.5, 0.75), (1.3, 0.3), (1.9, 0.0)], length)
    flutter_hz = contour([(0.0, 38.0), (1.9, 15.0)], length)
    flutter = 1.0 - contour([(0.0, 0.0), (0.7, 0.25), (1.9, 0.85)], length) * (
        0.5 + 0.5 * np.sin(np.cumsum(flutter_hz) / 48000.0 * 2.0 * np.pi)
    )
    pop = filt(noise(rng, 0.05), "lowpass", 1400.0) * envelope(0.05, 0.001, 0.012)
    return place(length, (air * flutter, 0.0, 0.0), (pop, 0.0, 7.0), (pop, 0.16, 5.0))


def tape_rip(rng: np.random.Generator) -> np.ndarray:
    """Cloth tape pulled off the roll: a rasp of small sticks that speeds up, and the tear."""
    length = 0.6
    out = np.zeros(int(length * 48000))
    at = 0.0
    while at < 0.42:
        grain = filt(noise(rng, 0.012), "bandpass", (1500.0, 7000.0)) * envelope(0.012, 0.0005, 0.003)
        start = int(at * 48000)
        out[start:start + len(grain)] += grain * rng.uniform(0.5, 1.0)
        at += rng.uniform(0.7, 1.3) * (0.009 - 0.011 * at)
    tear = filt(noise(rng, 0.07), "highpass", 2200.0) * envelope(0.07, 0.002, 0.018)
    return out + place(length, (tear, 0.46, 3.0))


def lighter_flick(rng: np.random.Generator) -> np.ndarray:
    """The wheel over the flint, and the small flame."""
    length = 0.6
    out = np.zeros(int(length * 48000))
    for index in range(9):
        tick = filt(noise(rng, 0.006), "bandpass", (3000.0, 9000.0)) * envelope(0.006, 0.0003, 0.0015)
        start = int((0.02 + index * 0.0065) * 48000)
        out[start:start + len(tick)] += tick * rng.uniform(0.6, 1.0)
    flame = filt(noise(rng, 0.5), "bandpass", (180.0, 900.0)) * envelope(0.5, 0.03, 0.16)
    return out + place(length, (flame, 0.08, -8.0))


def pump_stroke(rng: np.random.Generator) -> np.ndarray:
    """One stroke of a frame pump: the rod goes in against the air, a knock, the valve ticks."""
    length = 0.6
    push = filt(noise(rng, 0.3), "bandpass", (700.0, 3800.0))
    push *= contour([(0.0, 0.0), (0.05, 0.35), (0.26, 1.0), (0.3, 0.0)], 0.3)
    knock = filt(noise(rng, 0.05), "lowpass", 900.0) * envelope(0.05, 0.001, 0.014)
    back = filt(noise(rng, 0.2), "bandpass", (400.0, 1700.0)) * envelope(0.2, 0.06, 0.06)
    return place(length, (push, 0.0, 0.0), (knock, 0.29, 5.0), (back, 0.36, -7.0))


def main() -> None:
    for seed, (maker, loudness) in enumerate(
        [(tyre_hiss, -20.0), (tape_rip, -23.0), (lighter_flick, -25.0), (pump_stroke, -23.0)]
    ):
        rng = np.random.default_rng(2200 + seed)
        write(OUT / f"{maker.__name__}.wav", level_to(soft_clip(maker(rng), 1.2), loudness), rng)


if __name__ == "__main__":
    main()
