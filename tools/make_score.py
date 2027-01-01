"""The score of the game (docs/AUDIO_PASS.md, section 9): every piece is arranged here, by hand, from a few stems.

Usage (free: no service is asked; needs ffmpeg, NumPy and SciPy):
    python tools/make_score.py RAW_DIR [NAME ...]       writes assets/audio/music/score/*.ogg

RAW_DIR holds four stems made once with ElevenLabs Music (prompts: docs/AUDIO_PASS.md): s_cello, s_choir, s_metal and
s_hunt (.mp3). All else is made here: an old piano nobody has tuned, a low breath under the floor, drops that fall into a
pail, the tape it is all recorded on. What the piano plays is the tune the farmer whistles (D E G E D B), too slow and too
low: whoever has heard him knows it, and whoever has not will.

A piece that repeats is built in a circle: every tail that passes its end is laid over its beginning, so there is no seam.
"""

from __future__ import annotations

import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, resample_poly, sosfiltfilt

sys.path.insert(0, str(Path(__file__).parent))
from audio_measure import momentary_max  # noqa: E402

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio/music/score"
# Room for what the encoder adds: the finished files stay below -1 dBTP.
CEILING_DB = -2.5

Sound = np.ndarray
RAW = Path()
PIECES: dict[str, Callable[[], list[tuple[str, "Sound", float]]]] = {}
_stems: dict[str, Sound] = {}

D1, E1, G1, B0 = 26, 28, 31, 23


def piece(name: str) -> Callable[[Callable], Callable]:
    def keep(build: Callable) -> Callable:
        PIECES[name] = build
        return build
    return keep


# --- Tools -----------------------------------------------------------------------------------------------------------


def stem(name: str, start: float, end: float, fade: tuple[float, float] = (0.05, 0.4)) -> Sound:
    """Seconds `start` to `end` of a stem, stereo (2, n), its loudest sample at 1."""
    if name not in _stems:
        data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(RAW / f"{name}.mp3"), "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"],
                              capture_output=True, check=True).stdout
        _stems[name] = np.frombuffer(data, np.float32).astype(np.float64).reshape(-1, 2).T
    cut = _stems[name][:, int(start * RATE):int(end * RATE)]
    return faded(cut / np.abs(cut).max(), *fade)


def times(seconds: float) -> Sound:
    return np.arange(int(seconds * RATE)) / RATE


def luck(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def _pass(sound: Sound, hertz: float | tuple[float, float], kind: str) -> Sound:
    return sosfiltfilt(butter(2, hertz, kind, fs=RATE, output="sos"), sound, axis=-1)


def low(sound: Sound, hertz: float) -> Sound:
    return _pass(sound, hertz, "lowpass")


def high(sound: Sound, hertz: float) -> Sound:
    return _pass(sound, hertz, "highpass")


def faded(sound: Sound, come: float, go: float) -> Sound:
    out = sound.copy()
    for seconds, side in ((come, slice(None)), (go, slice(None, None, -1))):
        count = min(int(seconds * RATE), out.shape[-1])
        if count > 1:
            out[..., side][..., :count] *= np.sin(np.linspace(0, np.pi / 2, count)) ** 2
    return out


def slower(sound: Sound, percent: int) -> Sound:
    """As a tape that runs at so many percent of its speed: longer and deeper."""
    return resample_poly(sound, 100, percent, axis=-1)


def backwards(sound: Sound) -> Sound:
    return sound[..., ::-1].copy()


def pitch(note: float) -> float:
    return 440.0 * 2 ** ((note - 69) / 12)


def piano(note: float, hard: float = 0.6, seconds: float = 9.0, seed: int = 0) -> Sound:
    """One key of an upright that stood in a damp house: three strings that no longer agree, stiff wire, felt gone hard."""
    rng = luck(int(note * 100) + seed)
    time, base = times(seconds), pitch(note)
    out = np.zeros((2, len(time)))
    stiff = 0.00035 * 2 ** ((note - 40) / 14)
    for side in range(2):
        for string, off in enumerate((-9.0, 2.0, 13.0)):
            hertz = base * 2 ** ((off + rng.normal(0, 2.5)) / 1200)
            for number in range(1, 26):
                tone = hertz * number * np.sqrt(1 + stiff * number * number)
                if tone > 6500:
                    break
                weight = abs(np.sin(np.pi * number * 0.127)) / number ** (1.55 - 0.7 * hard)
                fall = 0.32 + 0.11 * number + 0.0006 * tone
                body = 0.72 * np.exp(-time * fall * 1.9) + 0.28 * np.exp(-time * fall * 0.42)
                out[side] += weight * body * np.sin(2 * np.pi * tone * time + rng.uniform(0, 6.28)) * (0.8 + 0.2 * ((string + side) % 2))
    knock = low(rng.normal(size=int(0.12 * RATE)), 420) * np.exp(-times(0.12) * 46)
    wood = np.sin(2 * np.pi * 96 * times(0.12)) * np.exp(-times(0.12) * 34)
    out /= np.abs(out).max()
    out[:, :len(knock)] += (0.5 * knock / np.abs(knock).max() + 0.25 * wood) * (0.4 + hard)
    return faded(out, 0.002, min(seconds * 0.4, 2.5)) * hard


def under_the_floor(seconds: float, hertz: float = 36.7, seed: int = 1) -> Sound:
    """More pressure than tone; the second and third partial carry it on small speakers."""
    time, rng = times(seconds), luck(seed)
    drift = 1 + 0.006 * np.sin(2 * np.pi * 0.07 * time + seed)
    turn = 2 * np.pi * np.cumsum(hertz * drift) / RATE
    tone = np.sin(turn) + 0.45 * np.sin(2 * turn + 0.5) + 0.2 * np.sin(3.02 * turn)
    breath = low(rng.normal(size=(2, len(time))), 130)
    breath /= np.abs(breath).max()
    swell = np.sin(np.pi * time / seconds) ** 1.5
    return np.stack([tone, np.roll(tone, 310)]) * 0.45 * swell + 0.7 * breath * swell


def drop(seed: int, deep: float = 1.0) -> Sound:
    """Something thicker than water falls into a pail that is not empty."""
    rng, time = luck(seed), times(0.5)
    start = rng.uniform(330, 560) * deep
    rise = start * (1 + 1.1 * (1 - np.exp(-time * 26)))
    plop = np.sin(2 * np.pi * np.cumsum(rise) / RATE) * np.exp(-time * 21) * (1 - np.exp(-time * 420))
    tap = high(rng.normal(size=len(time)), 1500) * np.exp(-time * 240)
    tin = sum(np.sin(2 * np.pi * tone * time) * np.exp(-time * fall) for tone, fall in ((1180 * deep, 24), (1907 * deep, 30), (2873, 41)))
    made = plop + 0.10 * tap + 0.05 * tin
    side = rng.uniform(0.25, 0.75)
    return np.stack([made * (1 - side), made * side]) * 1.4


def beat(hertz: float = 46.0) -> Sound:
    """One double blow of a heart, heard from inside."""
    time = times(0.75)
    def blow(at: float, size: float) -> Sound:
        since = np.maximum(time - at, 0)
        tone = hertz * (1 + 1.1 * np.exp(-since * 48))
        return size * np.sin(2 * np.pi * np.cumsum(tone) / RATE) * np.exp(-since * 15) * (time >= at)
    made = np.tanh(1.8 * (blow(0.0, 1.0) + blow(0.24, 0.65)))
    return faded(np.stack([made, made]), 0.002, 0.1)


def whistle(seconds_each: float = 0.62, seed: int = 3) -> Sound:
    """His tune from far off, through the teeth, more air than tone."""
    notes = [86, 88, 91, 88, 86, 83]
    time = times(seconds_each * (len(notes) + 1.5))
    hertz, level = np.zeros(len(time)), np.zeros(len(time))
    for index, note in enumerate(notes):
        long = 1.9 if index in (2, 5) else 1.0
        begin = seconds_each * (index + (0.5 if index > 2 else 0.0))
        inside = (time >= begin) & (time < begin + seconds_each * long)
        hertz[inside] = pitch(note - 12)
        level[inside] = np.sin(np.linspace(0, np.pi, inside.sum())) ** 0.5
    hertz = low(np.where(hertz > 0, hertz, pitch(74)), 9)
    tone = np.sin(2 * np.pi * np.cumsum(hertz * (1 + 0.006 * np.sin(2 * np.pi * 5.1 * time))) / RATE)
    air = _pass(luck(seed).normal(size=len(time)), (700, 2600), "bandpass")
    made = low(level, 14) * (0.8 * tone + 0.5 * air / np.abs(air).max())
    return np.stack([made * 0.55, made * 0.85])


def hall(seconds: float, dark: float, seed: int) -> Sound:
    """The echo of a big wet room without a ceiling lamp."""
    time, rng = times(seconds), luck(seed)
    tail = rng.normal(size=(2, len(time))) * np.exp(-time * 6.9 / seconds)
    bright = low(tail, dark * 3) * np.exp(-time * 3.0)
    made = low(tail, dark) + 0.5 * bright
    made[:, :int(0.018 * RATE)] = 0
    return made / np.sqrt((made ** 2).sum(axis=1, keepdims=True))


class Song:
    """A piece of so many seconds. What is laid down goes dry to the front and, by its `far`, into the hall."""

    def __init__(self, seconds: float, repeats: bool, room: tuple[float, float] = (6.0, 1500.0)) -> None:
        self.count, self.repeats, self.room = int(seconds * RATE), repeats, room
        self.extra = 0 if repeats else int(room[0] * RATE)
        self.dry, self.wet = np.zeros((2, self.count + self.extra)), np.zeros((2, self.count + self.extra))

    def lay(self, at: float, sound: Sound, gain_db: float, far: float = 0.5, side: float = 0.0) -> None:
        sound = sound * 10 ** (gain_db / 20) * np.array([[1 - max(side, 0)], [1 + min(side, 0)]])
        self._add(self.dry, int(at * RATE), sound * (1 - far))
        self._add(self.wet, int(at * RATE), sound * far)

    def _add(self, line: Sound, start: int, sound: Sound) -> None:
        while sound.shape[1] > 0:
            start = start % line.shape[1] if self.repeats else start
            part = min(line.shape[1] - start, sound.shape[1])
            if part <= 0:
                return
            line[:, start:start + part] += sound[:, :part]
            sound, start = sound[:, part:], start + part

    def finished(self, hiss_db: float = -50.0, wobble: float = 1.0, top: float = 5200.0, seed: int = 9) -> Sound:
        """Through the hall, onto a worn cassette of 2006, and off it again."""
        echo = hall(*self.room, seed=seed)
        wet = np.stack([fftconvolve(self.wet[side], echo[side]) for side in range(2)])
        made = self.dry.copy()
        self._add(made, 0, wet if self.repeats else wet[:, :made.shape[1]])
        made = self._worn(made, wobble, top)
        made = np.tanh(made * 1.15) / 1.15
        rng = luck(seed + 50)
        hiss = np.fft.irfft(np.fft.rfft(rng.normal(size=made.shape)) * np.clip(np.fft.rfftfreq(made.shape[1], 1 / RATE) / 3500, 0.12, 1.0), made.shape[1])
        made += low(hiss, 9000) * 10 ** (hiss_db / 20) * (1.0 if self.repeats else np.linspace(1, 1, made.shape[1]))
        return high(made, 24)

    def _worn(self, made: Sound, wobble: float, top: float) -> Sound:
        """Wow and flutter; whole turns in the length, so a circle stays a circle."""
        count = made.shape[1]
        turn = 2 * np.pi * np.arange(count) / count
        seconds = count / RATE
        shift = sum(size * np.sin(round(rate * seconds) * turn + phase) for rate, size, phase in ((0.31, 95, 0.0), (0.83, 34, 1.0), (6.7, 2.6, 2.0)))
        at = np.arange(count) + shift * wobble
        padded = np.concatenate([made[:, -400:], made, made[:, :400]], axis=1) if self.repeats else np.pad(made, ((0, 0), (400, 400)))
        grid = np.arange(padded.shape[1]) - 400
        out = np.stack([np.interp(at, grid, one) for one in padded])
        if self.repeats:
            # Filtered three times round, the middle kept: no edge.
            return low(np.concatenate([out] * 3, axis=1), top)[:, count:2 * count]
        return low(out, top)


# --- The instruments of the stems --------------------------------------------------------------------------------------

def strings(which: int) -> Sound:
    """One bow stroke of the two low strings: 0 and 1 a pair, 2 to 4 that climbs, 5 a long wall."""
    return stem("s_cello", *((23.8, 29.9), (29.9, 38.4), (38.9, 43.4), (43.4, 48.2), (48.2, 56.0), (60.0, 92.0))[which], fade=(0.8, 1.6))


def people(which: int) -> Sound:
    """One breath of those under the floor."""
    return stem("s_choir", 1.6 + 8 * which, 9.9 + 8 * which, fade=(0.3, 1.2))


def iron(which: int) -> Sound:
    """Chain, hook, bowl and bow: 0 and 1 struck, 2 short, 3 a heavy one, 4 a thin shriek, 5 a heavy one, 6 a shriek, 7 a scrape, 8 a struck one."""
    return stem("s_metal", *((0.3, 2.7), (2.7, 9.8), (15.7, 20.5), (23.6, 30.4), (30.4, 37.5), (45.5, 54.5), (56.6, 63.4), (64.0, 68.8), (70.0, 79.5))[which],
                fade=(0.01, 1.5))


# --- The pieces --------------------------------------------------------------------------------------------------------

@piece("menu")
def _() -> list[tuple[str, Sound, float]]:
    """Behind the main menu, in a circle of two minutes: his tune, one note at a time, in a house where something hangs and drips."""
    song = Song(126.0, True, (7.0, 1300.0))
    # The tune twice: the first time it stops before its last note, the second time the last note is the wrong one.
    first = [(2.0, D1 + 12, 0.75), (8.5, E1 + 12, 0.6), (15.0, G1 + 12, 0.8), (24.5, E1 + 12, 0.55), (31.0, D1 + 12, 0.6)]
    again = [(66.0, D1 + 12, 0.8), (71.0, E1 + 12, 0.65), (76.0, G1 + 12, 0.9), (84.5, E1 + 12, 0.6), (90.0, D1 + 12, 0.6), (97.0, B0 + 11, 0.95)]
    for at, note, hard in first + again:
        song.lay(at, piano(note, hard, 11.0), -7.0, 0.42)
        song.lay(at + 0.03, piano(note - 12, hard * 0.7, 11.0), -10.0, 0.5)
    # A finger on a high key that does not belong to it.
    for at, note in ((38.5, 63), (39.6, 62), (104.0, 75), (105.3, 74), (106.9, 74)):
        song.lay(at, piano(note, 0.35, 6.0), -15.0, 0.75, 0.3)
    for at, which, level, percent in ((0.0, 1, -13, 84), (19.0, 2, -14, 90), (25.0, 3, -14, 90), (44.0, 0, -10, 76), (53.0, 1, -9, 76),
                                      (76.0, 4, -11, 84), (96.5, 5, -12, 88)):
        song.lay(at, low(slower(strings(which), percent), 2400), level, 0.45)
    for at, which, level in ((14.0, 0, -15), (22.5, 1, -14), (50.0, 2, -11), (58.5, 3, -9), (88.0, 4, -13), (99.0, 5, -9), (108.0, 6, -12)):
        song.lay(at, slower(people(which), 88), level, 0.5)
    # It hangs on a chain and turns.
    for at, which, level, side in ((12.0, 7, -19, -0.5), (35.0, 1, -17, 0.5), (47.5, 4, -19, -0.4), (63.0, 3, -14, 0.2), (81.0, 6, -20, 0.6),
                                   (101.0, 8, -16, -0.5), (117.5, 7, -18, 0.3)):
        song.lay(at, slower(iron(which), 80), level, 0.7, side)
    for at, long, level in ((0.0, 26.0, -13), (41.0, 24.0, -10), (74.0, 20.0, -13), (95.0, 25.0, -10)):
        song.lay(at, under_the_floor(long, 36.7, int(at) + 1), level, 0.15)
    # The pail: never in time.
    at, rng = 0.0, luck(77)
    while at < 124.0:
        at += rng.choice([1.9, 2.3, 3.1, 4.4, 7.5])
        song.lay(at, drop(int(at * 100), rng.uniform(0.7, 1.0)), rng.uniform(-25, -19), 0.55)
    return [("menu", song.finished(-49.0), -25.0)]


@piece("ride")
def _() -> list[tuple[str, Sound, float]]:
    """After the bridge: nobody is going home. It rolls with the wheels, without a beat, and is gone before one notices."""
    song = Song(74.0, False, (6.0, 1400.0))
    song.lay(0.0, under_the_floor(38.0, 41.2, 4), -10.0, 0.1)
    song.lay(30.0, under_the_floor(40.0, 38.9, 5), -8.0, 0.1)
    for at, which, level, percent in ((3.0, 0, -15, 90), (12.0, 1, -13, 90), (25.0, 2, -12, 84), (31.0, 3, -11, 84), (37.0, 4, -9, 84), (49.0, 1, -11, 76)):
        song.lay(at, low(slower(strings(which), percent), 2000), level, 0.35)
    for at, note, hard in ((6.0, D1 + 12, 0.6), (18.5, E1 + 12, 0.5), (30.5, G1 + 12, 0.7), (44.0, E1 + 12, 0.55), (55.0, B0 + 12, 0.7)):
        song.lay(at, piano(note, hard, 10.0), -9.0, 0.55)
    song.lay(40.0, slower(people(1), 84), -13.0, 0.6)
    song.lay(51.0, slower(iron(4), 72), -19.0, 0.85, 0.5)
    return [("ride", song.finished(-52.0), -24.0)]


@piece("tape")
def _() -> list[tuple[str, Sound, float]]:
    """After Arman's last tape: what they have seen sinks in. A piano in another room, and breath."""
    song = Song(58.0, False, (7.5, 1200.0))
    for at, note, hard in ((0.5, 50, 0.42), (5.5, 52, 0.36), (10.5, 55, 0.45), (18.0, 52, 0.34), (23.0, 50, 0.36), (30.0, 46, 0.5), (43.0, 50, 0.3)):
        song.lay(at, piano(note, hard, 10.0), -6.0, 0.6)
    song.lay(30.0, piano(B0 + 11, 0.7, 12.0), -9.0, 0.4)
    for at, which, level in ((11.0, 0, -15), (19.5, 1, -13), (31.0, 2, -10), (39.5, 5, -13)):
        song.lay(at, slower(people(which), 92), level, 0.45)
    song.lay(29.5, low(slower(strings(1), 76), 1500), -12.0, 0.5)
    song.lay(24.0, under_the_floor(28.0, 36.7, 6), -11.0, 0.1)
    song.lay(47.0, slower(iron(2), 74), -20.0, 0.85, -0.4)
    return [("tape", song.finished(-46.0, 1.6, 4200), -25.0)]


@piece("farm")
def _() -> list[tuple[str, Sound, float]]:
    """The first sight of the farm: a few lights, and everything in it knows that they have come."""
    song = Song(52.0, False, (8.0, 1500.0))
    song.lay(0.0, backwards(slower(iron(5), 78)), -13.0, 0.6)
    # Three blows, each with less behind it, and between them one hears the place.
    for at, note, hard in ((10.3, B0 + 12, 0.95), (10.33, B0, 0.8), (24.5, B0 + 13, 0.75), (24.53, B0 + 1, 0.6), (38.5, B0 + 12, 0.6)):
        song.lay(at, piano(note, hard, 12.0), -5.0, 0.35)
    for at, which, level, percent in ((10.3, 1, -9, 80), (24.5, 0, -11, 72), (38.0, 1, -16, 70)):
        song.lay(at, low(slower(strings(which), percent), 2200), level, 0.4)
    song.lay(8.0, under_the_floor(13.0, 30.9, 7), -7.0, 0.1)
    song.lay(23.5, under_the_floor(13.0, 32.7, 8), -9.0, 0.1)
    song.lay(14.5, slower(people(3), 76), -13.0, 0.65)
    song.lay(28.0, slower(people(1), 72), -11.0, 0.65)
    song.lay(31.5, slower(iron(4), 72), -18.0, 0.8, -0.3)
    song.lay(40.5, whistle(0.78), -25.0, 0.85)
    return [("farm", song.finished(-52.0), -23.0)]


@piece("basement")
def _() -> list[tuple[str, Sound, float]]:
    """Arman on his chain. Nothing that strikes: grief, and the drops."""
    song = Song(84.0, False, (6.5, 1000.0))
    for at, which, level, percent in ((2.0, 0, -12, 72), (12.5, 1, -11, 72), (27.0, 2, -11, 78), (33.5, 3, -11, 78), (40.0, 4, -9, 78), (54.0, 1, -12, 66)):
        song.lay(at, low(slower(strings(which), percent), 1500), level, 0.4)
    for at, note, hard in ((8.0, 50, 0.34), (14.0, 52, 0.3), (20.0, 55, 0.38), (30.0, 52, 0.3), (36.0, 50, 0.32), (46.0, 47, 0.45), (64.0, 47, 0.28)):
        song.lay(at, piano(note, hard, 10.0), -8.0, 0.65)
    for at, which, level in ((22.0, 4, -14), (31.0, 5, -12), (48.0, 2, -10), (57.0, 3, -13)):
        song.lay(at, slower(people(which), 80), level, 0.5)
    song.lay(44.0, under_the_floor(32.0, 34.6, 8), -11.0, 0.1)
    rng, at = luck(31), 0.0
    while at < 74.0:
        at += rng.choice([2.7, 3.9, 5.2, 6.8])
        song.lay(at, drop(int(at * 90), 0.75), rng.uniform(-24, -20), 0.6)
    return [("basement", song.finished(-52.0), -26.0)]


@piece("caught")
def _() -> list[tuple[str, Sound, float]]:
    """He has them: the whole weight at once, and then only what is left of it."""
    song = Song(13.0, False, (6.0, 1100.0))
    for note in (B0, B0 + 1, B0 + 12, B0 + 18):
        song.lay(0.0, piano(note, 1.0, 12.0), -7.0, 0.3)
    song.lay(0.0, low(slower(strings(5)[:, :int(11 * RATE)], 72), 1400), -8.0, 0.35)
    song.lay(0.15, slower(people(1), 66), -8.0, 0.5)
    song.lay(0.0, slower(iron(3), 64), -12.0, 0.6)
    for turn, at in enumerate((1.6, 2.8, 4.2, 5.9, 8.0)):
        song.lay(at, beat(41.0), -9.0 - 2.4 * turn, 0.1)
    return [("caught", song.finished(-54.0), -20.0)]


@piece("ending")
def _() -> list[tuple[str, Sound, float]]:
    """They have got away, and nobody has won. The tune is played to its end for the first time."""
    song = Song(104.0, False, (8.0, 1500.0))
    for at, note, hard in ((3.0, 50, 0.5), (8.0, 52, 0.42), (13.0, 55, 0.55), (21.0, 52, 0.4), (26.0, 50, 0.42), (31.0, 47, 0.6),
                           (48.0, 50, 0.6), (52.5, 52, 0.5), (57.0, 55, 0.65), (64.5, 52, 0.5), (69.0, 50, 0.5), (74.0, 47, 0.75), (88.0, 47, 0.3)):
        song.lay(at, piano(note, hard, 11.0), -6.0, 0.5)
        if at > 40.0:
            song.lay(at, piano(note - 12, hard, 11.0), -9.0, 0.45)
    for at, which, level, percent in ((29.0, 0, -13, 84), (37.0, 1, -12, 84), (48.0, 2, -11, 84), (53.5, 3, -10, 84), (59.5, 4, -9, 84), (73.5, 5, -9, 92)):
        song.lay(at, low(slower(strings(which), percent), 2200), level, 0.4)
    for at, which, level in ((34.0, 0, -14), (46.0, 1, -12), (56.0, 2, -10), (66.0, 3, -9), (76.0, 5, -9), (86.0, 4, -13)):
        song.lay(at, slower(people(which), 88), level, 0.5)
    song.lay(44.0, under_the_floor(50.0, 36.7, 9), -9.0, 0.1)
    song.lay(92.0, whistle(0.7, 5), -24.0, 0.8)
    return [("ending", song.finished(-48.0, 1.3), -23.0)]


@piece("card")
def _() -> list[tuple[str, Sound, float]]:
    """A chapter begins: one blow on the lowest strings."""
    song = Song(6.0, False, (5.5, 1300.0))
    song.lay(0.0, piano(B0 + 12, 0.95, 9.0), -5.0, 0.35)
    song.lay(0.0, piano(B0, 0.9, 9.0), -6.0, 0.35)
    song.lay(0.0, slower(iron(1), 70), -17.0, 0.7)
    song.lay(0.2, low(slower(strings(2), 76), 1500), -15.0, 0.4)
    return [("card", song.finished(-52.0), -22.0)]


@piece("hunt")
def _() -> list[tuple[str, Sound, float]]:
    """Hunted, in three layers that always run together: the heart and the basses, the bows, the shrieks. The nearer, the more of them."""
    data = stem("s_hunt", 0.0, 58.5, (0.0, 0.0))
    start, length = _circle(data)
    over = int(0.35 * RATE)
    ring = data[:, start:start + length].copy()
    blend = np.sin(np.linspace(0, np.pi / 2, over))
    ring[:, :over] = ring[:, :over] * blend + data[:, start + length:start + length + over] * blend[::-1]
    def part(pass_band: Callable[[Sound], Sound]) -> Sound:
        return pass_band(np.concatenate([ring] * 3, axis=1))[:, length:2 * length]
    heart, count = np.zeros_like(ring), round(length / RATE / (60 / 132 * 2))
    for number in range(count):
        at = int(number * length / count)
        blow = beat(44.0) * (1.0 if number % 2 == 0 else 0.75)
        end = min(at + blow.shape[1], length)
        heart[:, at:end] += blow[:, :end - at]
        heart[:, :blow.shape[1] - (end - at)] += blow[:, end - at:]
    return [
        ("hunt_far", np.tanh(1.2 * (0.55 * heart + 0.9 * part(lambda x: low(x, 150)))), -21.0),
        ("hunt_near", part(lambda x: high(low(x, 1100), 150)), -21.0),
        ("hunt_close", part(lambda x: high(low(x, 7500), 1100)), -23.0),
    ]


def _circle(data: Sound) -> tuple[int, int]:
    """Where the chase can be cut so that its end runs into its beginning: whole bars, as alike as two places get."""
    step = RATE // 200
    mono = np.abs(data).mean(axis=0)
    shape = mono[:len(mono) // step * step].reshape(-1, step).mean(axis=1)
    shape = (shape - shape.mean()) / shape.std()
    bar = 60 / 132 * 4
    best = (-9.0, 0, 0)
    window = int(2.5 * 200)
    for begin in np.arange(14.6, 20.0, 0.05):
        for bars in (16, 18, 20):
            for off in np.arange(-0.25, 0.25, 0.005):
                one, other = int(begin * 200), int((begin + bars * bar + off) * 200)
                if other + window > len(shape):
                    continue
                likeness = float((shape[one:one + window] * shape[other:other + window]).mean())
                best = max(best, (likeness, one * step, (other - one) * step))
    print(f"    hunt: cut at {best[1] / RATE:.2f} s, {best[2] / RATE:.2f} s long, likeness {best[0]:.2f}")
    return best[1], best[2]


# --- Out --------------------------------------------------------------------------------------------------------------

def seamless(made: Sound, name: str) -> Sound:
    """Vorbis does not know that the end runs into the beginning: the two do not meet and it clicks. The menu's circle is cut in its
    quietest tenth of a second (the game begins it where it was composed to begin), and both ends come down to nothing for milliseconds."""
    edge = int(0.004 * RATE)
    if name == "menu":
        edge = int(0.02 * RATE)
        window = RATE // 10
        power = np.convolve(np.concatenate([made, made[:, :window]], axis=1).mean(axis=0) ** 2, np.ones(window), "valid")[:made.shape[1]]
        cut = int(power.argmin()) + window // 2
        made = np.roll(made, -cut, axis=1)
        print(f"    menu: begins at {(made.shape[1] - cut) / RATE:.2f} s (MusicDirector.MENU_FROM)")
    made = made.copy()
    way = np.sin(np.linspace(0, np.pi / 2, edge)) ** 2
    made[:, :edge] *= way
    made[:, -edge:] *= way[::-1]
    return made


def save(name: str, made: Sound, level: float, repeats: bool) -> None:
    """Levelled by its loudest 400 ms, held under the ceiling, as Ogg."""
    made = seamless(made, name) if repeats else faded(made, 0.01, 4.0)
    made = made * 10 ** ((level + 6.0 - momentary_max(made.mean(axis=0))) / 20)
    peak = np.abs(made).max()
    ceiling = 10 ** (CEILING_DB / 20)
    if peak > ceiling:
        made *= ceiling / peak
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    str(OUT / f"{name}.ogg")], input=made.T.astype(np.float32).tobytes(), check=True)
    print(f"{name:12} {made.shape[1] / RATE:6.1f} s  peak {20 * np.log10(np.abs(made).max()):6.1f} dB")


def main() -> int:
    global RAW
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    RAW = Path(sys.argv[1])
    for name in sys.argv[2:] or list(PIECES):
        for called, made, level in PIECES[name]():
            save(called, made, level, name in ("menu", "hunt"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
