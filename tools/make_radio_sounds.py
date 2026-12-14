"""Our own small sounds for the radio and the fuse panels, made from math (no downloads, no licences).

Run from the repository root: python tools/make_radio_sounds.py
Writes assets/audio/sfx/radio/*.wav (mono, 22050 Hz, 16 bit) and prints the peak, RMS and length of each.
Nobody has listened to these yet: they are a first draft for the developer's ear (docs/chapters/monsters_radio_mechanics.md).
"""
import math
import os
import random
import struct
import wave

RATE = 22050
FOLDER = "assets/audio/sfx/radio"


def save(name, samples, level=0.7):
    peak = max(abs(v) for v in samples) or 1.0
    os.makedirs(FOLDER, exist_ok=True)
    scaled = [v / peak * level for v in samples]
    with wave.open("%s/%s.wav" % (FOLDER, name), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in scaled))
    rms = math.sqrt(sum(v * v for v in scaled) / len(scaled))
    print("%-14s %5.2f s  peak %.2f  rms %.3f" % (name, len(samples) / RATE, level, rms))


def noise(rng, count):
    return [rng.uniform(-1, 1) for _ in range(count)]


def band(samples, low_k, high_k):
    # Two one-pole filters: a low-pass at high_k and a high-pass at low_k (coefficients are rough, ear-tuned).
    out = []
    lp = 0.0
    hp_in = 0.0
    hp_out = 0.0
    for v in samples:
        lp += high_k * (v - lp)
        hp_out = (1 - low_k) * (hp_out + lp - hp_in)
        hp_in = lp
        out.append(hp_out)
    return out


def envelope(count, attack, decay):
    return [min(i / max(attack * RATE, 1), 1.0) * math.exp(-i / (decay * RATE)) for i in range(count)]


def squelch_on():
    rng = random.Random("on")
    count = int(RATE * 0.14)
    hiss = band(noise(rng, count), 0.15, 0.6)
    env = envelope(count, 0.002, 0.045)
    return [hiss[i] * env[i] + 0.5 * math.sin(math.tau * 1750 * i / RATE) * env[i] * (1.0 if i < RATE * 0.03 else 0.0) for i in range(count)]


def squelch_off():
    rng = random.Random("off")
    count = int(RATE * 0.2)
    hiss = band(noise(rng, count), 0.12, 0.55)
    env = envelope(count, 0.001, 0.07)
    return [hiss[i] * env[i] for i in range(count)]


def static_burst():
    rng = random.Random("static")
    count = int(RATE * 0.5)
    hiss = band(noise(rng, count), 0.1, 0.7)
    out = []
    for i in range(count):
        gate = 1.0 if rng.random() > 0.0008 * 60 else 0.2
        env = math.sin(math.pi * i / count) ** 0.7
        out.append(hiss[i] * env * (0.5 + 0.5 * math.sin(math.tau * 23 * i / RATE)) * gate)
    return out


def crackle():
    rng = random.Random("crackle")
    count = int(RATE * 0.3)
    out = [0.0] * count
    for _ in range(14):
        at = rng.randrange(count - 200)
        size = rng.uniform(0.2, 1.0)
        for j in range(120):
            out[at + j] += size * rng.uniform(-1, 1) * math.exp(-j / 18)
    return band(out, 0.1, 0.8)


def arc():
    rng = random.Random("arc")
    count = int(RATE * 0.7)
    out = []
    for i in range(count):
        t = i / RATE
        crack = rng.uniform(-1, 1) * math.exp(-t / 0.04)
        buzz = math.sin(math.tau * 100 * t) * math.exp(-t / 0.18) + 0.5 * math.sin(math.tau * 300 * t) * math.exp(-t / 0.12)
        zap = band([rng.uniform(-1, 1)], 0.05, 0.9)[0] * math.exp(-t / 0.09)
        out.append(1.2 * crack + 0.7 * buzz + 0.8 * zap)
    return out


def relay_tick():
    count = int(RATE * 0.06)
    return [math.sin(math.tau * 2300 * i / RATE) * math.exp(-i / (RATE * 0.006)) for i in range(count)]


def switch_clack():
    rng = random.Random("clack")
    count = int(RATE * 0.25)
    out = []
    for i in range(count):
        t = i / RATE
        body = math.sin(math.tau * 170 * t) * math.exp(-t / 0.05) + 0.6 * math.sin(math.tau * 910 * t) * math.exp(-t / 0.02)
        snap = rng.uniform(-1, 1) * math.exp(-t / 0.006)
        out.append(body + 0.8 * snap)
    return out


def trip_buzz():
    count = int(RATE * 0.6)
    out = []
    for i in range(count):
        t = i / RATE
        square = 1.0 if math.sin(math.tau * 110 * t) > 0 else -1.0
        out.append(square * math.exp(-t / 0.2) * (1.0 if int(t * 40) % 2 == 0 else 0.6))
    return out


def dial_click():
    count = int(RATE * 0.04)
    return [math.sin(math.tau * 1400 * i / RATE) * math.exp(-i / (RATE * 0.004)) for i in range(count)]


if __name__ == "__main__":
    for sound_name, builder in [
        ("squelch_on", squelch_on), ("squelch_off", squelch_off), ("static_burst", static_burst), ("crackle", crackle),
        ("arc", arc), ("relay_tick", relay_tick), ("switch_clack", switch_clack), ("trip_buzz", trip_buzz), ("dial_click", dial_click),
    ]:
        save(sound_name, builder())
