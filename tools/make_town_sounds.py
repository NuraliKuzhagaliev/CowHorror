"""The town that answers (chapter 1, by the river): cars and their horns, the yards behind the houses, a television through a
window, a fisherman's reel, and the laughter of somebody who lies in the grass beside their bike.
From ElevenLabs sound effects (`generate`), cut and levelled here.

Usage (needs ffmpeg and NumPy; `generate` also ELEVENLABS_API_KEY, see make_cow_voice.py):
    python tools/make_town_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_town_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_town_sounds.py cut RAW_DIR          free: writes assets/audio/sfx/ai/*.ogg

After it: the numbers in AiSfx.SETS / LOOPS, a row per file in assets/audio/SOURCES.csv, and listen to them.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

from make_cow_voice import OUT, RATE, Take, cut, generate

TAKES: list[Take] = [
    Take("laugh_male_a", 3, 0.6, "A teenage boy lying in grass after a harmless tumble bursts out laughing, short, breathless, honest, "
         "close, outdoors, dry. No words, no music.", "laugh_male", 1, 1, -18, 0.6, 2.2, 0.5),
    Take("laugh_male_b", 3, 0.6, "A teenage boy laughs at a clumsy friend, a short snort and then a friendly chuckle, outdoors, close, dry. "
         "No words, no music.", "laugh_male", 2, 1, -18, 0.6, 2.2, 0.5),
    Take("laugh_female_a", 3, 0.6, "A teenage girl lying in grass after a harmless tumble bursts out laughing, short, breathless, honest, "
         "close, outdoors, dry. No words, no music.", "laugh_female", 1, 1, -18, 0.6, 2.2, 0.5),
    Take("laugh_female_b", 3, 0.6, "A teenage girl giggles at a clumsy friend, short, friendly, a little out of breath, outdoors, close, dry. "
         "No words, no music.", "laugh_female", 2, 1, -18, 0.6, 2.2, 0.5),
    Take("car_horn_a", 2, 0.75, "Horn of an old small Soviet car, two short thin honks, outdoors in a street, close, dry. Only the horn.",
         "car_horn", 1, 1, -15, 0.25, 1.4, 0.5),
    Take("car_horn_b", 2, 0.75, "Horn of an old heavy sedan, one long low annoyed honk, outdoors in a street, close, dry. Only the horn.",
         "car_horn", 2, 1, -15, 0.25, 1.6, 0.5),
    Take("yard_dog", 4, 0.6, "A small dog barks four times in a yard between tall concrete apartment blocks in the evening, far away, "
         "echo off the walls. Only the dog.", "yard", 1, 1, -22, 1.0, 3.8, 1.2),
    Take("yard_kids", 5, 0.6, "Children play football far away in a yard between concrete apartment blocks on a summer evening: distant happy "
         "shouts, a ball bounces, echo off the walls, no clear words.", "yard", 2, 1, -23, 2.0, 4.8, 2.0),
    Take("yard_carpet", 3, 0.6, "Somebody beats a hanging carpet outdoors in a yard between apartment blocks, four dull slaps with echo, far "
         "away. Only the slaps.", "yard", 3, 1, -23, 1.0, 2.9, 1.2),
    Take("yard_door", 3, 0.6, "The heavy iron entrance door of an old apartment block squeaks and bangs shut far away across a yard in the "
         "evening, echo.", "yard", 4, 1, -23, 0.6, 2.9, 1.2),
    Take("yard_call", 3, 0.6, "Far away in the evening a woman leans out of a window high in an apartment block and calls a child home, one long "
         "sung call without clear words, echo between the houses.", "yard", 5, 1, -23, 0.6, 2.9, 1.2),
    Take("tv_window", 8, 0.6, "An old television is on behind a wall in a flat at evening, heard muffled from the street through an open window: "
         "a murmuring announcer without clear words and a little jingle, low, dull, steady.", "", 0, 0, -26, 0, 0, 0),
    Take("car_road", 6, 0.7, "An old car drives by steadily on a dry asphalt road: constant tyre hiss and a low soft engine hum, heard from "
         "beside the road, steady, no horn, no gear change, seamless.", "", 0, 0, -20, 0, 0, 0),
    Take("rod_reel", 3, 0.7, "A fisherman turns the reel of a fishing rod slowly at a quiet river, small dry ratchet clicks, one small plop in "
         "the water. Close, only that.", "rod_reel", 1, 1, -22, 0.8, 2.9, 1.5),
]
# Take -> its loop: what lies under the seam (seconds).
LOOPS: dict[str, tuple[str, float, float]] = {"tv_window": ("tv_window_loop", 1.0, -26), "car_road": ("car_road_loop", 1.2, -20)}


def loop(raw: Path, name: str) -> None:
    """The end laid over the beginning with equal power: no seam."""
    out_name, over, rms = LOOPS[name]
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(raw / f"{name}.mp3"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                          capture_output=True, check=True).stdout
    sound = np.frombuffer(data, np.float32).astype(np.float64)[int(0.15 * RATE):-int(0.15 * RATE)]
    if name == "car_road":
        # A car that comes and goes is no steady one: its slow swell is taken out.
        frame = RATE // 4
        level = np.sqrt(np.convolve(sound ** 2, np.ones(frame) / frame, "same") + 1e-9)
        sound = sound / level * np.median(level)
    n = int(over * RATE)
    share = np.linspace(0, np.pi / 2, n)
    body = sound[n:].copy()
    body[-n:] = body[-n:] * np.cos(share) + sound[:n] * np.sin(share)
    body *= 10 ** (rms / 20) / np.sqrt(np.mean(body ** 2))
    body = np.tanh(body / 0.8) * 0.8
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                    str(OUT / f"{out_name}.ogg")], input=body.astype(np.float32).tobytes(), check=True)


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        long = sum(take.seconds for take in TAKES)
        print(f"{len(TAKES)} takes, {long} s, about {long * 10} credits")
    elif len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), TAKES)
    elif len(arguments) == 2 and arguments[0] == "cut":
        cut(Path(arguments[1]), [take for take in TAKES if take.keep > 0])
        for name in LOOPS:
            loop(Path(arguments[1]), name)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
