"""Generate and cut the sounds of a body in the world (boards that creak under a step, a jacket caught on a fence) with the
ElevenLabs sound-effects API. The same three steps as tools/make_world_sounds.py; the files go beside its files.

    python tools/make_body_sounds.py cost | generate RAW_DIR | cut RAW_DIR

The creaks lie under a rumble that the common cutter takes for sound, so the pieces are named here by their seconds, played
slower (a heavier board, a tighter cloth), cleaned below LOW_HZ and levelled.

After `cut`: the numbers of takes in WorldSfx.SETS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

import sys
import wave
from pathlib import Path

import make_world_sounds
import numpy as np
from make_audio_pass import RATE, load
from make_world_sounds import QUIET, WORLD, take
from scipy.signal import butter, resample, sosfilt

TAKES = [
    take("board_creak", 9, "Close dry recording in a silent old wooden house: one loose floorboard creaks and groans under the slow weight "
         f"of a careful footstep, five separate times {QUIET} Only the dry wooden groan, no knock.", 3, 0.35, 0.95, 0.2),
    take("jacket_catch", 4, "Close dry recording: a nylon jacket suddenly catches on a piece of wire, one short sharp tug of tight cloth, "
         f"three separate times {QUIET}", 1, 0.08, 0.4),
    take("jacket_stretch", 5, "Close dry recording: a nylon jacket caught on a wire is slowly pulled tighter and tighter, the fabric and its "
         f"seams creak and strain, rising in tension, one second long, two separate times {QUIET} It does not tear.", 1, 0.6, 1.2, 0.3),
    take("jacket_tear", 5, "Close dry recording: a strip of a nylon jacket rips off on a wire fence, one fast loud tearing of cloth, three "
         f"separate times {QUIET}", 1, 0.25, 0.7),
]

# File -> take, from, to (seconds), played at this share of its speed, level (dBFS rms of its loudest 0.1 s).
PIECES = {
    "board_creak_1": ("board_creak", 5.48, 6.12, 0.78, -17.0),
    "board_creak_2": ("board_creak", 0.52, 1.06, 0.74, -17.0),
    "board_creak_3": ("board_creak", 6.58, 7.22, 0.82, -17.0),
    "jacket_catch_1": ("jacket_catch", 1.08, 1.42, 0.9, -17.0),
    "jacket_stretch_1": ("jacket_stretch", 3.70, 4.28, 0.66, -21.0),
    "jacket_tear_1": ("jacket_tear", 0.84, 1.28, 0.92, -14.0),
}
LOW_HZ = 90.0
MOST = 0.7


def cut(raw: Path) -> None:
    for name, (source, start, end, speed, level) in PIECES.items():
        sound = load(raw / f"{source}.mp3")
        sound = sound.mean(axis=1) if sound.ndim > 1 else sound
        piece = sosfilt(butter(4, LOW_HZ, "high", fs=RATE, output="sos"), sound)[int(start * RATE):int(end * RATE)]
        piece = resample(piece, int(len(piece) / speed))
        fade_in, fade_out = int(0.008 * RATE), int(0.06 * RATE)
        piece[:fade_in] *= np.linspace(0, 1, fade_in)
        piece[-fade_out:] *= np.linspace(1, 0, fade_out)
        window = int(0.1 * RATE)
        loudest = max(np.sqrt(np.mean(piece[i:i + window] ** 2)) for i in range(0, max(len(piece) - window, 1), window // 4))
        piece *= 10 ** (level / 20) / max(loudest, 1e-9)
        # A tick that would stand out is rounded off, not the whole made quieter.
        piece = MOST * np.tanh(piece / MOST)
        with wave.open(str(WORLD / f"{name}.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes((np.clip(piece, -1, 1) * 32767).astype("<i2").tobytes())
        print(f"{name}.wav {len(piece) / RATE:.2f} s")


if __name__ == "__main__":
    make_world_sounds.TAKES = TAKES
    if len(sys.argv) == 3 and sys.argv[1] == "cut":
        cut(Path(sys.argv[2]))
    else:
        make_world_sounds.main(sys.argv[1:])
