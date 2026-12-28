"""Generate and cut the sounds of the night insects and of the locusts that break the fence (LocustSwarm, NightInsects) with
the ElevenLabs sound-effects API (see make_cow_voice.py).

Usage:
    python tools/make_swarm_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_swarm_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_swarm_sounds.py cut RAW_DIR          free: trims, levels and writes assets/audio/sfx/ai/*.ogg
    python tools/make_swarm_sounds.py loops RAW_DIR        free: the loops, their ends blended into each other
    python tools/make_swarm_sounds.py crickets             free: the single singers, synthesized

After `cut`: the sets in AiSfx.SETS / LOOPS, a row per file in assets/audio/SOURCES.csv, and listen to every file.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

from make_cow_voice import Take, cut, generate

CREDITS_A_SECOND = 10
OUT = Path(__file__).resolve().parent.parent / "assets/audio/sfx/ai"
RATE = 48000
QUIET = "with silence between them, no voice, no music."

TAKES = [
    Take("fence_burst", 5, 0.7, "An old dry wooden field fence is smashed to pieces by a huge force at night: a long groan of wood under "
         "strain, then planks and posts snapping one after another, boards flying and clattering down on an asphalt road. Very close, "
         "violent, outdoors. No voice, no music.", "fence_burst", 1, 1, -12.5, 2.0, 5.0, 9),
    Take("fence_groan", 5, 0.7, "An old wooden field fence is pushed from behind: boards creak and rattle against their nails, harder and "
         "harder, never breaking. Close, outdoors at night. No voice, no music.", "fence_groan", 1, 1, -17, 2.0, 5.0, 9),
    Take("swarm_rise", 9, 0.7, "At night on a steppe a distant dry rustling hum grows and grows into the roar of millions of insect wings "
         "rushing closer, thicker and deeper, until it is right in front of the listener. No voice, no music.",
         "swarm_rise", 1, 1, -16, 5.0, 9.0, 9),
    Take("swarm_tail", 7, 0.7, "A gigantic swarm of locusts has just passed: the roar of wings moves away into the distance and thins out to "
         "a few single insects buzzing off, then complete silence. Outdoors at night. No voice, no music.", "swarm_tail", 1, 1, -17, 1.0, 7.0, 9),
    Take("locust_pass", 7, 0.7, "One big locust flies very close past the listener's ear with dry rattling wings, a short fast whirr, five "
         f"separate times {QUIET}", "locust_pass", 1, 4, -18, 0.2, 1.2, 0.2),
    Take("board_fall", 5, 0.7, "After a disaster, in silence: one loose old wooden board slips off and falls on asphalt, rocks and lies still. "
         "Close, outdoors at night, dry. No voice, no music.", "board_fall", 1, 1, -19, 0.4, 3.0, 0.8),
]
# Many small knocks in one recording: cut at these places (seconds), so long, levelled to so much (LUFS).
SINGLES = [
    Take("locust_hit", 6, 0.7, "Big insects hit a jacket, a bicycle frame and the glass of a torch: small dry hard ticks and taps, eight "
         f"separate hits {QUIET}", "locust_hit", 1, 7, -19, 0.12, 0.12, 0),
    Take("locust_crunch", 6, 0.7, "A bicycle tyre slowly rolls over big dead dry insects on asphalt: a short brittle crunch, six separate "
         f"times {QUIET}", "locust_crunch", 1, 6, -20, 0.2, 0.2, 0),
]
KNOCKS_AT = {
    "locust_hit": [0.12, 1.28, 1.98, 2.64, 3.96, 5.04, 5.54],
    "locust_crunch": [1.12, 1.34, 1.96, 2.48, 2.86, 4.12],
}
LOOPS = [
    Take("amb_insects_night", 22, 0.6, "A warm August night in a dry steppe, dense and loud chorus of crickets and grasshoppers all around, many "
         "layers near and far, steady, hypnotic, a few close ones chirping. Seamless ambience. No birds, no wind, no voice, no music.",
         "amb_insects_night", 1, 1, -24, 20, 22, 9),
    Take("swarm_roar", 14, 0.7, "Inside a gigantic swarm of locusts: a deafening steady roar of millions of dry wings all around, rattling, "
         "deep and grainy, constant level. Seamless. No voice, no music.", "swarm_roar", 1, 1, -14, 12, 14, 9),
]


def _read(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def loops(raw: Path) -> None:
    """The last second and a half of a loop is blended into its first: nobody hears where it begins."""
    for take in LOOPS:
        source = next(raw.glob(f"{take.name}.*"))
        sound = _read(source)
        loud = np.where(np.abs(sound).max(axis=1) > 0.002)[0]
        sound = sound[loud[0] + RATE // 5: loud[-1] - RATE // 5]
        blend = int(RATE * 1.5)
        ramp = np.sqrt(np.linspace(0.0, 1.0, blend))[:, None]
        body = sound[:-blend].copy()
        body[:blend] = body[:blend] * ramp + sound[-blend:] * ramp[::-1]
        target = OUT / f"{take.name}.ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-", "-af",
                        f"volume={take_gain(body, take)}dB,alimiter=limit=0.84:level=disabled", "-c:a", "libvorbis", "-q:a", "5",
                        str(target)], input=body.astype(np.float32).tobytes(), check=True)
        print(target.name, round(len(body) / RATE, 2), "s")


def singles(raw: Path) -> None:
    for take in SINGLES:
        sound = _read(raw / f"{take.name}.mp3").mean(axis=1)
        for number, at in enumerate(KNOCKS_AT[take.name], 1):
            start = int((at - 0.012) * RATE)
            piece = sound[start:start + int(take.max_piece * RATE)].copy()
            piece[: RATE // 500] *= np.linspace(0, 1, RATE // 500)
            tail = len(piece) // 2
            piece[-tail:] *= np.linspace(1, 0, tail) ** 2
            piece *= 0.6 / np.abs(piece).max()
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis",
                            "-q:a", "6", str(OUT / f"{take.set_name}_{number}.ogg")], input=piece.astype(np.float32).tobytes(), check=True)
        print(take.name, len(KNOCKS_AT[take.name]))


def crickets() -> None:
    """The single singers in the grass beside the road, by synthesis (own work): two crickets and a grasshopper, as loops."""
    dice = np.random.default_rng(5)

    def cricket(pitch: float, pulses: int, every: float, seconds: float) -> np.ndarray:
        out = np.zeros(int(seconds * RATE))
        for chirp in np.arange(0.05, seconds - 0.2, every):
            for pulse in range(pulses):
                at = int((chirp + pulse * 0.024 + dice.uniform(0, 0.002)) * RATE)
                time = np.arange(int(0.017 * RATE)) / RATE
                shape = np.sin(np.pi * time / 0.017) ** 1.5
                tone = np.sin(2 * np.pi * (pitch - 900 * time) * time) + 0.16 * np.sin(4 * np.pi * pitch * time)
                out[at:at + len(time)] += tone * shape * (0.7 + 0.3 * pulse / pulses)
        return out

    def grasshopper(seconds: float) -> np.ndarray:
        time = np.arange(int(seconds * RATE)) / RATE
        noise = dice.normal(size=len(time))
        spectrum = np.fft.rfft(noise)
        pitch = np.fft.rfftfreq(len(noise), 1 / RATE)
        noise = np.fft.irfft(spectrum * np.exp(-((pitch - 7600) / 1500) ** 2), len(noise))
        scrape = np.clip(np.sin(2 * np.pi * 34 * time), 0, 1) ** 3
        phrase = np.clip(np.sin(2 * np.pi * time / seconds * 2) * 3, 0, 1)
        return noise * scrape * phrase

    for name, sound in {"cricket_1": cricket(4650, 3, 0.56, 2.8), "cricket_2": cricket(4180, 4, 0.71, 2.84), "cricket_3": grasshopper(3.0)}.items():
        sound = sound / np.abs(sound).max() * 0.5
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                        str(OUT / f"{name}.ogg")], input=sound.astype(np.float32).tobytes(), check=True)


def take_gain(body: np.ndarray, take: Take) -> float:
    """Level by the mean power (close to LUFS for a steady noise)."""
    return round(take.lufs - 10.0 * np.log10(np.mean(body ** 2) * 2.0 + 1e-12) + 0.7, 2)


def main(arguments: list[str]) -> None:
    everything = TAKES + SINGLES + LOOPS
    if arguments == ["cost"]:
        seconds = sum(take.seconds for take in everything)
        print(f"{len(everything)} takes, {seconds} s, about {seconds * CREDITS_A_SECOND} credits")
    elif arguments == ["crickets"]:
        crickets()
    elif len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), everything)
    elif len(arguments) == 2 and arguments[0] == "cut":
        cut(Path(arguments[1]), TAKES)
        singles(Path(arguments[1]))
    elif len(arguments) == 2 and arguments[0] == "loops":
        loops(Path(arguments[1]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
