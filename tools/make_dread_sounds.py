"""What the cards of the HUD and the notebook sound like (`DreadSounds`): a nail that writes, a mouth at the ear, the book and what
breathes while it is open.

Usage (needs ffmpeg, NumPy and SciPy; the first line also ELEVENLABS_API_KEY, which is never printed):
    python tools/make_dread_sounds.py generate RAW_DIR [NAME ...]   spends credits (10 a second); takes in RAW_DIR are kept
    python tools/make_dread_sounds.py build RAW_DIR [NAME ...]      free: writes assets/audio/sfx/dread/*.ogg

They come often and in the middle of a hunt: none is louder than a step nearby, and nothing of them sounds like a monster's.
"""

from __future__ import annotations

import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import build_scare_sounds as kit  # noqa: E402
import make_scare_sounds as service  # noqa: E402

DRY = service.DRY

# Name -> (seconds, influence, prompt).
TAKES: dict[str, tuple[float, float, str]] = {
    "write_a": (5, 0.7, "A rusty nail scratches a few letters into a dry wooden board: short, hard, uneven, nervous strokes, splinters, three separate "
                f"times with silence between them, each under one second. {DRY} No voice."),
    "write_b": (5, 0.7, "A long fingernail scratches words into thick old paper, fast nervous strokes, tearing the paper a little, three separate times "
                f"with silence between them. {DRY} No voice."),
    "mouth_a": (6, 0.6, "A voiceless whisper extremely close to your ear, a hoarse throat that forms no words, only breath, wet lips and hissing "
                "consonants, three separate short whispers with silence between them. Completely dry, no music, no understandable words. Horror, dread."),
    "mouth_b": (6, 0.6, "Many people whisper at once in a dark room, voiceless, hurried, no understandable words, the whisper swells for two seconds and "
                "is cut off at once, two separate times with silence between them. No music. Horror."),
    "nail_a": (5, 0.7, "One long fingernail is drawn slowly down a wooden door from the other side, catching in the grain, one and a half seconds, two "
               f"separate times with silence between them. {DRY} No voice."),
    "book_a": (6, 0.7, "An old heavy damp leather-bound book is opened: the spine creaks and cracks, thick wet pages stick together and peel apart, two "
               f"separate times with silence between them. {DRY}"),
    "book_b": (5, 0.7, "An old heavy leather-bound book is closed with a deep dull soft thud, dust and air pushed out, two separate times with silence "
               f"between them. {DRY}"),
    "under_a": (14, 0.6, "Somebody stands close behind you in a dark cellar and breathes slowly, heavily and very quietly through a half-open mouth, deep "
                "low rumbling air of the cellar under it, a far drop of water now and then, continuous. No music, no words. Dread."),
}


OUT = kit.ROOT / "assets/audio/sfx/dread"
# The dark answer of the room every one of them ends in.
DARK = 1100.0
LOOP_SECONDS = 11.0
LOOP_SEAM = 2.0

Sound = np.ndarray
SOUNDS: dict[str, Callable[[], tuple[Sound, float]]] = {}


def sound(name: str) -> Callable[[Callable[[], tuple[Sound, float]]], Callable[[], tuple[Sound, float]]]:
    def keep(make: Callable[[], tuple[Sound, float]]) -> Callable[[], tuple[Sound, float]]:
        SOUNDS[name] = make
        return make
    return keep


def groan(seconds: float, hertz: float, seed: int) -> Sound:
    """Something very large and far below leans on a beam: two tones that do not agree, and roughness a small speaker can play."""
    time = kit.times(int(seconds * kit.RATE))
    drift = kit.low(kit.luck(seed).normal(size=len(time)), 2.0)
    fall = hertz * (1.0 - 0.10 * time / seconds) * (1 + 0.02 * drift / np.abs(drift).max())
    turn = 2 * np.pi * np.cumsum(fall) / kit.RATE
    wave = sum(share * np.sin(turn * step + step) for step, share in ((1.0, 1.0), (1.06, 0.8), (2.03, 0.55), (3.17, 0.35), (4.9, 0.22), (7.1, 0.10)))
    return kit.unit(kit.low(kit.rough(wave, 23.0, 0.45, seed), 900))


def swell(made: Sound, seconds: float) -> Sound:
    """Comes up out of nothing in so many seconds."""
    share = np.clip(kit.times(len(made)) / seconds, 0.0, 1.0)
    return made * share ** 2


def written(strokes: Sound, seed: int) -> tuple[Sound, float]:
    """A new task: the heart misses, and a nail writes it."""
    strokes = kit.faded(kit.pressed(kit.band(strokes, 260, 3600), 2.0), 0.01, 0.10)
    made = kit.mix(2.3, (0.0, 0.85, kit.body(0.5, 62, 38)), (0.24, 0.55, kit.body(0.5, 54, 34)), (0.20, 1.5, kit.even(strokes)),
                   (0.05, 0.34, kit.faded(groan(2.2, 51.0, seed), 0.5, 1.2)))
    return kit.faded(kit.room(made, 1.5, DARK, 0.5, seed), 0.002, 1.0), -25.0


@sound("goal_1")
def _() -> tuple[Sound, float]:
    return written(kit.raw("write_a", 0.55, 1.62), 301)


@sound("goal_2")
def _() -> tuple[Sound, float]:
    return written(kit.raw("write_a", 3.30, 4.42), 302)


@sound("goal_3")
def _() -> tuple[Sound, float]:
    return written(kit.raw("write_b", 1.55, 2.75), 303)


def told(mouths: Sound, seed: int) -> tuple[Sound, float]:
    """A hint: somebody has come up to the ear and is gone in the middle of it; then one knock where nobody is."""
    voiceless = kit.whispered(kit.cleaned(mouths, 0.0, 0.1), seed)
    near = kit.at_rate(voiceless, 0.86)[: int(1.15 * kit.RATE)]
    near = kit.faded(swell(near, 1.0), 0.02, 0.018)
    made = kit.mix(2.3, (0.0, 1.5, kit.even(near)), (0.0, 0.30, kit.faded(swell(groan(1.15, 47.0, seed), 1.1), 0.01, 0.02)), (1.36, 0.8, kit.body(0.5, 74, 44)),
                   (1.36, 0.22, kit.crack(seed, 1500)))
    return kit.faded(kit.room(made, 1.6, DARK, 0.5, seed), 0.002, 1.0), -25.0


@sound("hint_1")
def _() -> tuple[Sound, float]:
    return told(kit.raw("mouth_b", 0.2, 1.5), 311)


@sound("hint_2")
def _() -> tuple[Sound, float]:
    return told(kit.raw("mouth_b", 1.7, 3.0), 312)


@sound("hint_3")
def _() -> tuple[Sound, float]:
    return told(kit.raw("mouth_b", 3.0, 4.4), 313)


def drawn(nail: Sound, seed: int) -> tuple[Sound, float]:
    """The small card at the side: one nail down the other side of a door."""
    made = kit.mix(1.9, (0.0, 1.0, kit.even(kit.faded(kit.at_rate(kit.high(nail, 320), 0.9), 0.25, 0.12))), (0.0, 0.18, kit.faded(groan(1.8, 55.0, seed), 0.6, 0.8)))
    return kit.faded(kit.room(made, 1.3, 1500.0, 0.5, seed), 0.002, 0.8), -31.0


@sound("nudge_1")
def _() -> tuple[Sound, float]:
    return drawn(kit.raw("nail_a", 0.7, 2.1), 321)


@sound("nudge_2")
def _() -> tuple[Sound, float]:
    return drawn(kit.raw("nail_a", 2.9, 4.36), 322)


def opened(leather: Sound, seed: int) -> tuple[Sound, float]:
    """The book comes open, and what sleeps in it draws breath."""
    breath = kit.whispered(kit.raw("under_a", 11.0, 13.0), seed)[::-1]
    made = kit.mix(2.1, (0.0, 1.2, kit.even(kit.faded(kit.pressed(kit.low(leather, 3800), 3.0), 0.004, 0.15))), (0.25, 0.55, kit.even(kit.faded(swell(breath, 1.1), 0.01, 0.35))),
                   (0.0, 0.42, kit.faded(swell(groan(2.1, 46.0, seed), 0.9), 0.01, 1.0)))
    return kit.faded(kit.room(made, 1.4, DARK, 0.4, seed), 0.002, 0.9), -28.0


@sound("open_1")
def _() -> tuple[Sound, float]:
    return opened(kit.raw("book_a", 0.95, 2.15), 331)


@sound("open_2")
def _() -> tuple[Sound, float]:
    return opened(kit.raw("book_a", 2.95, 4.35), 332)


def shut(boards: Sound, seed: int) -> tuple[Sound, float]:
    made = kit.mix(0.9, (0.0, 1.0, kit.unit(kit.low(boards, 3800))), (0.0, 0.55, kit.body(0.6, 66, 40)))
    return kit.faded(kit.room(made, 1.0, DARK, 0.45, seed), 0.002, 0.7), -27.0


@sound("shut_1")
def _() -> tuple[Sound, float]:
    return shut(kit.raw("book_b", 0.44, 1.2), 341)


@sound("shut_2")
def _() -> tuple[Sound, float]:
    return shut(kit.raw("book_b", 3.44, 4.2), 342)


@sound("under_loop")
def _() -> tuple[Sound, float]:
    """While it is open: air that stands, and somebody who breathes with the reader. Its end goes over into its beginning."""
    long = LOOP_SECONDS + LOOP_SEAM
    breath = kit.raw("under_a", 0.3, 0.3 + long)
    ears = []
    for side, hertz in ((0, 43.0), (1, 44.1)):
        air = kit.high(kit.low(breath, 2600), 130)
        late = np.roll(air, int(side * 0.011 * kit.RATE))
        ears.append(kit.mix(long, (0.0, 1.0, kit.even(late)), (0.0, 0.30, groan(long, hertz, 351 + side))))
    made = np.stack(ears)
    seam, whole = int(LOOP_SEAM * kit.RATE), int(LOOP_SECONDS * kit.RATE)
    share = np.linspace(0.0, 1.0, seam)
    made[:, :seam] = made[:, :seam] * np.sqrt(share) + made[:, whole:whole + seam] * np.sqrt(1.0 - share)
    return made[:, :whole], -33.0


def build(raw: Path, names: list[str]) -> None:
    kit.RAW = raw
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or list(SOUNDS):
        made, level = SOUNDS[name]()
        made = kit.levelled(made, level)
        kit.write(made, OUT / f"{name}.ogg")
        print(f"{name}: {np.atleast_2d(made).shape[1] / kit.RATE:.2f} s, {kit.momentary_max(kit.as_heard(made)):.1f} LUFS(M)", flush=True)


def main(arguments: list[str]) -> None:
    if len(arguments) < 2 or arguments[0] not in ("generate", "build"):
        sys.exit(__doc__)
    if arguments[0] == "generate":
        service.TAKES = TAKES
        service.generate(Path(arguments[1]), arguments[2:])
    else:
        build(Path(arguments[1]), arguments[2:])


if __name__ == "__main__":
    main(sys.argv[1:])
