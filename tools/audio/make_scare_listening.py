"""The sounds of the scares for the owner's ears: one mp3 a group, a list in Russian of what is what, and the page to judge them on.

Usage: python tools/audio/make_scare_listening.py OUT_DIR        (needs ffmpeg; reads assets/audio/sfx/scares and review_scares.json)

Before every sound there are as many beeps as its number (a long beep is five). Inside a group the sounds are as loud against
each other as in the game; the whole group is brought up so that a telephone can play it.
Only what the list marks with `up` (the silences, hardly audible in the game) is raised by so many dB more.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from audio_measure import momentary_max  # noqa: E402

RATE = 48000
LIST = Path(__file__).with_name("review_scares.json")
# The loudest sound of a group (LUFS, loudest 400 ms) in its mp3.
LOUDEST = -14.0


def load(file: str) -> np.ndarray:
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(ROOT / file), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                          capture_output=True, check=True).stdout
    return np.frombuffer(data, np.float32).astype(np.float64)


def beeps(number: int) -> np.ndarray:
    parts: list[np.ndarray] = []
    for seconds in [0.5] * (number // 5) + [0.09] * (number % 5):
        time = np.arange(int(seconds * RATE)) / RATE
        tone = 0.06 * np.sin(2 * np.pi * 880 * time) * np.minimum(1, np.minimum(time, seconds - time) / 0.008)
        parts += [tone, np.zeros(int(0.13 * RATE))]
    return np.concatenate([*parts, np.zeros(int(0.7 * RATE))])


def heard(files: list[str]) -> np.ndarray:
    """A loop is played over its seam; a bed only near it; the machines of the shop hum together and stop in turn."""
    if len(files) == 1:
        sound = load(files[0])
        if not files[0].endswith("_loop.ogg"):
            return sound
        return np.concatenate([sound, sound]) if len(sound) < 9 * RATE else np.concatenate([sound[-14 * RATE:], sound[:6 * RATE]])
    hums, stops = [load(file) for file in files if "hum" in file], [load(file) for file in files if "stop" in file]
    out = np.zeros(int(9.5 * RATE))
    for index, (hum, stop) in enumerate(zip(hums, stops)):
        until = int((2.5 + 1.1 * index) * RATE)
        out[:until] += np.resize(hum, until)
        out[until:until + len(stop)] += stop
    return out


def main(arguments: list[str]) -> None:
    if len(arguments) != 1:
        sys.exit(__doc__)
    out = Path(arguments[0])
    out.mkdir(parents=True, exist_ok=True)
    wanted = json.loads(LIST.read_text(encoding="utf-8"))
    text = [wanted["title"], "", wanted["note"], "Перед каждым звуком столько коротких гудков, какой у него номер; длинный гудок считается за пять.", ""]
    groups: dict[str, list[dict]] = {}
    for one in wanted["groups"]:
        groups.setdefault(one["part"], []).append(one)
    for part, (name, sounds) in enumerate(groups.items(), 1):
        played = [heard(one["files"]) * 10 ** (one.get("up", 0) / 20) for one in sounds]
        gain = 10 ** ((LOUDEST - max(momentary_max(sound) for sound in played)) / 20)
        whole = np.concatenate([piece for number, sound in enumerate(played, 1) for piece in (beeps(number), sound * gain, np.zeros(int(1.2 * RATE)))])
        target = out / f"{part}_{sounds[0]['mp3']}.mp3"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", "alimiter=limit=0.8:level=0",
                        "-b:a", "160k", str(target)], input=whole.astype(np.float32).tobytes(), check=True)
        text += [f"{target.name}: {name} ({len(whole) / RATE:.0f} с)"]
        text += [f"  {number}. {one['name']}. {one['when']}. [{', '.join(Path(file).stem for file in one['files'])}]" for number, one in enumerate(sounds, 1)] + [""]
        print(target.name, f"{len(whole) / RATE:.0f} s, gain {20 * np.log10(gain):+.1f} dB")
    (out / "СПИСОК.txt").write_text("\n".join(text), encoding="utf-8-sig")


if __name__ == "__main__":
    main(sys.argv[1:])
