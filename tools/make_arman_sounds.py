"""Generate the knocking at the toilet door (ToiletKnock) with the ElevenLabs sound-effects API and cut it into takes.

Usage (needs ELEVENLABS_API_KEY; the key is never printed):
    python tools/make_arman_sounds.py cost              free
    python tools/make_arman_sounds.py generate RAW_DIR  spends credits; takes already in RAW_DIR are kept
    python tools/make_arman_sounds.py build RAW_DIR     free: cut at the first blow, levelled, into assets/audio/sfx/ai (needs ffmpeg)
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

import make_scare_sounds as sfx

OUT = Path(__file__).resolve().parent.parent / "assets/audio/sfx/ai"
RATE = 44100
DRY = "Close, dry small room, no voice, no music."

sfx.TAKES.clear()
sfx.TAKES.update({
    "knock_a": (4, 0.7, f"Knuckles knock three times at an even pace on a thin hollow wooden toilet door, knock knock knock, then silence. {DRY}"),
    "knock_b": (4, 0.7, "Somebody raps with the knuckles on a cheap hollow wooden door, three firm impatient knocks in one second, then silence. "
                f"{DRY}"),
    "back_a": (4, 0.7, "Heard from outside a closed cheap wooden toilet door: somebody inside answers with two quick knocks of the knuckles on the "
               f"other side of the door, muffled, hollow, then silence. {DRY}"),
})

# File -> (take, peak level in dB, longest length in seconds).
FILES = {"wc_knock_1": ("knock_a", -3.0, 1.5), "wc_knock_2": ("knock_b", -3.0, 1.5), "wc_knock_back_1": ("back_a", -5.0, 0.66)}


def build(raw: Path) -> None:
    for name, (take, peak, longest) in FILES.items():
        out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(raw / f"{take}.mp3"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                             capture_output=True, check=True).stdout
        sound = np.frombuffer(out, np.float32).copy()
        loud = np.abs(sound) > 0.12 * np.abs(sound).max()
        start = max(int(np.argmax(loud)) - int(0.006 * RATE), 0)
        cut = sound[start:start + int(longest * RATE)]
        fade = int(0.12 * RATE)
        cut[-fade:] *= np.linspace(1.0, 0.0, fade)
        cut *= 10 ** (peak / 20) / np.abs(cut).max()
        # Blows: a rise of the envelope well over what was just before it.
        frame = int(0.01 * RATE)
        level = np.abs(cut[:len(cut) // frame * frame]).reshape(-1, frame).max(axis=1)
        blows = [i * 0.01 for i in range(1, len(level)) if level[i] > 0.2 and level[i] > 2.0 * level[max(i - 6, 0):i].min() and level[max(i - 6, 0):i].max() < level[i]]
        print(name, f"{len(cut) / RATE:.2f} s, rises at", [f"{at:.2f}" for at in blows])
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                        str(OUT / f"{name}.ogg")], input=cut.tobytes(), check=True)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "build":
        build(Path(sys.argv[2]))
    else:
        sfx.main(sys.argv[1:])
