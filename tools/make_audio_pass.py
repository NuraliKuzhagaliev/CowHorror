"""Audio pass build (docs/AUDIO_PASS.md): footsteps, bicycle, car, radio, cow and re-levelled one-shots.

Run from the repository root:
    python tools/make_audio_pass.py [steps] [bike] [radio] [cow] [level] [--src audio_source/cc0] [--out assets/audio]

Sources:
- CC0 recordings in --src (gitignored, see assets/audio/CREDITS.md for where each came from):
  `kenney_impact/` (Kenney "Impact Sounds", CC0) and `tinyworlds_steps/` (TinyWorlds "Different steps on wood,
  stone, leaves, gravel and mud", CC0).
- Everything else is synthesised here (own work).

Output: mono 16-bit 48 kHz WAVs (3D sources must be mono), levelled by the loudest 400 ms window (K-weighted, see
tools/audio_measure.py) with a true-peak-safe sample ceiling. Every random choice is seeded, so a rebuild is identical.
Needs ffmpeg on PATH, NumPy and SciPy.
"""

from __future__ import annotations

import argparse
import shutil
import struct
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter, sosfilt

sys.path.insert(0, str(Path(__file__).parent))
from audio_measure import momentary_max  # noqa: E402

RATE = 48000
FFMPEG = shutil.which("ffmpeg") or "ffmpeg"
CEILING_DB = -3.0


# ---------------------------------------------------------------- helpers

def load(path: Path) -> np.ndarray:
    raw = subprocess.run(
        [FFMPEG, "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
        capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def write(path: Path, x: np.ndarray, rng: np.random.Generator, loop: bool = False) -> None:
    """16-bit mono WAV with TPDF dither. A loop gets a `smpl` chunk looping the whole file (start 0, end = length),
    which Godot's importer reads as a forward loop, so no import setting has to be changed by hand."""
    path.parent.mkdir(parents=True, exist_ok=True)
    dither = (rng.random(x.size) - rng.random(x.size)) / 32768.0
    pcm = np.clip(np.round((x + dither) * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())
    if loop:
        smpl = struct.pack("<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, pcm.size, 0, 0)
        data = bytearray(path.read_bytes())
        data += b"smpl" + struct.pack("<I", len(smpl)) + smpl
        struct.pack_into("<I", data, 4, len(data) - 8)
        path.write_bytes(bytes(data))


def filt(x: np.ndarray, kind: str, freq: float | tuple[float, float], order: int = 4) -> np.ndarray:
    sos = butter(order, freq, btype=kind, fs=RATE, output="sos")
    return sosfilt(sos, x)


def seconds(n: float) -> int:
    return int(round(n * RATE))


def fade(x: np.ndarray, fade_in: float = 0.002, fade_out: float = 0.01) -> np.ndarray:
    y = x.copy()
    a, b = min(seconds(fade_in), y.size), min(seconds(fade_out), y.size)
    if a:
        y[:a] *= np.linspace(0.0, 1.0, a)
    if b:
        y[-b:] *= np.linspace(1.0, 0.0, b) ** 2
    return y


def trim(x: np.ndarray, threshold_db: float = -45.0, keep_before: float = 0.003, max_len: float | None = None) -> np.ndarray:
    level = np.abs(x)
    limit = level.max() * 10 ** (threshold_db / 20.0) if level.size else 0.0
    loud = np.nonzero(level > limit)[0]
    if loud.size == 0:
        return x
    start = max(loud[0] - seconds(keep_before), 0)
    end = loud[-1] + 1
    y = x[start:end]
    if max_len is not None:
        y = y[: seconds(max_len)]
    return fade(y)


def place(length: float, *layers: tuple[np.ndarray, float, float]) -> np.ndarray:
    """Mixes (signal, start seconds, gain dB) layers into a buffer `length` seconds long."""
    out = np.zeros(seconds(length))
    for signal, start, gain_db in layers:
        at = seconds(start)
        n = min(signal.size, out.size - at)
        if n > 0:
            out[at : at + n] += signal[:n] * 10 ** (gain_db / 20.0)
    return out


def resample(x: np.ndarray, factor: float) -> np.ndarray:
    """Plays `x` `factor` times faster (pitch up and shorter for > 1, down and longer for < 1)."""
    n = max(int(x.size / factor), 2)
    return np.interp(np.linspace(0, x.size - 1, n), np.arange(x.size), x)


def level_to(x: np.ndarray, target_lufs: float, ceiling_db: float = CEILING_DB) -> np.ndarray:
    """Scales to the target loudest-window loudness, then lowers it if the peak would pass the ceiling.
    Oversampled x4 for the peak, so the ceiling is close to a true-peak ceiling."""
    gain = 10 ** ((target_lufs - momentary_max(x)) / 20.0)
    y = x * gain
    peak = np.abs(resample(y, 0.25)).max()
    ceiling = 10 ** (ceiling_db / 20.0)
    if peak > ceiling:
        y *= ceiling / peak
    return y


def soft_clip(x: np.ndarray, drive: float) -> np.ndarray:
    return np.tanh(x * drive) / np.tanh(drive)


def noise(rng: np.random.Generator, length: float) -> np.ndarray:
    return rng.standard_normal(seconds(length))


def envelope(length: float, attack: float, decay: float) -> np.ndarray:
    t = np.arange(seconds(length)) / RATE
    env = np.exp(-np.maximum(t - attack, 0.0) / max(decay, 1e-4))
    rise = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    return env * rise


def periodic_noise(rng: np.random.Generator, length: float, low: float, high: float, tilt: float = 0.0) -> np.ndarray:
    """Noise that loops seamlessly: built in the frequency domain over exactly `length` seconds.
    `tilt` dB per octave shapes the spectrum (-3 = pink, -6 = brown)."""
    n = seconds(length)
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    spectrum = rng.standard_normal(freqs.size) + 1j * rng.standard_normal(freqs.size)
    band = (freqs >= low) & (freqs <= high)
    shape = np.zeros(freqs.size)
    shape[band] = (np.maximum(freqs[band], 1.0) / max(low, 1.0)) ** (tilt / 6.02)
    y = np.fft.irfft(spectrum * shape, n)
    return y / (np.abs(y).max() + 1e-12)


def loop_check(x: np.ndarray) -> float:
    """Jump in level at the loop seam relative to the signal's RMS (0 = seamless)."""
    rms = np.sqrt(np.mean(x * x)) + 1e-12
    return float(abs(x[-1] - x[0]) / rms)


def resonator(x: np.ndarray, freq: float, decay: float) -> np.ndarray:
    """A single ringing mode (two-pole resonator) excited by `x`."""
    r = np.exp(-1.0 / (decay * RATE))
    w = 2 * np.pi * freq / RATE
    b = [1.0 - r]
    a = [1.0, -2 * r * np.cos(w), r * r]
    return lfilter(b, a, x)


# ---------------------------------------------------------------- footsteps

STEP_VARIANTS = 6
# Target loudest-window loudness of a footstep file, LUFS. FootstepBank adds the gait and own-step offsets.
STEP_TARGET = {"concrete": -24.0, "wood": -24.0, "metal": -22.5, "gravel": -24.0, "grass": -25.5, "hay": -26.0, "water": -24.0}


def build_steps(src: Path, out: Path) -> list[Path]:
    k = src / "kenney_impact"
    tw = src / "tinyworlds_steps"
    rng = np.random.default_rng(1001)
    kn = lambda name: trim(filt(load(k / f"{name}.ogg"), "highpass", 45.0, 2), -58.0)  # noqa: E731
    concrete = [kn(f"footstep_concrete_{i:03d}") for i in range(5)]
    wood = [kn(f"footstep_wood_{i:03d}") for i in range(5)]
    grass = [trim(kn(f"footstep_grass_{i:03d}"), max_len=0.42) for i in range(5)]
    snow = [kn(f"footstep_snow_{i:03d}") for i in range(5)]
    carpet = [kn(f"footstep_carpet_{i:03d}") for i in (0, 1, 3)]
    tin = [kn(f"impact_tin_medium_{i:03d}") for i in range(5)]
    metal_light = [kn(f"impact_metal_light_{i:03d}") for i in range(5)]
    tw_load = lambda name: trim(filt(load(tw / f"{name}.ogg"), "highpass", 60.0, 2))  # noqa: E731
    tw_wood = [tw_load(f"wood0{i}") for i in (1, 2, 3)]
    stone = tw_load("stone01")
    leaves = [tw_load("leaves01"), tw_load("leaves02")]
    mud = tw_load("mud02")
    gravel_bed = filt(load(tw / "gravel.ogg"), "highpass", 300.0, 2)

    def pitch_jitter(x: np.ndarray, i: int) -> np.ndarray:
        return resample(x, 1.0 + (i % 3 - 1) * 0.025)

    sets: dict[str, list[np.ndarray]] = {s: [] for s in STEP_TARGET}
    for i in range(STEP_VARIANTS):
        c = concrete[i % 5]
        # Concrete: five recorded heel-toe steps plus the TinyWorlds stone step.
        sets["concrete"].append(c if i < 5 else pitch_jitter(stone, i))
        # Wood: Kenney's boot on boards for the body, a TinyWorlds wood step quietly on top for the board's click.
        body = wood[i % 5] if i < 5 else resample(wood[(i + 2) % 5], 0.97)
        sets["wood"].append(place(0.35, (body, 0.0, 0.0), (tw_wood[i % 3], 0.004, -9.0)))
        # Grass: recorded grass steps, the sixth from leaves under a softened grass step.
        sets["grass"].append(grass[i % 5] if i < 5 else place(0.45, (resample(grass[0], 0.96), 0.0, -1.0), (leaves[1], 0.01, -6.0)))
        # Gravel: a heel on stone under a crunch (snow steps, brightened) and a slice of the gravel recording.
        crunch = filt(filt(snow[i % 5], "highpass", 900.0, 2), "lowpass", 8000.0, 2)
        start = rng.uniform(0.0, max(gravel_bed.size / RATE - 0.3, 0.01))
        grit = fade(filt(gravel_bed, "lowpass", 8000.0, 2)[seconds(start) : seconds(start + 0.26)], 0.004, 0.06)
        sets["gravel"].append(place(0.4, (c, 0.0, -5.0), (crunch, 0.01, 0.0), (grit, 0.02, -2.0)))
        # Hay: dull crunch (snow, low-passed) over a soft carpet thud, a little leaf rustle.
        dull = filt(snow[(i + 2) % 5], "lowpass", 3200.0, 2)
        sets["hay"].append(place(0.45, (carpet[i % 3], 0.0, -3.0), (dull, 0.0, 0.0), (leaves[i % 2], 0.03, -12.0)))
        # Metal: a heel on a grate: concrete step, the ring of a tin plate, a short light metal tick.
        ring = filt(tin[i % 5], "lowpass", 6000.0, 2)
        tick = filt(metal_light[(i + 1) % 5], "bandpass", (1500.0, 7000.0), 2)[: seconds(0.12)]
        sets["metal"].append(place(0.4, (c, 0.0, -2.0), (ring, 0.003, -6.0), (fade(tick), 0.002, -17.0)))
        # Water: a soft step, then a splash and a few bubbles, the mud recording for the suck of the foot.
        splash = filt(noise(rng, 0.2), "bandpass", (350.0, 2800.0), 2) * envelope(0.2, 0.008, 0.045)
        bubbles = np.zeros(seconds(0.25))
        for _ in range(3):
            f0 = rng.uniform(650.0, 1400.0)
            n = seconds(rng.uniform(0.018, 0.03))
            t = np.arange(n) / RATE
            chirp = np.sin(2 * np.pi * (f0 * t + 0.5 * f0 * 0.6 * t * t / (n / RATE))) * np.exp(-t / 0.008)
            at = seconds(rng.uniform(0.04, 0.18))
            bubbles[at : at + n] += chirp[: bubbles.size - at]
        sets["water"].append(place(0.45, (grass[i % 5][: seconds(0.16)], 0.0, -6.0), (splash, 0.01, -9.0),
                                   (bubbles, 0.0, -12.0), (mud, 0.03, -2.0)))
    # The sixth variant of the layered surfaces reuses a first-five combination: a little lower, so it is its own step.
    for surface in ("metal", "gravel", "hay", "water"):
        sets[surface][5] = resample(sets[surface][5], 0.955)
    written: list[Path] = []
    for surface, variants in sets.items():
        for i, step in enumerate(variants, start=1):
            path = out / "sfx" / "steps" / f"step_{surface}_{i}.wav"
            write(path, fade(level_to(trim(step, -58.0), STEP_TARGET[surface]), 0.002, 0.03), rng)
            written.append(path)
    return written


# ---------------------------------------------------------------- bicycle and car

def _circular_place(out: np.ndarray, signal: np.ndarray, at: int) -> None:
    """Adds `signal` at sample `at`, wrapping past the end, so a loop stays seamless."""
    for i in range(signal.size):
        out[(at + i) % out.size] += signal[i]


def _tick(rng: np.random.Generator, modes: list[tuple[float, float]], strength: float) -> np.ndarray:
    """One small metallic click: an impulse ringing a few short modes, plus a hair of noise."""
    n = seconds(0.03)
    excite = np.zeros(n)
    excite[0] = 1.0
    excite[1:4] = rng.uniform(-0.5, 0.5, 3)
    y = sum(resonator(excite, f * rng.uniform(0.97, 1.03), d) * (1.0 / (k + 1)) for k, (f, d) in enumerate(modes))
    y = y / (np.abs(y).max() + 1e-12)
    y += filt(noise(rng, 0.03), "bandpass", (3000.0, 8000.0), 2) * envelope(0.03, 0.0005, 0.002) * 0.15
    return filt(y, "lowpass", 8500.0, 2) * strength


def build_bike(out: Path) -> list[Path]:
    rng = np.random.default_rng(2002)
    files: dict[str, np.ndarray] = {}
    # Tyres rolling on a dirt road: a soft, dark rumble (seamless noise, -4 dB/octave, 50 Hz to 2.4 kHz) that breathes
    # with the road (slow level changes that repeat exactly every loop) and a few grains of grit.
    length = 2.0
    rumble = periodic_noise(rng, length, 50.0, 4000.0, -4.5)
    t = np.arange(rumble.size) / RATE
    wobble = 1.0 + 0.18 * np.sin(2 * np.pi * 1.5 * t + 0.4) + 0.1 * np.sin(2 * np.pi * 4.0 * t + 1.1)
    tyres = rumble * wobble
    grit = np.zeros_like(tyres)
    for _ in range(26):
        grain = filt(filt(noise(rng, 0.01), "bandpass", (1800.0, 5200.0), 2) * envelope(0.01, 0.001, 0.0015), "lowpass", 6000.0, 2)
        _circular_place(grit, grain * rng.uniform(0.15, 0.5), int(rng.integers(0, grit.size)))
    files["bike_tyres_loop"] = tyres + grit * 0.9
    # Freewheel (coasting): the pawls tick 20 times a second at pitch 1; the game raises the pitch with speed.
    length = 1.0
    freewheel = np.zeros(seconds(length))
    ticks = 20
    for i in range(ticks):
        at = int((i + rng.uniform(-0.04, 0.04)) * freewheel.size / ticks) % freewheel.size
        _circular_place(freewheel, _tick(rng, [(3300.0, 0.006), (5200.0, 0.004), (7600.0, 0.003)], rng.uniform(0.75, 1.0)), at)
    files["bike_freewheel_loop"] = freewheel
    # Pedalling: the chain running over the sprockets (a fine metallic patter, 34 links a second) and, twice per crank
    # turn, the soft knock of the pedal stroke through the frame. One crank turn per second at pitch 1.
    chain = np.zeros(seconds(length))
    for i in range(34):
        at = int((i + rng.uniform(-0.15, 0.15)) * chain.size / 34) % chain.size
        _circular_place(chain, _tick(rng, [(2100.0, 0.003), (4300.0, 0.002)], rng.uniform(0.2, 0.45)), at)
    for half in (0.0, 0.5):
        knock = filt(noise(rng, 0.08), "bandpass", (90.0, 420.0), 2) * envelope(0.08, 0.004, 0.018)
        _circular_place(chain, knock / (np.abs(knock).max() + 1e-12) * 0.55, seconds(half + 0.02))
    chain += periodic_noise(rng, length, 900.0, 5000.0, -3.0) * 0.05
    chain = filt(chain, "lowpass", 6500.0, 2)
    files["bike_chain_loop"] = chain
    # Creaks: stick-slip of a dry saddle spring or pedal bearing (a pulse train at 70-140 Hz through a few resonances).
    for v in range(1, 5):
        dur = rng.uniform(0.22, 0.4)
        n = seconds(dur)
        rate = np.interp(np.arange(n), [0, n - 1], [rng.uniform(70.0, 110.0), rng.uniform(95.0, 140.0)])
        phase = np.cumsum(rate * (1.0 + 0.08 * rng.standard_normal(n)) / RATE)
        pulses = np.diff(np.floor(phase), prepend=0.0) * rng.uniform(0.6, 1.0, n)
        body = sum(resonator(pulses, f * rng.uniform(0.95, 1.05), 0.012) * g
                   for f, g in ((520.0, 1.0), (1150.0, 0.6), (2300.0, 0.3)))
        swell = np.sin(np.pi * np.arange(n) / n) ** 0.7
        files[f"bike_creak_{v}"] = fade(filt(body * swell, "highpass", 200.0, 2), 0.01, 0.04)
    # Bump rattle: the mudguard and chain slap after a hole in the road.
    for v in range(1, 4):
        rattle = np.zeros(seconds(0.35))
        for _ in range(int(rng.integers(5, 9))):
            at = int(rng.uniform(0.0, 0.16) * RATE)
            _circular_place(rattle, _tick(rng, [(1800.0, 0.01), (2900.0, 0.007), (4700.0, 0.004)], rng.uniform(0.3, 1.0)), at)
        thump = filt(noise(rng, 0.12), "lowpass", 300.0, 2) * envelope(0.12, 0.003, 0.025)
        files[f"bike_rattle_{v}"] = fade(rattle + place(0.35, (thump / (np.abs(thump).max() + 1e-12), 0.0, -4.0)), 0.001, 0.05)
    targets = {"bike_tyres_loop": -20.0, "bike_freewheel_loop": -22.0, "bike_chain_loop": -22.0}
    written: list[Path] = []
    for name, x in files.items():
        y = level_to(x, targets.get(name, -22.0 if "rattle" in name else -26.0))
        if name.endswith("_loop"):
            print(f"  {name}: seam jump {loop_check(y):.3f} x RMS")
        path = out / "sfx" / "vehicles" / f"{name}.wav"
        write(path, y, rng, loop=name.endswith("_loop"))
        written.append(path)
    return written


# ---------------------------------------------------------------- cow (CowSfx)

def seamless(x: np.ndarray, length: float, overlap: float) -> np.ndarray:
    """A loop of `length` seconds from a signal at least `length + overlap` long: the tail is cross-faded
    (equal power) into the head, so the seam is inaudible."""
    n, m = seconds(length), seconds(overlap)
    y = x[:n].copy()
    ramp = np.linspace(0.0, np.pi / 2, m)
    y[:m] = y[:m] * np.sin(ramp) + x[n : n + m] * np.cos(ramp)
    return y


def contour(points: list[tuple[float, float]], length: float) -> np.ndarray:
    """A value over time through (time, value) points, linear between them."""
    t = np.arange(seconds(length)) / RATE
    times, values = zip(*points)
    return np.interp(t, times, values)


def growl(rng: np.random.Generator, length: float, f0: np.ndarray, formants: list[tuple[np.ndarray, float]],
          rough_hz: float = 32.0, rough_depth: float = 0.6, drive: float = 3.0) -> np.ndarray:
    """A throat sound: a jittery buzz at f0 (pulse train, so it is rich), made rough by a fast irregular tremolo
    (vocal fry, 20-60 Hz), shaped by formant resonances that can move (vowel), then driven into saturation."""
    n = seconds(length)
    jitter = 1.0 + 0.03 * filt(rng.standard_normal(n), "lowpass", 30.0, 2) * 8.0
    phase = np.cumsum(f0[:n] * jitter / RATE)
    pulses = np.diff(np.floor(phase), prepend=0.0)
    buzz = lfilter([1.0], [1.0, -0.97], pulses)  # pulse train -> sawtooth-like source with a falling spectrum
    buzz -= buzz.mean()
    t = np.arange(n) / RATE
    rough_rate = rough_hz * (1.0 + 0.25 * filt(rng.standard_normal(n), "lowpass", 4.0, 2) * 10.0)
    tremolo = 1.0 - rough_depth * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(rough_rate) / RATE))
    voice = np.zeros(n)
    for centre, bandwidth in formants:
        # A moving formant: filter in short blocks with the block's centre frequency.
        block = seconds(0.02)
        for start in range(0, n, block):
            f = float(centre[min(start, centre.size - 1)])
            lo, hi = max(f - bandwidth / 2, 30.0), min(f + bandwidth / 2, RATE / 2 - 100)
            seg = slice(start, min(start + block + seconds(0.01), n))
            part = filt(buzz[seg] * tremolo[seg], "bandpass", (lo, hi), 2)
            voice[start : start + part.size][: min(block, part.size)] += part[: min(block, part.size)]
    voice += filt(buzz * tremolo, "lowpass", 250.0, 2) * 0.6
    voice /= np.abs(voice).max() + 1e-12
    return soft_clip(voice, drive)


def sub_throb(length: float, base: float, rate: float, depth: float = 1.0, phase: float = 0.0) -> np.ndarray:
    """Infrasound you feel: a sine at `base` Hz (30-40) with its 2nd and 3rd harmonics, so small speakers still
    carry it, pulsing `rate` times a second (a heartbeat-like squeeze)."""
    t = np.arange(seconds(length)) / RATE
    tone = np.sin(2 * np.pi * base * t) + 0.5 * np.sin(2 * np.pi * 2 * base * t) + 0.2 * np.sin(2 * np.pi * 3 * base * t)
    beat = (0.5 + 0.5 * np.cos(2 * np.pi * rate * t + phase)) ** 3
    return tone * (1.0 - depth + depth * beat)


def wet_crunch(rng: np.random.Generator, length: float, grains_per_second: float, wet: float = 0.6) -> np.ndarray:
    """Bone and cartilage breaking: dense tiny cracks (bright, 1-6 kHz, 1-4 ms) over wet squishes (dark, 20-60 ms)."""
    out = np.zeros(seconds(length))
    for _ in range(int(grains_per_second * length)):
        at = int(rng.uniform(0, length) * RATE)
        if rng.random() < 0.65:
            f = rng.uniform(1000.0, 6000.0)
            g = filt(noise(rng, 0.012), "bandpass", (f * 0.7, min(f * 1.4, 20000.0)), 2) * envelope(0.012, 0.0002, rng.uniform(0.001, 0.004))
            g *= rng.uniform(0.3, 1.0)
        else:
            d = rng.uniform(0.02, 0.06)
            f = rng.uniform(250.0, 900.0)
            g = filt(noise(rng, d * 2), "bandpass", (f * 0.6, f * 1.6), 2) * envelope(d * 2, 0.003, d * 0.5)
            g = resonator(g, f * rng.uniform(0.9, 1.2), 0.01) * 6.0 * wet * rng.uniform(0.4, 1.0)
        n = min(g.size, out.size - at)
        out[at : at + n] += g[:n]
    return out


def chew(rng: np.random.Generator, length: float, chews_per_second: float) -> np.ndarray:
    """Chewing with an open, wet mouth: each bite a squelch (resonant noise whose pitch slides), a few cracks,
    and saliva clicks."""
    out = np.zeros(seconds(length))
    step = 1.0 / chews_per_second
    t0 = rng.uniform(0.0, 0.1)
    while t0 < length - 0.05:
        d = rng.uniform(0.12, 0.22)
        n = seconds(d)
        f = np.linspace(rng.uniform(350.0, 600.0), rng.uniform(800.0, 1500.0), n)
        src = noise(rng, d)
        sq = np.zeros(n)
        r = np.exp(-1.0 / (0.004 * RATE))
        y1 = y2 = 0.0
        for i in range(n):  # a two-pole resonator whose frequency slides: the mouth opening
            w = 2 * np.pi * f[i] / RATE
            y = (1 - r) * src[i] + 2 * r * np.cos(w) * y1 - r * r * y2
            y2, y1 = y1, y
            sq[i] = y
        sq *= envelope(d, 0.01, d * 0.35) * 8.0
        bite = place(d + 0.05, (sq, 0.0, 0.0), (wet_crunch(rng, d, 40.0, 0.3), 0.01, -4.0))
        for _ in range(int(rng.integers(1, 4))):
            click = filt(noise(rng, 0.004), "highpass", 2500.0, 2) * envelope(0.004, 0.0001, 0.0008)
            at = int(rng.uniform(0.0, d) * RATE)
            bite[at : at + click.size] += click[: bite.size - at] * 0.5
        bite = fade(bite, 0.002, 0.04)
        at = seconds(t0)
        n = min(bite.size, out.size - at)
        out[at : at + n] += bite[:n]
        t0 += step * rng.uniform(0.8, 1.2)
    return out


def scrape(rng: np.random.Generator, length: float, rate_from: float, rate_to: float) -> np.ndarray:
    """Hoof or bone dragged over wood and metal: stick-slip pulses (rate sliding) ringing a few hard resonances,
    with a gritty noise band."""
    n = seconds(length)
    rate = np.linspace(rate_from, rate_to, n) * (1.0 + 0.2 * filt(rng.standard_normal(n), "lowpass", 20.0, 2) * 6.0)
    phase = np.cumsum(np.maximum(rate, 10.0) / RATE)
    pulses = np.diff(np.floor(phase), prepend=0.0) * rng.uniform(0.4, 1.0, n)
    body = sum(resonator(pulses, f, d) * g for f, d, g in ((870.0, 0.02, 1.0), (2150.0, 0.015, 0.7), (3700.0, 0.01, 0.4)))
    grit = filt(noise(rng, length), "bandpass", (1500.0, 6000.0), 2) * 0.05
    swell = np.sin(np.pi * np.arange(n) / n) ** 0.5
    return (body / (np.abs(body).max() + 1e-12) + grit) * swell


def build_cow(lib: Path, src: Path, out: Path) -> list[Path]:
    rng = np.random.default_rng(6006)
    k = src / "kenney_impact"
    snarls = [load(lib / "lib" / f"monster_snarl_{i}.ogg") for i in range(1, 7)]
    bellow = load(lib / "cow_bellow.wav")
    moo = load(lib / "cow_moo.wav")
    thuds = [load(k / f"impact_punch_heavy_{i:03d}.ogg") for i in range(5)]
    soft = [load(k / f"impact_soft_heavy_{i:03d}.ogg") for i in range(5)]
    files: dict[str, np.ndarray] = {}

    def formants(vowel_from: tuple[float, float, float], vowel_to: tuple[float, float, float], length: float) -> list[tuple[np.ndarray, float]]:
        return [(contour([(0.0, a), (length, b)], length), bw) for a, b, bw in zip(vowel_from, vowel_to, (120.0, 220.0, 380.0))]

    # Idle: a slow wet huff through the nose, a low grumble under it, a lick of the lips. Close and unsettling, quiet.
    for v in range(1, 5):
        length = rng.uniform(1.6, 2.4)
        breath = filt(noise(rng, length), "bandpass", (180.0, 1100.0), 2) * contour([(0, 0), (0.25, 1), (length * 0.6, 0.6), (length, 0)], length)
        grumble = growl(rng, length, contour([(0, 48.0), (length, 42.0)], length), formants((320, 650, 1100), (300, 600, 1000), length), 26.0, 0.7, 2.0)
        grumble *= contour([(0, 0), (0.4, 0.8), (length - 0.3, 0.5), (length, 0)], length)
        lick = chew(rng, 0.5, 4.0)
        files[f"cow_idle_{v}"] = place(length + 0.2, (breath, 0.0, -2.0), (grumble, 0.1, -6.0), (lick, length * rng.uniform(0.3, 0.6), -10.0),
                                       (sub_throb(length, 36.0, 0.8) * contour([(0, 0), (0.5, 1), (length, 0)], length), 0.0, -14.0))
    # Alert: a sharp snort, then a rising, choking bellow that breaks into a growl, with a thump in the chest.
    for v in range(1, 4):
        length = rng.uniform(1.4, 1.9)
        snort = filt(noise(rng, 0.25), "bandpass", (300.0, 3000.0), 2) * envelope(0.25, 0.01, 0.06)
        rise = contour([(0, 55.0), (0.5, 95.0), (length * 0.8, 120.0), (length, 80.0)], length)
        call = growl(rng, length, rise, formants((300, 700, 1200), (700, 1150, 2300), length), 38.0, 0.55, 4.0)
        call *= contour([(0, 0), (0.12, 1), (length - 0.25, 0.9), (length, 0)], length)
        snarl = resample(snarls[v], 0.72)
        thump = filt(thuds[v], "lowpass", 400.0, 2)
        files[f"cow_alert_{v}"] = place(length + 0.4, (snort, 0.0, -3.0), (thump, 0.18, -4.0), (call, 0.2, 0.0),
                                        (snarl, 0.35, -5.0), (soft_clip(resample(moo, 0.62), 3.0), 0.25, -10.0))
    # Transform: bones snapping faster and faster, flesh tearing, a stretched groan sliding down into a roar,
    # an infrasound throb that speeds up like a heart.
    for v in range(1, 3):
        length = 4.2
        cracks = np.concatenate([wet_crunch(rng, 1.4, 25.0), wet_crunch(rng, 1.4, 60.0), wet_crunch(rng, 1.4, 120.0)])
        cracks *= contour([(0, 1.0), (3.4, 1.0), (length, 0.0)], length)[: cracks.size]
        tear = filt(noise(rng, length), "bandpass", (200.0, 1400.0), 2) * contour([(0, 0), (1.5, 0.3), (2.8, 1.0), (3.6, 0.4), (length, 0)], length)
        groan = soft_clip(resample(bellow, 0.42 + 0.04 * v), 3.5)
        dive = growl(rng, length, contour([(0, 95.0), (2.0, 70.0), (3.2, 45.0), (length, 40.0)], length),
                     formants((750, 1150, 2400), (320, 650, 1000), length), 30.0, 0.7, 5.0)
        dive *= contour([(0, 0), (1.0, 0.2), (2.6, 0.8), (3.4, 1.0), (length, 0)], length)
        throb = sub_throb(length, 33.0, 1.0) * contour([(0, 0.4), (length - 0.5, 1.0), (length, 0.0)], length)
        faster = sub_throb(length, 33.0, 3.5) * contour([(0, 0), (2.5, 0.2), (length - 0.5, 1.0), (length, 0.0)], length)
        files[f"cow_transform_{v}"] = place(length + 0.3, (cracks, 0.0, -3.0), (tear, 0.0, -10.0), (groan, 0.6, -5.0),
                                            (dive, 0.0, -1.0), (throb, 0.0, -9.0), (faster, 0.0, -9.0), (chew(rng, 1.2, 5.0), 1.0, -8.0))
    # Roar: a huge, distorted, low roar that opens from "oo" to "aa" and back, with a pitched-down snarl in it,
    # sub-bass that swells, and the air of the breath on top.
    for v in range(1, 4):
        length = rng.uniform(2.2, 2.8)
        f0 = contour([(0, 50.0), (0.4, 70.0 + 6 * v), (length * 0.7, 64.0), (length, 44.0)], length)
        roar = growl(rng, length, f0, formants((320, 650, 1000), (700, 1100, 2200), length * 0.6), 34.0 + 3 * v, 0.6, 4.0)
        roar = filt(roar, "lowpass", 3200.0, 2)
        roar *= contour([(0, 0), (0.15, 1), (length - 0.5, 0.85), (length, 0)], length)
        under = soft_clip(resample(snarls[(v + 2) % 6], 0.55), 4.0)
        sub = sub_throb(length, 31.0 + v, 0.0, 0.0) * contour([(0, 0), (0.4, 1), (length - 0.4, 0.8), (length, 0)], length)
        air = filt(noise(rng, length), "highpass", 1200.0, 2) * contour([(0, 0), (0.2, 1), (length, 0)], length)
        files[f"cow_roar_{v}"] = place(length + 0.3, (roar, 0.0, 0.0), (under, 0.08, -4.0), (sub, 0.0, -5.0), (air, 0.0, -26.0))
    # Chase loop (4 s, seamless): two heavy, wet breaths, a low growl under them, a throb twice a second, a scrape.
    length, overlap = 4.0, 0.5
    total = length + overlap
    breaths = np.zeros(seconds(total))
    for start in (0.1, 2.1, 4.1):
        d = 1.6
        b = filt(noise(rng, d), "bandpass", (220.0, 1400.0), 2)
        b = resonator(b, 520.0, 0.015) * 3.0 + b
        b *= contour([(0, 0), (0.5, 1.0), (0.8, 0.4), (1.2, 0.9), (d, 0)], d)
        at = seconds(start)
        n = min(b.size, breaths.size - at)
        breaths[at : at + n] += b[:n]
    bed = growl(rng, total, contour([(0, 46.0), (total / 2, 52.0), (total, 46.0)], total),
                formants((320, 650, 1050), (380, 720, 1200), total), 28.0, 0.75, 3.0)
    throb = sub_throb(total, 34.0, 2.0)
    scr = place(total, (scrape(rng, 0.9, 140.0, 320.0), 2.6, 0.0))
    files["cow_chase_loop"] = seamless(place(total, (breaths, 0.0, -1.0), (bed, 0.0, -7.0), (throb, 0.0, -6.0), (scr, 0.0, -14.0),
                                             (chew(rng, total, 1.2), 0.0, -16.0)), length, overlap)
    # Kill hit: a heavy body blow, bones crushed in a burst, a wet tearing bite and two chomps, a snarl into it.
    for v in range(1, 4):
        length = 1.4
        blow = place(0.6, (thuds[v], 0.0, 0.0), (soft[v], 0.0, -2.0))
        crush = wet_crunch(rng, 0.45, 260.0, 0.8) * contour([(0, 1.0), (0.45, 0.0)], 0.45)
        bite = chew(rng, 0.9, 3.0)
        snarl = soft_clip(resample(snarls[v + 1], 0.68), 3.0)
        files[f"cow_kill_hit_{v}"] = place(length, (blow, 0.0, 0.0), (crush, 0.01, -2.0), (bite, 0.2, -4.0), (snarl, 0.05, -7.0))
    targets = {"idle": -24.0, "alert": -18.0, "transform": -16.0, "roar": -14.0, "chase": -20.0, "kill": -13.0}
    written: list[Path] = []
    for name, x in files.items():
        kind = name.split("_")[1]
        y = filt(x, "highpass", 25.0, 2)  # below 25 Hz nothing but excursion: keep the sub at 30-40 Hz and up
        if kind in ("kill", "transform", "roar"):
            # Thicken the hits so they reach their loudness without spiky peaks: normalise, then saturate softly.
            y = soft_clip(y / (np.abs(y).max() + 1e-12) * 1.6, 1.6)
        y = level_to(y, targets[kind], -1.5)
        is_loop = name.endswith("_loop")
        if not is_loop:
            y = fade(y, 0.003, 0.08)
        else:
            print(f"  {name}: seam jump {loop_check(y):.3f} x RMS")
        path = out / "sfx" / "cow" / f"{name}.wav"
        write(path, y, rng, loop=is_loop)
        written.append(path)
    return written


# ---------------------------------------------------------------- re-level existing one-shots

# Loudest-window loudness (LUFS) for own files that were far too hot or clipped (see docs/AUDIO_PASS.md section 1).
RELEVEL: dict[str, float] = {
    "sfx/vehicles/crank.wav": -18.0, "sfx/vehicles/cough.wav": -20.0, "sfx/vehicles/glug.wav": -22.0,
    "sfx/vehicles/jack.wav": -22.0, "sfx/vehicles/ratchet.wav": -22.0, "sfx/vehicles/reload.wav": -22.0,
    "sfx/vehicles/rummage.wav": -22.0, "sfx/vehicles/slurp.wav": -22.0, "sfx/vehicles/dry_click.wav": -24.0,
    "sfx/vehicles/shot.wav": -14.0,
    "sfx/radio/squelch_on.wav": -22.0, "sfx/radio/squelch_off.wav": -22.0, "sfx/radio/static_burst.wav": -22.0,
    "sfx/radio/crackle.wav": -24.0, "sfx/radio/dial_click.wav": -24.0, "sfx/radio/relay_tick.wav": -24.0,
    "sfx/radio/switch_clack.wav": -22.0, "sfx/radio/arc.wav": -16.0, "sfx/radio/trip_buzz.wav": -20.0,
}


def relevel(out: Path) -> list[Path]:
    rng = np.random.default_rng(7007)
    written: list[Path] = []
    for name, target in RELEVEL.items():
        path = out / name
        x = load(path)
        write(path, level_to(x, target, -1.5 if "shot" in name or "arc" in name else CEILING_DB), rng)
        written.append(path)
    return written


# ---------------------------------------------------------------- main

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("parts", nargs="*", default=["steps", "bike", "radio", "cow", "level"])
    parser.add_argument("--src", type=Path, default=Path("audio_source/cc0"))
    parser.add_argument("--out", type=Path, default=Path("assets/audio"))
    args = parser.parse_args()
    builders = {
        "steps": lambda: build_steps(args.src, args.out),
        "bike": lambda: build_bike(args.out),
        "cow": lambda: build_cow(args.out / "sfx", args.src, args.out),
        "level": lambda: relevel(args.out),
    }
    for part in args.parts:
        if part not in builders:
            parser.error(f"unknown part {part}; known: {', '.join(builders)}")
        files = builders[part]()
        print(f"{part}: {len(files)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
