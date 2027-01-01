"""The music of being hunted (docs/AUDIO_PASS.md, section 9): three candidates, each in three layers that run in step.

Usage (free: no service is asked; needs ffmpeg, NumPy and SciPy):
    python tools/make_hunt.py SAMPLES_DIR DEMO_DIR [a b c]

writes assets/audio/music/score/hunt_<a|b|c>_<far|near|close>.ogg and DEMO_DIR/hunt_<a|b|c>.wav, the sum of the three as it is
heard when she is right behind. SAMPLES_DIR holds `VSCO-2-CE` and `VCSL` (github.com/sgossner, CC0).

Why the first hunt was thrown away ("not frightening, cheap, a sound that does not fit darkness"): a made drum on a grid (a blow
every 0.91 s, a bar every 3.6 s), one recording cut into bass, middle and treble for the layers, so that nearer was only a filter
that opens, a line of notes in it, and never a hole. So here: nothing is synthesised and nothing generated, every sound is a
recorded skin, string, tube, stone or piece of metal, most of them slowed down until they are far too big; no grid; other
instruments in every layer; all of it in one large dark room; and the silence belongs to the piece.
"""

from __future__ import annotations

import subprocess
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from make_score import OUT, RATE, Song, Sound, backwards, faded, high, low, luck, seamless, times  # noqa: E402
from scipy.signal import fftconvolve  # noqa: E402

LAYERS = ("far", "near", "close")
# The sum of the three stays under this.
CEILING = 10 ** (-2.5 / 20)
SAMPLES = Path()
# Above this there is nothing: no bright sound in the dark.
TOP = 5200.0

# Where the samples lie, and their lowest and highest notes that are used.
NAMES = ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B")
BASS_DRUM = "VSCO-2-CE/VSCO 1 Percussion/drums/bass/bdrum"
BIG_DRUM = "VSCO-2-CE/VSCO 1 Percussion/drums/other/ethnic/giant/mallet/EthnicLargeMallet_hit_ff"
RUBBED = "VCSL/Membranophones/Struck Membranophones/Bass Drum 2/bassdrum_rub"
BRAKE = "VCSL/Idiophones/Struck Idiophones/Brake Drum/BrakeDrum"
BASSES = "VSCO-2-CE/Strings/Solo Contrabass/Trem/BKCtbss_Trem_{}_v2_rr1.wav"
BASSES_HELD = "VSCO-2-CE/Strings/Solo Contrabass/SusNV/BKCtbss_SusNV_{}_v3_rr1.wav"
CELLOS = "VSCO-2-CE/Strings/Cello Section/trem/trem_{}_v2_1.wav"
VIOLAS = "VSCO-2-CE/Strings/Viola Section/trem/Violas_trem_{}_v2_rr1.wav"
VIOLINS = "VSCO-2-CE/Strings/Violin Section/Trem/VlnEns_Trem_{}_v2.wav"
TUBA = "VSCO-2-CE/Brass/Tuba/sus/Tuba3_sus_{}_v3_rr1_Mid.wav"
TROMBONE = "VSCO-2-CE/Brass/Tenor Trombone/sus/tenortbn_sus_{}_v3_1.wav"
TORN_OFF = "VSCO-2-CE/Brass/OldTrombone/Fall/Trombone_Fall_{}.wav"
VIOLIN = "VSCO-2-CE/Strings/Solo Violin/Trem/LLVln_trem_{}_v2_rr1.wav"
STRUCK = "VSCO-2-CE/Miscellania Raw/Misc 1/metal_hit{}.wav"
BRICK = "VSCO-2-CE/Miscellania Raw/Misc 1/brick_scrape{}.wav"
GONG = "VSCO-2-CE/VSCO 1 Percussion/varMetal/Gong/gong_{}.wav"
ANVIL = "VCSL/Idiophones/Struck Idiophones/Anvil/Anvil_Hit{}_v3_rr1_Mid.wav"
BOWED_METAL = "VCSL/Idiophones/Struck Idiophones/Suspended Cymbal 1/susCymb1_bow_{}.wav"
THROAT = "VCSL/Aerophones/Lip Aerophones/Didgeridoo/Didgeridoo1_{}_Main.wav"


# --- Tools -----------------------------------------------------------------------------------------------------------

@lru_cache(maxsize=None)
def _read(path: Path) -> Sound:
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    sound = np.frombuffer(data, np.float32).reshape(-1, 2).T
    return sound / np.abs(sound).max()


def sample(name: str) -> Sound:
    return _read(SAMPLES / name)


def bent(sound: Sound, steps: float, to: float | None = None) -> Sound:
    """Played so many semitones higher (lower: slower and heavier), on the way to `to` when that is given."""
    path = np.linspace(steps, steps if to is None else to, 64)
    length = int(sound.shape[1] / np.mean(2 ** (path / 12)))
    at = np.cumsum(2 ** (np.interp(np.linspace(0, 63, length), np.arange(64), path) / 12))
    return np.stack([np.interp(at, np.arange(sound.shape[1]), side, right=0.0) for side in sound])


def cut(sound: Sound, seconds: float, fade: float = 0.2) -> Sound:
    return faded(sound[:, :int(seconds * RATE)], 0.002, fade)


def driven(sound: Sound, by: float) -> Sound:
    """Hit so hard that the recording gives way: a low blow is then heard on small speakers too."""
    return np.tanh(sound * by) / np.tanh(by)


def note_of(name: str) -> int:
    return (int(name[-1]) + 2) * 12 + NAMES.index(name[:-1])


def notes_of(pattern: str) -> dict[int, Sound]:
    folder, file = (SAMPLES / pattern).parent, Path(pattern).name
    before, after = file.split("{}")
    found = {one.name[len(before):len(one.name) - len(after)]: one for one in folder.iterdir() if one.name.startswith(before) and one.name.endswith(after)}
    return {note_of(name): _read(path) for name, path in found.items()}


def bowed(pattern: str, seconds: float, notes: Sound, seed: int) -> Sound:
    """A section that never stops bowing: `notes` is where its fingers are at every moment (semitones, one for each sample).
    Short pieces of the nearest recorded note are laid over each other, each one sliding as the fingers do."""
    have, rng, count = notes_of(pattern), luck(seed), int(seconds * RATE)
    size = int(1.5 * RATE)
    hop, window = size // 3, np.hanning(size) / 1.5
    out = np.zeros((2, count + size), np.float32)
    for start in range(-size + hop, count, hop):
        begin = max(start, 0)
        way = notes[np.clip(np.arange(start, start + size), 0, count - 1)]
        near = min(have, key=lambda one: abs(one - way.mean()))
        source, rate = have[near], 2 ** ((way - near) / 12)
        reach = int(rate.sum()) + 2
        room = max(int(source.shape[1] * 0.62) - reach, int(0.3 * RATE) + 1)
        at = rng.integers(int(0.3 * RATE), room + 1) + np.cumsum(rate)
        piece = np.stack([np.interp(at, np.arange(source.shape[1]), side, right=0.0) for side in source]) * window
        out[:, begin:start + size] += piece[:, begin - start:]
    return out[:, :count] / np.sqrt((out[:, :count] ** 2).mean()) * 0.18


def climbing(pattern: str, low_note: float, high_note: float, turns: int, seconds: float, seed: int) -> Sound:
    """Climbs from one note to the other while the piece goes round `turns` times, comes out of nothing and is lost in nothing. Laid
    on the circle there is always one of it further down and one further up: it climbs for ever and arrives nowhere."""
    whole = turns * seconds
    time = times(whole)
    share = time / whole
    shake = 0.35 * np.sin(2 * np.pi * time / 3.7 + seed) * np.sin(2 * np.pi * time / 11.3 + 2 * seed)
    return bowed(pattern, whole, low_note + (high_note - low_note) * share + shake, seed) * np.sin(np.pi * share) ** 1.5


def swelling(seconds: float, turns: tuple[int, int, int], depth_db: float, seed: int) -> Sound:
    """Surges that belong to no bar; whole turns in the length, so the circle holds."""
    turn, rng = 2 * np.pi * times(seconds) / seconds, luck(seed)
    wave = sum(np.sin(one * turn + rng.uniform(0, 6.28)) for one in turns) / 3
    return 10 ** (depth_db * (wave - 1) / 2 / 20)


class Chase(Song):
    """A song in a large dark room: a barn as big as a hangar, wet stone, nothing soft in it. The voice of the walls stays for seconds, the high dies at once,
    and under a hundred hertz there is next to nothing of it: feet that melt into each other are only a rumble."""

    def finished(self, *_: object) -> Sound:
        echo = _dark_room()
        wet = np.stack([fftconvolve(self.wet[side], echo[side]) for side in range(2)])
        made = self.dry.copy()
        self._add(made, 0, wet)
        # Filtered three times round, the middle kept: no edge.
        return high(low(np.concatenate([made] * 3, axis=1), TOP), 28)[:, self.count:2 * self.count]


@lru_cache(maxsize=None)
def _dark_room() -> Sound:
    """Its walls first, one by one, then all of it. Each band dies at its own pace."""
    seconds, rng = 5.0, luck(77)
    time, room = times(seconds), np.zeros((2, int(seconds * RATE)))
    for under, over, dies, much in ((70, 170, 1.1, 0.35), (170, 500, 2.3, 0.9), (500, 1400, 1.8, 0.55), (1400, 4200, 0.9, 0.22)):
        band = high(low(rng.normal(size=room.shape), over), under)
        room += much * band / np.abs(band).std() * np.exp(-time * 6.9 / dies)
    room *= 1 - np.exp(-time / 0.05)
    room /= np.sqrt((room ** 2).sum(axis=1, keepdims=True))
    for wall in range(9):
        for side in range(2):
            room[side, int((0.017 + 0.013 * wall + rng.uniform(0, 0.009)) * RATE)] += 0.3 * 0.8 ** wall * rng.choice((-1, 1))
    return high(high(low(room, 3200), 105), 105)


def breath(steps: float, seconds: float, seed: int) -> Sound:
    """What is behind them has lungs: brick dragged over brick, slowed until it is air through something wet, and a throat under it."""
    air = bent(sample(BRICK.format("2" if seed % 2 else "")), steps, steps - 3)
    throat = bent(sample(THROAT.format(("BarkDown2", "Sus3", "Phrase1")[seed % 3])), steps + 1, steps - 4)
    count = int(seconds * RATE)
    shape = np.interp(np.linspace(0, 1, count), (0, 0.18, 0.6, 1), (0, 1, 0.7, 0))
    size = lambda sound: np.pad(sound, ((0, 0), (0, max(0, count - sound.shape[1]))))[:, :count] * shape  # noqa: E731
    return driven(high(1.0 * size(air) + 0.75 * size(throat), 55), 2.2)


# --- A: the heart and the iron -----------------------------------------------------------------------------------------

# Every run of hers: when it begins, and when each foot comes down after that. By hand: no two alike, and nothing to count. The
# runs get longer and the holes shorter, and after the last one there is nothing at all: then it begins again, far away.
RUNS = (
    (0.00, (0, .31)), (2.60, (0, .27, .69)), (5.35, (0, .22, .61, .80)), (8.10, (0,)), (9.95, (0, .21, .55, .72, 1.19)),
    (12.60, (0, .17, .61, .78, 1.31)), (15.20, (0, .24, .43, .86, 1.02, 1.50, 1.69)), (18.55, (0, .16, .52, .70, 1.16, 1.33, 1.80, 1.94)),
    (21.75, (0, .19, .50, .66, 1.07, 1.28, 1.61, 1.75, 2.20, 2.34)), (25.00, (0, .20, .37, .77, .93, 1.20, 1.36, 1.71, 1.88, 2.13, 2.46, 2.60)),
)


def heart_and_iron() -> tuple[float, list[Song]]:
    """No note in it. Something very heavy runs, stumbles, stands still and listens; iron it runs into; its breath. And it gains."""
    seconds, rng = 31.0, luck(4)
    far, near, close = (Chase(seconds, True) for _ in LAYERS)
    feet = [sample(f"{BASS_DRUM}{one}.wav") for one in ("_muted_fff_1", "_muted_fff_2", "3_fff_1", "_muted_ff_1")]
    hard = [sample(f"{BIG_DRUM}_{one}.wav") for one in (1, 2)]
    struck = [sample(STRUCK.format(one)) for one in (9, 8, 6, 7)] + [sample(f"{BRAKE}1_Hammer_v3_rr1_Mid.wav")]
    for run, (begin, steps) in enumerate(RUNS):
        gains = -6.0 + 6.0 * run / (len(RUNS) - 1)
        for index, step in enumerate(steps):
            at, last = begin + step, index == len(steps) - 1
            weight = gains - (0.0 if index == 0 or last else rng.uniform(1.5, 6.0))
            foot = driven(cut(bent(feet[(run + index) % 4], rng.uniform(-8.5, -5.5)), 1.1 if last else 0.45), 3.2)
            far.lay(at, foot, weight, far=0.2, side=rng.uniform(-0.25, 0.25))
            near.lay(at + 0.008, driven(cut(bent(hard[index % 2], rng.uniform(-11.0, -8.0)), 0.5), 2.6), weight - 4, far=0.2, side=rng.uniform(-0.4, 0.4))
            if index % 3 == 1:
                near.lay(at, driven(cut(bent(struck[(run + index) % 5], rng.uniform(-15.0, -10.0)), 0.7, 0.5), 2.0), weight - 9, far=0.4, side=rng.uniform(-0.7, 0.7))
            # Right behind, the hind feet are heard between the others.
            if not last and steps[index + 1] - step > 0.3:
                close.lay(at + rng.uniform(0.11, 0.15), driven(cut(bent(hard[(index + 1) % 2], -6.0), 0.3), 3.0), weight - 5, far=0.15, side=rng.uniform(-0.5, 0.5))
    # Iron she runs into, too big to be a pan: on a last foot, or alone in a hole.
    plates = {"wall": bent(sample(GONG.format("hit_ff_hard")), -13), "door": bent(sample(GONG.format("hit_fff")), -17), "hook": bent(sample(ANVIL.format(2)), -21), "sheet": bent(sample(STRUCK.format(10)), -19)}
    for at, what, gain, side in ((0.31, "sheet", -9, -.5), (6.15, "hook", -9, .6), (8.10, "door", -2, .2), (13.91, "sheet", -6, -.6), (16.89, "wall", -4, .4), (20.49, "hook", -6, .5),
                                 (24.09, "door", -2, -.3), (27.60, "wall", 0, .3)):
        near.lay(at, driven(cut(plates[what], 1.5, 1.1), 2.2), gain, far=0.4, side=side)
    for at, what, gain, side in ((3.29, "hook", -7, -.8), (11.14, "wall", -5, .8), (17.43, "sheet", -5, -.7), (21.75, "door", -4, .7), (26.20, "sheet", -3, -.8), (27.46, "hook", -2, .6)):
        close.lay(at, driven(cut(plates[what], 1.0, 0.7), 2.5), gain + 3, far=0.25, side=side)
    # A drum's skin rubbed with a thumb: it groans when she stops.
    for at, which, steps, gain in ((3.4, 12, -7, -5), (14.0, 10, -7, -4), (27.9, 12, -10, -3)):
        near.lay(at, driven(cut(bent(sample(f"{RUBBED}{which}.wav"), steps), 1.3, 0.5), 2.0), gain, far=0.35)
    # Her breath, in some of the holes, each time nearer to the neck. The others stay empty.
    for at, steps, long, gain, side, seed in ((6.35, -4, 1.0, -7, .4, 1), (11.3, -6, 1.1, -5, -.4, 2), (17.1, -5, 1.1, -3, .3, 3), (20.65, -7, 0.95, -2, -.3, 4), (24.15, -6, 0.75, -1, .2, 5), (27.95, -8, 1.3, 0, .0, 6)):
        close.lay(at, breath(steps, long, seed), gain + 4, far=0.12, side=side)
    return seconds, [far, near, close]


# --- B: the strings ----------------------------------------------------------------------------------------------------

def torn(low_note: float, up: float, seconds: float, seed: int) -> Sound:
    """Three violins bowed until they break: a few quarter tones apart, sliding up, and the metal of a bowed cymbal in the same scream."""
    count = int(seconds * RATE)
    way = np.linspace(0, 1, count) ** 1.8 * up
    bows = sum(bowed(VIOLIN, seconds, low_note + shift + way * pull, seed + index) for index, (shift, pull) in enumerate(((0.0, 1.0), (1.4, 0.8), (2.7, 1.25))))
    metal = bent(sample(BOWED_METAL.format(13))[:, int(1.1 * RATE):], -9, -4)
    metal = np.pad(metal, ((0, 0), (0, max(0, count - metal.shape[1]))))[:, :count]
    return driven(high(1.6 * bows + 0.8 * metal, 260), 3.5)


def strings_that_climb() -> tuple[float, list[Song]]:
    """A wall of bows that climbs and climbs. Every section at its own pace, so no chord ever stands still long enough to be one."""
    seconds = 34.0
    far, near, close = (Chase(seconds, True) for _ in LAYERS)
    for voice, (shift, gain) in enumerate(((0.0, -2), (1.1, -3), (6.4, -6))):
        far.lay(voice * 9.3, low(driven(climbing(BASSES, 26 + shift, 43 + shift, 3, seconds, 11 + voice), 2.6), 900), gain, far=0.2, side=(-0.4, 0.4, 0.0)[voice])
    # Low brass pushes from below, each time a little higher, never twice after the same wait.
    for at, pattern, name, steps, gain, side in ((1.6, TUBA, "A#0", -3.0, -1, -.3), (6.9, TROMBONE, "D#1", -5.5, -2, .5), (10.3, TUBA, "D#1", -5.0, -1, -.5), (16.8, TUBA, "A#0", 1.5, 0, .2),
                                                 (20.1, TROMBONE, "F1", -5.5, -2, -.6), (26.4, TUBA, "F1", -3.5, 0, .4), (30.2, TROMBONE, "F1", -1.0, -2, .0)):
        blown = bent(sample(pattern.format(name)), steps - 3, steps)
        ramp = np.linspace(0.08, 1, blown.shape[1]) ** 1.6
        far.lay(at, driven(faded(blown * ramp, 0.3, 0.4), 4.0), gain + 2, far=0.25, side=side)
    # Under it, now and then, something falls: the weight that gains.
    for at, steps, gain in ((4.9, -12, -3), (9.1, -11, -4), (15.9, -13, -2), (19.0, -12, -3), (23.7, -12, -2), (25.2, -13, -1), (32.6, -12, -2)):
        far.lay(at, driven(cut(bent(sample(f"{BASS_DRUM}_fff_1.wav"), steps), 1.8, 1.2), 3.0), gain + 6, far=0.25)
    for voice, (pattern, shift, gain) in enumerate(((CELLOS, 0.0, -4), (VIOLAS, 1.4, -5), (CELLOS, 2.6, -5), (VIOLAS, 7.3, -7))):
        near.lay(voice * 7.1, driven(climbing(pattern, 36 + shift, 69 + shift, 3, seconds, 21 + voice), 2.2), gain, far=0.3, side=(-0.7, 0.6, 0.2, -0.3)[voice])
    near.lay(8.0, driven(faded(bent(sample(GONG.format("roll_long_ff")), -9)[:, :int(13 * RATE)], 2.0, 5.0), 2.0), -7, far=0.5, side=0.3)
    near.lay(24.0, driven(faded(bent(sample(GONG.format("roll_medium_ff")), -11)[:, :int(11 * RATE)], 2.0, 4.0), 2.0), -7, far=0.5, side=-0.3)
    for voice, (shift, gain) in enumerate(((0.0, -8), (1.3, -8), (2.9, -9))):
        close.lay(voice * 10.9, driven(climbing(VIOLINS, 55 + shift, 84 + shift, 2, seconds, 31 + voice), 2.5), gain, far=0.3, side=(0.8, -0.8, 0.2)[voice])
    # Bows that give way, and brass torn upwards.
    for at, note, up, long, gain, side in ((4.3, 74, 5, 2.4, -4, -.6), (9.6, 69, 7, 2.9, -4, .5), (15.1, 77, 4, 1.7, -4, .7), (19.3, 71, 8, 3.1, -3, -.7), (25.0, 76, 6, 2.2, -2, -.2), (30.3, 72, 9, 3.3, -2, .4)):
        close.lay(at, faded(torn(note, up, long, 60 + int(at)), long * 0.45, 0.05), gain, far=0.25, side=side)
    for at, name, steps, gain, side in ((7.2, "A#1_1", -9, -3, .8), (13.7, "D2_1", -11, -3, -.8), (18.6, "C2_1", -8, -3, .5), (28.9, "F2_1", -10, -2, -.6)):
        close.lay(at, driven(backwards(bent(sample(TORN_OFF.format(name)), steps, steps - 3)), 2.5), gain, far=0.35, side=side)
    for song, turns, depth, seed in ((far, (2, 5, 7), 16.0, 1), (near, (3, 4, 11), 20.0, 2), (close, (3, 7, 10), 18.0, 3)):
        surge = swelling(seconds, turns, depth, seed)
        song.dry, song.wet = song.dry * surge, song.wet * surge
    return seconds, [far, near, close]


# --- C: almost silence -------------------------------------------------------------------------------------------------

def almost_silence() -> tuple[float, list[Song]]:
    """One low bowed note under the floor and a heart. Every layer puts beats between the beats that are there, so the heart is twice
    and then four times as fast the nearer she is; and once in the round, when she is right there, the strings tear."""
    seconds, count, rng = 30.0, 19, luck(8)
    far, near, close = (Chase(seconds, True) for _ in LAYERS)
    lub, dub = (sample(f"{BASS_DRUM}_muted_{one}_1.wav") for one in ("mf", "mp"))

    def beat(song: Song, at: float, gain: float) -> None:
        pitch = rng.uniform(-7.0, -6.0)
        song.lay(at, driven(low(cut(bent(lub, pitch), 0.34, 0.16), 480), 4.0), gain, far=0.12)
        song.lay(at + rng.uniform(0.135, 0.155), driven(low(cut(bent(dub, pitch + 2), 0.26, 0.14), 520), 3.0), gain - 5, far=0.12)

    # A heart is no clock: it drags and hurries over the half minute, and twice it leaves one out.
    even = np.arange(count * 4) / 4
    drift = 0.16 * np.sin(2 * np.pi * even / count * 2) + 0.07 * np.sin(2 * np.pi * even / count * 5 + 1)
    at = (even + drift) * seconds / count + 0.35
    for index, moment in enumerate(at):
        moment += rng.uniform(-0.012, 0.012)
        if index in (27, 58):
            continue
        song, gain = (far, -3.0) if index % 4 == 0 else (near, -4.0) if index % 4 == 2 else (close, -4.5)
        beat(song, moment, gain)
    time = times(seconds)
    for song, pattern, note, gain, seed in ((far, BASSES_HELD, 27.0, -15, 1), (near, BASSES_HELD, 28.1, -19, 2)):
        wander = note + 0.25 * np.sin(2 * np.pi * 2 * time / seconds + seed)
        # Its end is laid over its beginning.
        over = int(1.5 * RATE)
        tone = low(faded(bowed(pattern, seconds, wander, 40 + seed), 1.5, 1.5), 420)
        patch = low(faded(bowed(pattern, 3.0, np.full(3 * RATE, wander[0]), 50 + seed), 1.5, 1.5), 420)
        surge = swelling(seconds, (1, 3, 4), 14.0, seed)
        song.lay(0.0, driven(tone, 3.0) * surge, gain - 5, far=0.5)
        song.lay(seconds - over / RATE, driven(patch, 3.0) * surge[0], gain - 5, far=0.5)
    # Something heavy is set down, far back in the room; and right behind somebody, it breathes in.
    for when, steps, gain in ((6.2, -14, -9), (20.4, -15, -7), (26.1, -13, -9)):
        near.lay(when, driven(cut(bent(sample(f"{BASS_DRUM}_fff_1.wav"), steps), 1.6, 1.1), 2.5), gain, far=0.7)
    close.lay(8.9, breath(-7, 1.4, 2), -9, far=0.15, side=0.4)
    close.lay(22.8, breath(-8, 1.6, 5), -7, far=0.15, side=-0.4)
    # Once. It comes out of nothing, and it is cut off.
    close.lay(10.4, faded(torn(73, 9, 2.6, 90), 1.3, 0.02), 0.0, far=0.25, side=-0.3)
    return seconds, [far, near, close]


# --- Out --------------------------------------------------------------------------------------------------------------

def loudness(sound: Sound) -> float:
    data = sound.T.astype(np.float32).tobytes()
    said = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=data, capture_output=True, check=True).stderr.decode()
    return float(said.rsplit("I:", 1)[1].split("LUFS")[0])


def held_under(layers: list[Sound]) -> list[Sound]:
    """The sum of them kept under the ceiling by one hand on all three: what is heard together was mixed together."""
    over = np.abs(sum(layers)).max(axis=0)
    wide = int(0.004 * RATE)
    around = np.concatenate([over[-4 * wide:], over, over[:4 * wide]])
    blocks = np.lib.stride_tricks.sliding_window_view(around, 2 * wide + 1).max(axis=1)
    hand = np.minimum(1.0, CEILING / np.maximum(blocks, 1e-9))
    hand = np.convolve(hand, np.hanning(2 * wide + 1) / np.hanning(2 * wide + 1).sum(), "same")
    return [one * hand[3 * wide:3 * wide + over.size] for one in layers]


# Who it is, how loud the three together are (LUFS), and how each layer stands in it (dB).
CANDIDATES = {
    "a": (heart_and_iron, -15.0, (0.0, 0.0, 0.0)),
    "b": (strings_that_climb, -15.5, (4.0, 0.0, 1.0)),
    "c": (almost_silence, -20.0, (0.0, 0.0, 0.0)),
}


def main() -> int:
    global SAMPLES
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    SAMPLES, demo = (Path(one) for one in sys.argv[1:3])
    for name in sys.argv[3:] or list(CANDIDATES):
        build, level, stand = CANDIDATES[name]
        seconds, songs = build()
        layers = [seamless(song.finished(), "hunt") * 10 ** (gain / 20) for song, gain in zip(songs, stand, strict=True)]
        for _ in range(3):
            gain = 10 ** ((level - loudness(sum(layers))) / 20)
            layers = held_under([one * gain for one in layers])
        for called, made in zip(LAYERS, layers, strict=True):
            _write(OUT / f"hunt_{name}_{called}.ogg", made, ["-c:a", "libvorbis", "-q:a", "4"])
        _write(demo / f"hunt_{name}.wav", sum(layers), [])
        print(f"hunt_{name}  {seconds:.0f} s  {loudness(sum(layers)):.1f} LUFS  layers {[round(loudness(one), 1) for one in layers]}  peak {20 * np.log10(np.abs(sum(layers)).max()):.1f} dB")
    return 0


def _write(path: Path, made: Sound, how: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", *how, str(path)], input=made.T.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    sys.exit(main())
