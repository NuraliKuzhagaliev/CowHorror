"""Our own placeholder footstep sounds: shaped noise, one WAV per surface (no downloads).

Run from the repository root: python tools/make_step_sounds.py
"""
import math
import random
import struct
import wave

RATE = 22050
# surface: (seconds, low-pass 0..1, high-pass 0..1, ring Hz, ring level, grains)
SURFACES = {
    "concrete": (0.11, 0.35, 0.04, 0, 0.0, 1),
    "wood": (0.14, 0.18, 0.02, 180, 0.6, 1),
    "metal": (0.30, 0.50, 0.15, 620, 0.5, 1),
    "gravel": (0.18, 0.70, 0.20, 0, 0.0, 5),
    "grass": (0.16, 0.45, 0.30, 0, 0.0, 2),
    "hay": (0.20, 0.60, 0.35, 0, 0.0, 4),
    "water": (0.26, 0.22, 0.05, 340, 0.25, 3),
}


def make(name, seconds, low, high, ring, ring_level, grains):
    rng = random.Random(name)
    count = int(RATE * seconds)
    starts = [0] + [rng.randrange(count // 2) for _ in range(grains - 1)]
    smooth = slow = 0.0
    samples = []
    for i in range(count):
        envelope = max(math.exp(-(i - s) / (RATE * seconds / 6)) for s in starts if s <= i)
        smooth += low * (rng.uniform(-1, 1) - smooth)
        slow += high * (smooth - slow)
        value = (smooth - slow) * envelope
        value += ring_level * 0.3 * math.sin(math.tau * ring * i / RATE) * math.exp(-i / (RATE * seconds / 5))
        samples.append(value * min(i / 40, 1.0, (count - i) / 200))
    peak = max(abs(v) for v in samples)
    with wave.open("assets/audio/sfx/step_%s.wav" % name, "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v / peak * 0.6 * 32767)) for v in samples))


for surface, settings in SURFACES.items():
    make(surface, *settings)
