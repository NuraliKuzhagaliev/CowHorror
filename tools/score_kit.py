"""What the music of the game is made with (tools/make_score.py, tools/make_hunt.py): recorded instruments and one large dark room.

Nothing here makes a tone. The instruments are two sample libraries by Versilian Studios, both CC0: VSCO 2 CE and VCSL
(github.com/sgossner), lying side by side in the folder that `use()` is told.
"""

from __future__ import annotations

import os
import re
import subprocess
from functools import lru_cache
from pathlib import Path

# One thread: the buffers of many took more memory than the music.
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")

import numpy as np  # noqa: E402
from scipy.signal import butter, fftconvolve, sosfiltfilt  # noqa: E402

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio/music/score"
# What is heard together stays under this; the encoder adds a little.
CEILING = 10 ** (-2.5 / 20)
# Above this there is nothing: no bright sound in the dark.
TOP = 5200.0

Sound = np.ndarray
_samples = Path()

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

def use(folder: Path) -> None:
    global _samples
    _samples = folder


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


def backwards(sound: Sound) -> Sound:
    return sound[..., ::-1].copy()


@lru_cache(maxsize=None)
def _read(path: Path) -> Sound:
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    sound = np.frombuffer(data, np.float32).reshape(-1, 2).T
    return sound / np.abs(sound).max()


def sample(name: str) -> Sound:
    return _read(_samples / name)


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
    called, octave = re.fullmatch(r"([A-G]#?)(-?\d)", name).groups()
    return (int(octave) + 2) * 12 + NAMES.index(called)


def notes_of(pattern: str) -> dict[int, Sound]:
    folder, file = (_samples / pattern).parent, Path(pattern).name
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


# --- The room ----------------------------------------------------------------------------------------------------------

class Song:
    """A piece of so many seconds in a large dark room: a barn as big as a hangar, wet stone, nothing soft in it. What is laid down goes
    dry to the front and, by its `far`, into the room. One that repeats is a circle: what passes its end is laid over its beginning."""

    def __init__(self, seconds: float, repeats: bool, rings: float = 0.0) -> None:
        self.count, self.repeats = int((seconds + rings) * RATE), repeats
        self.dry, self.wet = np.zeros((2, self.count), np.float32), np.zeros((2, self.count), np.float32)

    def lay(self, at: float, sound: Sound, gain_db: float, far: float = 0.5, side: float = 0.0) -> None:
        sound = sound * 10 ** (gain_db / 20) * np.array([[1 - max(side, 0)], [1 + min(side, 0)]])
        self._add(self.dry, int(at * RATE), sound * (1 - far))
        self._add(self.wet, int(at * RATE), sound * far)

    def _add(self, line: Sound, start: int, sound: Sound) -> None:
        while sound.shape[1] > 0:
            start = start % self.count if self.repeats else start
            part = min(self.count - start, sound.shape[1])
            if part <= 0:
                return
            line[:, start:start + part] += sound[:, :part]
            sound, start = sound[:, part:], start + part

    def finished(self) -> Sound:
        echo, made = _dark_room(), self.dry.copy()
        for side in range(2):
            wet = np.zeros((2, self.count + echo.shape[1] - 1), np.float32)
            wet[side] = fftconvolve(self.wet[side], echo[side].astype(np.float32))
            self._add(made, 0, wet)
        # Two seconds of the circle on either side for the filters: no edge.
        edge = 2 * RATE
        made = np.concatenate([made[:, -edge:], made, made[:, :edge]], axis=1) if self.repeats else np.pad(made, ((0, 0), (edge, edge)))
        return high(low(made, TOP), 28)[:, edge:-edge]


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


def torn(low_note: float, up: float, seconds: float, seed: int) -> Sound:
    """Three violins bowed until they break: a few quarter tones apart, sliding up, and the metal of a bowed cymbal in the same scream."""
    count = int(seconds * RATE)
    way = np.linspace(0, 1, count) ** 1.8 * up
    bows = sum(bowed(VIOLIN, seconds, low_note + shift + way * pull, seed + index) for index, (shift, pull) in enumerate(((0.0, 1.0), (1.4, 0.8), (2.7, 1.25))))
    metal = bent(sample(BOWED_METAL.format(13))[:, int(1.1 * RATE):], -9, -4)
    metal = np.pad(metal, ((0, 0), (0, max(0, count - metal.shape[1]))))[:, :count]
    return driven(high(1.6 * bows + 0.8 * metal, 260), 3.5)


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


def write(path: Path, made: Sound, how: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", *how, str(path)], input=made.T.astype(np.float32).tobytes(), check=True)
