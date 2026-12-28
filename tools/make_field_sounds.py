"""The sounds of the hunt in the field (game/story/field): her claws, her breath over their heads, the whistle from the farm.

Her voice, the wet things and the corn come from the ElevenLabs sound-effects API; the blows, the drone, the heart, the
falling earth and the far whistle are made here.

Usage (needs ffmpeg; `generate` needs ELEVENLABS_API_KEY):
    python tools/make_field_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_field_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_field_sounds.py cut RAW_DIR          free: trims, levels and writes assets/audio/sfx/field/*.ogg
    python tools/make_field_sounds.py synth                free: everything that is made here

After it: the numbers of takes in FieldSfx.SETS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

import make_cow_voice
from make_cow_voice import RATE, Take, _ffmpeg, _lufs_padded, _write, cut, generate

ROOT = Path(__file__).resolve().parent.parent
FIELD = ROOT / "assets/audio/sfx/field"
WHISTLE = ROOT / "assets/audio/sfx/whistle.wav"
PEAK = 10 ** (-1.2 / 20.0)
ONLY = "No voice, no music, no insects."

TAKES = [
    Take("breath_in", 7, 0.7, "Extremely close, dry, no echo: a gigantic animal standing right above the listener slowly draws air in through "
         "huge wet nostrils, two separate long inhales with silence between them, wet rattle, mucus, a faint whistle in the "
         "bone. Intimate, terrifying. No growl, no music.", "breath_in", 1, 2, -17, 0.9, 2.6, 0.35),
    Take("breath_out", 8, 0.7, "Extremely close, dry, no echo: a gigantic sick animal breathes out hot air onto the listener's face, two "
         "separate very long slow exhales with silence between them, deep, wet, trembling, with a low rattle in a huge chest. "
         "Intimate, terrifying. No growl, no music.", "breath_out", 1, 2, -16, 1.0, 3.2, 0.35),
    Take("joint", 7, 0.7, "Close, dry: the giant joints of something enormous bend under its weight: four separate slow creaks of bone and "
         f"wet tendon, like thick rope and old wood twisting, silence between them. {ONLY}", "joint", 1, 3, -22, 0.4, 1.8, 0.25),
    Take("stalks", 8, 0.75, "Close, dry: a heavy foot comes down in a dry corn field: five separate short crunches of thick dry corn stalks "
         f"snapping and leaves tearing, silence between them. {ONLY}", "stalks", 1, 4, -19, 0.25, 1.1, 0.2),
    Take("pull", 5, 0.75, "Close: something huge and pointed is slowly pulled out of deep wet earth: suction, a long slimy tearing slurp, "
         f"strings of slime, then clods of soil falling. {ONLY}", "pull", 1, 1, -18, 1.4, 4.0, 9),
    Take("throat", 7, 0.7, "Extremely close above the listener: the throat of a gigantic animal clicks and gurgles very quietly, listening, "
         "two separate low wet croaks like slow knocking in a hollow pipe, silence between them. No roar, no music.",
         "throat", 1, 2, -21, 0.8, 2.8, 0.4),
    Take("burst", 5, 0.75, "At night a colossal animal explodes out of a dry corn field right behind the listener: hundreds of stalks torn and "
         "snapping at once, soil bursting, a violent rush of air, thundering weight. Extremely loud, close, no voice, no music.",
         "burst", 1, 1, -12, 2.0, 4.5, 9),
    Take("limb", 6, 0.7, "Something as long and heavy as a tree trunk sweeps through the air close over the listener's head, three separate deep "
         f"slow whooshes with silence between them. {ONLY}", "limb", 1, 2, -19, 0.4, 1.6, 0.25),
    Take("flies_loop", 8, 0.6, "Close, dry, continuous: a small cloud of fat flies buzzes round rotten meat, uneven, near and far, steady all the "
         "way through. No other sound, no music.", "flies_loop", 1, 1, -26, 6, 8, 9),
]

rng = np.random.default_rng(20261228)


def seconds(length: float) -> np.ndarray:
    return np.arange(int(length * RATE)) / RATE


def band(sound: np.ndarray, low: float | None, high: float | None, order: int = 2) -> np.ndarray:
    if low and high:
        return sosfilt(butter(order, [low, high], "band", fs=RATE, output="sos"), sound)
    return sosfilt(butter(order, low or high, "high" if low else "low", fs=RATE, output="sos"), sound)


def noise(length: float) -> np.ndarray:
    return rng.standard_normal(int(length * RATE))


def norm(sound: np.ndarray) -> np.ndarray:
    return sound / max(float(np.abs(sound).max()), 1e-9)


def body(length: float, start: float, end: float, fall: float, click: float = 0.004) -> np.ndarray:
    """A blow on the ground: a sine that sinks from `start` to `end` hertz and dies in `fall` seconds."""
    t = seconds(length)
    pitch = end + (start - end) * np.exp(-t * 16.0)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / fall) * (1 - np.exp(-t / click))


def grains(length: float, how_many: int, low: float, high: float, late: float) -> np.ndarray:
    """Many small dry things that break or fall, most of them at once, some up to `late` seconds later."""
    out = np.zeros(int(length * RATE))
    for _ in range(how_many):
        at = int(min(rng.exponential(late * 0.35), length - 0.05) * RATE)
        size = int(rng.uniform(0.002, 0.018) * RATE)
        bit = rng.standard_normal(size) * np.exp(-np.linspace(0, 6, size)) * rng.uniform(0.15, 1.0) ** 2
        out[at:at + size] += bit[: len(out) - at]
    return band(out, low, high)


def drive(sound: np.ndarray, amount: float) -> np.ndarray:
    return np.tanh(norm(sound) * amount) / np.tanh(amount)


def save(name: str, sound: np.ndarray, lufs: float, fade: float = 0.05) -> None:
    piece = norm(sound).astype(np.float32) * 0.5
    end = min(int(fade * RATE), len(piece) // 3)
    piece[-end:] *= np.linspace(1, 0, end) ** 2
    target = FIELD / f"{name}.ogg"
    _write(piece, target)
    gain = 10 ** ((lufs - _lufs_padded(piece, target)) / 20)
    piece = piece * gain
    over = np.abs(piece) > 0.5
    piece = np.where(over, np.sign(piece) * (0.5 + (PEAK - 0.5) * np.tanh((np.abs(piece) - 0.5) / (PEAK - 0.5))), piece)
    _write(piece.astype(np.float32), target)
    print(name, round(len(piece) / RATE, 2), "s, gain", round(20 * np.log10(gain), 1), "dB")


def load(path: Path) -> np.ndarray:
    return np.frombuffer(_ffmpeg(["-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]), np.float32).astype(float)


def looped(sound: np.ndarray, cross: float) -> np.ndarray:
    """The end runs over into the start."""
    n = int(cross * RATE)
    ramp = np.sin(np.linspace(0, np.pi / 2, n))
    out = sound[:-n].copy()
    out[:n] = sound[:n] * ramp + sound[-n:] * ramp[::-1]
    return out


def synth() -> None:
    FIELD.mkdir(parents=True, exist_ok=True)
    # A claw as heavy as a car, set down near by: low body, the skin of the ground, stalks under it.
    for take in range(4):
        low = body(0.95, rng.uniform(88, 104), rng.uniform(33, 39), 0.17)
        second = np.roll(body(0.95, 60, 30, 0.12), int(0.055 * RATE)) * 0.35
        slap = band(noise(0.95), 120, 700) * np.exp(-seconds(0.95) / 0.03) * 0.5
        dry = norm(grains(0.95, 70, 1800, 5200, 0.25)) * 0.2
        save(f"claw_near_{take + 1}", drive(low + second + slap * 0.6, 2.2) + dry, -13.0, 0.2)
    # The same far off: only the ground brings it.
    for take in range(3):
        low = body(1.3, rng.uniform(70, 80), rng.uniform(36, 42), 0.2, 0.012)
        air = band(noise(1.3), 60, 230) * np.exp(-seconds(1.3) / 0.14) * 0.4
        far = band(low + air, None, 240, 3)
        echo = np.concatenate([np.zeros(int(0.21 * RATE)), far])[: len(far)] * 0.25
        save(f"claw_far_{take + 1}", far + echo, -19.0, 0.4)
    # The blow of the warning and of the chase: all her weight behind it, the ground opened.
    for take in range(2):
        low = body(1.8, 120, 28, 0.34, 0.002) + np.roll(body(1.8, 70, 25, 0.3), int(0.03 * RATE)) * 0.6
        crack = band(noise(1.8), 300, 2600) * np.exp(-seconds(1.8) / 0.045)
        save(f"stab_{take + 1}", drive(low * 1.2 + norm(crack) * 0.7, 3.2) + norm(grains(1.8, 160, 900, 4200, 0.8)) * 0.16, -10.5, 0.5)
    # Clods and crumbs that come down after it.
    for take in range(2):
        rain = norm(grains(2.2, 420, 500, 3800, 1.9)) + norm(grains(2.2, 40, 120, 500, 1.6)) * 0.8
        save(f"earth_{take + 1}", rain * np.clip(seconds(2.2) / 0.25, 0, 1), -21.0, 0.6)
    # The ground cracks where a claw will come down.
    for take in range(2):
        snap = norm(grains(0.8, 60, 700, 5200, 0.5)) + body(0.8, 58, 40, 0.2, 0.02) * 0.9
        save(f"crack_{take + 1}", snap, -15.0, 0.2)
    # A stalk against the handlebar.
    for take in range(4):
        t = seconds(0.16)
        hit = band(noise(0.16), rng.uniform(900, 1400), rng.uniform(4200, 6500)) * np.exp(-t / rng.uniform(0.012, 0.028))
        knock = np.sin(2 * np.pi * rng.uniform(240, 330) * t) * np.exp(-t / 0.014) * 0.35
        save(f"slap_{take + 1}", norm(hit) * 0.8 + knock, -24.0, 0.04)
    # A thick drop on leather, on steel, on earth.
    for take in range(3):
        t = seconds(0.3)
        pitch = rng.uniform(520, 820)
        drop = np.sin(2 * np.pi * pitch * (t + 2.2 * t * t)) * np.exp(-t / 0.028) * (1 - np.exp(-t / 0.002))
        pat = band(noise(0.3), 700, 3000) * np.exp(-t / 0.008) * 0.6
        save(f"drip_{take + 1}", drop + pat, -25.0, 0.1)
    # Under her: too low to be called a sound. Two notes that beat against each other.
    t = seconds(12.0)
    hum = np.sin(2 * np.pi * 34.0 * t) + 0.8 * np.sin(2 * np.pi * 35.25 * t) + 0.3 * np.sin(2 * np.pi * 51.5 * t + np.sin(2 * np.pi * 0.25 * t))
    air = band(noise(12.0), 40, 110) * 0.12
    save("under_loop", looped(hum + air, 1.5), -21.0, 0.0002)
    # One's own heart with the breath held: slower than fear, much nearer.
    t = seconds(0.75)
    first = body(0.75, 66, 38, 0.075, 0.006)
    second = np.roll(body(0.75, 54, 34, 0.06, 0.006), int(0.26 * RATE)) * 0.72
    save("heart_1", band(first + second, None, 160), -17.0, 0.1)
    # The farmer's own tune, carried over half a kilometre of open field.
    dry = load(WHISTLE)
    dry = np.concatenate([dry, np.zeros(int(3.2 * RATE))])
    t = np.arange(len(dry)) / RATE
    wind = 0.72 + 0.2 * np.sin(2 * np.pi * 0.53 * t + 0.6) + 0.08 * np.sin(2 * np.pi * 1.9 * t)
    tail = rng.standard_normal(int(2.8 * RATE)) * np.exp(-np.arange(int(2.8 * RATE)) / RATE / 0.62)
    tail[: int(0.045 * RATE)] = 0.0
    wet = fftconvolve(dry, norm(tail))[: len(dry)]
    far = band(norm(dry) * 0.42 + norm(wet) * 0.8, 380, 1850, 2) * wind
    save("whistle_far_1", far, -20.0, 0.9)
    save("whistle_far_2", band(far, None, 1250, 2), -23.0, 0.9)


def loop_flies(raw: Path) -> None:
    sound = load(raw / "flies_loop.mp3")
    save("flies_loop", looped(sound[int(0.3 * RATE): int(7.6 * RATE)], 1.0), -26.0, 0.0002)


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        total = sum(take.seconds for take in TAKES)
        print(f"{len(TAKES)} takes, {total} s, about {total * 10} credits")
    elif arguments == ["synth"]:
        synth()
    elif len(arguments) == 2 and arguments[0] == "generate":
        with ThreadPoolExecutor(3) as pool:
            list(pool.map(lambda one: generate(Path(arguments[1]), [one]), TAKES))
    elif len(arguments) == 2 and arguments[0] == "cut":
        FIELD.mkdir(parents=True, exist_ok=True)
        make_cow_voice.OUT = FIELD
        make_cow_voice.PEAK = 10 ** (-2.0 / 20.0)
        cut(Path(arguments[1]), [take for take in TAKES if not take.name.endswith("_loop")])
        loop_flies(Path(arguments[1]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
