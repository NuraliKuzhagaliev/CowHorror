"""Our own placeholder music and ambience, made from math (no downloads).

Run from the repository root: python tools/make_music.py
Writes assets/audio/music/drone.wav, chase.wav and assets/audio/sfx/ambience_barn.wav.
All three loop seamlessly (every component repeats a whole number of times in the clip).
"""
import math
import os
import random
import struct
import wave

RATE = 22050


def save(path, samples, level):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max(abs(v) for v in samples) or 1.0
    with wave.open(path, "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(v / peak * level * 32767)) for v in samples))


def drone():
    # 16 s: a low cluster of slightly detuned notes breathing slowly, plus a cold high shimmer.
    seconds = 16
    count = RATE * seconds
    notes = [(55.0, 1.0), (82.5, 0.55), (58.0, 0.7), (110.0, 0.3), (164.0, 0.12)]
    out = []
    for i in range(count):
        t = i / RATE
        value = 0.0
        for hz, weight in notes:
            hz = round(hz * seconds) / seconds  # whole cycles per loop
            value += weight * math.sin(math.tau * hz * t + 0.8 * math.sin(math.tau * t / seconds * 2))
        swell = 0.75 + 0.25 * math.sin(math.tau * 2 * t / seconds)
        shimmer = 0.05 * math.sin(math.tau * (1318 // 1) * t) * (0.5 + 0.5 * math.sin(math.tau * 3 * t / seconds)) ** 3
        out.append(value * swell + shimmer)
    return out


def chase():
    # 8 s: a heartbeat-like low pulse at 120 bpm plus a rising rough saw.
    seconds = 8
    count = RATE * seconds
    rng = random.Random("chase")
    out = []
    for i in range(count):
        t = i / RATE
        beat = (t * 2.0) % 1.0  # 120 bpm
        thump = math.sin(math.tau * 48 * beat) * math.exp(-beat * 9.0)
        beat2 = ((t * 2.0) + 0.25) % 1.0
        thump += 0.6 * math.sin(math.tau * 40 * beat2) * math.exp(-beat2 * 11.0)
        saw_hz = 110.0
        saw = 2.0 * ((t * saw_hz) % 1.0) - 1.0
        rise = 0.5 + 0.5 * math.sin(math.tau * t / seconds - math.pi / 2)
        out.append(thump * 1.4 + 0.18 * saw * rise + 0.05 * rng.uniform(-1, 1))
    return out


def barn():
    # 20 s: wind (filtered noise, slow swells), a distant timber creak twice, dripping.
    seconds = 20
    count = RATE * seconds
    rng = random.Random("barn")
    smooth = 0.0
    out = []
    creaks = [(4.0, 190.0, 0.9), (13.5, 140.0, 1.4)]
    drips = [2.5, 7.1, 9.8, 16.2]
    for i in range(count):
        t = i / RATE
        smooth += 0.015 * (rng.uniform(-1, 1) - smooth)
        gust = 0.6 + 0.4 * math.sin(math.tau * t / seconds * 3) * math.sin(math.tau * t / seconds * 2)
        value = smooth * 9.0 * gust
        for start, hz, length in creaks:
            local = t - start
            if 0.0 <= local < length:
                bend = hz * (1.0 + 0.25 * local / length)
                env = math.sin(math.pi * local / length) ** 2
                value += 0.35 * env * (math.sin(math.tau * bend * local) * 0.5 + 0.5 * ((bend * local) % 1.0 - 0.5))
        for start in drips:
            local = t - start
            if 0.0 <= local < 0.25:
                value += 0.25 * math.sin(math.tau * (900.0 - 1200.0 * local) * local) * math.exp(-local * 22.0)
        out.append(value)
    return out


def farmer_hum():
    # 6 s: an old collective-farm tune hummed low and a little flat: a slow minor phrase with vibrato.
    notes = [(146.8, 0.75), (174.6, 0.5), (196.0, 0.5), (174.6, 0.75), (146.8, 0.5), (130.8, 0.5), (146.8, 1.0)]
    out = []
    phase = 0.0
    for hz, beats in notes:
        count = int(RATE * beats * 0.8)
        for i in range(count):
            t = i / RATE
            vib = 1.0 + 0.012 * math.sin(math.tau * 5.5 * t)
            phase += math.tau * hz * 0.97 * vib / RATE
            tone = math.sin(phase) + 0.5 * math.sin(2 * phase) + 0.25 * math.sin(3 * phase)
            env = min(i / 600, 1.0, (count - i) / 900)
            out.append(tone * env)
    return out


if __name__ == "__main__":
    save("assets/audio/sfx/farmer_hum.wav", farmer_hum(), 0.6)
    save("assets/audio/music/drone.wav", drone(), 0.8)
    save("assets/audio/music/chase.wav", chase(), 0.85)
    save("assets/audio/sfx/ambience_barn.wav", barn(), 0.7)
    print("written")
