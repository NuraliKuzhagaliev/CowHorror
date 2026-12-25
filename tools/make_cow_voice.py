"""Generate and cut the layered voice of the cow (docs/COW_VOICE.md) with the ElevenLabs sound-effects API.

Usage:
    python tools/make_cow_voice.py generate RAW_DIR      spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_cow_voice.py cut RAW_DIR           free: trims, cuts, levels and writes assets/audio/sfx/ai/*.ogg

The key comes from the environment variable ELEVENLABS_API_KEY and is never printed. Needs ffmpeg and NumPy.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import urllib.request
from dataclasses import dataclass
from pathlib import Path

import numpy as np

URL = "https://api.elevenlabs.io/v1/sound-generation"
MODEL = "eleven_text_to_sound_v3"
RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio/sfx/ai"
PEAK = 10 ** (-1.0 / 20.0)


@dataclass(frozen=True)
class Take:
    """One request, and how its result becomes files: `keep` pieces of `set_name`, numbered from `first`."""

    name: str
    seconds: float
    influence: float
    prompt: str
    set_name: str
    first: int
    keep: int
    lufs: float
    min_piece: float
    max_piece: float
    gap: float


TAKES = [
    Take("v_roar_1", 5, 0.7, "A gigantic monstrous cow charges at you in the dark and screams: one long furious bellow tearing "
         "into a harsh, rough, distorted shriek, vocal cords rasping and breaking, saliva spraying, a deep chest roar "
         "underneath. Very close, extremely loud, outdoors at night. Pure terror, horror creature.", "cow_roar", 1, 1, -13, 1.5, 4.5, 9),
    Take("v_roar_2", 5, 0.7, "A huge beast, half cow and half screaming human, hunting you: an explosive guttural roar that jumps up "
         "into a ragged, shaking, inhuman scream and falls into a gargling growl. Very close, extremely loud, outdoors "
         "at night. Terrifying horror creature.", "cow_roar", 2, 1, -13, 1.5, 4.5, 9),
    Take("v_roar_3", 5, 0.7, "A monstrous bull-like creature right behind you while running: two short savage rough roars with wet "
         "snorts between them, harsh, distorted, buzzing throat, jaws snapping. Very close, aggressive, outdoors at "
         "night. Horror creature.", "cow_roar", 3, 1, -13, 1.5, 4.5, 9),
    Take("v_breath", 10, 0.6, "A huge sick cow stands close to you in the dark and breathes: four separate slow, heavy, wet breaths "
         "through big nostrils, each a deep inhale and a long rattling exhale with a faint low groan in the chest, a "
         "silence after each. Very close, intimate, dry. Menacing horror.", "cow_breath", 1, 4, -18, 0.8, 3.5, 0.3),
    Take("v_step", 8, 0.6, "One very heavy cow walks slowly on dry packed earth and grass at night: six separate single hoof steps, "
         "each a deep dull thud with a small crunch of dry soil, about one step a second, clear silence between them. "
         "Close, only the hooves.", "cow_step", 1, 5, -18, 0.15, 0.6, 0.12),
    Take("v_moo", 12, 0.55, "A lone cow wandering across a dark field at night: two separate long low moos with a long silence between "
         "them. Each begins like an ordinary cow and then goes wrong, the pitch sliding down and wavering, a hoarse "
         "human-like moan creeping in at the end. Outdoors, soft echo. Uneasy, wrong, horror.", "cow_moo", 3, 3, -15, 1.5, 6, 0.5),
    Take("v_far", 10, 0.6, "Very far away across empty fields in the middle of the night something calls out: a long, lonely, low cow "
         "bellow that slowly rises, trembles and breaks into an almost human wail, then sinks into a huge cold echo. "
         "Distant, desolate, dreadful.", "cow_far", 4, 1, -16, 3, 10, 9),
]


def _ffmpeg(args: list[str], data: bytes | None = None) -> bytes:
    return subprocess.run(["ffmpeg", "-v", "error", "-y", *args], input=data, capture_output=True, check=True).stdout


def generate(raw: Path, takes: list[Take] = TAKES) -> None:
    key = os.environ["ELEVENLABS_API_KEY"]
    raw.mkdir(parents=True, exist_ok=True)
    for take in takes:
        target = raw / f"{take.name}.mp3"
        if target.exists():
            continue
        body = json.dumps({"text": take.prompt, "duration_seconds": take.seconds, "prompt_influence": take.influence,
                           "model_id": MODEL}).encode()
        request = urllib.request.Request(URL, data=body, headers={"xi-api-key": key, "Content-Type": "application/json"})
        with urllib.request.urlopen(request, timeout=180) as answer:
            target.write_bytes(answer.read())
        print(f"{take.name}: {take.seconds} s")


def _pieces(sound: np.ndarray, take: Take) -> list[tuple[int, int]]:
    """Loud stretches (within 30 dB of the loudest 20 ms), joined over gaps shorter than `take.gap`."""
    hop = RATE // 50
    level = np.sqrt([np.mean(sound[i:i + hop] ** 2) + 1e-12 for i in range(0, len(sound) - hop, hop)])
    loud = np.flatnonzero(level > level.max() * 10 ** (-(22 if take.set_name == "cow_step" else 30) / 20))
    found: list[list[int]] = []
    for index in loud:
        if found and (index - found[-1][1]) * hop / RATE <= take.gap:
            found[-1][1] = index + 1
        else:
            found.append([index, index + 1])
    limit = int(take.max_piece * RATE)
    cuts = [(a * hop, min(b * hop + int(0.25 * RATE), a * hop + limit, len(sound))) for a, b in found]
    cuts = [cut for cut in cuts if cut[1] - cut[0] >= take.min_piece * RATE]
    return sorted(sorted(cuts, key=lambda cut: -float(np.sum(sound[cut[0]:cut[1]] ** 2)))[: take.keep])


def _lufs(path: Path) -> float:
    text = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-"],
                          capture_output=True, text=True).stderr
    momentary = [float(line.split("M:")[1].split()[0]) for line in text.splitlines() if "M:" in line and "nan" not in line]
    return max(momentary)


def cut(raw: Path, takes: list[Take] = TAKES) -> None:
    for take in takes:
        data = _ffmpeg(["-i", str(raw / f"{take.name}.mp3"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
        sound = np.frombuffer(data, np.float32).copy()
        pieces = _pieces(sound, take)
        print(take.name, [(round(a / RATE, 2), round(b / RATE, 2)) for a, b in pieces])
        for number, (start, end) in enumerate(pieces):
            piece = sound[max(start - RATE // 100, 0):end].copy()
            fade_in, fade_out = RATE // 200, min(int(0.25 * RATE), len(piece) // 3)
            piece[:fade_in] *= np.linspace(0, 1, fade_in)
            piece[-fade_out:] *= np.linspace(1, 0, fade_out) ** 2
            target = OUT / f"{take.set_name}_{take.first + number}.ogg"
            _write(piece, target)
            # Level by the loudest 400 ms; what would go over the ceiling is rounded off, not turned down.
            gain = 10 ** ((take.lufs - _lufs_padded(piece, target)) / 20)
            piece = np.where(np.abs(piece * gain) > 0.5, np.sign(piece) * (0.5 + (PEAK - 0.5) * np.tanh(
                (np.abs(piece * gain) - 0.5) / (PEAK - 0.5))), piece * gain).astype(np.float32)
            _write(piece, target)


def _lufs_padded(piece: np.ndarray, target: Path) -> float:
    """Loudness of a piece that may be shorter than the 400 ms window."""
    if len(piece) >= RATE // 2:
        return _lufs(target)
    padded = target.with_suffix(".pad.ogg")
    _write(np.concatenate([piece, np.zeros(RATE // 2, np.float32)]), padded)
    value = _lufs(padded)
    padded.unlink()
    return value


def _write(piece: np.ndarray, target: Path) -> None:
    _ffmpeg(["-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", str(target)],
            piece.astype(np.float32).tobytes())


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("generate", "cut"):
        sys.exit(__doc__)
    {"generate": generate, "cut": cut}[sys.argv[1]](Path(sys.argv[2]))
