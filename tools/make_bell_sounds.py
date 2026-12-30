"""Make the other voices of the bicycle bell (BikeBell) out of the bell the game has already (sfx/ai/bike_bell_1.ogg).

One strike is cut out of that recording, so all of them are the same bell: struck once (two of these are Arman's answer),
struck by somebody out of breath, and touched by somebody who has just been on the ground.

Usage: python tools/make_bell_sounds.py        (free: no service is asked)

Everything goes to assets/audio/sfx/ai/*.ogg. After it: the sets in AiSfx.SETS, a row per file in assets/audio/SOURCES.csv.
"""

from __future__ import annotations

import numpy as np

from make_cow_voice import OUT, RATE, _ffmpeg
from make_light_sounds import _duller, _faded, _level

# The second strike of the recording rings out alone (seconds).
STRIKE_FROM, STRIKE_TO = 0.255, 1.35


def _strike() -> np.ndarray:
    data = _ffmpeg(["-i", str(OUT / "bike_bell_1.ogg"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
    piece = np.frombuffer(data, np.float32)[int(STRIKE_FROM * RATE):int(STRIKE_TO * RATE)].astype(np.float64)
    time = np.arange(len(piece)) / RATE
    # The air of the recording is left behind with the last of the ringing.
    return _faded(piece * np.exp(-time * 1.6), 0.002, 0.45)


def _at_pitch(sound: np.ndarray, pitch: float) -> np.ndarray:
    return np.interp(np.arange(0, len(sound) - 1, pitch), np.arange(len(sound)), sound)


def _together(strike: np.ndarray, blows: list[tuple[float, float, float]]) -> np.ndarray:
    """Blows of (when, how hard, pitch). A thumb on the lever stops the last ringing a little before the next blow."""
    length = int((blows[-1][0] + 1.1) * RATE)
    out = np.zeros(length)
    for when, loud, pitch in blows:
        at = int(when * RATE)
        out[at:] *= 0.45
        blow = _at_pitch(strike, pitch)[: length - at]
        out[at:at + len(blow)] += blow * loud
    return out


def main() -> None:
    strike = _strike()
    _level(strike, OUT / "bell_one_1.ogg", -19)
    _level(_together(strike, [(0.0, 0.85, 1.0), (0.13, 1.0, 1.012), (0.33, 0.55, 0.994)]), OUT / "bell_hurried_1.ogg", -19)
    _level(_together(strike, [(0.0, 1.0, 1.008), (0.11, 0.5, 0.99), (0.24, 0.9, 1.0), (0.45, 0.4, 0.996)]), OUT / "bell_hurried_2.ogg", -19)
    time = np.arange(len(strike)) / RATE
    _level(_faded(_duller(strike, 1500) * np.exp(-time * 5.0), 0.004, 0.3), OUT / "bell_weak_1.ogg", -28)


if __name__ == "__main__":
    main()
