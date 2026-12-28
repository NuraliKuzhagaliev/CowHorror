"""Make the sounds that belong to the light of the game (HisLight, SwingLamp, Moths).

The groan of a board overhead comes from the ElevenLabs sound-effects API (see make_cow_voice.py); the dust, the wire of a
swinging bulb and the moths on the glass are synthesised here: what came back for them was mostly the hiss of a room.

Usage:
    python tools/make_light_sounds.py generate RAW_DIR     spends credits (7 s); takes already in RAW_DIR are kept
    python tools/make_light_sounds.py cut RAW_DIR          free: cuts the groans at the places below, levels and writes them
    python tools/make_light_sounds.py synth                free: writes the others

Everything goes to assets/audio/sfx/ai/*.ogg. After it: the sets in AiSfx.SETS, a row per file in assets/audio/SOURCES.csv.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

from make_cow_voice import OUT, PEAK, RATE, Take, _ffmpeg, _lufs_padded, _write, generate

GROANS = Take("board_groan", 7, 0.75, "In an old wooden house somebody very heavy steps slowly on the floor above: three separate long low "
              "groans of a thick floor board giving under the weight, with silence between them, heard from the room below. Deep, dull, "
              "close to the ceiling, dry recording. No footsteps, no voices, no music.", "board_groan", 1, 3, -18, 0.5, 1.8, 0.35)
# Read off the loudness of the take (seconds): it came back as one restless board.
GROANS_AT = [(0.62, 1.35), (3.12, 4.35), (5.45, 6.15)]


def _level(piece: np.ndarray, target: Path, lufs: float) -> None:
    """Level by the loudest 400 ms; what would go over the ceiling is rounded off."""
    _write(piece.astype(np.float32), target)
    loud = piece * 10 ** ((lufs - _lufs_padded(piece.astype(np.float32), target)) / 20)
    over = np.abs(loud) > 0.5
    loud[over] = np.sign(loud[over]) * (0.5 + (PEAK - 0.5) * np.tanh((np.abs(loud[over]) - 0.5) / (PEAK - 0.5)))
    _write(loud.astype(np.float32), target)
    print(f"{target.name}: {len(loud) / RATE:.2f} s, peak {20 * np.log10(np.abs(loud).max()):.1f} dB")


def _faded(piece: np.ndarray, fade_in: float, fade_out: float) -> np.ndarray:
    a, b = int(fade_in * RATE), int(fade_out * RATE)
    piece = piece.copy()
    piece[:a] *= np.linspace(0, 1, a)
    piece[-b:] *= np.linspace(1, 0, b) ** 2
    return piece


def cut(raw: Path) -> None:
    data = _ffmpeg(["-i", str(raw / "board_groan.mp3"), "-ac", "1", "-ar", str(RATE), "-af", "highpass=f=45,lowpass=f=5200", "-f", "f32le", "-"])
    sound = np.frombuffer(data, np.float32).copy()
    for number, (start, end) in enumerate(GROANS_AT):
        piece = _faded(sound[int(start * RATE):int(end * RATE)], 0.03, 0.3)
        # The room above it: the weight itself, a low push under the groan.
        time = np.arange(len(piece)) / RATE
        piece += 0.5 * np.abs(piece).max() * np.sin(2 * np.pi * (52 - 14 * time) * time) * np.exp(-time * 7.0) * np.minimum(time / 0.02, 1.0)
        _level(piece, OUT / f"board_groan_{number + 1}.ogg", GROANS.lufs)


def _ring(length: int, at: int, pitch: float, fades: float) -> np.ndarray:
    out = np.zeros(length)
    time = np.arange(length - at) / RATE
    out[at:] = np.sin(2 * np.pi * pitch * time) * np.exp(-time / fades)
    return out


def _duller(sound: np.ndarray, hertz: float) -> np.ndarray:
    """What is above this pitch goes, 12 dB an octave."""
    spectrum = np.fft.rfft(sound)
    pitch = np.fft.rfftfreq(len(sound), 1 / RATE)
    return np.fft.irfft(spectrum / (1 + (pitch / hertz) ** 2), len(sound))


def dust(luck: np.random.Generator, seconds: float) -> np.ndarray:
    """Grains that land one by one: thick at first, single ones at the end, under them a breath of fine sand."""
    length = int(seconds * RATE)
    time = np.arange(length) / RATE
    out = np.zeros(length)
    for _ in range(420):
        at = int(min(luck.exponential(0.22), seconds - 0.02) * RATE)
        grain = int(luck.uniform(0.0006, 0.0022) * RATE)
        size = luck.uniform(0.15, 1.0) ** 2.2
        out[at:at + grain] += (luck.normal(size=grain) * np.hanning(grain) * size)[: length - at]
    hiss = np.convolve(luck.normal(size=length), [1, -1.6, 0.9], "same") * np.exp(-time * 5.5) * np.minimum(time / 0.05, 1.0)
    out += 0.05 * hiss
    # Wood under it answers a little lower.
    out += 0.35 * np.convolve(out, np.exp(-np.arange(220) / 40.0) * np.sin(np.arange(220) * 0.12), "same") * 0.2
    return _faded(_duller(out, 3200), 0.004, 0.2)


def wire(luck: np.random.Generator, seconds: float) -> np.ndarray:
    """A hook turning in its eye: it sticks and slips, fast in the middle of the swing, slow at its ends."""
    length = int(seconds * RATE)
    out = np.zeros(length)
    pitch = luck.uniform(1650, 2300)
    at = 0.02
    while at < seconds - 0.12:
        share = at / seconds
        rate = 38 + 85 * np.sin(np.pi * share) ** 1.5
        size = np.sin(np.pi * share) ** 0.8 * luck.uniform(0.5, 1.0)
        start = int(at * RATE)
        for part, loud in ((1.0, 1.0), (1.52, 0.55), (2.74, 0.3)):
            out += size * loud * _ring(length, start, pitch * part * luck.uniform(0.995, 1.005), 0.006 / part)
        at += luck.uniform(0.75, 1.3) / rate
    return _faded(out, 0.01, 0.08)


def moth(luck: np.random.Generator) -> np.ndarray:
    """A soft body against thin glass, once or twice."""
    length = int(0.16 * RATE)
    out = np.zeros(length)
    for knock in range(luck.integers(1, 3)):
        at = int((0.004 + knock * luck.uniform(0.035, 0.07)) * RATE)
        pitch = luck.uniform(1500, 2100)
        for part, loud, fades in ((1.0, 1.0, 0.009), (1.83, 0.5, 0.006), (0.31, 0.7, 0.004)):
            out += loud * (0.7 ** knock) * _ring(length, at, pitch * part, fades)
        flutter = int(0.012 * RATE)
        out[at:at + flutter] += luck.normal(size=flutter) * np.hanning(flutter) * 0.25
    return _faded(_duller(out, 4200), 0.001, 0.04)


def synth() -> None:
    luck = np.random.default_rng(1228)
    for number, seconds in enumerate((0.95, 0.75, 1.1)):
        _level(dust(luck, seconds), OUT / f"dust_sift_{number + 1}.ogg", -24)
    for number, seconds in enumerate((0.42, 0.55, 0.36)):
        _level(wire(luck, seconds), OUT / f"bulb_wire_{number + 1}.ogg", -26)
    for number in range(4):
        _level(moth(luck), OUT / f"moth_tick_{number + 1}.ogg", -26)


def main(arguments: list[str]) -> None:
    if len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), [GROANS])
    elif len(arguments) == 2 and arguments[0] == "cut":
        cut(Path(arguments[1]))
    elif arguments == ["synth"]:
        synth()
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
