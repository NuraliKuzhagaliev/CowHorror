"""The small sounds of the road to the lone tree (chapter 1): the leak in a tyre, thorns, tape, the pump, the street lamps that
die. Synthesized (own work), no credits spent; the hum and the breath behind the tree come from ElevenLabs (`generate`, `cut`).

Usage (needs ffmpeg and NumPy; `generate` also ELEVENLABS_API_KEY, see make_cow_voice.py):
    python tools/make_road_sounds.py synth                writes assets/audio/sfx/world/*.wav and the loops in sfx/ai/*.ogg
    python tools/make_road_sounds.py cost                 free: seconds and credits of the takes below
    python tools/make_road_sounds.py generate RAW_DIR     spends credits (10 a second); takes already in RAW_DIR are kept
    python tools/make_road_sounds.py cut RAW_DIR          free: the tune of the hum, the breath; writes assets/audio/sfx/ai/*.ogg

After it: the numbers in WorldSfx.SETS, AiSfx.SETS / LOOPS, a row per file in assets/audio/SOURCES.csv, and listen to them.
"""

from __future__ import annotations

import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

from make_cow_voice import Take, generate

ROOT = Path(__file__).resolve().parent.parent / "assets/audio/sfx"
RATE = 48000
dice = np.random.default_rng(1217)

TAKES: list[Take] = [
    Take("arman_hum_a", 14, 0.6, "A teenage boy hums absent-mindedly to himself with closed lips, a little out of tune, a slow wandering tune "
         "nobody knows, with small pauses for breath. Alone outdoors at night, dry, no words, no instruments, no music.",
         "arman_hum", 1, 1, -19, 6.0, 13.5, 9),
    Take("arman_hum_b", 12, 0.6, "A bored teenage boy hums quietly with closed lips while he waits, out of tune, he repeats the same few "
         "notes and trails off, breathes, begins again. Alone outdoors at night, dry, no words, no instruments, no music.",
         "arman_hum", 2, 1, -19, 6.0, 11.5, 9),
    Take("breath_huge", 4, 0.75, "Something enormous hidden in bushes at night draws one long slow deep breath in, the leaves rustle towards it, "
         "then a short low shaking breath out. Huge chest, very low, close, no voice, no growl, no music.",
         "breath_huge", 1, 1, -17, 1.2, 3.6, 9),
]


def seconds(length: float) -> np.ndarray:
    return np.arange(int(length * RATE)) / RATE


def band(length: float, low: float, high: float, soft: float = 0.25) -> np.ndarray:
    """Noise between two pitches with soft shoulders. It is periodic: played in a loop it has no seam."""
    noise = np.fft.rfft(dice.normal(size=int(length * RATE)))
    pitch = np.maximum(np.fft.rfftfreq(int(length * RATE), 1 / RATE), 1.0)
    shape = 1.0 / (1.0 + (low / pitch) ** (2 / soft)) / (1.0 + (pitch / high) ** (2 / soft))
    out = np.fft.irfft(noise * shape, int(length * RATE))
    return out / np.std(out)


def wobble(length: float, turns: list[int], depth: float) -> np.ndarray:
    """A slow unrest around 1 out of whole turns of the length, so that a loop closes."""
    time = seconds(length)
    out = np.ones_like(time)
    for turn in turns:
        out += depth * np.sin(2 * np.pi * turn * time / length + dice.uniform(0, 6.28))
    return np.clip(out, 0.05, 3.0)


def fades(sound: np.ndarray, first: float = 0.002, last: float = 0.03) -> np.ndarray:
    out = sound.copy()
    a, b = max(int(first * RATE), 1), max(int(last * RATE), 1)
    out[:a] *= np.linspace(0, 1, a)
    out[-b:] *= np.linspace(1, 0, b) ** 2
    return out


def ring(length: float, pitch: float, dies: float, bend: float = 0.0) -> np.ndarray:
    time = seconds(length)
    return np.sin(2 * np.pi * (pitch * time + 0.5 * bend * time ** 2)) * np.exp(-time / dies)


def put(into: np.ndarray, what: np.ndarray, at: float, loud: float = 1.0) -> None:
    start = int(at * RATE)
    end = min(start + len(what), len(into))
    into[start:end] += what[: end - start] * loud


def save_wav(name: str, sound: np.ndarray, peak_db: float) -> None:
    sound = sound / np.abs(sound).max() * 10 ** (peak_db / 20)
    with wave.open(str(ROOT / "world" / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((sound * 32767).astype("<i2").tobytes())


def save_loop(name: str, sound: np.ndarray, rms_db: float) -> None:
    sound = sound / np.sqrt(np.mean(sound ** 2)) * 10 ** (rms_db / 20)
    sound = np.clip(sound, -0.89, 0.89).astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis", "-q:a",
                    "6", str(ROOT / "ai" / f"{name}.ogg")], input=sound.tobytes(), check=True)


def leaks() -> None:
    """Air out of a pinhole in rubber; the same choked under a palm: a low fluttering breath between the fingers."""
    long = 3.0
    air = band(long, 2500, 6000) * wobble(long, [13, 19, 31], 0.10) + 0.35 * band(long, 3650, 4050, 0.08) * wobble(long, [7, 11], 0.3)
    save_loop("tyre_leak", air, -21)
    flutter = 0.55 + 0.45 * np.clip(np.sin(2 * np.pi * 63 * seconds(long) / long + 1.2 * np.sin(2 * np.pi * 5 * seconds(long) / long)), -0.6, 1)
    save_loop("tyre_leak_palm", band(long, 220, 950) * flutter + 0.12 * band(long, 1500, 2600) * flutter, -21)


def thorns() -> None:
    for number in (1, 2):
        out = np.zeros(int(0.5 * RATE))
        put(out, band(0.09, 300, 1400) * np.linspace(0, 1, int(0.09 * RATE)) ** 3, 0.0, 0.10)
        put(out, ring(0.06, 520 + 60 * number, 0.012, -5200), 0.09, 1.0)
        put(out, band(0.004, 1500, 9000), 0.09, 0.35)
        air = band(0.38, 1800, 7000)
        put(out, air * np.exp(-seconds(0.38) / 0.09), 0.095, 0.30)
        save_wav(f"thorn_pop_{number}", fades(out), -4)
        tick = np.zeros(int(0.16 * RATE))
        put(tick, ring(0.03, 2900 + 300 * number, 0.004), 0.002, 1.0)
        put(tick, ring(0.03, 1700, 0.006), 0.002, 0.6)
        put(tick, ring(0.03, 3300, 0.003), 0.05 + 0.02 * number, 0.4)
        put(tick, ring(0.03, 2500, 0.003), 0.095 + 0.01 * number, 0.18)
        save_wav(f"thorn_tick_{number}", fades(tick), -9)


def tapes() -> None:
    def ripping(length: float, first: float, last: float) -> np.ndarray:
        """Glue that lets go in little jumps, quicker and quicker."""
        time = seconds(length)
        jumps = np.cumsum(np.interp(time / length, [0, 1], [first, last]) * (1 + 0.25 * dice.normal(size=len(time)))) / RATE
        teeth = (1 - (jumps % 1.0)) ** 3
        return band(length, 900, 6500) * teeth * (0.4 + 0.6 * time / length)

    for number in (1, 2, 3):
        length = 0.42 + 0.05 * number
        body = ripping(length, 60 + 12 * number, 170 + 20 * number)
        cloth = band(length, 200, 700) * np.sin(np.pi * seconds(length) / length) * 0.18
        save_wav(f"tape_pull_{number}", fades(body + cloth, 0.012, 0.06), -5)
    out = np.zeros(int(0.3 * RATE))
    put(out, ripping(0.15, 190, 420), 0.0, 0.8)
    put(out, band(0.01, 1200, 9000) * np.linspace(1, 0, int(0.01 * RATE)), 0.15, 1.6)
    put(out, band(0.09, 300, 1100) * np.exp(-seconds(0.09) / 0.02), 0.155, 0.4)
    save_wav("tape_tear_1", fades(out), -4)


def pump() -> None:
    for number in (1, 2, 3):
        length = 0.62
        out = np.zeros(int(length * RATE))
        put(out, ring(0.05, 1500 + 130 * number, 0.006) + 0.6 * ring(0.05, 640, 0.012), 0.004, 0.45)
        push = 0.2 + 0.015 * number
        rise = seconds(push) / push
        put(out, band(push, 420, 2100) * np.sin(np.pi * rise ** 0.8) ** 1.3, 0.02, 0.32)
        put(out, ring(push, 300 + 20 * number, 9.0, 900) * np.sin(np.pi * rise) * 0.16 * (1 + 0.4 * band(push, 30, 90)), 0.02, 0.5)
        put(out, band(0.11, 3000, 8500) * np.exp(-seconds(0.11) / 0.03), 0.02 + push, 0.22)
        put(out, ring(0.06, 980 + 60 * number, 0.008), 0.03 + push, 0.35)
        put(out, band(0.22, 250, 900) * np.sin(np.pi * seconds(0.22) / 0.22) ** 2, 0.3 + 0.015 * number, 0.10)
        save_wav(f"pump_push_{number}", fades(out, 0.002, 0.08), -5)


def rubber() -> None:
    for number in (1, 2, 3):
        length = 0.16 + 0.03 * number
        shape = np.sin(np.pi * seconds(length) / length) ** 1.4
        squeak = np.sin(2 * np.pi * np.cumsum(620 + 80 * number + 90 * band(length, 8, 24)) / RATE)
        save_wav(f"tyre_rub_{number}", fades(band(length, 180, 900) * shape + 0.22 * squeak * shape ** 3, 0.01, 0.05), -8)


# The tune behind the tree: half tones over the voice's own pitch and seconds, phrase by phrase. Nobody's melody.
TUNES: dict[str, list[list[tuple[float, float]]]] = {
    "arman_hum_1": [
        [(0, 0.5), (3, 0.5), (5, 0.34), (3, 0.36), (0, 0.95)],
        [(0, 0.48), (3, 0.5), (7, 0.72), (5, 0.95)],
        [(5, 0.34), (7, 0.34), (5, 0.34), (3, 0.36), (0, 0.46), (-2, 0.46), (0, 1.15)],
    ],
    "arman_hum_2": [
        [(0, 0.46), (3, 0.5), (5, 0.34), (3, 0.36), (0, 0.42), (-2, 0.9)],
        [(-2, 0.4), (0, 0.4), (3, 0.42), (2, 0.4), (0, 1.0)],
        [(7, 0.62), (5, 0.36), (3, 0.36), (5, 0.42), (0, 1.2)],
    ],
}


def _voice(raw: Path) -> tuple[np.ndarray, np.ndarray]:
    """The sung parts of both takes end to end, evened out, and their pitch at every sample."""
    parts, pitches = [], []
    for name in ("arman_hum_a", "arman_hum_b"):
        data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(raw / f"{name}.mp3"), "-af", "highpass=f=90", "-f", "f32le", "-ac", "1",
                               "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
        sound = np.frombuffer(data, np.float32).astype(np.float64)
        hop, window = RATE // 100, 4096
        found = []
        for start in range(0, len(sound) - window, hop):
            piece = sound[start:start + window] * np.hanning(window)
            if np.sqrt(np.mean(piece ** 2)) < 0.012:
                found.append(0.0)
                continue
            power = np.fft.irfft(np.abs(np.fft.rfft(piece, 2 * window)) ** 2)[:window]
            low, high = RATE // 180, RATE // 95
            best = low + int(np.argmax(power[low:high]))
            found.append(RATE / best if power[best] > 0.45 * power[0] else 0.0)
        pitch = np.array(found)
        edges = np.flatnonzero(np.diff(np.concatenate([[0], (pitch > 0).astype(int), [0]])))
        for a, b in zip(edges[::2], edges[1::2]):
            if b - a < 45:
                continue
            a, b = a + 8, b - 8
            smooth = np.convolve(np.pad(pitch[a:b], 4, mode="edge"), np.ones(9) / 9, "valid")
            body = sound[a * hop + window // 2:b * hop + window // 2]
            level = np.sqrt(np.convolve(body ** 2, np.ones(RATE // 8) / (RATE // 8), "same")) + 1e-4
            parts.append(body / level)
            pitches.append(np.interp(np.arange(len(body)), np.arange(b - a) * hop, smooth))
    return np.concatenate(parts), np.concatenate(pitches)


def hum(raw: Path) -> None:
    """The recorded voice held only one note a breath: it is led through a tune of its own, a little out of tune."""
    voice, pitch = _voice(raw)
    home = 138.0
    for name, phrases in TUNES.items():
        out: list[np.ndarray] = [np.zeros(int(0.15 * RATE))]
        place = float(dice.integers(0, len(voice) // 3))
        for phrase in phrases:
            tones, loud = [], []
            for index, (tone, long) in enumerate(phrase):
                count = int(long * dice.uniform(0.94, 1.08) * RATE)
                tones.append(np.full(count, tone + dice.uniform(-0.28, 0.22)))
                swell = np.interp(np.arange(count) / RATE, [0, 0.05, long * 0.6, long], [0.45 if index else 0.0, 1.0, 0.9, 0.55])
                loud.append(swell)
            tone = np.concatenate(tones)
            glide = int(0.075 * RATE)
            tone = np.convolve(np.pad(tone, (glide // 2, glide - glide // 2 - 1), mode="edge"), np.ones(glide) / glide, "valid")
            time = np.arange(len(tone)) / RATE
            tone = tone + 0.16 * np.sin(2 * np.pi * 5.1 * time) * np.clip(time - 0.5, 0, 1) - 0.5 * np.exp(-time / 0.05)
            wanted = home * 2 ** (tone / 12)
            sung = np.zeros(len(tone))
            for sample in range(0, len(tone), 64):
                rate = wanted[sample] / pitch[int(place) % len(pitch)]
                steps = place + rate * np.arange(min(64, len(tone) - sample))
                whole = np.floor(steps).astype(int)
                share = steps - whole
                sung[sample:sample + len(steps)] = voice[whole % len(voice)] * (1 - share) + voice[(whole + 1) % len(voice)] * share
                place = (place + rate * 64) % len(voice)
            level = np.concatenate(loud)
            sung *= np.convolve(np.pad(level, 600, mode="edge"), np.ones(1201) / 1201, "valid") * np.interp(time, [0, time[-1]], [1.0, 0.75])
            out.append(fades(sung, 0.03, 0.22))
            rest = np.zeros(int(dice.uniform(0.75, 1.15) * RATE))
            breath = band(0.34, 900, 3600) * np.sin(np.pi * seconds(0.34) / 0.34) ** 2
            put(rest, breath, len(rest) / RATE - 0.42, 0.035)
            out.append(rest)
        whole_tune = np.concatenate(out)
        whole_tune = whole_tune / np.abs(whole_tune).max()
        whole_tune = np.tanh(whole_tune * 1.6) / np.tanh(1.6) * 10 ** (-7 / 20)
        _ogg(name, whole_tune)


def breath(raw: Path) -> None:
    """The recorded leaves over a chest that no animal here has: long in, a moment of nothing, a short shaking breath out."""
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(raw / "breath_huge.mp3"), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                          capture_output=True, check=True).stdout
    leaves = np.frombuffer(data, np.float32).astype(np.float64)[int(0.4 * RATE):int(1.9 * RATE)]
    out = np.zeros(int(2.5 * RATE))
    rise = np.interp(seconds(1.45), [0, 0.35, 1.15, 1.38, 1.45], [0, 0.35, 1.0, 0.7, 0])
    share = seconds(1.45) / 1.45
    chest = band(1.45, 60, 210) * (1 - 0.5 * share) + band(1.45, 300, 620) * (0.5 + 0.5 * share) + 0.5 * band(1.45, 620, 980) * share
    put(out, chest * rise, 0.0, 0.5)
    put(out, leaves[:len(rise)] / np.std(leaves) * rise ** 1.5, 0.0, 0.16)
    fall = np.interp(seconds(0.75), [0, 0.06, 0.4, 0.75], [0, 1.0, 0.45, 0])
    shake = 1 + 0.45 * np.sin(2 * np.pi * 17 * seconds(0.75))
    put(out, (band(0.75, 50, 170) * 1.3 + 0.7 * band(0.75, 250, 560)) * fall * shake, 1.72, 0.5)
    out = np.tanh(out / np.abs(out).max() * 1.5) / np.tanh(1.5) * 10 ** (-3.0 / 20)
    _ogg("breath_huge_1", fades(out, 0.01, 0.05))


def _ogg(name: str, sound: np.ndarray) -> None:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                    str(ROOT / "ai" / f"{name}.ogg")], input=sound.astype(np.float32).tobytes(), check=True)


def lamps() -> None:
    """An old street lamp dies: the relay lets go, the hum of its coil falls away. And it comes on: the relay, the starter's
    flutter, the coil that begins to hum."""
    def coil(length: float, first: float, last: float) -> np.ndarray:
        time = seconds(length)
        pitch = np.interp(time / length, [0, 1], [first, last])
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        return sum(np.sin(phase * n) * loud for n, loud in ((1, 1.0), (2, 0.6), (3, 0.42), (5, 0.24), (7, 0.12)))

    def relay(low: float) -> np.ndarray:
        return ring(0.09, low, 0.011) + 0.7 * ring(0.09, low * 2.63, 0.006) + 0.35 * band(0.09, 1500, 7000) * np.exp(-seconds(0.09) / 0.004)

    for number in (1, 2):
        out = np.zeros(int(1.3 * RATE))
        put(out, relay(760 - 90 * number), 0.004, 0.7)
        put(out, coil(0.8, 100, 30 + 5 * number) * np.exp(-seconds(0.8) / 0.3), 0.03, 0.62)
        put(out, band(0.10, 2500, 9000) * np.exp(-seconds(0.10) / 0.02), 0.05, 0.12)
        put(out, ring(0.12, 1900 + 250 * number, 0.02), 0.62 + 0.13 * number, 0.06)
        put(out, ring(0.12, 2300, 0.015), 0.9 + 0.1 * number, 0.035)
        ogg_ends(f"lamp_die_{number}", np.tanh(out * 1.4), -3)
    out = np.zeros(int(1.7 * RATE))
    put(out, relay(700), 0.004, 0.8)
    for at, loud in ((0.07, 0.35), (0.42, 0.5), (0.95, 0.6)):
        put(out, relay(980), at, loud * 0.6)
        put(out, coil(0.09, 100, 100) * np.exp(-seconds(0.09) / 0.03), at, loud * 0.4)
    hum_on = coil(0.72, 98, 100) * np.interp(seconds(0.72), [0, 0.1, 0.5, 0.72], [0, 1, 0.7, 0])
    put(out, hum_on, 0.96, 0.4)
    ogg_ends("lamp_on_1", np.tanh(out * 1.4), -3)


def dead_air() -> None:
    """Nothing: the pressure in one's own ears, and very low, the own blood."""
    long = 8.0
    beats = np.zeros(int(long * RATE))
    for beat in np.arange(0, long, 1.0):
        put(beats, ring(0.3, 46, 0.07, -40) * np.interp(seconds(0.3), [0, 0.02, 0.3], [0, 1, 0]), beat + 0.05, 1.0)
        put(beats, ring(0.3, 40, 0.06, -30) * np.interp(seconds(0.3), [0, 0.03, 0.3], [0, 1, 0]), beat + 0.33, 0.55)
    air = band(long, 35, 210) * wobble(long, [1, 2, 3], 0.12)
    ear = np.sin(2 * np.pi * 7350 * seconds(long)) * wobble(long, [1, 3], 0.3) * 0.022
    save_loop("amb_dead_air", air + beats * 11.0 + ear, -30)


def ogg_ends(name: str, sound: np.ndarray, peak_db: float) -> None:
    _ogg(name, fades(sound / np.abs(sound).max() * 10 ** (peak_db / 20), 0.001, 0.08))


def synth() -> None:
    leaks()
    thorns()
    tapes()
    pump()
    rubber()
    lamps()
    dead_air()


def main(arguments: list[str]) -> None:
    if arguments == ["synth"]:
        synth()
    elif arguments == ["cost"]:
        long = sum(take.seconds for take in TAKES)
        print(f"{len(TAKES)} takes, {long} s, about {long * 10} credits")
    elif len(arguments) == 2 and arguments[0] == "generate":
        generate(Path(arguments[1]), TAKES)
    elif len(arguments) == 2 and arguments[0] == "cut":
        hum(Path(arguments[1]))
        breath(Path(arguments[1]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
