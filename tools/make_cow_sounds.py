"""Our own placeholder cow sounds, made from math (no downloads).

Run from the repository root: python tools/make_cow_sounds.py
Writes assets/audio/sfx/cow_bell.wav, cow_bellow.wav, cow_breath.wav, cow_moo.wav.
"""
import math
import random
import struct
import wave

RATE = 22050


def save(name, samples):
    peak = max(abs(v) for v in samples) or 1.0
    with wave.open("assets/audio/sfx/%s.wav" % name, "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v / peak * 0.7 * 32767)) for v in samples))


def bell():
    # A cowbell: two inharmonic partials with a quick decay.
    count = int(RATE * 0.5)
    return [
        (math.sin(math.tau * 540 * i / RATE) + 0.7 * math.sin(math.tau * 812 * i / RATE))
        * math.exp(-i / (RATE * 0.09)) * min(i / 30, 1.0)
        for i in range(count)
    ]


def voice(seconds, start_hz, end_hz, rough, level_curve):
    # A low glide with harmonics and rough amplitude wobble: a moo or a bellow.
    rng = random.Random("%s%s" % (start_hz, end_hz))
    count = int(RATE * seconds)
    phase = 0.0
    samples = []
    for i in range(count):
        t = i / count
        hz = start_hz + (end_hz - start_hz) * t
        phase += math.tau * hz / RATE
        tone = sum(math.sin(phase * k) / k for k in (1, 2, 3, 4, 5))
        wobble = 1.0 + rough * math.sin(math.tau * 31 * i / RATE) + rough * 0.5 * rng.uniform(-1, 1)
        samples.append(tone * wobble * level_curve(t) * min(i / 200, 1.0, (count - i) / 400))
    return samples


def breath():
    # A slow wet in-and-out of filtered noise.
    rng = random.Random("breath")
    count = int(RATE * 1.6)
    smooth = 0.0
    samples = []
    for i in range(count):
        smooth += 0.12 * (rng.uniform(-1, 1) - smooth)
        t = i / count
        envelope = math.sin(math.pi * t) ** 2
        samples.append(smooth * envelope)
    return samples


save("cow_bell", bell())
save("cow_bellow", voice(1.1, 95, 70, 0.35, lambda t: 1.0 - 0.4 * t))
save("cow_moo", voice(1.3, 130, 160, 0.12, lambda t: math.sin(math.pi * min(t * 1.2, 1.0)) ** 0.6))
save("cow_breath", breath())
