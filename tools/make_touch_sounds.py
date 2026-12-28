"""Generate and cut the sounds of touch (laying things down, the rusted nuts, what is inside things, a door eased open)
with the ElevenLabs sound-effects API, into assets/audio/sfx/world/*.wav (WorldSfx.SETS).

Usage (see make_cow_voice.py; needs ELEVENLABS_API_KEY and ffmpeg):
    python tools/make_touch_sounds.py cost                 free: seconds of the takes below
    python tools/make_touch_sounds.py generate RAW_DIR     spends credits; takes already in RAW_DIR are kept
    python tools/make_touch_sounds.py cut RAW_DIR          free: trims, levels and writes the files

After `cut`: the numbers of takes in WorldSfx.SETS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import sys
import wave

import numpy as np

import make_world_sounds
from make_world_sounds import QUIET, take

TAKES = [
    # The thing itself, set down gently. The surface under it has its own sound, played with it.
    take("set_glass", 4, "Very close dry recording: a hand gently sets a full glass bottle down on a cloth-covered table, a small "
         f"rounded clink of glass and a tiny slosh, four separate times {QUIET}", 2, 0.06, 0.4),
    take("set_metal", 4, "Very close dry recording: a hand carefully lays a steel spanner down, one short soft clink and a tiny ring, "
         f"four separate times {QUIET}", 2, 0.06, 0.45),
    take("set_light", 4, "Very close dry recording: a hand gently puts a small hard plastic object down, one tiny tick and the "
         f"fingertips letting go, four separate times {QUIET}", 2, 0.05, 0.35),
    take("set_soft", 4, "Very close dry recording: a hand lays a chocolate bar in a paper wrapper down, one tiny crinkle and a soft "
         f"pat, four separate times {QUIET}", 2, 0.06, 0.4),
    take("set_heavy", 5, "Close dry recording: two hands lower a heavy full metal petrol canister to the ground, a dull deep thump "
         f"with a short slosh inside, three separate times {QUIET}", 2, 0.15, 0.8, 0.2),
    # What it is laid on.
    take("on_wood", 4, f"Very close dry recording: a soft dull knock on a thick old wooden workbench, four separate single knocks {QUIET}",
         2, 0.05, 0.35),
    take("on_metal", 4, "Very close dry recording: a soft tap on a thick sheet of steel, a car body, a dull short metallic thunk, four "
         f"separate single taps {QUIET}", 2, 0.05, 0.45),
    take("on_stone", 4, "Very close dry recording: something small and hard is laid on a gritty concrete floor, a tiny dry tap and a "
         f"scrape of sand, four separate times {QUIET}", 2, 0.05, 0.4),
    take("on_ground", 4, "Very close dry recording: something is laid down in dry grass and earth, a soft crumple of grass and a dull "
         f"pat, four separate times {QUIET}", 2, 0.08, 0.5),
    # The rusted nuts of the wheel.
    take("spanner_on", 4, "Very close recording in a garage: the jaw of a steel spanner is pushed onto a big rusty nut, one short solid "
         f"metal click with a scrape of rust, four separate times {QUIET}", 2, 0.08, 0.45),
    take("nut_squeal", 6, "Very close recording in an empty garage: a badly rusted wheel nut resists a spanner under full force: dry steel "
         "groans and squeals, rising in pitch, tense, never giving way, three separate squeals about a second each with a short "
         "silence between them. No voice, no music.", 3, 0.5, 1.4, 0.15),
    take("nut_crack", 5, "Very close recording in an empty garage: a rusted wheel nut suddenly breaks loose under a long spanner: one "
         f"violent, sharp metallic crack with a hard knock and a short ring, three separate times {QUIET}", 3, 0.15, 0.8, 0.2),
    take("nut_drop", 5, "Close recording in a garage: a steel wheel nut falls on a concrete floor, bounces with a bright tinkle and "
         f"rolls out, three separate times {QUIET}", 2, 0.3, 1.2, 0.35),
    # What is inside things.
    take("water_slosh", 5, "Extremely close dry recording: half a plastic bottle of water is tilted once, one soft small slosh of water "
         f"inside the bottle, five separate times {QUIET}", 3, 0.15, 0.6),
    take("fuel_slosh", 5, "Very close dry recording: a full twenty litre steel petrol canister swings from a hand while walking, the "
         f"petrol slaps heavily inside against the hollow steel once, four separate times {QUIET}", 3, 0.2, 0.8, 0.15),
    take("matches_rattle", 4, f"Extremely close dry recording: a small box of matches is shaken once, a tiny dry rattle, four separate times {QUIET}",
         2, 0.08, 0.4),
    # A door opened with the breath held.
    take("wood_tighten", 5, "Extremely close dry recording: old dry wood under slowly growing strain just before it creaks, tiny ticks "
         "and a tight faint crackle of the fibres, very quiet, three separate times with silence between them, no voice, no music.",
         2, 0.25, 0.7, 0.2),
    take("latch_soft", 4, "Extremely close dry recording: a hand slowly presses an old iron door latch as quietly as possible, one tiny "
         f"soft metal click, four separate times {QUIET}", 1, 0.05, 0.35),
]


# The cut takes the rumble away under 140 Hz, and with it the weight: these get a body of their own back.
# Set -> (from Hz, down to Hz, seconds to fade to a third, level against the loudest of the take).
BODY = {
    "set_heavy": (82, 46, 0.075, 0.95), "nut_crack": (96, 50, 0.075, 1.2), "fuel_slosh": (74, 58, 0.09, 0.45),
    "on_wood": (150, 92, 0.03, 0.45), "on_metal": (165, 120, 0.035, 0.35), "set_metal": (210, 180, 0.02, 0.2),
}
MOST = 10 ** (-2.5 / 20)


def give_body() -> None:
    for piece in sorted(make_world_sounds.WORLD.glob("*.wav")):
        name = piece.stem.rsplit("_", 1)[0]
        if name not in BODY:
            continue
        with wave.open(str(piece), "rb") as file:
            rate, sound = file.getframerate(), np.frombuffer(file.readframes(file.getnframes()), "<i2").astype(np.float64) / 32767
        high, low, fade, level = BODY[name]
        start = int(np.argmax(np.abs(sound) > np.abs(sound).max() * 0.35))
        time = np.arange(len(sound) - start) / rate
        pitch = low + (high - low) * np.exp(-time / 0.03)
        thump = np.sin(2 * np.pi * np.cumsum(pitch) / rate) * np.exp(-time / fade) * np.minimum(time / 0.003, 1)
        sound[start:] += thump * level * np.abs(sound).max()
        sound *= min(1.0, MOST / np.abs(sound).max())
        with wave.open(str(piece), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(rate)
            out.writeframes((sound * 32767).astype("<i2").tobytes())
        print("body", piece.name)


if __name__ == "__main__":
    make_world_sounds.TAKES = TAKES
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    make_world_sounds.main(sys.argv[1:])
    if sys.argv[1] == "cut":
        give_body()
