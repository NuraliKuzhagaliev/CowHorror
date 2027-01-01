"""Build the sounds of the jump scares (docs/SCARES.md) out of the generated takes, the game's own bell and synthesis.

Usage (free: no service is asked; needs ffmpeg, NumPy and SciPy):
    python tools/build_scare_sounds.py RAW_DIR [NAME ...]     RAW_DIR: the takes of tools/make_scare_sounds.py

Everything goes to assets/audio/sfx/scares/*.ogg. After it: tools/audio/check_scare_sounds.py measures every file, and
assets/audio/SOURCES.csv has a row for each of them.

A hit is built in layers: a dry crack of 8 ms (so the attack does not depend on the voice), the voice with a tremor of
70-100 Hz in its loudness, a low body under it, and then a cut to almost nothing. Every sound is levelled by its loudest
400 ms (K-weighted), so that at 0 dB the hits stand 12-18 dB over the beds of the shop, the corn and the farm.
"""

from __future__ import annotations

import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, istft, resample_poly, sosfilt, stft

sys.path.insert(0, str(Path(__file__).parent))
from audio_measure import momentary_max  # noqa: E402

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio/sfx/scares"
AI = ROOT / "assets/audio/sfx/ai"
# Room for what the encoder adds: the finished files stay below -1 dBTP.
CEILING_DB = -2.0
# The loudest 400 ms of a hit at arm's length (LUFS). The cow's roar in the chase is louder at the ear.
HIT = -13.5

Sound = np.ndarray
RAW = Path()
SOUNDS: dict[str, Callable[[], tuple[Sound, float]]] = {}


# --- Tools -----------------------------------------------------------------------------------------------------------


def _decode(path: Path, channels: int = 1) -> Sound:
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", str(channels), "-ar", str(RATE), "-f", "f32le", "-"],
                          capture_output=True, check=True).stdout
    sound = np.frombuffer(data, np.float32).astype(np.float64)
    return sound if channels == 1 else sound.reshape(-1, channels).T


def raw(name: str, start: float = 0.0, end: float | None = None) -> Sound:
    sound = _decode(RAW / f"{name}.mp3")
    return sound[int(start * RATE):None if end is None else int(end * RATE)].copy()


def luck(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def times(length: int) -> Sound:
    return np.arange(length) / RATE


def low(sound: Sound, hertz: float, order: int = 2) -> Sound:
    return sosfilt(butter(order, hertz, "lowpass", fs=RATE, output="sos"), sound)


def high(sound: Sound, hertz: float, order: int = 2) -> Sound:
    return sosfilt(butter(order, hertz, "highpass", fs=RATE, output="sos"), sound)


def band(sound: Sound, start: float, end: float, order: int = 2) -> Sound:
    return high(low(sound, end, order), start, order)


def unit(sound: Sound) -> Sound:
    return sound / (np.abs(sound).max() + 1e-12)


def even(sound: Sound) -> Sound:
    """Same RMS for every layer, so that a recipe's numbers mean something."""
    return sound * 0.2 / (np.sqrt(np.mean(sound**2)) + 1e-12)


def faded(sound: Sound, fade_in: float, fade_out: float) -> Sound:
    a, b = max(int(fade_in * RATE), 1), max(int(fade_out * RATE), 1)
    sound = sound.copy()
    sound[..., :a] *= np.linspace(0, 1, a)
    sound[..., -b:] *= np.linspace(1, 0, b) ** 2
    return sound


def mix(length: float, *layers: tuple[float, float, Sound]) -> Sound:
    """Layers of (when, how loud, sound)."""
    out = np.zeros(int(length * RATE))
    for when, loud, sound in layers:
        at = int(when * RATE)
        piece = sound[: max(len(out) - at, 0)]
        out[at:at + len(piece)] += loud * piece
    return out


def at_rate(sound: Sound, rate: Sound | float) -> Sound:
    """Played faster or slower; `rate` may change on the way (one number a sample of the result)."""
    where = np.cumsum(rate) if isinstance(rate, np.ndarray) else np.arange(0, len(sound) - 1, rate)
    return np.interp(where[where < len(sound) - 1], np.arange(len(sound)), sound)


def bend(points: list[tuple[float, float]]) -> Sound:
    """A line through (second, value), one value a sample."""
    when, value = zip(*points)
    return np.interp(times(int(when[-1] * RATE)), when, value)


def room(sound: Sound, seconds: float, bright: float, wet: float, seed: int = 5, late: float = 0.0) -> Sound:
    """A tail of air round the sound; `late` is how long the first answer takes."""
    length = int(seconds * RATE)
    answer = low(luck(seed).normal(size=length) * np.exp(-times(length) * 6.9 / seconds), bright)
    answer = np.concatenate([np.zeros(int(late * RATE)), answer / np.sqrt(np.sum(answer**2))])
    tail = fftconvolve(sound, answer)
    return np.concatenate([sound, np.zeros(len(tail) - len(sound))]) + wet * tail


def cleaned(sound: Sound, floor_from: float, floor_to: float, most_db: float = -22.0) -> Sound:
    """The hiss of the recording goes: what is not clearly over the quiet stretch given is turned down."""
    _, _, picture = stft(sound, RATE, nperseg=1024)
    step = 512
    quiet = np.abs(picture[:, int(floor_from * RATE / step):int(floor_to * RATE / step) + 1]).mean(axis=1, keepdims=True)
    share = np.clip((np.abs(picture) / (quiet + 1e-12) - 1.6) / 2.4, 10 ** (most_db / 20), 1.0)
    share = uniform_filter1d(uniform_filter1d(share, 5, axis=1), 3, axis=0)
    return istft(picture * share, RATE, nperseg=1024)[1][: len(sound)]


def whispered(sound: Sound, seed: int) -> Sound:
    """The same mouth without the voice: the loudness of every band stays, the pitch goes."""
    _, _, picture = stft(sound, RATE, nperseg=1024)
    mouth = uniform_filter1d(np.abs(picture), 17, axis=0)
    turn = np.exp(2j * np.pi * luck(seed).random(picture.shape))
    return high(istft(mouth * turn, RATE, nperseg=1024)[1][: len(sound)], 400)


def limited(sound: Sound, ceiling_db: float) -> Sound:
    """Peaks are held under the ceiling (looked for between the samples too); 4 ms ahead, so it does not crackle."""
    ceiling = 10 ** (ceiling_db / 20)
    loud = np.atleast_2d(sound)
    peaks = np.max([np.abs(resample_poly(one, 4, 1)).reshape(-1, 4).max(axis=1) for one in loud], axis=0)
    need = np.minimum(1.0, ceiling / (peaks + 1e-12))
    span = int(0.004 * RATE)
    held = uniform_filter1d(minimum_filter1d(need, span * 2 + 1), span)
    return sound * held


def pressed(sound: Sound, drive: float) -> Sound:
    return np.tanh(unit(sound) * drive) / np.tanh(drive)


# --- Parts of a hit --------------------------------------------------------------------------------------------------


def crack(seed: int, bright: float = 5200) -> Sound:
    """The dry snap a hit begins with."""
    length = int(0.012 * RATE)
    return unit(band(luck(seed).normal(size=length) * np.exp(-times(length) * 420), 250, bright))


def body(seconds: float, start: float, end: float, hold: float = 5.0) -> Sound:
    """The low push in the chest, 45-90 Hz, with an octave over it for small speakers."""
    time = times(int(seconds * RATE))
    pitch = end + (start - end) * np.exp(-time * 7)
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    wave = np.sin(turn) + 0.45 * np.sin(2 * turn + 0.4) + 0.18 * np.sin(3 * turn)
    return unit(wave * np.minimum(time / 0.003, 1) * np.exp(-time * hold * 0.35))


def rough(sound: Sound, hertz: float, depth: float, seed: int) -> Sound:
    """The tremor that makes a scream a scream: its loudness shakes 70-100 times a second, never quite evenly."""
    drift = low(luck(seed).normal(size=len(sound)), 9)
    pitch = hertz * (1 + 0.035 * drift / (np.abs(drift).max() + 1e-12))
    shake = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(pitch) / RATE)
    return sound * (1 - depth + depth * shake**1.3)


def hit(voice: Sound, tremor: tuple[float, float], seconds: float, under: Sound, seed: int, snap: float = 0.8,
        low_share: float = 0.5) -> tuple[Sound, float]:
    """Crack, voice and body from the first sample on; after `seconds` it is cut off, and a little air is left.

    `tremor` is how fast the voice shakes and how deep: it comes after the voice is pressed, or it would be flattened again."""
    voice = rough(pressed(voice[: int(seconds * RATE)], 1.8), *tremor, seed) if tremor[1] else voice[: int(seconds * RATE)]
    voice = faded(voice, 0.0012, 0.035)
    dry = mix(seconds, (0, 1.0, unit(voice)), (0, low_share, under), (0, snap, crack(seed)))
    dry = pressed(faded(dry, 0.0006, 0.03), 0.9)
    return faded(room(dry, 0.32, 2400, 0.045, seed), 0.0004, 0.12), HIT


def sound(name: str) -> Callable[[Callable[[], tuple[Sound, float]]], Callable[[], tuple[Sound, float]]]:
    def keep(make: Callable[[], tuple[Sound, float]]) -> Callable[[], tuple[Sound, float]]:
        SOUNDS[name] = make
        return make
    return keep


# --- Hits ------------------------------------------------------------------------------------------------------------


@sound("hit_man_1")
def _() -> tuple[Sound, float]:
    return hit(raw("man_b", 0.112, 1.1), (84, 0.75), 0.86, body(0.86, 88, 52), 11)


@sound("hit_man_2")
def _() -> tuple[Sound, float]:
    voice = raw("man_a", 0.42, 1.6)
    # Another throat under his own: the same scream, almost an octave lower.
    lower = at_rate(voice, 0.56)
    return hit(mix(1.0, (0, 1.0, even(voice)), (0, 0.6, even(lower))), (76, 0.75), 0.95, body(0.95, 80, 48), 12)


@sound("hit_arman_1")
def _() -> tuple[Sound, float]:
    # As long as he holds them; his own voice an octave lower comes up under it.
    voice = raw("boy_b", 0.33, 1.72)
    lower = np.interp(times(len(voice)), [0, 0.35, 0.9], [0.15, 0.4, 0.8])
    return hit(mix(1.36, (0, 1.0, even(voice)), (0, 1.0, even(at_rate(voice, 0.5))[: len(voice)] * lower)), (78, 0.6), 1.36, body(1.36, 84, 46), 13, low_share=0.4)


@sound("hit_arman_2")
def _() -> tuple[Sound, float]:
    voice = raw("boy_a", 0.78, 2.2)
    return hit(mix(1.4, (0, 1.0, even(voice)), (0, 0.55, even(at_rate(voice, 0.62))[: len(voice)])), (88, 0.65), 1.4, body(1.4, 90, 50), 14, low_share=0.4)


def _scream_to_moo(scream: Sound, moo: Sound, seed: int, turn: float, seconds: float) -> tuple[Sound, float]:
    """The scream sinks two octaves, and what comes out of the bottom of it is a cow."""
    slide = at_rate(scream, bend([(0, 1.02), (turn, 1.0), (turn + 0.16, 0.62), (turn + 0.34, 0.36), (seconds, 0.3)]))
    fall = np.interp(times(len(slide)), [0, turn + 0.16, turn + 0.42], [1, 0.9, 0.0])
    rise = np.interp(times(len(moo)), [0, 0.2], [0, 1])
    voice = mix(seconds, (0, 1.0, even(slide) * fall), (turn + 0.12, 1.15, even(moo) * rise))
    return hit(voice, (82, 0.72), seconds, body(seconds, 84, 50), seed, low_share=0.42)


@sound("hit_asel_1")
def _() -> tuple[Sound, float]:
    return _scream_to_moo(raw("asel_a", 0.5, 2.6), at_rate(raw("moo_a", 1.35, 2.4), 0.8), 21, 0.42, 1.1)


@sound("hit_asel_2")
def _() -> tuple[Sound, float]:
    scream = np.concatenate([raw("asel_c", 0.62, 0.95), raw("asel_c", 3.05, 3.85)])
    return _scream_to_moo(scream, at_rate(raw("moo_a", 5.0, 6.4), 0.66), 22, 0.34, 1.0)


@sound("hit_cow")
def _() -> tuple[Sound, float]:
    voice = mix(0.9, (0, 1.0, even(raw("cow_a", 2.5, 3.5))), (0, 1.1, even(raw("cow_b", 0.905, 1.4)) * np.exp(-times(int(1.4 * RATE) - int(0.905 * RATE)) * 5)),
                (0, 0.5, even(at_rate(raw("cow_a", 2.6, 3.4), 0.6))))
    done, level = hit(voice, (72, 0.75), 0.74, body(0.74, 74, 45), 13, low_share=0.6)
    # The teeth close on nothing.
    return mix(1.15, (0, 1.0, done), (0.79, 0.5, unit(_jaws()))), level


def _jaws() -> Sound:
    time = times(int(0.14 * RATE))
    ring = sum(loud * np.sin(2 * np.pi * pitch * time + pitch) * np.exp(-time / fades)
               for pitch, loud, fades in ((310, 1, 0.014), (742, 0.8, 0.01), (1490, 0.6, 0.007), (2630, 0.35, 0.004)))
    return faded(ring + 0.4 * low(luck(4).normal(size=len(time)), 3000) * np.exp(-time * 160), 0.0005, 0.05)


@sound("hit_farmer")
def _() -> tuple[Sound, float]:
    first, second = even(raw("farmer_b", 0.2, 1.3)), even(raw("farmer_a", 3.56, 4.6))
    voice = mix(1.0, (0, 1.0, first), (0, 0.8, second))
    # Breath only: what is left of a tone in the takes is taken out of the mouth.
    voice = 0.45 * even(voice) + 0.9 * even(whispered(voice, 6)) + 0.35 * even(low(voice, 500))
    loud = np.interp(times(len(voice)), [0, 0.3, 1.0], [1, 0.95, 0.5])
    return hit(voice * loud, (74, 0.8), 0.9, body(0.9, 70, 46), 14, low_share=0.45)


@sound("hit_crash")
def _() -> tuple[Sound, float]:
    dice = luck(9)
    shards = np.zeros(int(0.7 * RATE))
    for _number in range(46):
        at, pitch, fades = int(dice.exponential(0.09) * RATE), dice.uniform(2300, 8800), dice.uniform(0.012, 0.07)
        if at < len(shards):
            time = times(len(shards) - at)
            shards[at:] += dice.uniform(0.2, 1) * np.sin(2 * np.pi * pitch * time) * np.exp(-time / fades) * np.exp(-at / RATE * 3)
    blow = raw("crash_a", 0.139, 0.9)
    return hit(mix(0.75, (0, 1.0, unit(blow)), (0.004, 0.32, unit(shards))), (0, 0), 0.7, body(0.7, 90, 46, 14), 15, snap=1.0, low_share=0.8)


# --- The cashier -----------------------------------------------------------------------------------------------------

# Four machines out of two recordings: (take, pitch, where its hum is, where it stops, how it knocks as it stops).
FRIDGES = [("fridge_a", 0.93, 1.0, 7.0, (0.0, 0.17, 0.41)), ("fridge_b", 1.08, 0.5, 3.0, (0.0, 0.12, 0.27, 0.47)),
           ("fridge_a", 1.16, 3.0, 7.0, (0.0, 0.1)), ("fridge_b", 0.84, 1.0, 3.0, (0.0, 0.2, 0.46, 0.8))]
FRIDGE_LEVEL = -30.0


def _hum(number: int) -> tuple[Sound, float]:
    """The hum of a machine as a loop, and what brings it to its level (the stop must begin just as loud)."""
    take, pitch, start, _stop, _knocks = FRIDGES[number]
    made = looped(at_rate(raw(take, start, start + 2.9), pitch), 0.6)
    time = times(len(made))
    turns = [round(50 * part * len(made) / RATE) * RATE / len(made) for part in (1, 2, 4)]
    mains = sum(loud * np.sin(2 * np.pi * hertz * time) for hertz, loud in zip(turns, (0.35, 0.6, 0.16)))
    made = even(made) + 0.09 * mains
    return made, 10 ** ((FRIDGE_LEVEL - momentary_max(as_heard(made))) / 20)


def _fridge_stop(number: int) -> tuple[Sound, float]:
    take, pitch, _start, stop, knocks = FRIDGES[number]
    hum, gain = _hum(number)
    end = at_rate(raw(take, stop), pitch)
    end = even(end) * np.sqrt(np.mean(even(hum)[: RATE // 2] ** 2) / np.mean(even(end)[: RATE // 2] ** 2))
    # The motor runs on for a moment, then its turns get slower and it goes down in its springs.
    runs = 0.25
    slows = at_rate(np.tile(hum, 3), np.concatenate([np.ones(int(runs * RATE)), np.interp(times(int(0.75 * RATE)), [0, 0.75], [1, 0.35])]))
    slows *= np.interp(times(len(slows)), [0, runs, runs + 0.3, 1.0], [1, 1, 0.5, 0])
    dice = luck(40 + number)
    made = mix(2.0, (0, 1.0, slows), (runs + 0.05, 0.25, end[-int(1.4 * RATE):] * np.exp(-times(int(1.4 * RATE)) * 2)))
    for index, when in enumerate(knocks):
        time = times(int(0.35 * RATE))
        case = sum(loud * np.sin(2 * np.pi * hertz * (0.9 + 0.08 * number) * time + hertz) * np.exp(-time / fades) for hertz, loud, fades in (
            (71, 1.0, 0.07), (163, 0.9, 0.05), (418, 0.5, 0.03), (930, 0.28, 0.02), (2140, 0.14, 0.012)))
        made += mix(2.0, (runs + 0.02 + when, 1.5 * 0.68**index * dice.uniform(0.85, 1.15), case))
    relay = unit(band(dice.normal(size=int(0.02 * RATE)) * np.exp(-times(int(0.02 * RATE)) * 500), 900, 6000))
    made += mix(2.0, (runs, 1.5, relay), (runs + 0.011, 0.7, relay))
    return faded(made, 0.0005, 0.4) * gain, np.nan


def looped(sound: Sound, seam: float) -> Sound:
    """The end runs into the beginning (equal power)."""
    length = int(seam * RATE)
    turn = np.linspace(0, np.pi / 2, length)
    head = sound[..., :length] * np.sin(turn) + sound[..., -length:] * np.cos(turn)
    return np.concatenate([head, sound[..., length:-length]], axis=-1)


for _number in range(4):
    SOUNDS[f"fridge_hum_{_number + 1}_loop"] = lambda number=_number: (_hum(number)[0] * _hum(number)[1], np.nan)
    SOUNDS[f"fridge_stop_{_number + 1}"] = lambda number=_number: _fridge_stop(number)


@sound("main_switch")
def _() -> tuple[Sound, float]:
    lever = raw("switch_a", 0.0, 1.1)
    made = mix(1.3, (0, 1.0, unit(lever)), (0.0, 0.5, body(0.35, 95, 58, 22)), (0.14, 0.7, body(0.4, 82, 50, 20)))
    return faded(made, 0.001, 0.5), -17.0


def _breath(seed: int, pitch: float) -> Sound:
    """In and out once, close: the two halves of a take, cleaned of its hiss."""
    take = cleaned(raw("ear_a"), 2.12, 2.45)
    drawn, let = at_rate(take[int(0.2 * RATE):int(1.55 * RATE)], pitch), at_rate(take[int(2.6 * RATE):int(5.2 * RATE)], pitch * 1.12)
    drawn = even(drawn) * np.interp(times(len(drawn)), [0, 0.5, len(drawn) / RATE], [0.15, 0.8, 0.35])
    let = even(let) * np.interp(times(len(let)), [0, 0.18, 0.9, len(let) / RATE], [0.1, 1, 0.55, 0.02])
    lips = band(luck(seed).normal(size=int(0.012 * RATE)), 900, 4200) * np.hanning(int(0.012 * RATE))
    return mix(4.1, (0, 0.75, faded(drawn, 0.12, 0.25)), (1.42, 0.35, unit(lips)), (1.62, 1.0, faded(let, 0.08, 0.6)))


@sound("breath_ear")
def _() -> tuple[Sound, float]:
    first, second = _breath(1, 0.94), _breath(2, 0.89)
    made = mix(8.2, (0, 1.0, first), (4.0, 1.08, second))
    # So close that the low end of the mouth is felt.
    return faded(made + 0.5 * low(made, 260), 0.03, 0.4), -26.0


@sound("palm_shoulder_1")
def _() -> tuple[Sound, float]:
    return _palm(1.265, 2.2, 31)


@sound("palm_shoulder_2")
def _() -> tuple[Sound, float]:
    return _palm(3.29, 3.95, 32)


def _palm(start: float, end: float, seed: int) -> tuple[Sound, float]:
    cloth = low(raw("palm_a", start, end), 4200)
    grip = band(luck(seed).normal(size=int(0.45 * RATE)), 700, 3600) * np.hanning(int(0.45 * RATE)) * (0.6 + 0.4 * np.sin(times(int(0.45 * RATE)) * 90))
    made = mix(0.9, (0, 1.0, pressed(cloth, 2.2)), (0, 0.55, body(0.3, 95, 62, 26)), (0.13, 0.05, unit(grip)))
    return faded(made, 0.001, 0.25), -21.0


@sound("glass_lean")
def _() -> tuple[Sound, float]:
    thud = raw("pane_a", 0.49, 1.1)
    skin = high(raw("pane_a", 2.4, 5.6), 260)
    pane = body(0.4, 118, 82, 24)
    made = mix(4.6, (0, 0.8, unit(thud)), (0, 0.3, pane), (0.21, 0.6, unit(at_rate(thud, 1.07))), (0.86, 0.9, unit(low(at_rate(thud, 0.72), 1500))),
               (0.86, 0.5, pane), (1.5, 0.3, unit(skin)))
    return faded(made, 0.001, 0.3), -20.0


@sound("till_print")
def _() -> tuple[Sound, float]:
    return faded(high(cleaned(raw("till_a"), 4.2, 4.8), 120)[int(0.58 * RATE):int(4.1 * RATE)], 0.003, 0.5), -21.0


# --- The bicycle bell she has heard ----------------------------------------------------------------------------------


def _strike(pitch: float) -> Sound:
    """One strike of the game's own bell (see make_bell_sounds.py), lower."""
    piece = _decode(AI / "bike_bell_1.ogg")[int(0.255 * RATE):int(1.35 * RATE)]
    return at_rate(faded(piece * np.exp(-times(len(piece)) * 1.6), 0.002, 0.45), pitch)


def _cows_bell(first: float, second: float, throat: float) -> Sound:
    pair = mix(2.6, (0, 0.9, _strike(first)), (0.43, 1.0, _strike(second)))
    # It is not metal that rings: it sags at the end, and a throat stands behind it.
    pair = at_rate(pair, bend([(0, 1.0), (0.43, 1.0), (1.6, 0.965), (2.5, 0.95)]))
    return pair * (1 - throat + throat * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * times(len(pair)))))


@sound("bell_cow_far")
def _() -> tuple[Sound, float]:
    pair = low(high(_cows_bell(0.80, 0.765, 0.25), 300), 2600)
    made = room(even(pair), 2.6, 1500, 0.75, 7, 0.09)
    return faded(made[: int(4.6 * RATE)], 0.002, 1.2), -24.0


@sound("bell_cow_near")
def _() -> tuple[Sound, float]:
    pair = _cows_bell(0.78, 0.735, 0.45)
    breath = _breath(3, 0.62)[int(1.62 * RATE):]
    made = room(even(pair), 1.1, 2600, 0.22, 8, 0.03)
    return faded(mix(3.4, (0, 1.0, made), (0.95, 0.16, even(low(breath, 1500)))), 0.002, 0.6), -17.0


# --- Arman's telephone -----------------------------------------------------------------------------------------------

STEP = 60 / 132 / 2
# Our own tune, in eighths: (note, how many eighths); 0 is a rest. Sixteen eighths a line.
TUNE = [(76, 1), (0, 1), (72, 1), (74, 1), (77, 2), (76, 1), (72, 1), (71, 2), (74, 1), (68, 1), (71, 3), (0, 1),
        (69, 1), (0, 1), (72, 1), (76, 1), (81, 2), (79, 1), (77, 1), (76, 1), (74, 1), (72, 1), (71, 1), (69, 2), (0, 2)]
BASS = [(45, 4), (41, 4), (40, 4), (40, 4), (45, 4), (41, 4), (38, 2), (40, 2), (45, 4)]


def _pitch(note: int) -> float:
    return 440 * 2 ** ((note - 69) / 12)


def _line(notes: list[tuple[int, int]], voice: Callable[[float, float], Sound]) -> Sound:
    out, at = np.zeros(int(32 * STEP * RATE) + 1), 0
    for note, eighths in notes:
        if note:
            played = voice(_pitch(note), eighths * STEP)[: len(out) - int(at * STEP * RATE)]
            out[int(at * STEP * RATE):int(at * STEP * RATE) + len(played)] += played
        at += eighths
    return out


def _bells(hertz: float, seconds: float) -> Sound:
    """The two-operator bell of a cheap ringtone chip."""
    time = times(int(seconds * RATE))
    wave = np.sin(2 * np.pi * hertz * time + 2.6 * np.exp(-time * 9) * np.sin(2 * np.pi * hertz * 3.0 * time))
    wave += 0.35 * np.sign(np.sin(2 * np.pi * hertz * time)) * np.exp(-time * 5)
    return faded(wave * np.exp(-time * 3.2), 0.002, 0.012)


def _pluck(hertz: float, seconds: float) -> Sound:
    time = times(int(seconds * RATE))
    return faded(np.sin(2 * np.pi * hertz * time + 1.5 * np.sin(2 * np.pi * hertz * time)) * np.exp(-time * 6), 0.003, 0.02)


def _ringtone() -> Sound:
    tune, bass = _line(TUNE, _bells), _line(BASS, _pluck)
    third = _line([(note - 12 if note else 0, eighths) for note, eighths in TUNE], _pluck)
    ticks = np.zeros(len(tune))
    for step in range(32):
        at, time = int(step * STEP * RATE), times(int(0.03 * RATE))
        ticks[at:at + len(time)] += luck(step).normal(size=len(time)) * np.exp(-time * (90 if step % 4 == 2 else 260)) * (0.5 if step % 4 == 2 else 0.22)
    # A speaker as big as a button: nothing under 500 Hz, twelve bits, no top.
    made = band(tune + 0.7 * bass + 0.4 * third + 0.6 * ticks, 480, 7000)
    return np.round(pressed(made, 1.8) * 2048) / 2048


@sound("arman_ring_loop")
def _() -> tuple[Sound, float]:
    return _ringtone(), -19.0


@sound("arman_ring_body_loop")
def _() -> tuple[Sound, float]:
    """The same tune, as long and in step with the other file, from inside her."""
    tune = _ringtone()
    walls = np.tile(tune, 3)
    walls = low(walls, 620, 3) + 0.5 * band(walls, 480, 760) + 0.05 * low(walls, 1700)
    # The flesh round it moves with her breath: twice in a turn of the tune, so the loop closes.
    breath = 0.72 + 0.28 * np.sin(2 * np.pi * 2 * np.arange(len(walls)) / len(tune) + 1)
    walls = room(walls * breath, 0.16, 480, 0.5, 9)[len(tune):2 * len(tune)]
    wet = np.concatenate([raw("belly_a", 0.05, 1.75), raw("belly_a", 2.55, 3.9), raw("belly_a", 0.05, 1.75)[::-1] * 0.5, raw("belly_a", 2.5, 5.6)])
    wet = looped(low(wet, 520)[: len(tune) + int(0.3 * RATE)], 0.3)
    return even(walls) + 0.3 * even(np.resize(wet, len(tune))), -25.0


# --- Asel ------------------------------------------------------------------------------------------------------------


@sound("asel_breath_loop")
def _() -> tuple[Sound, float]:
    take = raw("wardrobe_a", 0.2, 8.45)
    return looped(low(high(take, 90), 5200), 0.35), -31.0


@sound("asel_shh")
def _() -> tuple[Sound, float]:
    take = cleaned(raw("shh_a"), 1.75, 2.3)[int(0.28 * RATE):int(1.62 * RATE)]
    return faded(low(take, 7500), 0.06, 0.5), -30.0


def _crawl(take: str, start: float, end: float, weight: float, hertz: float, level: float) -> tuple[Sound, float]:
    """Palms and knees; the weight that stands on them is put back under the loudest beats."""
    made = high(raw(take, start, end), 110)
    beat = np.sqrt(np.maximum(low(made**2, 28), 0))
    under = np.sin(2 * np.pi * hertz * times(len(made))) * beat
    away = np.interp(times(len(made)), [0, len(made) / RATE * 0.55, len(made) / RATE], [1, 0.9, 0.35])
    return faded((pressed(made, 3.0) + weight * unit(under)) * away, 0.002, 0.35), level


SOUNDS["asel_crawl_wood"] = lambda: _crawl("crawl_wood", 1.24, 4.5, 0.25, 88, -20.0)
SOUNDS["asel_crawl_straw"] = lambda: _crawl("crawl_straw", 1.3, 4.6, 0.3, 72, -23.0)
SOUNDS["asel_crawl_stone"] = lambda: _crawl("crawl_stone", 0.5, 4.5, 0.2, 80, -22.0)
SOUNDS["asel_moo_1"] = lambda: (faded(at_rate(raw("moo_a", 0.35, 2.55), 0.93), 0.05, 0.3), -18.0)
SOUNDS["asel_moo_2"] = lambda: (faded(at_rate(raw("moo_a", 3.95, 6.5), 0.9), 0.05, 0.3), -18.0)


@sound("asel_whisper_moo")
def _() -> tuple[Sound, float]:
    moan = raw("whisper_b", 4.2, 5.85)
    first = raw("whisper_b", 2.05, 3.3)
    air = np.concatenate([even(first), np.zeros(int(0.25 * RATE)), 1.25 * even(moan)])
    voiced = np.interp(times(len(air)), [0, 1.2, 1.6, 2.6, len(air) / RATE], [0.06, 0.12, 0.2, 0.75, 0.4])
    return faded(even(whispered(air, 3)) * (1 - 0.6 * voiced) + low(air, 2600) * voiced, 0.02, 0.3), -27.0


@sound("bowl_below")
def _() -> tuple[Sound, float]:
    return faded(room(low(raw("bowl_below", 0.215, 2.6), 3400), 0.9, 900, 0.3, 10), 0.001, 0.6), -21.0


@sound("bowl_concrete")
def _() -> tuple[Sound, float]:
    return faded(raw("bowl_near", 0.32, 4.6), 0.01, 0.5), -21.0


# --- The farm --------------------------------------------------------------------------------------------------------


@sound("coat_breath_loop")
def _() -> tuple[Sound, float]:
    wool = cleaned(raw("coat_a"), 8.1, 8.5, -14)
    creaks = pressed(raw("coat_a", 4.3, 7.9), 1.6)
    chest = low(luck(12).normal(size=int(8.6 * RATE)), 520) * bend([(0, 0.05), (1.5, 0.8), (1.9, 0.5), (3.6, 0.06), (4.3, 0.05), (5.8, 0.9), (6.2, 0.5), (8.0, 0.06), (8.6, 0.05)])
    made = mix(8.6, (0.1, 1.0, even(wool[int(0.6 * RATE):int(3.9 * RATE)])), (4.35, 1.0, even(at_rate(wool[int(0.6 * RATE):int(3.9 * RATE)], 0.93))),
               (4.6, 0.22, even(creaks)), (0, 0.8, even(chest)))
    return looped(low(made, 3800), 0.4), -31.0


SOUNDS["match_strike"] = lambda: (faded(raw("match_a", 0.145, 1.75), 0.001, 0.45), -19.0)
SOUNDS["lantern_light"] = lambda: (faded(mix(3.0, (0, 0.8, pressed(raw("lantern_a", 0.14, 3.1), 1.6)), (1.52, 0.22, _puff())), 0.002, 0.5), -21.0)


def _puff() -> Sound:
    """The wick catches."""
    time = times(int(0.5 * RATE))
    return unit(low(luck(15).normal(size=len(time)), 420) * np.minimum(time / 0.03, 1) * np.exp(-time * 9))


@sound("palm_car_glass")
def _() -> tuple[Sound, float]:
    smack = raw("carglass_a", 0.1375, 0.5)
    rattle = raw("carglass_a", 2.39, 3.5)
    made = mix(1.3, (0, 1.0, unit(smack)), (0, 0.75, crack(33, 3800)), (0, 0.5, body(0.4, 92, 54, 15)), (0.035, 0.3, unit(rattle)))
    return faded(pressed(made, 1.7), 0.0005, 0.4), -14.0


@sound("sack_eyes")
def _() -> tuple[Sound, float]:
    first, second = raw("eyes_a", 0.44, 0.95), raw("eyes_a", 2.68, 3.2)
    return faded(high(mix(1.2, (0, 0.8, unit(second)), (0.34, 1.0, unit(first))), 200), 0.002, 0.25), -30.0


SOUNDS["tarp_move"] = lambda: (faded(raw("tarp_a", 0.0, 4.7), 0.03, 0.5), -23.0)
SOUNDS["lid_push_1"] = lambda: (faded(raw("lid_a", 0.12, 1.0), 0.003, 0.3), -19.0)
SOUNDS["lid_push_2"] = lambda: (faded(raw("lid_a", 2.55, 3.5), 0.003, 0.3), -17.0)


@sound("cradle_loop")
def _() -> tuple[Sound, float]:
    """Two swings there and back, each with the creak of its side."""
    swings = [raw("cradle_a", start, start + 1.0) for start in (1.52, 2.8, 4.75, 4.0)]
    made = mix(6.4, *[(index * 1.6, 1.0, faded(even(swing), 0.01, 0.3)) for index, swing in enumerate(swings)],
               *[(index * 1.6 + 0.78, 0.16, body(0.25, 105, 74, 30)) for index in range(4)])
    return made, -26.0


SOUNDS["toy_cow_roll"] = lambda: (faded(high(raw("toy_b", 0.08, 5.8), 110), 0.03, 0.4), -23.0)
SOUNDS["mannequin_turn_1"] = lambda: (faded(low(raw("mannequin_a", 1.66, 3.5), 4200), 0.004, 0.25), -23.0)
SOUNDS["mannequin_turn_2"] = lambda: (faded(low(at_rate(raw("mannequin_a", 0.25, 1.7), 0.86), 3400), 0.1, 0.5), -25.0)


@sound("payphone_ring_loop")
def _() -> tuple[Sound, float]:
    """One long ring and the pause after it."""
    ringing = raw("payphone_a", 0.06, 0.74)
    longer = np.concatenate([ringing[: int(0.62 * RATE)], np.zeros(int(0.42 * RATE))])
    second = faded(raw("payphone_a", 0.16, 3.2), 0.08, 0.6)
    longer[int(0.54 * RATE):int(0.62 * RATE)] *= np.linspace(1, 0, int(0.62 * RATE) - int(0.54 * RATE))
    # The brass, not the hiss over it: from a few steps away only what is under 5 kHz is left.
    return faded(low(mix(4.0, (0, 1.0, longer), (0.54, 1.0, second)), 3200), 0.002, 0.3), -17.0


def _receiver(sound: Sound, seed: int) -> Sound:
    """What an old earpiece leaves of it, and the hiss of the line."""
    line = band(luck(seed).normal(size=len(sound)), 500, 2600)
    return band(pressed(sound, 2.4), 380, 2900, 3) + 0.02 * line


@sound("payphone_breath")
def _() -> tuple[Sound, float]:
    lifted = unit(band(luck(16).normal(size=int(0.05 * RATE)) * np.exp(-times(int(0.05 * RATE)) * 120), 500, 3000))
    made = mix(7.4, (0.7, 0.8, unit(_breath(4, 1.0))), (4.2, 1.0, unit(_breath(5, 0.95)[: int(3.2 * RATE)])))
    return faded(_receiver(made, 17) + 0.5 * mix(7.4, (0.0, 1.0, lifted), (0.06, 0.5, lifted)), 0.001, 0.3), -25.0


@sound("payphone_bell")
def _() -> tuple[Sound, float]:
    """Your own bell, out of the receiver: two strikes, as it was rung."""
    return faded(_receiver(mix(1.9, (0.05, 1.0, _strike(1.0)), (0.48, 1.0, _strike(1.0))), 18), 0.002, 0.2), -23.0


# --- Silences that are wrong -----------------------------------------------------------------------------------------


def _air(seconds: float, start: float, end: float, seed: int, slope: float = 0.5) -> Sound:
    """Noise that has no seam: it is made of whole turns of the loop. Two ears."""
    length = int(seconds * RATE)
    hertz = np.fft.rfftfreq(length, 1 / RATE)
    share = np.where((hertz >= start) & (hertz <= end), (np.maximum(hertz, 1) / start) ** -slope, 0)
    share *= np.clip((hertz - start) / (0.25 * start), 0, 1) * np.clip((end - hertz) / (0.25 * end), 0, 1)
    dice = luck(seed)
    both, own = dice.random(len(hertz)), dice.random((2, len(hertz)))
    ears = [np.fft.irfft(share * (np.exp(2j * np.pi * both) + 0.6 * np.exp(2j * np.pi * one)), length) for one in own]
    return even(np.array(ears))


def _round(seconds: float, turns: int, lowest: float, phase: float) -> Sound:
    """Swells `turns` times in a loop, between `lowest` and 1."""
    return lowest + (1 - lowest) * (0.5 + 0.5 * np.sin(2 * np.pi * turns * times(int(seconds * RATE)) / seconds + phase))


@sound("silence_pressure_loop")
def _() -> tuple[Sound, float]:
    seconds = 24.0
    made = _air(seconds, 38, 95, 51) * _round(seconds, 3, 0.45, 0) + 0.3 * _air(seconds, 110, 300, 52) * _round(seconds, 5, 0.3, 2)
    return made + 0.02 * _air(seconds, 2500, 7000, 53), -38.0


@sound("silence_iron_loop")
def _() -> tuple[Sound, float]:
    """Now and then, a long way off, something big and iron gives a little."""
    seconds = 28.0
    length, dice = int(seconds * RATE), luck(61)
    far = np.zeros((2, length))
    for when, pitch, lasts, side in ((3.0, 92, 4.2, 0.3), (11.5, 71, 5.4, 0.72), (20.2, 118, 3.4, 0.5)):
        time = times(int(lasts * RATE))
        swell = np.sin(np.pi * np.clip(time / lasts, 0, 1)) ** 1.6
        bent = np.cumsum(pitch * (1 + 0.05 * np.sin(2 * np.pi * time / lasts * 0.8 + pitch))) / RATE
        groan = sum(loud * np.sin(2 * np.pi * part * bent + part) * (1 + 0.5 * np.sin(2 * np.pi * dice.uniform(3, 7) * time))
                    for part, loud in ((1, 1.0), (2.41, 0.6), (3.87, 0.42), (5.3, 0.25), (7.9, 0.12)))
        groan = room(low(groan * swell, 1100), 3.2, 700, 1.2, 62)
        at = (int(when * RATE) + np.arange(len(groan))) % length
        for ear, share in ((0, 1 - side), (1, side)):
            np.add.at(far[ear], at, groan * share)
    return even(far) + 0.55 * _air(seconds, 45, 180, 63) * _round(seconds, 2, 0.6, 1), -37.0


@sound("silence_blood_loop")
def _() -> tuple[Sound, float]:
    """Your own ears: 62 beats a minute, two soft pushes in each, never quite the same."""
    beats, dice = 25, luck(71)
    seconds = beats * 60 / 62
    push = np.zeros(int(seconds * RATE))
    for beat in range(beats):
        for after, loud, wide in ((0.0, 1.0, 0.16), (0.29, 0.55, 0.2)):
            shape = np.hanning(int(wide * 2 * RATE)) ** 1.5 * loud * dice.uniform(0.8, 1.05)
            at = (int((beat * 60 / 62 + 0.1 + after + dice.uniform(-0.012, 0.012)) * RATE) + np.arange(len(shape))) % len(push)
            np.add.at(push, at, shape)
    made = _air(seconds, 60, 360, 72, 0.8) * (0.12 + push)
    return made + 0.035 * _air(seconds, 3000, 8000, 73, 0.2) * (0.6 + 0.4 * push), -36.0


@sound("hush_crickets")
def _() -> tuple[Sound, float]:
    """The night stops by itself: one singer after another breaks off, the last in the middle of its call, then the air sinks."""
    seconds = 4.2
    length = int(seconds * RATE)
    night = _decode(AI / "amb_night_field.ogg", 2)[:, 6 * RATE:6 * RATE + length]
    # As the two beds stand to each other in the game (RiversideAmbience, NightInsects.BED_DB).
    insects = 0.8 * high(_decode(AI / "amb_insects_night.ogg", 2)[:, 5 * RATE:5 * RATE + length], 1400, 4) + high(night, 2300, 4)
    air = night - high(night, 2300, 4)
    steps = uniform_filter1d(bend([(0, 1), (0.55, 1), (0.56, 0.62), (0.95, 0.62), (0.96, 0.4), (1.3, 0.4), (1.31, 0.16), (1.75, 0.16), (1.76, 0.03),
                                   (2.6, 0.0), (seconds + 0.1, 0.0)])[:length], int(0.03 * RATE))
    sinks = bend([(0, 1), (0.8, 1), (2.4, 0.3), (3.6, 0.03), (seconds + 0.1, 0.0)])[:length]
    made = insects * steps + air * sinks
    for file, first, last, loud, ear in (("cricket_1", 0.0, 1.23, 0.16, 0.25), ("cricket_2", 0.4, 1.72, 0.12, 0.8), ("cricket_1", 1.68, 2.36, 0.2, 0.6)):
        song = _decode(AI / f"{file}.ogg")
        song = np.tile(at_rate(song, 0.97 if first > 1 else 1.03), 2)[: int((last - first) * RATE)] * loud
        song = faded(song, 0.002, 0.006)
        at = int(first * RATE)
        made[:, at:at + len(song)] += song * np.array([[1 - ear], [ear]])
    return faded(made, 0.003, 0.3), -22.0


# --- Writing ---------------------------------------------------------------------------------------------------------


def write(made: Sound, target: Path) -> None:
    frames = np.atleast_2d(made).T.astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(frames.shape[1]), "-i", "-", "-map_metadata", "-1",
                    "-c:a", "libvorbis", "-q:a", "6", str(target)], input=frames.tobytes(), check=True)


# --- The ambushes (docs/SCARES.md, section 8) ------------------------------------------------------------------------------


@sound("hit_vet")
def _() -> tuple[Sound, float]:
    voice = mix(1.0, (0, 1.0, even(raw("vet_b", 0.06, 1.0))), (0, 0.75, even(at_rate(raw("vet_a", 0.0, 1.2), 0.88))))
    return hit(voice, (72, 0.7), 0.72, body(0.72, 92, 46), 41)


@sound("chain_jerk")
def _() -> tuple[Sound, float]:
    return faded(raw("chain_a", 0.76, 1.14), 0.002, 0.15), -25.0


@sound("chain_drag")
def _() -> tuple[Sound, float]:
    return faded(room(raw("chain_a", 1.33, 2.3), 0.5, 2600, 0.12, 42), 0.002, 0.25), -18.0


@sound("roof_run")
def _() -> tuple[Sound, float]:
    step = raw("roof_a", 2.5, 3.1)
    made = mix(2.2, *[(0.05 + i * 0.27 + 0.02 * (i % 2), 1.0 - 0.17 * i, unit(low(at_rate(step, 0.9 + 0.06 * (i % 3)), 2600 - 380 * i))) for i in range(5)])
    return faded(made, 0.001, 0.4), -21.0


@sound("tag_falls")
def _() -> tuple[Sound, float]:
    """A tin tag on concrete: it rings, hops and lies still."""
    def ring(seconds: float, seed: int) -> Sound:
        time = times(int(seconds * RATE))
        tones = [(2310, 1.0, 9), (3720, 0.8, 13), (5480, 0.55, 18), (7930, 0.3, 30)]
        return unit(sum(loud * np.sin(2 * np.pi * hertz * time * (1 + 0.004 * seed)) * np.exp(-time * fall) for hertz, loud, fall in tones)) + 0.3 * mix(seconds, (0, 1, crack(seed, 9000)))
    hops = [(0.0, 1.0), (0.24, 0.6), (0.4, 0.42), (0.51, 0.3), (0.585, 0.22), (0.64, 0.17), (0.68, 0.13), (0.71, 0.1)]
    made = mix(1.5, *[(when, loud, ring(0.5, i + 1)) for i, (when, loud) in enumerate(hops)])
    return faded(room(made, 0.8, 3200, 0.16, 43), 0.0005, 0.4), -26.0


@sound("locker_1")
def _() -> tuple[Sound, float]:
    return faded(room(raw("locker_a", 2.34, 3.3), 0.7, 1800, 0.12, 44), 0.001, 0.4), -17.0


@sound("locker_2")
def _() -> tuple[Sound, float]:
    return faded(room(at_rate(raw("locker_a", 2.34, 3.3), 1.12), 0.7, 1800, 0.12, 45), 0.001, 0.4), -17.0


@sound("locker_rattle")
def _() -> tuple[Sound, float]:
    jerk = unit(raw("rattle_a", 2.07, 2.5))
    return faded(mix(1.0, (0, 1.0, jerk), (0.19, 0.8, at_rate(jerk, 1.1)), (0.47, 1.0, at_rate(jerk, 0.94))), 0.001, 0.2), -18.0


@sound("hit_grin")
def _() -> tuple[Sound, float]:
    teeth, air = unit(raw("grin_a", 0.56, 0.72)), even(raw("grin_a", 0.92, 1.7))
    made = mix(0.85, (0, 1.0, teeth), (0, 0.9, crack(46)), (0, 0.75, body(0.5, 74, 40)), (0.03, 1.3, air))
    return faded(pressed(faded(made, 0.0006, 0.06), 1.5), 0.0004, 0.1), HIT - 2.0


@sound("hit_glass")
def _() -> tuple[Sound, float]:
    voice = low(raw("bride_a", 0.28, 1.3), 3800)
    palms = unit(_decode(OUT / "palm_car_glass.ogg"))[: int(0.35 * RATE)]
    made, level = hit(voice, (88, 0.55), 0.68, body(0.68, 120, 70), 47, 1.0, 0.45)
    return mix(len(made) / RATE, (0, 1.0, unit(made)), (0, 0.9, palms), (0.035, 0.7, at_rate(palms, 1.08))), level


@sound("mirror_crack")
def _() -> tuple[Sound, float]:
    return faded(mix(1.9, (0, 1.0, unit(raw("crack_a", 0.99, 1.24))), (0.09, 0.6, unit(raw("crack_a", 1.26, 2.0))), (0.8, 0.2, unit(raw("crack_a", 2.78, 3.6)))), 0.0005, 0.3), -18.0


@sound("nail_taps")
def _() -> tuple[Sound, float]:
    return faded(raw("nails_a", 0.91, 2.35), 0.001, 0.2), -22.0


@sound("hit_ankle")
def _() -> tuple[Sound, float]:
    clap, fall = unit(raw("ankle_a", 0.69, 0.95)), unit(low(at_rate(raw("ankle_a", 1.24, 1.5), 0.55), 900))
    made = mix(0.9, (0, 1.0, clap), (0, 0.8, crack(48)), (0, 0.7, body(0.4, 110, 58)), (0.17, 1.0, fall), (0.17, 0.9, body(0.5, 74, 44)))
    return faded(pressed(made, 1.6), 0.0005, 0.25), HIT - 1.0


@sound("nails_scrape")
def _() -> tuple[Sound, float]:
    rub = high(cleaned(raw("scrape_a", 0.0, 4.7), 0.0, 0.1), 180)[int(0.7 * RATE):int(2.7 * RATE)]
    ticks = mix(2.0, *[(0.08 + i * 0.21 + 0.03 * (i % 3), 0.5 + 0.15 * (i % 2), crack(60 + i, 3600)) for i in range(9)])
    return faded(mix(2.0, (0, 1.0, unit(rub)), (0, 0.5, ticks)), 0.05, 0.5), -25.0


@sound("run_steps_loop")
def _() -> tuple[Sound, float]:
    """Two turns of his run: four steps, as even as a machine (struck_clips.RUN_SECONDS)."""
    made = np.zeros(int(0.88 * RATE))
    for i, start in enumerate((1.34, 1.6, 2.1, 3.1)):
        step = mix(0.22, (0, 1.0, unit(raw("run_a", start, start + 0.2))), (0.012, 0.9, body(0.16, 96, 52, 30)))
        at = int((i * 0.22) * RATE)
        made[at:at + len(step)] += unit(faded(step, 0.001, 0.05))[: len(made) - at]
    return made, -19.0


@sound("hit_nobody")
def _() -> tuple[Sound, float]:
    """A scream with no voice in it: a mouth that only takes in air."""
    air = whispered(raw("vet_a", 0.0, 1.3), 49)
    rip = unit(high(raw("torn_a", 1.9, 2.5), 900))
    made = mix(0.95, (0, 1.0, even(air)), (0, 0.5, even(at_rate(air, 0.5))))
    made, level = hit(made, (38, 0.6), 0.74, body(0.74, 70, 34), 50, 1.0, 0.7)
    return mix(len(made) / RATE, (0, 1.0, unit(made)), (0, 0.5, rip)), level


@sound("rack_creak")
def _() -> tuple[Sound, float]:
    return faded(mix(0.9, (0, 1.0, unit(low(at_rate(raw("rack_a", 2.44, 3.1), 0.8), 3000))), (0, 0.4, body(0.3, 80, 50, 20))), 0.002, 0.3), -24.0


@sound("gasp_ear")
def _() -> tuple[Sound, float]:
    air = raw("grin_a", 0.93, 1.9)
    made = mix(0.9, (0, 1.0, even(at_rate(air, 1.15))), (0, 0.4, even(at_rate(air, 0.6))), (0, 0.3, unit(body(0.5, 66, 42))))
    return faded(pressed(made, 1.3), 0.004, 0.18), HIT - 3.5


def as_heard(made: Sound) -> Sound:
    """One channel at the rate the loudness is measured with."""
    return resample_poly(np.atleast_2d(made).mean(axis=0), 160, 147)


def levelled(made: Sound, level: float) -> Sound:
    """Its loudest 400 ms come to `level`; what stands out over the ceiling is held back, not the whole sound turned down."""
    for _round_number in range(6):
        if not np.isnan(level):
            made = made * 10 ** ((level - momentary_max(as_heard(made))) / 20)
        made = limited(made, CEILING_DB)
    return made


def main(arguments: list[str]) -> None:
    global RAW
    if not arguments:
        sys.exit(__doc__)
    RAW = Path(arguments[0])
    OUT.mkdir(parents=True, exist_ok=True)
    for name in arguments[1:] or SOUNDS:
        made, level = SOUNDS[name]()
        made = levelled(made, level)
        write(made, OUT / f"{name}.ogg")
        print(f"{name}: {np.atleast_2d(made).shape[1] / RATE:.2f} s, {momentary_max(as_heard(made)):.1f} LUFS(M)", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
