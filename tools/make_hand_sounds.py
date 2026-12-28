"""Generate and cut the sounds of the hands (taking, putting away, eating) with the ElevenLabs sound-effects API.

Usage (see make_cow_voice.py; needs ELEVENLABS_API_KEY and ffmpeg):
    python tools/make_hand_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_hand_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_hand_sounds.py cut RAW_DIR          free: trims, levels and writes assets/audio/sfx/items/*.wav

After `cut`: the numbers of takes in ItemSounds.VARIANTS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

import make_cow_voice
from make_cow_voice import Take, cut, generate

CREDITS_A_SECOND = 10
WAV_RATE = 32000
# The loudest 100 ms of every piece (RMS), before the volume the game plays it with.
LOUDEST_DB = -17.0
ITEMS = Path(__file__).resolve().parent.parent / "assets/audio/sfx/items"

TAKES = [
    Take("hand_out", 5, 0.7, "Close dry recording: a hand quickly pulls a small hard object out of the pocket of a nylon windbreaker, "
         "four separate times with silence between them. Each one is a very short soft rustle of cloth. No voice, no click.",
         "hand_out", 1, 3, -24, 0.12, 0.45, 0.12),
    Take("hand_in", 5, 0.7, "Close dry recording: a hand pushes a small object back into the pocket of a nylon windbreaker, four "
         "separate times with silence between them. Each one is a very short soft slide of cloth ending in a dull pat. No voice.",
         "hand_in", 1, 3, -24, 0.12, 0.45, 0.12),
    Take("take_light", 5, 0.7, "Close dry recording: a hand picks up a small plastic object from a wooden table, four separate times "
         "with silence between them. A short scrape and a grip, very short, no voice.", "take_light", 1, 3, -22, 0.1, 0.45, 0.12),
    Take("take_soft", 5, 0.7, "Close dry recording: a hand grabs a chocolate bar in a paper and foil wrapper from a shelf, four separate "
         "times with silence between them, a short crisp crinkle each time, no voice.", "take_soft", 1, 3, -22, 0.12, 0.5, 0.12),
    Take("take_metal", 5, 0.7, "Close dry recording: a hand picks up a metal can from a metal shelf, four separate times with silence "
         "between them, a short light clink and a scrape each time, no voice.", "take_metal", 1, 3, -21, 0.12, 0.5, 0.12),
    Take("take_heavy", 6, 0.7, "Close dry recording: two hands lift a heavy car battery from a concrete floor, two separate times with "
         "silence between them, a rough scrape and a dull heavy lift each time, no voice.", "take_heavy", 1, 2, -18, 0.3, 1.0, 0.25),
    Take("eat_bite", 6, 0.7, "Very close dry recording: a hungry teenager bites into a chocolate bar with a crunchy filling, four separate "
         "bites with silence between them, a snap and two quick quiet chews each time. No voice, no music.",
         "eat_bite", 1, 3, -21, 0.2, 0.75, 0.14),
    Take("drink_gulp", 6, 0.7, "Very close dry recording: somebody thirsty drinks water from a plastic bottle, five separate gulps with "
         "short pauses, each a clear swallow and a glug in the bottle. No voice, no music.", "drink_gulp", 1, 3, -21, 0.15, 0.7, 0.1),
]


def to_wav(folder: Path) -> None:
    """A hand's sound starts at once: the rumble under 140 Hz and the quiet head go, and every set gets one loudness."""
    for piece in sorted(folder.glob("*.ogg")):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(piece), "-af", "highpass=f=140,highpass=f=140", "-ac", "1", "-ar",
                              str(WAV_RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
        sound = np.frombuffer(raw, np.float32).copy()
        body = np.convolve(np.abs(sound), np.ones(WAV_RATE // 200) / (WAV_RATE // 200), "same")
        sound = sound[max(int(np.argmax(body > body.max() * 0.25)) - WAV_RATE // 60, 0):]
        window = WAV_RATE // 10
        power = np.convolve(sound**2, np.ones(window) / window, "same").max()
        sound *= min(10 ** (LOUDEST_DB / 20) / float(np.sqrt(power) + 1e-9), 0.7 / float(np.abs(sound).max() + 1e-9))
        sound[: WAV_RATE // 400] *= np.linspace(0, 1, WAV_RATE // 400)
        sound[-WAV_RATE // 40:] *= np.linspace(1, 0, WAV_RATE // 40 + (1 if WAV_RATE % 40 else 0))[: WAV_RATE // 40 + 1]
        target = ITEMS / f"{piece.stem}.wav"
        with wave.open(str(target), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(WAV_RATE)
            out.writeframes((np.clip(sound, -1, 1) * 32767).astype("<i2").tobytes())
        print(target.name, round(len(sound) / WAV_RATE, 2))


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        seconds = sum(take.seconds for take in TAKES)
        print(f"{len(TAKES)} takes, {seconds} s, about {seconds * CREDITS_A_SECOND} credits")
    elif len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), TAKES)
    elif len(arguments) == 2 and arguments[0] == "cut":
        folder = Path(arguments[1]) / "pieces"
        folder.mkdir(exist_ok=True)
        for old in folder.glob("*.ogg"):
            old.unlink()
        make_cow_voice.OUT = folder
        cut(Path(arguments[1]), TAKES)
        to_wav(folder)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
