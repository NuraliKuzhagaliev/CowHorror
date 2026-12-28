"""The sounds of the farmer as a man one learns by heart (chapter 2): his breath before a hiding place, his hand on the
wood, his day at the block, with the bucket, at the board and on the bed. ElevenLabs sound-effects API and NumPy.

Usage (see ../make_cow_voice.py; needs ELEVENLABS_API_KEY and ffmpeg):
    python tools/farmer/make_him_sounds.py cost                 free: seconds and credits of the takes below
    python tools/farmer/make_him_sounds.py generate RAW_DIR     spends credits; takes already in RAW_DIR are kept
    python tools/farmer/make_him_sounds.py cut RAW_DIR [NAMES]  free: cuts, deepens, levels, writes assets/audio/sfx/farmer/*.ogg
    python tools/farmer/make_him_sounds.py made                 free: what is made here without a take (the heart, the tune)

After `cut`: the numbers of takes in FarmVoice.TAKES, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import subprocess
import sys
import wave
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import make_cow_voice  # noqa: E402
from make_cow_voice import Take, generate  # noqa: E402

RATE = 44100
SFX = Path(__file__).resolve().parent.parent.parent / "assets/audio/sfx"
FARMER = SFX / "farmer"
CREDITS_A_SECOND = 10
AT_ONCE = 2
QUIET = "with clear silence between them, no words, no music."


@dataclass(frozen=True)
class Cut:
    """How a take becomes files: `keep` pieces, this much deeper (below 1), levelled to `loud` dB RMS over the loud third."""

    take: Take
    pitch: float
    loud: float


def cut(name: str, seconds: float, prompt: str, keep: int, pitch: float, loud: float, shortest: float, longest: float, gap: float) -> Cut:
    return Cut(Take(name, seconds, 0.7, prompt, name, 1, keep, 0, shortest, longest, gap), pitch, loud)


CUTS = [
    cut("breath_out", 10, "Loud, extremely close to the microphone, full and deep: a giant old man with bad lungs lets a long heavy breath out through "
        "his open mouth right into your face, wet, with slime rattling low in his chest, four separate loud slow exhales of two seconds "
        f"each {QUIET}", 3, 0.84, -17, 1.0, 1.75, 0.2),
    cut("breath_stop", 5, "Extremely close, dry: a huge old man suddenly stops breathing to listen: one tiny sharp catch of breath through the "
        f"nose, then nothing, four separate times {QUIET}", 2, 0.84, -21, 0.08, 0.42, 0.1),
    cut("hand_wood", 5, "Extremely close, from inside a wooden wardrobe: a big rough heavy hand is laid slowly on the outside of the wooden door, the "
        f"palm and the fingers settle, the old wood ticks, two separate times {QUIET}", 2, 0.92, -20, 0.3, 1.5, 0.3),
    cut("door_fling", 5, "Extremely close, from inside a wooden wardrobe: both doors are torn open at once with huge force, the wood cracks and the "
        f"hinges scream, one violent short bang, two separate times {QUIET}", 1, 0.9, -11, 0.25, 1.3, 0.25),
    cut("board_creak", 7, "Close, in a silent old wooden house at night: a very heavy man shifts his weight on old floorboards, one long slow groaning "
        f"creak of a board, four separate times {QUIET}", 3, 0.88, -21, 0.4, 1.6, 0.25),
    cut("sniffing", 7, "Close, dry: a huge old man smells the air like an animal, two short sniffs and a long deep one through a wet nose, three "
        f"separate times {QUIET}", 2, 0.86, -17, 0.6, 2.4, 0.4),
    cut("grunt_low", 6, "Close, dry: a huge tired old man gives a short low grunt, giving up, letting the air out through the nose, four separate times "
        f"{QUIET}", 2, 0.84, -16, 0.3, 1.4, 0.25),
    cut("chop", 9, "Outdoors at night on a silent farm, a few metres away: a heavy axe splits a big dry log on a chopping block, one single deep "
        f"wooden thock with the crack of the splitting wood and its halves falling, five separate blows {QUIET}", 3, 0.94, -13, 0.3, 1.5, 0.3),
    cut("bucket_pour", 7, "Close, in a cowshed at night: grain and slops are poured from a heavy tin bucket into a wooden trough and the handle "
        "clanks, once, no words, no music.", 1, 0.95, -19, 1.5, 5.0, 0.8),
    cut("bed_springs", 6, "Close, in a silent house: a very heavy man sits down on an old iron bed, the rusty springs cry out and settle, two separate "
        f"times {QUIET}", 2, 0.92, -17, 0.5, 2.4, 0.4),
    cut("chalk", 5, f"Close, dry: a piece of chalk draws one short hard stroke on an old wooden board, five separate strokes {QUIET}", 3, 0.95, -23,
        0.12, 0.8, 0.12),
    cut("cough_bent", 8, "Close, outdoors at night: a huge old man who has run too far stands bent over and coughs, wheezing, hacking, pulling the "
        "air in with a whistle in his chest, then spits, no words, no music.", 1, 0.86, -15, 2.0, 6.5, 0.9),
    cut("sit_groan", 5, f"Close, dry: a huge tired old man lets himself down onto a seat with a long low groan, two separate times {QUIET}", 1, 0.84, -18,
        0.5, 2.2, 0.35),
    cut("knock_hood", 5, "Inside a brick garage at night, a few metres away: a heavy open hand slaps the hollow steel bonnet of an old truck once, slowly, "
        f"a dull deep hollow tin boom that rattles a little, three separate slaps {QUIET}", 1, 0.92, -16, 0.2, 1.5, 0.25),
]


# Where the pieces of a take lie when it has no silence between them (seconds of the raw take).
BY_HAND = {
    "breath_out": [(0.2, 1.65), (2.05, 3.5), (5.2, 6.65)],
    "chalk": [(1.0, 1.3), (2.2, 2.6), (4.15, 4.75)],
}
# Under his breath lies his chest: a low rumble that swells with it (a share of its loudness).
CHEST = {"breath_out": 0.75, "grunt_low": 0.5, "sit_groan": 0.4}


def load(path: Path, pitch: float) -> np.ndarray:
    chain = f"aresample={RATE},asetrate={int(RATE * pitch)},aresample={RATE},highpass=f=35"
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-af", chain, "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(raw.stdout, np.float32).astype(np.float64)


def levelled(sound: np.ndarray, target: float) -> np.ndarray:
    size = RATE // 50
    count = max(len(sound) // size, 1)
    level = np.sort(np.sqrt((sound[: count * size].reshape(count, size) ** 2).mean(1) + 1e-12))[::-1]
    sound = sound * 10 ** (target / 20) / np.sqrt((level[: max(len(level) // 3, 1)] ** 2).mean())
    # The peaks bend instead of breaking, and stay under -1 dBTP after the ogg.
    return np.where(np.abs(sound) > 0.5, np.sign(sound) * (0.5 + 0.32 * np.tanh((np.abs(sound) - 0.5) / 0.32)), sound)


def cut_all(raw: Path, names: list[str]) -> None:
    for one in (one for one in CUTS if not names or one.take.name in names):
        sound = load(raw / f"{one.take.name}.mp3", one.pitch)
        by_hand = BY_HAND.get(one.take.name, [])
        pieces = [(int(a / one.pitch * RATE), int(b / one.pitch * RATE)) for a, b in by_hand]
        pieces = pieces or make_cow_voice._pieces(sound.astype(np.float32), one.take)
        print(one.take.name, [(round(a / RATE, 2), round(b / RATE, 2)) for a, b in pieces])
        for number, (start, end) in enumerate(pieces, 1):
            piece = sound[max(start - RATE // 100, 0):end].copy()
            fade_in, fade_out = RATE // 200, min(RATE // 4, len(piece) // 3)
            piece[:fade_in] *= np.linspace(0, 1, fade_in)
            piece[-fade_out:] *= np.linspace(1, 0, fade_out) ** 2
            piece = with_chest(piece, CHEST.get(one.take.name, 0.0))
            save(FARMER / f"{one.take.name}_{number}.ogg", levelled(piece, one.loud))


def with_chest(sound: np.ndarray, share: float) -> np.ndarray:
    if share <= 0.0:
        return sound
    size = RATE // 12
    swell = np.sqrt(np.convolve(sound**2, np.ones(size) / size, "same"))
    spectrum = np.fft.rfft(np.random.default_rng(11).standard_normal(len(sound)))
    pitch = np.fft.rfftfreq(len(sound), 1 / RATE)
    spectrum *= np.exp(-(((pitch - 88) / 34) ** 2))
    rumble = np.fft.irfft(spectrum, len(sound))
    return sound + rumble / np.sqrt((rumble**2).mean()) * swell * share


def save(path: Path, sound: np.ndarray) -> None:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(path)],
                   input=sound.astype(np.float32).tobytes(), check=True)
    print(f"  {path.name}  {len(sound) / RATE:.2f} s  peak {20 * np.log10(np.abs(sound).max() + 1e-9):.1f} dB")


def heart_close() -> np.ndarray:
    """One beat of the own heart as it is heard with the breath held: two knocks in the ears and the blood after them."""
    time = np.arange(int(RATE * 0.62)) / RATE
    out = np.zeros(len(time))
    rng = np.random.default_rng(3)
    for at, loud, low in ((0.0, 1.0, 46.0), (0.2, 0.72, 58.0)):
        since = np.clip(time - at, 0, None)
        knock = np.sin(2 * np.pi * (low * since + 26 * (1 - np.exp(-since * 38)) / 38)) * (1 - np.exp(-since * 260)) * np.exp(-since * 17)
        out += loud * knock * (time >= at)
    blood = np.convolve(np.convolve(rng.standard_normal(len(time)), np.ones(260) / 260, "same"), np.ones(140) / 140, "same")
    out += blood * 2.4 * np.exp(-((time - 0.16) / 0.14) ** 2)
    out[-RATE // 20:] *= np.linspace(1, 0, RATE // 20)
    return out / np.abs(out).max() * 0.8


def main(arguments: list[str]) -> None:
    if arguments == ["cost"]:
        seconds = sum(one.take.seconds for one in CUTS)
        print(f"{len(CUTS)} takes, {seconds} s, about {seconds * CREDITS_A_SECOND} credits")
    elif len(arguments) >= 2 and arguments[0] == "generate":
        chosen = [one for one in CUTS if len(arguments) == 2 or one.take.name in arguments[2:]]
        with ThreadPoolExecutor(AT_ONCE) as pool:
            list(pool.map(lambda one: generate(Path(arguments[1]), [one.take]), chosen))
    elif len(arguments) >= 2 and arguments[0] == "cut":
        cut_all(Path(arguments[1]), arguments[2:])
    elif arguments == ["made"]:
        beat = heart_close()
        with wave.open(str(SFX / "heart_close.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes((beat * 32767).astype("<i2").tobytes())
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
