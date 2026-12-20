"""Cuts, deepens and levels the generated takes of the giant farmer (chapter 2) into the game's files.

    python tools/farmer/make_sounds.py RAW_FOLDER [last|voice]   (last: only the sounds of his last grip; voice: only his words)

RAW_FOLDER holds the mp3 takes named in TAKES (prompts: docs/chapters/ch2_farmstead.md). Needs ffmpeg and numpy.
"""
import os
import subprocess
import sys

import numpy as np

RATE = 44100
SFX = "assets/audio/sfx/farmer"
# name -> take, pitch factor (below 1 deeper and longer), level of the loud part (dB RMS), loop
TAKES = {
    "roar_1": ("roar", 0.82, -11, False), "roar_2": ("roar2", 0.8, -11, False),
    "breath_run": ("breath_run", 0.85, -17, True), "breath_calm": ("breath_calm", 0.85, -21, True),
    "cough": ("cough", 0.84, -15, False), "mutter": ("mutter", 0.85, -18, False),
    "chuckle": ("chuckle", 0.84, -15, False), "grunt": ("grunt", 0.82, -14, False),
    "sniff": ("sniff", 0.88, -16, False), "squeak": ("squeak", 0.95, -22, False),
}
# The last time he gets somebody (game/farmstead/farm_choke.gd): name -> takes laid over each other, pitch factor, level
LAST = {
    "choke_male": (("choke_male",), 1.0, -15), "choke_female": (("choke_female",), 1.0, -15),
    "neck_snap": (("neck_1", "neck_2"), 0.92, -9), "body_drop": (("drop",), 0.9, -12),
}
# His sentence: language -> take, pitch factor, second where it starts in the take. A voice of our own, designed from a
# description (docs/chapters/ch2_farmstead.md), never a copy of an actor.
VOICE = {"ru": ("design_3", 0.96, 16.55), "en": ("en_a", 0.96, 0.0)}


def load(path: str, factor: float) -> np.ndarray:
    chain = f"aresample={RATE},asetrate={int(RATE * factor)},aresample={RATE},highpass=f=35"
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-af", chain, "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(raw.stdout, np.float32).astype(np.float64)


def frames(sound: np.ndarray) -> np.ndarray:
    size = RATE // 50
    count = max(len(sound) // size, 1)
    return np.sqrt((sound[: count * size].reshape(count, size) ** 2).mean(1) + 1e-12)


def trim(sound: np.ndarray) -> np.ndarray:
    level = frames(sound)
    loud = np.where(level > level.max() * 0.01)[0]
    size = RATE // 50
    cut = sound[max(loud[0] - 1, 0) * size: (loud[-1] + 3) * size].copy()
    fade = min(RATE // 25, len(cut) // 4)
    cut[:RATE // 200] *= np.linspace(0, 1, RATE // 200)
    cut[-fade:] *= np.linspace(1, 0, fade)
    return cut


def seamless(sound: np.ndarray) -> np.ndarray:
    over = RATE // 4
    body = sound[RATE // 20: -RATE // 20]
    way = np.linspace(0, np.pi / 2, over)
    head = body[:over] * np.sin(way) + body[-over:] * np.cos(way)
    return np.concatenate([head, body[over:-over]])


def levelled(sound: np.ndarray, target: float) -> np.ndarray:
    level = np.sort(frames(sound))[::-1]
    loud = np.sqrt((level[: max(len(level) // 3, 1)] ** 2).mean())
    sound = sound * 10 ** (target / 20) / loud
    # The peaks bend instead of breaking.
    return np.where(np.abs(sound) > 0.6, np.sign(sound) * (0.6 + 0.3 * np.tanh((np.abs(sound) - 0.6) / 0.3)), sound)


def in_a_room(sound: np.ndarray) -> np.ndarray:
    """A short dark echo round the voice."""
    out = np.concatenate([sound, np.zeros(int(RATE * 0.5))])
    for delay, gain in ((0.031, 0.28), (0.057, 0.2), (0.097, 0.14), (0.171, 0.09), (0.283, 0.05)):
        step = int(delay * RATE)
        dull = np.convolve(sound, np.ones(24) / 24, "same")
        out[step: step + len(dull)] += dull[: len(out) - step] * gain
    return out


def presence() -> np.ndarray:
    """What is felt before he is seen: a low beating drone, eight seconds, made here."""
    time = np.arange(RATE * 8) / RATE
    tone = np.sin(2 * np.pi * 41 * time) + 0.8 * np.sin(2 * np.pi * 43.5 * time) + 0.35 * np.sin(2 * np.pi * 61.5 * time + np.sin(2 * np.pi * 0.25 * time) * 2)
    noise = np.random.default_rng(7).standard_normal(len(time))
    spectrum = np.fft.rfft(noise)
    pitch = np.fft.rfftfreq(len(noise), 1 / RATE)
    spectrum *= np.exp(-((pitch - 130) / 70) ** 2)
    air = np.fft.irfft(spectrum, len(noise))
    air /= np.abs(air).max()
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * 0.125 * time - np.pi / 2)
    return (tone * 0.4 + air * 0.5 * swell) * (0.75 + 0.25 * np.sin(2 * np.pi * 0.375 * time))


def struck(path: str, factor: float) -> np.ndarray:
    """A take from its loudest blow on (20 ms before it)."""
    sound = load(path, factor)
    return trim(sound[max(int(np.argmax(np.abs(sound))) - RATE // 50, 0):])


def last_time(raw: str) -> None:
    for name, (takes, factor, level) in LAST.items():
        paths = [os.path.join(raw, take + ".mp3") for take in takes]
        parts = [trim(load(path, factor)) if name.startswith("choke") else struck(path, factor) for path in paths]
        mixed = np.zeros(max(len(part) for part in parts))
        for part in parts:
            mixed[: len(part)] += part / np.abs(part).max()
        save(f"{SFX}/{name}.ogg", levelled(mixed, level))


def voice(raw: str) -> None:
    for language, (take, factor, start) in VOICE.items():
        words = load(os.path.join(raw, take + ".mp3"), factor)[int(start / factor * RATE):]
        save(f"assets/audio/voice/{language}/farmer_no_more.ogg", levelled(in_a_room(trim(words)), -13))


def save(path: str, sound: np.ndarray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", path],
                   input=sound.astype(np.float32).tobytes(), check=True)
    print(f"{path}  {len(sound) / RATE:.2f} s  peak {20 * np.log10(np.abs(sound).max() + 1e-9):.1f} dB")


def main() -> None:
    raw = sys.argv[1]
    if "last" in sys.argv[2:]:
        last_time(raw)
        return
    if "voice" in sys.argv[2:]:
        voice(raw)
        return
    for name, (take, factor, level, loops) in TAKES.items():
        sound = load(os.path.join(raw, take + ".mp3"), factor)
        save(f"{SFX}/{name}.ogg", levelled(seamless(sound) if loops else trim(sound), level))
    steps = load(os.path.join(raw, "stomp.mp3"), 0.85)
    level = frames(steps)
    size = RATE // 50
    starts: list[int] = []
    for index in np.argsort(level)[::-1]:
        if all(abs(index - other) > 25 for other in starts):
            starts.append(int(index))
        if len(starts) == 3:
            break
    for number, start in enumerate(sorted(starts), 1):
        save(f"{SFX}/stomp_{number}.ogg", levelled(trim(steps[max(start - 3, 0) * size: (start + 24) * size]), -12))
    save(f"{SFX}/presence.ogg", levelled(presence(), -18))
    voice(raw)


if __name__ == "__main__":
    main()
