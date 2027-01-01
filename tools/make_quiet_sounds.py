"""The single sounds a silence is broken with (`QuietDirector`) and what the menu's camcorder sounds like (`MenuSounds`).

Usage (free: no service is asked; needs ffmpeg, NumPy and SciPy):
    python tools/make_quiet_sounds.py RAW_DIR [NAME ...]

Writes assets/audio/sfx/quiet/*.ogg (mono: they have a place in the world) and assets/audio/sfx/menu/*.ogg. RAW_DIR: the stem
s_metal (.mp3), made once with ElevenLabs Music (docs/AUDIO_PASS.md; the chain and the bowl are cut from it). The far ones already have the field or the wall between them and
the ear in them: the speaker in the game only says from where.
"""

from __future__ import annotations

import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve, resample_poly

sys.path.insert(0, str(Path(__file__).parent))
from audio_measure import momentary_max  # noqa: E402
from score_kit import RATE, _pass, faded, high, low, luck, times  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent / "assets/audio/sfx"
CEILING_DB = -3.0

Sound = np.ndarray
RAW = Path()
_stems: dict[str, Sound] = {}
SOUNDS: dict[str, Callable[[], tuple[Sound, float]]] = {}


def sound(name: str) -> Callable[[Callable], Callable]:
    def keep(build: Callable) -> Callable:
        SOUNDS[name] = build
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


def slower(sound: Sound, percent: int) -> Sound:
    """As a tape that runs at so many percent of its speed: longer and deeper."""
    return resample_poly(sound, 100, percent, axis=-1)


def hall(seconds: float, dark: float, seed: int) -> Sound:
    """The echo of a big wet room without a ceiling lamp."""
    time, rng = times(seconds), luck(seed)
    tail = rng.normal(size=(2, len(time))) * np.exp(-time * 6.9 / seconds)
    bright = low(tail, dark * 3) * np.exp(-time * 3.0)
    made = low(tail, dark) + 0.5 * bright
    made[:, :int(0.018 * RATE)] = 0
    return made / np.sqrt((made ** 2).sum(axis=1, keepdims=True))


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


def iron(which: int) -> Sound:
    """Chain, hook, bowl and bow: 0 and 1 struck, 2 short, 3 a heavy one, 4 a thin shriek, 5 a heavy one, 6 a shriek, 7 a scrape, 8 a struck one."""
    return stem("s_metal", *((0.3, 2.7), (2.7, 9.8), (15.7, 20.5), (23.6, 30.4), (30.4, 37.5), (45.5, 54.5), (56.6, 63.4), (64.0, 68.8), (70.0, 79.5))[which],
                fade=(0.01, 1.5))


def mono(made: Sound) -> Sound:
    return made.mean(axis=0) if made.ndim == 2 else made


def noise(seconds: float, seed: int) -> Sound:
    return luck(seed).normal(size=int(seconds * RATE))


def mixed(seconds: float, *parts: tuple[float, float, Sound]) -> Sound:
    """(when, dB, what), each part with its loudest sample at 1 before."""
    out = np.zeros(int(seconds * RATE))
    for at, level, part in parts:
        begin = int(at * RATE)
        part = part[:len(out) - begin]
        out[begin:begin + len(part)] += part / (np.abs(part).max() + 1e-9) * 10 ** (level / 20)
    return out


def rings(tones: list[tuple[float, float, float]], seconds: float, seed: int = 0) -> Sound:
    """Something struck: (Hz, seconds it rings, how much of it)."""
    time, rng = times(seconds), luck(seed)
    return sum(size * np.sin(2 * np.pi * tone * time + rng.uniform(0, 0.4)) * np.exp(-time * 6.9 / fall) for tone, fall, size in tones)


def knock(hertz: float, seed: int, dry: float = 1.0) -> Sound:
    """Knuckles, a heel, a post: a body of wood that stops at once."""
    time = times(0.4)
    body = rings([(hertz, 0.16, 1.0), (hertz * 1.62, 0.11, 0.6), (hertz * 2.43, 0.08, 0.4), (hertz * 4.1, 0.05, 0.22)], 0.4, seed)
    return body + 0.5 * dry * _pass(noise(0.4, seed), (300, 2600), "bandpass") * np.exp(-time * 90) / 2


def tick(hertz: float, seed: int, fall: float = 380.0) -> Sound:
    time = times(0.06)
    return (0.7 * high(noise(0.06, seed), 900) / 3 + np.sin(2 * np.pi * hertz * time)) * np.exp(-time * fall)


def motor(seconds: float, begin: float, end: float, seed: int) -> Sound:
    """The little motor of a camcorder: gears over a whirr, off its speed a little."""
    time = times(seconds)
    speed = np.linspace(begin, end, len(time)) * (1 + 0.012 * np.sin(2 * np.pi * 9 * time))
    turn = 2 * np.pi * np.cumsum(speed) / RATE
    gears = np.sin(turn) + 0.5 * np.sin(2.01 * turn) + 0.35 * np.sin(5.03 * turn) * (0.6 + 0.4 * np.sin(turn / 11))
    rub = _pass(noise(seconds, seed), (1400, 5200), "bandpass")
    return faded(gears * 0.5 + rub * (0.7 + 0.3 * np.sin(turn / 11)), 0.03, 0.07)


def far(made: Sound, metres: float, room: float = 2.6, dark: float = 900.0, seed: int = 4) -> Sound:
    """Over a field or through walls: the top is gone, and more of it comes back than comes."""
    tail = hall(room, dark, seed)[0]
    made = np.concatenate([made, np.zeros(len(tail))])
    near = low(made, max(5200 - metres * 32, 700))
    echo = fftconvolve(near, tail)[:len(made)]
    share = min(metres / 110, 0.8)
    return faded(near * (1 - share) + echo * share * 2.2, 0.0, room * 0.5)


# --- What breaks a silence -----------------------------------------------------------------------------------------------

@sound("quiet/iron_far_1")
def _() -> tuple[Sound, float]:
    """A sheet of iron somewhere gives way to nobody."""
    return far(mono(slower(iron(3), 74)), 90), -22.0


@sound("quiet/iron_far_2")
def _() -> tuple[Sound, float]:
    return far(mono(slower(iron(0), 62)), 80), -22.0


@sound("quiet/iron_far_3")
def _() -> tuple[Sound, float]:
    return far(mono(slower(iron(8)[:, :int(4 * RATE)], 70)), 100), -23.0


@sound("quiet/chain_1")
def _() -> tuple[Sound, float]:
    """A chain that hangs still moves by one link."""
    links = [(0.0, 0.0), (0.09, -7.0), (0.15, -4.0), (0.31, -12.0), (0.62, -15.0)]
    return far(mixed(1.0, *((at, level, rings([(1310 + 190 * n, 0.3, 1.0), (2270 + 90 * n, 0.22, 0.7), (3880, 0.12, 0.5), (510, 0.1, 0.5)], 0.4, n))
                            for n, (at, level) in enumerate(links))), 18, 1.4), -24.0


@sound("quiet/chain_2")
def _() -> tuple[Sound, float]:
    links = [(0.0, -3.0), (0.06, 0.0), (0.21, -9.0), (0.27, -11.0)]
    return far(mixed(0.9, *((at, level, rings([(1120 + 240 * n, 0.34, 1.0), (1990 + 70 * n, 0.2, 0.7), (3410, 0.12, 0.4), (430, 0.1, 0.6)], 0.4, 20 + n))
                            for n, (at, level) in enumerate(links))), 22, 1.6), -24.0


@sound("quiet/knock_1")
def _() -> tuple[Sound, float]:
    """One knock. Whoever knocks once does not want to be let in."""
    return far(knock(118, 1), 24, 1.2), -21.0


@sound("quiet/knock_2")
def _() -> tuple[Sound, float]:
    return far(mixed(1.2, (0.0, 0.0, knock(104, 2)), (0.52, -2.0, knock(104, 3))), 24, 1.2), -21.0


@sound("quiet/knock_3")
def _() -> tuple[Sound, float]:
    return far(mixed(0.7, (0.0, 0.0, knock(86, 4)), (0.045, -9.0, knock(140, 5))), 30, 1.5), -21.0


@sound("quiet/bell_1")
def _() -> tuple[Sound, float]:
    """A cracked bell a long way off, struck once, and not for the hour."""
    return far(rings([(196, 5.0, 0.6), (392.5, 4.0, 1.0), (466, 3.2, 0.8), (588, 2.4, 0.5), (791, 1.6, 0.4), (1180, 0.8, 0.25)], 5.5, 8), 120, 4.0), -24.0


@sound("quiet/bell_2")
def _() -> tuple[Sound, float]:
    return far(rings([(185, 5.0, 0.6), (371, 4.0, 1.0), (440, 3.4, 0.9), (556, 2.2, 0.5), (1102, 0.9, 0.25)], 5.5, 9), 130, 4.0), -25.0


def _gasp(seconds: float, vowel: tuple[float, float], drawn_in: bool, seed: int) -> Sound:
    time = times(seconds)
    share = time / seconds
    air = noise(seconds, seed)
    made = sum(size * _pass(air, (tone * 0.82, tone * 1.2), "bandpass") for tone, size in ((vowel[0], 1.0), (vowel[1], 0.8), (3100, 0.35), (5200, 0.15)))
    shape = share ** 1.6 * (1 - share ** 9) if drawn_in else (1 - share) ** 1.5 * np.minimum(share * 18, 1)
    return made * shape


@sound("quiet/breath_1")
def _() -> tuple[Sound, float]:
    """Somebody draws a breath, and keeps it."""
    return faded(_gasp(0.85, (620, 1480), True, 11), 0.05, 0.03), -24.0


@sound("quiet/breath_2")
def _() -> tuple[Sound, float]:
    """Somebody lets one go who has held it for a long time."""
    return faded(mixed(2.0, (0.0, 0.0, _gasp(1.9, (480, 1180), False, 12)), (0.0, -14.0, np.sin(2 * np.pi * 92 * times(1.5)) * np.exp(-times(1.5) * 6))), 0.02, 0.5), -25.0


@sound("quiet/stick_1")
def _() -> tuple[Sound, float]:
    """A dry stalk breaks under one foot."""
    return _stick(21), -22.0


@sound("quiet/stick_2")
def _() -> tuple[Sound, float]:
    return _stick(27), -22.0


def _stick(seed: int) -> Sound:
    rng, parts = luck(seed), []
    for number in range(5):
        at = 0.0 if number == 0 else float(rng.uniform(0.01, 0.13))
        time = times(0.08)
        snap = high(noise(0.08, seed + number), 700) * np.exp(-time * rng.uniform(140, 300))
        parts.append((at, -2.5 * number, snap + 1.5 * np.sin(2 * np.pi * rng.uniform(420, 900) * time) * np.exp(-time * 130)))
    return far(mixed(0.4, *parts), 14, 0.9, 1800)


@sound("quiet/water_1")
def _() -> tuple[Sound, float]:
    """Something has gone into the river, and it was not small."""
    time = times(1.6)
    fall = _pass(noise(1.6, 31), (180, 2400), "bandpass") * np.minimum(time * 40, 1) * np.exp(-time * 4.2)
    gulp = np.sin(2 * np.pi * np.cumsum(70 + 190 * np.exp(-((time - 0.34) / 0.13) ** 2)) / RATE) * np.exp(-((time - 0.34) / 0.16) ** 2)
    return far(mixed(1.8, (0.0, 0.0, fall), (0.0, -1.0, gulp)), 45, 1.8), -23.0


@sound("quiet/wing_1")
def _() -> tuple[Sound, float]:
    """One beat of wings that are too big, over the head."""
    time = times(0.5)
    beat = low(noise(0.5, 41), 620) * np.exp(-((time - 0.15) / 0.075) ** 2)
    return faded(mixed(1.1, (0.0, 0.0, beat), (0.42, -5.0, beat), (0.0, -10.0, _pass(noise(0.5, 42), (900, 3600), "bandpass") * np.exp(-((time - 0.16) / 0.05) ** 2))), 0.01, 0.2), -23.0


@sound("quiet/drag_1")
def _() -> tuple[Sound, float]:
    """A heavy thing is pulled by a hand's breadth overhead."""
    time = times(0.9)
    grip = np.abs(low(noise(0.9, 51), 26))
    rub = _pass(noise(0.9, 52), (110, 1300), "bandpass") * grip / grip.max() * np.minimum(time * 14, 1)
    rub *= np.where(time < 0.72, 1.0, np.exp(-(time - 0.72) * 60))
    return far(mixed(1.2, (0.0, 0.0, rub), (0.72, -4.0, knock(74, 53))), 26, 1.2, 700), -22.0


@sound("quiet/drop_1")
def _() -> tuple[Sound, float]:
    """One drop, into something deep."""
    return far(mono(drop(61, 0.8)), 12, 2.4, 1900), -24.0


@sound("quiet/drop_2")
def _() -> tuple[Sound, float]:
    return far(mono(drop(67, 0.62)), 12, 2.6, 1700), -24.0


@sound("quiet/boards_1")
def _() -> tuple[Sound, float]:
    """A weight that was on one foot is on the other."""
    time = times(1.3)
    hertz = 128 + 46 * np.sin(np.pi * np.clip(time / 1.1, 0, 1)) + 9 * np.sin(2 * np.pi * 2.3 * time)
    turn = np.cumsum(hertz) / RATE
    slip = (turn % 1.0) < 0.10 + 0.05 * np.sin(2 * np.pi * 3.1 * time)
    squeal = sum(size * _pass(slip.astype(float) - 0.1, (tone * 0.9, tone * 1.1), "bandpass") for tone, size in ((340, 1.0), (810, 0.8), (1460, 0.5), (2380, 0.25)))
    return far(faded(squeal * np.sin(np.pi * np.clip(time / 1.15, 0, 1)) ** 0.6, 0.03, 0.15), 18, 1.0), -22.0


# --- The menu: a camcorder that has lain in blood ---------------------------------------------------------------------------

def _stuck(seed: int, size: float = 1.0) -> Sound:
    """The wheel sticks a little and comes loose: wet."""
    time = times(0.09)
    return size * _pass(noise(0.09, seed), (420, 2100), "bandpass") * np.sin(np.pi * time / 0.09) ** 2 * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 61 * time)))


for _number, (_hertz, _seed) in enumerate(((610, 101), (560, 102), (655, 103), (585, 104)), 1):
    @sound(f"menu/move_{_number}")
    def _(hertz: float = _hertz, seed: int = _seed) -> tuple[Sound, float]:
        """The wheel, one notch."""
        return faded(mixed(0.16, (0.0, 0.0, tick(hertz, seed)), (0.0, -9.0, knock(170, seed)), (0.018, -13.0, _stuck(seed))), 0.0, 0.05), -29.0


@sound("menu/open")
def _() -> tuple[Sound, float]:
    """Into the checkpoints and the chapters: a relay, the zoom goes in, and it holds on something."""
    return faded(mixed(1.1, (0.0, 0.0, tick(430, 111, 200)), (0.012, -5.0, knock(120, 112)), (0.05, -11.0, motor(0.52, 210, 330, 113)), (0.58, -6.0, tick(380, 114, 220)),
                       (0.58, -9.0, low(rings([(61, 0.5, 1.0), (122, 0.3, 0.5)], 0.5), 300)), (0.05, -25.0, _groan(0.9, 115))), 0.0, 0.25), -25.0


@sound("menu/back")
def _() -> tuple[Sound, float]:
    """Out again: the zoom lets go, shorter and lower."""
    return faded(mixed(0.75, (0.0, -2.0, tick(390, 121, 220)), (0.03, -11.0, motor(0.34, 300, 190, 122)), (0.38, 0.0, tick(330, 123, 200)), (0.385, -7.0, knock(105, 124))), 0.0, 0.2), -26.0


@sound("menu/choose")
def _() -> tuple[Sound, float]:
    """A key that goes down all the way."""
    return faded(mixed(0.5, (0.0, 0.0, tick(300, 131, 160)), (0.0, -2.0, knock(92, 132)), (0.05, -9.0, tick(520, 133)), (0.02, -11.0, _stuck(134))), 0.0, 0.2), -24.0


@sound("menu/refuse")
def _() -> tuple[Sound, float]:
    """It does not want to: the relay falls back twice, and something under it grinds."""
    time = times(0.24)
    grind = np.tanh(3 * np.sin(2 * np.pi * 58 * time)) * np.sin(np.pi * time / 0.24)
    return faded(mixed(0.55, (0.0, 0.0, knock(132, 141)), (0.11, -1.0, knock(112, 142)), (0.02, -8.0, low(grind, 900)), (0.0, -6.0, tick(240, 143))), 0.0, 0.15), -25.0


@sound("menu/start")
def _() -> tuple[Sound, float]:
    """The tape is pulled in, the heads take hold of it, and behind the glass a hook swings on its chain."""
    hook = mono(slower(iron(1), 66))[:int(3.6 * RATE)]
    time = times(1.3)
    spin = motor(1.3, 60, 420, 153) * np.minimum(time, 1)
    static = _pass(noise(2.2, 154), (900, 7000), "bandpass") * np.exp(-times(2.2) * 1.6)
    return faded(mixed(4.2, (0.0, 0.0, tick(300, 151, 150)), (0.0, -1.0, knock(84, 152)), (0.12, -13.0, spin), (1.32, -3.0, knock(66, 155)), (1.33, -12.0, static),
                       (1.33, -7.0, hook), (1.33, -4.0, low(rings([(46, 1.6, 1.0), (92, 0.9, 0.5)], 1.8), 260))), 0.0, 1.6), -21.0


def _groan(seconds: float, seed: int) -> Sound:
    time = times(seconds)
    hertz = 74 - 12 * time / seconds + 2 * np.sin(2 * np.pi * 4.7 * time)
    throat = (np.cumsum(hertz) / RATE % 1.0) - 0.5
    return low(throat * (1 + 0.5 * low(noise(seconds, seed), 30)), 620) * np.sin(np.pi * time / seconds)


# What goes wrong in the picture behind it (`MenuHauntSounds`).

for _number, (_seed, _deep) in enumerate(((171, 0.62), (176, 0.72), (183, 0.56)), 1):
    @sound(f"menu/drip_{_number}")
    def _(seed: int = _seed, deep: float = _deep) -> tuple[Sound, float]:
        """It has run down the camcorder, and falls."""
        return far(mono(drop(seed, deep)), 6, 1.1, 1500), -35.0


@sound("menu/bulb_dies")
def _() -> tuple[Sound, float]:
    """The thread gives way: it spits twice, the hum sags and is gone, and the glass ticks as it cools."""
    time = times(0.55)
    sag = np.cumsum(100 - 46 * (time / 0.55) ** 2) / RATE
    hum = (np.sin(2 * np.pi * sag) + 0.6 * np.sin(4 * np.pi * sag) + 0.4 * np.tanh(4 * np.sin(6 * np.pi * sag))) * (1 - time / 0.55) ** 1.5
    spit = _pass(noise(0.07, 191), (1800, 8000), "bandpass") * np.exp(-times(0.07) * 70)
    return faded(mixed(1.9, (0.0, -2.0, hum), (0.0, -4.0, spit), (0.13, -7.0, spit[::-1]), (0.21, -5.0, spit), (0.9, -22.0, tick(2900, 192)), (1.32, -26.0, tick(2600, 193))), 0.0, 0.3), -29.0


@sound("menu/bulb_returns")
def _() -> tuple[Sound, float]:
    """It catches, hums too loud for a moment, and settles until nobody hears it."""
    time = times(2.6)
    turn = np.cumsum(100 - 9 * np.exp(-time * 9)) / RATE
    hum = (np.sin(2 * np.pi * turn) + 0.7 * np.sin(4 * np.pi * turn) + 0.45 * np.tanh(4 * np.sin(6 * np.pi * turn))) * np.minimum(time * 30, 1) * np.exp(-time * 1.9)
    return faded(mixed(2.7, (0.0, -3.0, tick(1500, 196)), (0.03, 0.0, hum), (0.0, -9.0, _pass(noise(0.05, 197), (2000, 9000), "bandpass"))), 0.0, 0.5), -31.0


@sound("menu/passes")
def _() -> tuple[Sound, float]:
    """It goes by right before the lens, from the left to the right: three wet palms, the cloth after them, and it does not breathe until it is past."""
    long = 2.3
    time = times(long)
    def palm(seed: int) -> Sound:
        near = times(0.22)
        return low(noise(0.22, seed), 420) * np.exp(-near * 34) + 0.5 * _pass(noise(0.22, seed + 1), (700, 3600), "bandpass") * np.exp(-((near - 0.05) / 0.028) ** 2)
    grip = np.abs(low(noise(long, 203), 17))
    cloth = _pass(noise(long, 204), (160, 1900), "bandpass") * grip / grip.max() * np.exp(-((time - 0.72) / 0.42) ** 2)
    made = mixed(long, (0.16, -1.0, palm(205)), (0.56, 0.0, palm(208)), (0.98, -2.0, palm(211)), (0.0, -3.0, cloth), (0.1, -10.0, _groan(1.1, 214)), (1.42, -13.0, _gasp(0.7, (430, 1120), False, 215)))
    way = np.clip(time / 1.3, 0, 1) * np.pi / 2
    near = 0.35 + 0.65 * np.exp(-((time - 0.66) / 0.5) ** 2)
    return np.stack([faded(made * near * (0.12 + 0.88 * np.cos(way)), 0.02, 0.4), faded(made * near * (0.12 + 0.88 * np.sin(way)), 0.02, 0.4)]), -25.0


for _number, _seed in enumerate((221, 226, 232), 1):
    @sound(f"menu/tear_{_number}")
    def _(seed: int = _seed) -> tuple[Sound, float]:
        """The tape slips from its heads for a third of a second."""
        time = times(0.34)
        rng = luck(seed)
        slips = np.repeat(rng.uniform(0.15, 1.0, 17), len(time) // 17 + 1)[:len(time)]
        whistle = np.sin(2 * np.pi * np.cumsum(1900 + 900 * slips) / RATE)
        return faded(_pass(noise(0.34, seed), (700, 6800), "bandpass") * low(slips, 400) + 0.06 * whistle * slips, 0.004, 0.05), -33.0


# --- Out --------------------------------------------------------------------------------------------------------------

def save(name: str, made: Sound, level: float) -> None:
    """One channel, or two when it goes by."""
    made = np.atleast_2d(made)
    made = high(np.concatenate([made, np.zeros((len(made), int(0.02 * RATE)))], axis=1), 30)
    made = made * 10 ** ((level - momentary_max(made.mean(axis=0))) / 20)
    peak, ceiling = np.abs(made).max(), 10 ** (CEILING_DB / 20)
    if peak > ceiling:
        # Only the first crack goes over: bent, not turned down.
        made = np.tanh(made / ceiling) * ceiling * 0.98
    path = ROOT / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(len(made)), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(path)],
                   input=made.T.astype(np.float32).tobytes(), check=True)
    print(f"{name:20} {made.shape[1] / RATE:5.2f} s  M.max {momentary_max(made.mean(axis=0)):6.1f}  peak {20 * np.log10(np.abs(made).max()):6.1f}")


def main() -> int:
    global RAW
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    RAW = Path(sys.argv[1])
    for name in sys.argv[2:] or list(SOUNDS):
        save(name, *SOUNDS[name]())
    return 0


if __name__ == "__main__":
    sys.exit(main())
