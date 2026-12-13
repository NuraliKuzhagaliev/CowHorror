"""Builds assets/audio/sfx/lib and assets/audio/music/lib from downloaded CC0 recordings.

Usage: python -I tools/import_sfx.py <SOURCE_DIR>
SOURCE_DIR holds one folder per OpenGameArt page (named after the page's address) with the
unzipped files inside. Every source is listed below with its page, so the credits stay honest.
Needs ffmpeg on PATH and numpy. Sounds become mono 44.1 kHz Ogg Vorbis, peak-normalised so the
relative loudness is set in code, not by luck of the recording. Loops are cross-faded so they
do not click where they wrap.
"""
import os
import subprocess
import sys

import numpy as np

RATE = 44100
OUT_SFX = os.path.join("assets", "audio", "sfx", "lib")
OUT_MUSIC = os.path.join("assets", "audio", "music", "lib")

# destination -> (folder, file, seconds to keep or None, peak, loop)
# Names ending _N are variants (see game/audio/sfx.gd).
SFX = {
    "door_open": ("various-sound-effects", "door_open.wav", None, 0.7, False),
    "door_close": ("various-sound-effects", "door_close.wav", None, 0.7, False),
    "door_creak_open": ("various-sound-effects", "door_creak_open.wav", None, 0.7, False),
    "door_creak_close": ("various-sound-effects", "door_creak_close.wav", None, 0.7, False),
    "door_locked": ("door-lock-sounds/DoorLockSounds", "LockedDoorHandleJiggle.wav", None, 0.7, False),
    "door_unlock": ("door-lock-sounds/DoorLockSounds", "UnlockDoor.wav", None, 0.7, False),
    "glass_break": ("glass-break", "glass_breaking.wav", None, 0.8, False),
    "slam_wood": ("100-cc0-metal-and-wood-sfx", "wood_slam_01.ogg", None, 0.8, False),
    "slam_metal": ("100-cc0-metal-and-wood-sfx", "metal_slam_01.ogg", None, 0.8, False),
    "engine_car": ("racing-car-engine-sound-loops", "loop_1_0.wav", None, 0.6, True),
    "engine_bike": ("motor-sound-effect", "motor_looping.mp3", None, 0.6, True),
    "generator": ("generator-loop", "loop_generator_1.mp3", None, 0.6, True),
    "keys_1": ("100-cc0-metal-and-wood-sfx", "keys_01.ogg", None, 0.5, False),
    "keys_2": ("100-cc0-metal-and-wood-sfx", "keys_02.ogg", None, 0.5, False),
    "keys_3": ("100-cc0-metal-and-wood-sfx", "keys_03.ogg", None, 0.5, False),
}
for index in range(1, 5):
    SFX["hit_wood_%d" % index] = ("100-cc0-metal-and-wood-sfx", "wood_hit_%02d.ogg" % index, None, 0.7, False)
    SFX["hurt_%d" % index] = ("hurt-sound-effects", "hurt_%02d.mp3" % index, None, 0.8, False)
UI = "51-ui-sound-effects-buttons-switches-and-clicks"
for index in range(1, 4):
    SFX["click_%d" % index] = (UI, "click%d.wav" % index, None, 0.5, False)
    SFX["switch_%d" % index] = (UI, "switch%d.wav" % index, None, 0.5, False)
for index in range(1, 4):
    SFX["hit_metal_%d" % index] = ("100-cc0-metal-and-wood-sfx", "metal_hit_%02d.ogg" % index, None, 0.7, False)
for index in range(1, 5):
    SFX["bang_%d" % index] = ("25-cc0-bang-firework-sfx", "bang_%02d.ogg" % index, None, 0.8, False)
for index, number in enumerate((1, 3, 5, 6, 8, 10), start=1):
    SFX["monster_snarl_%d" % index] = ("monster-sound-effects-pack/monster_sfx_pack", "monster-%d.wav" % number, None, 0.8, False)

# Music and long ambience: kept at their own length, looped by the engine.
MUSIC = {
    "ambience_hall": ("abandoned-passages-horror-ambience-loop", "freezer.ogg", 0.5),
    "drone_cavern": ("dark-cavern-ambient", "dark_cavern_ambient_001.ogg", 0.5),
    "chase_infestation": ("ambience-pack-1-sci-fi-horror", "Infestation%20in%20the%20Control%20Room.mp3", 0.6),
}


def decode(path, seconds=None):
    command = ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE)]
    if seconds:
        command += ["-t", str(seconds)]
    command += ["-f", "f32le", "-"]
    raw = subprocess.run(command, check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()


def trim_silence(samples, threshold=0.004):
    loud = np.nonzero(np.abs(samples) > threshold)[0]
    if loud.size == 0:
        return samples
    return samples[max(loud[0] - 200, 0):loud[-1] + 400]


def loop_ready(samples, seconds=0.3):
    """Cross-fades the end into the start so the loop point cannot click."""
    n = min(int(seconds * RATE), samples.size // 3)
    fade = np.linspace(0.0, 1.0, n, dtype=np.float32)
    body = samples[: samples.size - n].copy()
    body[:n] = samples[samples.size - n:] * (1.0 - fade) + samples[:n] * fade
    return body


def encode(samples, destination, quality="4"):
    os.makedirs(os.path.dirname(destination), exist_ok=True)
    command = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
               "-c:a", "libvorbis", "-q:a", quality, destination]
    subprocess.run(command, check=True, input=samples.astype(np.float32).tobytes())


def main(source):
    for name, (folder, file, seconds, peak, loop) in SFX.items():
        path = os.path.join(source, folder, file)
        if not os.path.exists(path):
            print("MISSING source for", name, path)
            continue
        samples = trim_silence(decode(path, seconds))
        if loop:
            samples = loop_ready(samples)
        top = float(np.max(np.abs(samples))) or 1.0
        encode(samples * (peak / top), os.path.join(OUT_SFX, name + ".ogg"))
        print("sfx", name, round(samples.size / RATE, 2), "s")
    for name, (folder, file, peak) in MUSIC.items():
        path = os.path.join(source, folder, file.replace("%20", " "))
        if not os.path.exists(path):
            path = os.path.join(source, folder, file)
        samples = decode(path)
        top = float(np.max(np.abs(samples))) or 1.0
        encode(samples * (peak / top), os.path.join(OUT_MUSIC, name + ".ogg"), "3")
        print("music", name, round(samples.size / RATE, 1), "s")


if __name__ == "__main__":
    main(sys.argv[1])
