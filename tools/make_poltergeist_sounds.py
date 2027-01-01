"""Generate what is heard when the farm's furniture moves by itself (Poltergeist) with the ElevenLabs sound-effects API, and cut it into takes.

Usage (needs ELEVENLABS_API_KEY; the key is never printed):
    python tools/make_poltergeist_sounds.py cost              free
    python tools/make_poltergeist_sounds.py generate RAW_DIR  spends credits; takes already in RAW_DIR are kept
    python tools/make_poltergeist_sounds.py build RAW_DIR     free: cut, levelled, into assets/audio/sfx/poltergeist (needs ffmpeg)
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

import make_scare_sounds as sfx

OUT = Path(__file__).resolve().parent.parent / "assets/audio/sfx/poltergeist"
RATE = 44100
DRY = sfx.DRY

sfx.TAKES.clear()
sfx.TAKES.update({
    "creak_a": (10, 0.7, "The dry hinge of an old wooden wardrobe door creaks very slowly as the door drifts open by itself in a silent room: one long thin "
                f"uneven creak of three seconds that sticks and lets go, then silence, then a second long creak, lower. {DRY}"),
    "creak_b": (4, 0.7, "An old wooden cupboard door drifts open by itself very slowly, one long quiet groaning wooden creak, stuttering, rising a little "
                f"at the end. {DRY}"),
    "slam_a": (6, 0.7, "An old heavy wooden door is thrown shut with terrible force in an empty farmhouse: an instant hard dry crack of wood on wood with a "
               "deep thud and the latch rattling, no build-up, over in half a second; three separate slams with silence between them. Close, no music."),
    "slam_b": (4, 0.7, "One single huge instant slam of a thick old wooden door in its frame in a silent empty house, a cracking, splintering, explosive blow "
               "like a gunshot with a short wooden room echo, then silence. Starts at once. Close, no music, no creak before it."),
    "bang_a": (7, 0.7, "The thin steel doors of old workshop lockers are flung open one after another against the locker beside them: four separate hard "
               f"metallic bangs, each instant, short, with a tinny rattle, one second of silence between them. {DRY}"),
    "lock_a": (3, 0.7, f"An old iron key turns slowly in the lock of a wooden door: a scrape, one heavy clack of the bolt, silence. {DRY}"),
})

# File without its number -> (its cuts: take, from, to in seconds, as read off the envelopes; peak in dB, fade out in seconds).
CUTS = {
    "creak": ([("creak_a", 0.55, 3.7), ("creak_a", 6.5, 8.95), ("creak_b", 0.08, 3.55)], -6.0, 0.35),
    "slam": ([("slam_a", 3.76, 4.9), ("slam_b", 0.0, 1.3)], -1.5, 0.35),
    "bang": ([("bang_a", 0.76, 1.28), ("bang_a", 1.98, 2.9), ("bang_a", 3.66, 4.42), ("bang_a", 4.48, 5.5)], -1.5, 0.2),
    "lock": ([("lock_a", 0.28, 2.6)], -4.0, 0.15),
}


def decode(path: Path) -> np.ndarray:
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).copy()


def build(raw: Path) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (cuts, peak, fade) in CUTS.items():
        for number, (take, start, end) in enumerate(cuts, 1):
            piece = decode(raw / f"{take}.mp3")[int(start * RATE): int(end * RATE)]
            if name in ("slam", "bang"):
                # A blow begins with its blow.
                first = int(np.argmax(np.abs(piece) > 0.5 * np.abs(piece).max()))
                piece = piece[max(first - RATE // 250, 0):]
            ramp = int(fade * RATE)
            piece[-ramp:] *= np.linspace(1, 0, ramp) ** 2
            piece[: RATE // 400] *= np.linspace(0, 1, RATE // 400)
            piece *= 10 ** (peak / 20) / np.abs(piece).max()
            file = OUT / f"poltergeist_{name}_{number}.ogg"
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", str(file)],
                           input=piece.astype(np.float32).tobytes(), check=True)
            print(f"{file.name}: {len(piece) / RATE:.2f} s")


if __name__ == "__main__":
    if sys.argv[1:2] == ["build"]:
        build(Path(sys.argv[2]))
    else:
        sfx.main(sys.argv[1:])
