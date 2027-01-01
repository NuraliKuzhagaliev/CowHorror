"""The score of the game (docs/AUDIO_PASS.md, section 9): every piece is arranged here, by hand, from recorded instruments.

Usage (free: no service is asked; needs ffmpeg, NumPy and SciPy):
    python tools/make_score.py SAMPLES_DIR [NAME ...]       writes assets/audio/music/score/*.ogg

SAMPLES_DIR holds `VSCO-2-CE` and `VCSL` (github.com/sgossner, CC0). The music of being hunted is made by tools/make_hunt.py.

The first score had a piano, a low tone, a heart, drops and a whistle made of sine waves, and a tune one could hum: cheap. Now
nothing makes a tone but wood, wire, skin, stone and metal that somebody has struck or bowed, most of it slowed down until it is
too big and too old. There is no tune in it anywhere: two notes that could be the beginning of one are never followed by a third.
Most of every piece is the room.

A piece that repeats is built in a circle: every tail that passes its end is laid over its beginning, so there is no seam.
"""

from __future__ import annotations

import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from score_kit import (  # noqa: E402
    ANVIL, BASS_DRUM, BASSES, BASSES_HELD, BOWED_METAL, BRICK, GONG, OUT, RATE, RUBBED, STRUCK, THROAT, Song, Sound, backwards, bent, bowed,
    breath, cut, driven, faded, held_under, high, loudness, low, sample, seamless, swelling, times, torn, use, write,
)
import numpy as np  # noqa: E402

PIECES: dict[str, tuple[Callable[[], Song], float]] = {}

KEYS = "VCSL/Chordophones/Zithers/Upright Piano, Knight/Sustains/Player_vl2_rr1_{}.wav"
PEDAL = "VCSL/Chordophones/Zithers/Upright Piano, Knight/Pedal/Off/Player_PedOff_00{}.wav"
BELL = "VCSL/Idiophones/Struck Idiophones/Tubular Bells 1/chimes_{}.wav"
CELLOS_SOFT = "VSCO-2-CE/Strings/Cello Section/susvib/susvib_{}_v1_1.wav"
BASSES_SOFT = "VSCO-2-CE/Strings/Solo Contrabass/SusNV/BKCtbss_SusNV_{}_v1_rr1.wav"
ROLL = "VCSL/Membranophones/Struck Membranophones/Bass Drum 2/bassdrum_roll_{}.wav"
WIND = "VCSL/Membranophones/Other Membranophones/Ocean Drum/OceanDrum_Sus_{}_Mid.wav"
CHAIN = "VSCO-2-CE/Miscellania Raw/Misc 1/chain_grind.wav"


def piece(name: str, level: float) -> Callable[[Callable[[], Song]], Callable[[], Song]]:
    """`level` is how loud the whole of it is (LUFS)."""
    def keep(build: Callable[[], Song]) -> Callable[[], Song]:
        PIECES[name] = (build, level)
        return build
    return keep


# --- The instruments ---------------------------------------------------------------------------------------------------

def key(name: str, steps: float, seconds: float = 9.0) -> Sound:
    """One key of an upright that stood in a damp house: struck once, a little too low, its strings no longer agreeing with each other."""
    struck = bent(sample(KEYS.format(name)), steps, steps - 0.15)
    other = bent(sample(KEYS.format(name)), steps - 0.23, steps - 0.3)
    size = min(struck.shape[1], other.shape[1], int(seconds * RATE))
    return faded(low(struck[:, :size] + 0.6 * other[:, :size], 2600), 0.001, seconds * 0.5)


def stroke(pattern: str, note: float, seconds: float, seed: int, sinks: float = 0.6) -> Sound:
    """One long breath of a bow: out of nothing, a grain of dirt at its height, and back into nothing, a little flat."""
    time = times(seconds)
    way = note - sinks * (time / seconds) ** 2 + 0.12 * np.sin(2 * np.pi * time / 4.3 + seed)
    return driven(bowed(pattern, seconds, way, seed), 2.0) * np.sin(np.pi * (time / seconds) ** 0.8) ** 2


def pressure(seconds: float, steps: float = -9.0, loud: str = "pp") -> Sound:
    """What is felt under the floor: a big drum rolled so softly and so slowly that it is no drum any more."""
    roll = bent(sample(ROLL.format(loud)), steps)
    count, over = int(seconds * RATE), RATE
    out = np.zeros((2, count + roll.shape[1]))
    at = 0
    while at < count:
        out[:, at:at + roll.shape[1]] += faded(roll, 1.0, 1.0)
        at += roll.shape[1] - over
    made = low(out[:, :count], 190)
    return driven(made / np.abs(made).max(), 2.0) * np.sin(np.pi * np.linspace(0, 1, count)) ** 1.3


def air(seconds: float, which: int, top: float = 620.0) -> Sound:
    """The room itself breathes: beads on a skin, slowed down and far too dark."""
    moving = bent(sample(WIND.format(which)), -12.0)
    made = low(high(moving[:, :int(seconds * RATE)], 110), top)
    return made / np.abs(made).max() * np.sin(np.pi * np.linspace(0, 1, made.shape[1])) ** 2


def bell(name: str, steps: float, seconds: float = 9.0) -> Sound:
    """A bell so far off and so low that one is not sure of it."""
    return faded(low(bent(sample(BELL.format(name)), steps)[:, :int(seconds * RATE)], 900), 0.03, seconds * 0.6)


def scrape(which: int, steps: float, seconds: float) -> Sound:
    """A bow drawn over the edge of a plate of metal, slowed until it is a door somewhere."""
    return faded(high(bent(sample(BOWED_METAL.format(which)), steps, steps - 2)[:, :int(seconds * RATE)], 120), 0.5, seconds * 0.5)


def weight(steps: float = -13.0, seconds: float = 2.4) -> Sound:
    """Something heavy is set down in another part of the house."""
    return driven(cut(bent(sample(f"{BASS_DRUM}_fff_1.wav"), steps), seconds, seconds * 0.7), 2.0)


def plate(name: str, steps: float, seconds: float) -> Sound:
    """A gong slowed until it is the wall of a barn."""
    return driven(cut(bent(sample(GONG.format(name)), steps), seconds, seconds * 0.75), 1.8)


def chain(steps: float, seconds: float) -> Sound:
    return faded(low(bent(sample(CHAIN), steps)[:, :int(seconds * RATE)], 2200), 0.05, seconds * 0.5)


def heart(steps: float = -6.0) -> Sound:
    """One double blow of a heart, heard from inside: a muted drum."""
    lub = driven(low(cut(bent(sample(f"{BASS_DRUM}_muted_mf_1.wav"), steps), 0.36, 0.18), 420), 3.5)
    dub = driven(low(cut(bent(sample(f"{BASS_DRUM}_muted_mp_1.wav"), steps + 2), 0.3, 0.16), 460), 3.0)
    out = np.zeros((2, int(0.6 * RATE)))
    out[:, :lub.shape[1]] += lub
    out[:, int(0.21 * RATE):int(0.21 * RATE) + dub.shape[1]] += 0.6 * dub
    return out


# --- The pieces --------------------------------------------------------------------------------------------------------

@piece("caught", -16.3)
def _() -> Song:
    """He has them: the whole weight at once, a scream that is cut off, and then a heart that gives up and somebody's breath."""
    song = Song(13.0, False, 6.0)
    for name, steps, gain in (("A-1", 0, -5), ("B-1", 0, -5), ("C#0", -1, -6), ("F0", 1, -8)):
        song.lay(0.0, driven(key(name, steps, 11.0), 2.5), gain, 0.25)
    song.lay(0.0, plate("hit_fff", -17, 7.0), 0.0, 0.4)
    song.lay(0.0, weight(-11, 2.0), 1.0, 0.2)
    song.lay(0.02, driven(cut(bent(sample(STRUCK.format(10)), -19), 2.5, 2.0), 2.5), -5.0, 0.5, 0.4)
    song.lay(0.05, faded(torn(76, -7, 1.5, 5), 0.02, 0.03), -7.0, 0.35, -0.3)
    # What is left: the basses let themselves down.
    song.lay(0.6, driven(bowed(BASSES, 12.0, np.linspace(33, 25, 12 * RATE), 3), 2.5) * np.linspace(1, 0, 12 * RATE) ** 1.4, -4.0, 0.35)
    for at, gain in ((2.0, -3), (3.3, -4), (4.9, -6), (7.0, -8), (9.9, -10), (14.2, -12)):
        song.lay(at, heart(), gain, 0.1)
    for at, steps, gain, side, seed in ((4.0, -7, -7, .4, 1), (7.9, -8, -9, .3, 4), (11.6, -9, -13, .2, 2)):
        song.lay(at, breath(steps, 1.7, seed), gain, 0.15, side)
    song.lay(5.6, driven(cut(bent(sample(f"{RUBBED}12.wav"), -11), 2.6, 1.2), 2.0), -9.0, 0.5, -0.3)
    song.lay(8.0, pressure(10.0, -10), -12.0, 0.1)
    return song


@piece("menu", -21.1)
def _() -> Song:
    """Behind the main menu, in a circle of two minutes: a house at night in which something has happened. It has to bear ten minutes of
    being heard, so nothing in it comes at an even distance, nothing is said twice, and between the things that happen there is only the room."""
    song = Song(126.0, True)
    # The room never stops: six breaths of it, each fading into the next, as far as the circle goes.
    for turn in range(6):
        song.lay(21.0 * turn, air(42.0, 1 + turn % 3, 420), -25.0, 0.35, (-1) ** turn * 0.25)
    for at, long, which, gain in ((0.0, 24.0, 1, -21), (27.0, 26.0, 2, -22), (58.0, 30.0, 3, -21), (92.0, 30.0, 2, -22)):
        song.lay(at, air(long, which), gain, 0.5, (-1) ** which * 0.3)
    for at, long, steps, gain in ((3.0, 17.0, -9, -11), (57.0, 15.0, -10, -10), (97.0, 18.0, -9, -12)):
        song.lay(at, pressure(long, steps), gain, 0.15)
    for at, note, long, gain, seed in ((6.0, 27.0, 12.0, -10, 1), (59.5, 26.4, 13.0, -9, 3), (100.0, 28.1, 11.0, -11, 5)):
        song.lay(at, stroke(BASSES_HELD, note, long, seed), gain, 0.4)
    # Two soft sections that lean on each other and do not agree.
    for at, note, long, gain, side, seed in ((40.0, 38.3, 8.0, -20, -.5, 11), (42.0, 39.4, 7.0, -21, .5, 12), (77.5, 37.2, 8.5, -20, .4, 13)):
        song.lay(at, stroke(CELLOS_SOFT, note, long, seed, 1.0), gain, 0.65, side)
    # Once in a long while somebody puts a finger on the piano.
    for at, name, steps, gain in ((15.5, "B-1", -1.0, -7), (70.0, "A-1", -0.6, -6), (109.5, "D#0", -2.1, -9)):
        song.lay(at, key(name, steps, 7.0), gain, 0.5)
    for at, name, steps, gain, side in ((31.5, "C3_pp_rr2", -19, -21, .6), (91.0, "G#3_p_rr2", -24, -22, -.7)):
        song.lay(at, bell(name, steps, 7.0), gain, 0.95, side)
    for at, which, steps, long, gain, side in ((50.5, 13, -19, 5.0, -17, -.6), (118.5, 7, -22, 5.0, -18, .7)):
        song.lay(at, scrape(which, steps, long), gain, 0.85, side)
    for at, steps, gain, side in ((25.3, -14, -17, .5), (87.4, -15, -16, -.4)):
        song.lay(at, weight(steps), gain, 0.75, side)
    # It hangs on a chain and turns.
    song.lay(36.8, chain(-12, 2.0), -25.0, 0.8, 0.5)
    song.lay(114.2, chain(-14, 2.3), -26.0, 0.8, -0.5)
    # Once it is quite near.
    song.lay(83.6, breath(-9, 2.2, 2), -23.0, 0.5, -0.5)
    return song


@piece("basement", -22.8)
def _() -> Song:
    """Arman on his chain. Nothing that strikes: bows that cannot bear it, the chain, and the weight that walks above."""
    song = Song(84.0, False, 6.5)
    for at, long, which, gain in ((0.0, 24.0, 2, -19), (26.0, 28.0, 1, -18), (55.0, 29.0, 3, -18)):
        song.lay(at, air(long, which, 480), gain, 0.5)
    for at, note, long, gain, seed in ((2.5, 28.0, 12.0, -9, 1), (17.5, 27.1, 11.0, -9, 2), (31.0, 29.0, 9.0, -8, 3), (40.0, 30.1, 13.0, -6, 4), (55.0, 26.0, 16.0, -7, 5), (73.0, 25.4, 10.0, -11, 6)):
        song.lay(at, stroke(BASSES_HELD, note, long, seed, 1.0), gain, 0.4)
    for at, note, long, gain, side, seed in ((11.0, 40.0, 9.0, -15, -.4, 11), (13.5, 41.1, 8.5, -16, .4, 12), (34.0, 41.6, 10.0, -13, .5, 13), (37.0, 42.9, 11.0, -12, -.5, 14), (43.5, 43.7, 9.0, -11, .1, 15), (64.0, 38.2, 11.0, -15, -.2, 16)):
        song.lay(at, stroke(CELLOS_SOFT, note, long, seed, 1.5), gain, 0.55, side)
    for at, steps, long, gain, side in ((8.0, -10, 1.8, -20, .5), (25.3, -12, 2.2, -19, .3), (50.8, -9, 1.5, -18, .5), (69.5, -13, 2.4, -21, .4)):
        song.lay(at, chain(steps, long), gain, 0.55, side)
    for at, gain, side in ((21.7, -9, -.5), (23.2, -11, -.3), (61.4, -8, .2), (63.3, -9, .4), (65.9, -12, .6)):
        song.lay(at, low(weight(-14), 260), gain, 0.7, side)
    for at, steps, long, gain, seed in ((29.0, -8, 2.4, -25, 2), (52.5, -9, 2.8, -23, 5)):
        song.lay(at, breath(steps, long, seed), gain, 0.55, 0.4)
    song.lay(38.0, pressure(30.0, -11), -8.0, 0.1)
    return song


@piece("farm", -17.5)
def _() -> Song:
    """The first sight of the farm: a few lights, and everything in it knows that they have come. Three blows, each with less behind it,
    and between them one hears the place."""
    song = Song(52.0, False, 8.0)
    comes = backwards(bent(sample(GONG.format("hit_ff_hard")), -13)[:, :int(10.2 * RATE)])
    song.lay(0.0, driven(faded(comes, 4.0, 0.03), 1.6), -5.0, 0.35)
    song.lay(0.0, pressure(11.0, -8, "mp"), -6.0, 0.1)
    for at, name, steps, much in ((10.3, "hit_fff", -17, 0.0), (24.9, "hit_ff_hard", -18, -5.0), (38.2, "hit_ff_hard", -21, -10.0)):
        song.lay(at, plate(name, steps, 9.0), much - 1, 0.45)
        song.lay(at, weight(-12, 2.6), much, 0.25)
        song.lay(at, driven(key("A-1", -1.5, 11.0), 2.0), much - 4, 0.35)
        song.lay(at + 0.02, driven(key("B-1", -2.0, 11.0), 2.0), much - 6, 0.35)
    for at, note, long, gain, seed in ((11.5, 28.0, 11.0, -7, 1), (25.8, 26.9, 10.5, -8, 2), (38.5, 26.0, 13.0, -11, 3)):
        song.lay(at, stroke(BASSES, note, long, seed, 2.0), gain, 0.4)
    for at, long, which, gain in ((13.0, 13.0, 3, -16), (27.0, 25.0, 2, -15)):
        song.lay(at, air(long, which), gain, 0.5, 0.3)
    song.lay(18.3, scrape(13, -17, 6.0), -16.0, 0.8, -0.6)
    song.lay(31.6, scrape(7, -20, 6.5), -18.0, 0.85, 0.6)
    for at, which, steps, gain in ((20.6, 2, -17, -15), (34.7, 8, -19, -16)):
        song.lay(at, cut(bent(sample(STRUCK.format(which)), steps), 2.5, 2.0), gain, 0.9, 0.3)
    song.lay(42.5, bell("C3_pp_rr2", -20, 9.0), -17.0, 0.95, -0.4)
    song.lay(44.8, breath(-10, 2.6, 2), -20.0, 0.6, 0.5)
    return song


@piece("ride", -18.0)
def _() -> Song:
    """After the bridge: nobody is going home. It rolls with the wheels, without a beat, and is gone before one notices."""
    song = Song(74.0, False, 6.0)
    song.lay(0.0, pressure(35.0, -8, "mp") * swelling(35.0, (4, 7, 9), 9.0, 1), -4.0, 0.1)
    song.lay(30.0, pressure(42.0, -10, "mp") * swelling(42.0, (3, 8, 11), 9.0, 2), -2.0, 0.1)
    for at, note, long, gain, seed in ((4.0, 28.0, 11.0, -12, 1), (16.5, 27.0, 13.0, -10, 2), (32.0, 29.3, 12.0, -9, 3), (41.0, 30.6, 15.0, -7, 4), (57.0, 26.2, 14.0, -9, 5)):
        song.lay(at, stroke(BASSES, note, long, seed, 1.2), gain, 0.4)
    for at, note, long, gain, side, seed in ((25.0, 40.4, 10.0, -16, .5, 11), (38.0, 42.3, 12.0, -13, -.5, 12), (42.5, 43.4, 11.0, -13, .4, 13), (60.0, 38.9, 10.0, -16, -.2, 14)):
        song.lay(at, stroke(CELLOS_SOFT, note, long, seed, 1.8), gain, 0.55, side)
    for at, steps, gain, side in ((9.4, -13, -8, .5), (22.1, -14, -7, -.5), (29.3, -12, -9, .6), (47.6, -13, -4, -.3), (49.1, -15, -6, .2), (66.0, -15, -8, .0)):
        song.lay(at, weight(steps), gain, 0.6, side)
    song.lay(13.6, key("C#0", -1.6, 10.0), -9.0, 0.5)
    song.lay(53.7, key("A-1", -0.8, 11.0), -6.0, 0.5)
    song.lay(35.2, scrape(7, -19, 6.5), -18.0, 0.85, -0.6)
    song.lay(52.0, scrape(13, -18, 6.0), -15.0, 0.8, 0.5)
    song.lay(63.0, bell("G#3_p_rr2", -24, 9.0), -16.0, 0.95, -0.5)
    return song


@piece("tape", -19.6)
def _() -> Song:
    """After Arman's last tape: what they have seen sinks in. One key, a long wait, and bows that find no words."""
    song = Song(58.0, False, 7.5)
    for at, name, steps, gain in ((0.6, "D#0", -1.4, -4), (17.2, "C#0", -1.0, -6), (39.8, "B-1", -1.7, -5)):
        song.lay(at, key(name, steps, 12.0), gain, 0.5)
    song.lay(0.45, sample(PEDAL.format(1)), -24.0, 0.5)
    for at, note, long, gain, side, seed in ((5.0, 38.0, 11.0, -12, -.5, 11), (8.5, 39.2, 10.0, -13, .5, 12), (22.0, 40.3, 10.0, -11, .4, 13), (25.5, 41.5, 11.0, -11, -.4, 14), (30.0, 42.4, 10.0, -10, .0, 15), (45.0, 36.6, 12.0, -13, .3, 16)):
        song.lay(at, stroke(CELLOS_SOFT, note, long, seed, 1.6), gain, 0.5, side)
    for at, note, long, gain, seed in ((19.0, 27.0, 13.0, -10, 1), (33.0, 28.1, 12.0, -7, 2), (43.0, 26.0, 14.0, -6, 3)):
        song.lay(at, stroke(BASSES_SOFT, note, long, seed, 1.0), gain, 0.4)
    song.lay(17.0, pressure(19.0, -10), -7.0, 0.1)
    song.lay(38.0, pressure(20.0, -11), -6.0, 0.1)
    for at, long, which, gain in ((2.0, 22.0, 2, -19), (27.0, 30.0, 3, -18)):
        song.lay(at, air(long, which, 520), gain, 0.5, -0.2)
    song.lay(35.5, low(weight(-15), 300), -9.0, 0.75, -0.4)
    song.lay(51.0, scrape(7, -22, 6.5), -19.0, 0.85, -0.5)
    song.lay(28.5, breath(-9, 2.6, 2), -20.0, 0.5, 0.3)
    return song


@piece("card", -16.1)
def _() -> Song:
    """A chapter begins: one blow, and what it leaves in the room."""
    song = Song(6.0, False, 5.5)
    song.lay(0.0, weight(-12, 2.5), 0.0, 0.2)
    song.lay(0.0, plate("hit_ff_hard", -16, 7.0), -2.0, 0.4)
    song.lay(0.0, driven(key("A-1", -1.5, 9.0), 2.2), -4.0, 0.3)
    song.lay(0.015, driven(key("B-1", -2.1, 9.0), 2.2), -6.0, 0.3)
    song.lay(0.0, cut(bent(sample(ANVIL.format(2)), -23), 2.5, 2.0), -12.0, 0.75, 0.4)
    song.lay(1.2, scrape(13, -19, 5.0), -17.0, 0.8, -0.5)
    return song


@piece("ending", -17.4)
def _() -> Song:
    """They have got away, and nobody has won. Single things in an empty house; then all the bows there are climb against each other, stop
    in the middle, and the house is empty again."""
    song = Song(104.0, False, 8.0)
    for at, long, which, gain in ((0.0, 27.0, 1, -17), (28.0, 27.0, 2, -17), (76.0, 28.0, 3, -14)):
        song.lay(at, air(long, which), gain, 0.5)
    for at, name, steps, gain in ((3.0, "B-1", -1.0, -4), (18.5, "D#0", -1.8, -6), (41.0, "C#0", -1.2, -5), (78.5, "A-1", -1.0, -3), (95.0, "B-1", -2.2, -8)):
        song.lay(at, key(name, steps, 12.0), gain, 0.5)
    for at, note, long, gain, seed in ((8.5, 27.0, 13.0, -10, 1), (24.0, 28.1, 13.0, -9, 2), (37.0, 27.0, 14.0, -8, 3), (82.0, 25.5, 16.0, -9, 4)):
        song.lay(at, stroke(BASSES_HELD, note, long, seed, 0.8), gain, 0.45)
    for at, note, long, gain, side, seed in ((29.0, 39.0, 11.0, -14, -.5, 11), (32.5, 40.3, 10.0, -14, .5, 12), (44.0, 41.1, 11.0, -12, .3, 13)):
        song.lay(at, stroke(CELLOS_SOFT, note, long, seed, 1.0), gain, 0.55, side)
    # Twenty-four seconds that rise and are broken off.
    rise, count = np.linspace(0, 1, 24 * RATE), 24 * RATE
    for index, (pattern, low_note, up, gain, side) in enumerate(((BASSES, 26.0, 7.0, -3, .0), (BASSES, 27.2, 8.5, -4, -.4), (CELLOS_SOFT, 37.0, 9.0, -6, .6), (CELLOS_SOFT, 38.4, 11.0, -6, -.6), (CELLOS_SOFT, 43.1, 8.0, -8, .3))):
        wall = driven(bowed(pattern, 24.0, low_note + up * rise ** 1.5, 20 + index), 2.6) * rise ** 1.6
        song.lay(52.0, faded(wall[:, :count], 0.5, 0.06), gain, 0.3, side)
    song.lay(53.0, faded(driven(bent(sample(GONG.format("roll_long_ff")), -16)[:, :23 * RATE], 1.8), 5.0, 0.06), -8.0, 0.4)
    song.lay(76.0, weight(-13, 3.0), -2.0, 0.35)
    song.lay(76.0, plate("hit_fff", -19, 9.0), -6.0, 0.6)
    for at, name, steps, gain, side in ((14.0, "C3_pp_rr2", -19, -14, .6), (48.5, "C3_pp_rr2", -20, -15, -.5), (89.0, "G#3_p_rr2", -24, -14, .3)):
        song.lay(at, bell(name, steps, 10.0), gain, 0.95, side)
    song.lay(22.0, scrape(7, -21, 6.5), -19.0, 0.85, -0.6)
    song.lay(91.5, scrape(13, -20, 6.5), -15.0, 0.85, 0.5)
    song.lay(85.8, breath(-10, 3.0, 2), -19.0, 0.5, -0.4)
    return song


# --- Out --------------------------------------------------------------------------------------------------------------

def main() -> int:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    use(Path(sys.argv[1]))
    for name in sys.argv[2:] or list(PIECES):
        build, level = PIECES[name]
        song = build()
        made = song.finished()
        made = seamless(made, name) if song.repeats else faded(made, 0.002, 4.0)
        for _ in range(3):
            made = held_under([made * 10 ** ((level - loudness(made)) / 20)])[0]
        write(OUT / f"{name}.ogg", made, ["-c:a", "libvorbis", "-q:a", "4"])
        print(f"{name:9} {made.shape[1] / RATE:6.1f} s  {loudness(made):6.1f} LUFS  peak {20 * np.log10(np.abs(made).max()):5.1f} dB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
