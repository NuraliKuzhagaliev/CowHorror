"""The sounds of what the farm tells (chapter 2): the sack that clinks, the tag on the wrist, the chalk, the lamps that go
out (ElevenLabs sound effects and small ones made here), and the tune of the farmer as she whistles it (made here, from the notes of his own).

Usage (see tools/make_cow_voice.py; needs ELEVENLABS_API_KEY and ffmpeg for the first two):
    python tools/farmer/make_story_sounds.py generate RAW_DIR     spends credits; takes already in RAW_DIR are kept
    python tools/farmer/make_story_sounds.py cut RAW_DIR          free: writes assets/audio/sfx/world/*.wav
    python tools/farmer/make_story_sounds.py made RAW_DIR         free: the small dry ones made here (the tag, the chalk)
    python tools/farmer/make_story_sounds.py whistle              free: writes assets/audio/sfx/farmer/whistle_hers*.ogg

After `cut`: the numbers of takes in WorldSfx.SETS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import make_cow_voice  # noqa: E402
import make_hand_sounds  # noqa: E402
from make_cow_voice import cut, generate  # noqa: E402
from make_world_sounds import QUIET, take  # noqa: E402

WORLD = ROOT / "assets/audio/sfx/world"
FARMER = ROOT / "assets/audio/sfx/farmer"
TAKES = [
    take("enamel_clink", 5, "Close dry recording: three old enamel tin mugs wrapped in a thick cloth sack knock against each other once, a dull "
         f"muffled tinny clink, five separate times {QUIET}", 3, 0.08, 0.6),
    take("cloth_fall", 5, "Close, in a wooden barn: the knot of a heavy burlap sack is untied and the thick cloth slides down and falls open on "
         f"an earth floor with a soft heavy flop, two separate times {QUIET}", 2, 0.3, 1.6, 0.3),
    take("tag_wire", 5, "Very close dry recording: pliers twist a thin steel wire tight, two short squeaking turns, and snip off its end with a "
         f"sharp click, two separate times {QUIET}", 0, 0.1, 0.4),
    take("lamp_out", 6, "Close, outdoors at night: the little iron lever of an old kerosene lantern squeaks, the glass is lifted with a clink and the "
         f"flame is blown out with one soft puff, three separate times {QUIET}", 2, 0.3, 1.6, 0.35),
]

RATE = 44100
# His own tune (assets/audio/sfx/whistle.wav as measured): D6 E6 G6 E6 D6 B5. Note (Hz), when it begins, how long it lasts (s).
TUNE = [(1172, 0.0, 0.34), (1318, 0.42, 0.34), (1562, 0.84, 0.62), (1318, 1.56, 0.34), (1172, 1.98, 0.34), (988, 2.42, 0.95)]


def hers(notes: list[tuple[float, float, float]], tail: float) -> np.ndarray:
    """An octave too low, from a throat that is not made for it: she slides up to every note from below, a second voice runs
    beside it a little off, there is more breath than tone, and the last note is held too long."""
    slow = 1.28
    end = (notes[-1][1] + notes[-1][2]) * slow + tail
    count = int(RATE * (end + 0.35))
    time = np.arange(count) / RATE
    pitch = np.zeros(count)
    level = np.zeros(count)
    for index, (tone, start, long) in enumerate(notes):
        begin, stop = start * slow, (start + long) * slow + (tail if index == len(notes) - 1 else 0.0)
        inside = (time >= begin - 0.05) & (time < stop + 0.12)
        since = time[inside] - begin
        slide = 1.0 - 0.17 * np.exp(-np.maximum(since, 0.0) / 0.075)
        sink = 1.0 - 0.035 * np.clip((since - 0.6) / 1.2, 0.0, 1.0)
        pitch[inside] = tone / 2.0 * slide * sink
        rise = np.clip((since + 0.05) / 0.09, 0.0, 1.0)
        fall = np.clip((stop + 0.12 - time[inside]) / 0.16, 0.0, 1.0)
        level[inside] = np.maximum(level[inside], rise * fall)
    held = pitch.copy()
    last = notes[0][0] / 2.0
    for index in range(count):
        last = held[index] if held[index] > 0.0 else last
        held[index] = last
    rng = np.random.default_rng(417)
    wander = np.interp(time, np.arange(0, end + 1.0, 0.11), rng.normal(0.0, 0.006, len(np.arange(0, end + 1.0, 0.11))))
    shake = 0.012 * np.sin(2 * np.pi * 5.1 * time)
    first = np.cumsum(held * (1.0 + shake + wander)) * 2 * np.pi / RATE
    second = np.cumsum(held * 0.94 * (1.0 - shake * 0.6 + wander[::-1])) * 2 * np.pi / RATE
    throat = np.cumsum(held * 0.25) * 2 * np.pi / RATE
    voice = np.sin(first) + 0.16 * np.sin(2 * first) + 0.55 * np.sin(second) + 0.07 * np.sin(3 * second)
    voice += 0.35 * np.sin(throat + 0.8 * np.sin(throat * 0.5))
    noise = rng.standard_normal(count)
    spectrum = np.fft.rfft(noise)
    high = np.fft.rfftfreq(count, 1 / RATE)
    air = np.fft.irfft(spectrum * np.exp(-((np.log2(np.maximum(high, 1.0)) - np.log2(1250.0)) / 0.9) ** 2), count)
    air /= np.sqrt((air ** 2).mean())
    rattle = 0.78 + 0.22 * np.sign(np.sin(2 * np.pi * 27.0 * time + 1.5 * np.sin(2 * np.pi * 1.3 * time)))
    rattle = np.convolve(rattle, np.ones(200) / 200, "same")
    wet = level ** 1.4 * (voice * 0.62 * rattle + air * 0.19)
    # The barn yard gives it back, dull.
    out = np.concatenate([wet, np.zeros(int(RATE * 0.7))])
    for delay, gain in ((0.047, 0.2), (0.113, 0.16), (0.197, 0.11), (0.331, 0.07), (0.52, 0.04)):
        step = int(delay * RATE)
        dull = np.convolve(wet, np.ones(18) / 18, "same")
        out[step:step + len(dull)] += dull[: len(out) - step] * gain
    return out


def levelled(sound: np.ndarray, loud: float) -> np.ndarray:
    size = RATE // 50
    count = len(sound) // size
    level = np.sort(np.sqrt((sound[: count * size].reshape(count, size) ** 2).mean(1)))[::-1]
    sound = sound * 10 ** (loud / 20) / np.sqrt((level[: count // 3] ** 2).mean())
    return np.where(np.abs(sound) > 0.6, np.sign(sound) * (0.6 + 0.25 * np.tanh((np.abs(sound) - 0.6) / 0.25)), sound)


def save(name: str, sound: np.ndarray) -> None:
    target = FARMER / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(target)],
                   input=sound.astype(np.float32).tobytes(), check=True)
    print(f"{target.name}  {len(sound) / RATE:.2f} s  peak {20 * np.log10(np.abs(sound).max() + 1e-9):.1f} dB")


def whistle() -> None:
    save("whistle_hers", levelled(hers(TUNE, 1.3), -15.0))
    broken = hers(TUNE[:5], 0.0)
    # Cut off in the middle of the fifth note, as if a hand had closed on it.
    stop = int((TUNE[4][1] + TUNE[4][2] * 0.45) * 1.28 * RATE)
    broken = broken[:stop]
    broken[-RATE // 150:] *= np.linspace(1.0, 0.0, RATE // 150)
    save("whistle_hers_broken", levelled(broken, -15.0))


def ringing(count: int, tones: list[tuple[float, float, float]]) -> np.ndarray:
    """What a small hard thing answers to one tap: (Hz, loudness, seconds until it is quiet)."""
    time = np.arange(count) / RATE
    return sum(loud * np.sin(2 * np.pi * tone * time) * np.exp(-6.0 * time / dies) for tone, loud, dies in tones)


def grains(seconds: float, low: float, high: float, beats: float, seed: int) -> np.ndarray:
    """Something hard dragged over something rough: noise between two pitches that sticks and slips so many times a second."""
    rng = np.random.default_rng(seed)
    count = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    pitch = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= 1.0 / (1.0 + (low / np.maximum(pitch, 1.0)) ** 4) / (1.0 + (pitch / high) ** 4)
    sound = np.fft.irfft(spectrum, count)
    knots = rng.uniform(0.15, 1.0, max(int(seconds * beats), 4)) ** 1.6
    return sound / np.abs(sound).max() * np.interp(np.linspace(0, len(knots) - 1, count), np.arange(len(knots)), knots)


def made(raw: Path) -> None:
    """The tag against its wire, a stroke of chalk, the wire twisted tight and cut (the snip is a take)."""
    for number, (tone, loud) in enumerate(((3150.0, 1.0), (3620.0, 0.8), (2840.0, 0.9)), 1):
        tick = ringing(int(0.11 * RATE), [(tone, 0.7, 0.03), (tone * 1.71, 0.45, 0.02), (tone * 2.6, 0.2, 0.012), (640.0, 0.35, 0.03)])
        tick[: RATE // 90] += grains(1 / 90 + 0.001, 1500.0, 9000.0, 400.0, number)[: RATE // 90] * 0.5
        wav(f"tag_tick_{number}", tick * loud, 0.5)
    for number, seconds in enumerate((0.26, 0.21, 0.31), 1):
        stroke = grains(seconds, 1700.0, 7200.0, 190.0, 40 + number)
        along = np.linspace(0.0, 1.0, len(stroke))
        stroke *= np.minimum(along / 0.05, 1.0) * (1.0 - along ** 6) * (0.75 + 0.25 * np.sin(along * 3.0))
        stroke[: int(0.05 * RATE)] += ringing(int(0.05 * RATE), [(410.0, 0.9, 0.05), (930.0, 0.4, 0.03)])
        wav(f"chalk_stroke_{number}", stroke, 0.55)
    # The takes of the mugs are all cloth: the thin iron under it rings through.
    for number, tone in enumerate((1240.0, 1090.0, 1380.0), 1):
        dull = np.frombuffer(make_cow_voice._ffmpeg(["-i", str(raw / "pieces" / f"enamel_clink_{number}.ogg"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]), np.float32)
        clink = np.zeros(int(0.5 * RATE))
        clink[: min(len(dull), len(clink))] = dull[: len(clink)] / np.abs(dull).max() * 0.75
        for late, loud, higher in ((0.0, 0.5, 1.0), (0.052, 0.3, 1.13)):
            start = int(np.argmax(np.abs(dull))) + int(late * RATE)
            ring = ringing(len(clink) - start, [(tone * higher, 0.8, 0.3), (tone * higher * 2.31, 0.6, 0.2), (tone * higher * 3.83, 0.35, 0.11)])
            clink[start:] += ring * loud
        wav(f"enamel_clink_{number}", clink, 0.6)
    snip = np.frombuffer(make_cow_voice._ffmpeg(["-i", str(raw / "tag_wire.mp3"), "-ss", "1.6", "-t", "0.32", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]), np.float32)
    twists = []
    for number, (seconds, low) in enumerate(((0.34, 900.0), (0.42, 1100.0))):
        rub = grains(seconds, low, 3800.0, 60.0, 70 + number)
        time = np.arange(len(rub)) / RATE
        slip = np.cumsum(np.interp(time, [0, seconds], [70.0, 170.0 + 40.0 * number])) / RATE
        creak = np.exp(-((slip % 1.0) * 9.0)) * np.sin(2 * np.pi * (1900.0 + 350.0 * number) * time)
        twists.append((rub * 0.5 + creak * 0.55) * np.sin(np.pi * np.clip(time / seconds, 0, 1)) ** 0.6)
        twists.append(np.zeros(int(0.09 * RATE)))
    wav("tag_wire_1", np.concatenate([*twists, snip / np.abs(snip).max()]), 0.6)


def wav(name: str, sound: np.ndarray, peak: float) -> None:
    fade = min(len(sound) // 4, RATE // 100)
    sound = sound / np.abs(sound).max() * peak
    sound[-fade:] *= np.linspace(1.0, 0.0, fade)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-ar", "32000", "-c:a", "pcm_s16le",
                    str(WORLD / f"{name}.wav")], input=sound.astype(np.float32).tobytes(), check=True)
    print(f"{name}  {len(sound) / RATE:.2f} s")


def main(arguments: list[str]) -> None:
    if len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), TAKES)
    elif len(arguments) == 2 and arguments[0] == "cut":
        folder = Path(arguments[1]) / "pieces"
        folder.mkdir(exist_ok=True)
        for old in folder.glob("*.ogg"):
            old.unlink()
        make_cow_voice.OUT = folder
        cut(Path(arguments[1]), TAKES)
        make_hand_sounds.ITEMS = WORLD
        make_hand_sounds.to_wav(folder)
    elif len(arguments) == 2 and arguments[0] == "made":
        made(Path(arguments[1]))
    elif arguments == ["whistle"]:
        whistle()
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
