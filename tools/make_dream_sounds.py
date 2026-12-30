"""Synthesise the sounds of the great frights of the dreams (assets/audio/dream/dream_hit_*.wav and a few small ones).

Usage:
    python tools/make_dream_sounds.py [OUT_FOLDER]

A hit has three layers: a click without any attack, a torn voice (a saw wave cut 70 to 100 times a second and overdriven)
and a low blow that falls. All from numbers with a fixed seed: the same files every time. 44.1 kHz, 16 bit, mono.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "dream"
PEAK_DBTP = -1.8


def clock(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def band(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, [low, high], "bandpass", fs=RATE, output="sos"), x)


def low_pass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, hz, "lowpass", fs=RATE, output="sos"), x)


def saw(hz: np.ndarray) -> np.ndarray:
    phase = np.cumsum(hz) / RATE
    return 2.0 * (phase % 1.0) - 1.0


def wander(rng: np.random.Generator, n: int, hz: float) -> np.ndarray:
    """A slow random line between about -1 and 1."""
    knots = rng.uniform(-1.0, 1.0, max(int(n / RATE * hz) + 3, 4))
    return np.interp(np.arange(n), np.linspace(0, n, len(knots)), knots)


def throat(x: np.ndarray, formants: list[tuple[float, float]]) -> np.ndarray:
    out = np.zeros_like(x)
    for hz, gain in formants:
        out += gain * band(x, hz * 0.86, hz * 1.16)
    return out


def torn_voice(rng: np.random.Generator, t: np.ndarray, start: float, top: float, end: float, tears: float,
               formants: list[tuple[float, float]]) -> np.ndarray:
    n = len(t)
    pitch = np.interp(t, [0.0, 0.05, 0.3, t[-1]], [start, top, top * 0.92, end]) * (1.0 + 0.05 * wander(rng, n, 24.0))
    voice = saw(pitch) + 0.7 * saw(pitch * 1.503) + 0.5 * saw(pitch * 0.5)
    voice += 1.3 * rng.normal(0.0, 0.5, n)
    cut = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(tears * (1.0 + 0.12 * wander(rng, n, 18.0))) / RATE))
    voice *= 0.25 + 0.75 * low_pass(cut, 900.0)
    return np.tanh(2.6 * throat(voice, formants))


def blow(t: np.ndarray, hz: float) -> np.ndarray:
    fall = hz * (0.42 + 0.58 * np.exp(-t * 9.0))
    return np.tanh(2.2 * np.sin(2 * np.pi * np.cumsum(fall) / RATE)) * np.exp(-t * 4.5)


def click(rng: np.random.Generator, t: np.ndarray) -> np.ndarray:
    return rng.normal(0.0, 1.0, len(t)) * np.exp(-t * 420.0)


def fade(t: np.ndarray, holds: float, seconds: float) -> np.ndarray:
    return np.clip((holds + seconds - t) / seconds, 0.0, 1.0) ** 1.6


def hit(seed: int, start: float, top: float, end: float, tears: float, formants: list[tuple[float, float]], low: float,
        holds: float) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = clock(holds + 0.75)
    voice = torn_voice(rng, t, start, top, end, tears, formants) * fade(t, holds, 0.7)
    return 0.5 * click(rng, t) + 0.8 * voice + 0.75 * blow(t, low)


def iron(seed: int) -> np.ndarray:
    """A shriek of iron on iron under a voice: for what is no person."""
    rng = np.random.default_rng(seed)
    t = clock(1.35)
    ring = np.zeros_like(t)
    for hz in [311.0, 523.0, 907.0, 1429.0, 2213.0, 3137.0]:
        bend = hz * (1.0 + 0.03 * wander(rng, len(t), 11.0) - 0.08 * t)
        ring += np.sin(2 * np.pi * np.cumsum(bend) / RATE + 2.2 * np.sin(2 * np.pi * 83.0 * t)) * 0.4
    voice = torn_voice(rng, t, 240.0, 410.0, 150.0, 92.0, [(620.0, 1.0), (1500.0, 0.8), (2900.0, 0.5)])
    return (0.5 * click(rng, t) + 0.5 * np.tanh(1.6 * ring) * fade(t, 0.4, 0.8) + 0.6 * voice * fade(t, 0.5, 0.7)
            + 0.8 * blow(t, 92.0))


def fire_out() -> np.ndarray:
    rng = np.random.default_rng(5)
    t = clock(1.1)
    noise = rng.normal(0.0, 1.0, len(t))
    hiss = band(noise, 1800.0, 7000.0) * np.exp(-t * 4.0)
    thump = low_pass(noise, 160.0) * np.exp(-t * 16.0) * 5.0
    return (hiss * 0.6 + thump) * np.minimum(t / 0.004, 1.0)


def servo() -> np.ndarray:
    t = clock(0.62)
    speed = np.interp(t, [0.0, 0.08, 0.45, 0.62], [240.0, 610.0, 580.0, 190.0])
    whine = low_pass(saw(speed) * 0.5 + saw(speed * 2.01) * 0.3, 3600.0)
    ends = np.random.default_rng(6).normal(0.0, 1.0, len(t)) * (np.exp(-t * 300.0) + np.exp(-np.abs(t - 0.56) * 260.0))
    return whine * np.minimum(t / 0.02, 1.0) * np.clip((0.6 - t) / 0.05, 0.0, 1.0) * 0.5 + ends * 0.7


def relay() -> np.ndarray:
    rng = np.random.default_rng(7)
    t = clock(0.7)
    clack = rng.normal(0.0, 1.0, len(t)) * (np.exp(-t * 240.0) + 0.5 * np.exp(-np.maximum(t - 0.031, 0.0) * 300.0) * (t > 0.031))
    body = sum(np.sin(2 * np.pi * hz * t) * np.exp(-t * d) for hz, d in [(74.0, 9.0), (181.0, 15.0), (437.0, 26.0)])
    return band(clack, 200.0, 6000.0) * 0.8 + 0.6 * body * np.minimum(t / 0.002, 1.0)


def creak() -> np.ndarray:
    rng = np.random.default_rng(8)
    t = clock(1.15)
    rate = np.interp(t, [0.0, 0.35, 0.8, 1.15], [34.0, 71.0, 52.0, 25.0]) * (1.0 + 0.2 * wander(rng, len(t), 9.0))
    grains = np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0.0) * (0.6 + 0.4 * wander(rng, len(t), 30.0))
    wood = sum(band(grains, hz * 0.93, hz * 1.07) * g for hz, g in [(420.0, 1.0), (790.0, 0.8), (1370.0, 0.6), (2250.0, 0.3)])
    return wood * np.sin(np.pi * np.clip(t / 1.15, 0.0, 1.0)) ** 0.6


def write(name: str, x: np.ndarray, folder: Path) -> None:
    x = x - np.mean(x)
    true_peak = np.max(np.abs(resample_poly(x, 4, 1)))
    x = x / true_peak * 10 ** (PEAK_DBTP / 20.0)
    tail = min(int(0.02 * RATE), len(x))
    x[-tail:] *= np.linspace(1.0, 0.0, tail)
    wavfile.write(folder / f"{name}.wav", RATE, np.round(x * 32767.0).astype(np.int16))


def main() -> None:
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    folder.mkdir(parents=True, exist_ok=True)
    write("dream_hit_1", hit(1, 300.0, 720.0, 260.0, 78.0, [(850.0, 1.0), (1700.0, 0.9), (3100.0, 0.7)], 88.0, 0.5), folder)
    write("dream_hit_2", iron(2), folder)
    write("dream_hit_3", hit(3, 90.0, 190.0, 70.0, 71.0, [(420.0, 1.0), (980.0, 0.9), (2300.0, 0.6)], 74.0, 0.65), folder)
    write("dream_fire_out", fire_out(), folder)
    write("dream_servo", servo(), folder)
    write("dream_relay", relay(), folder)
    write("dream_creak", creak(), folder)


if __name__ == "__main__":
    main()
