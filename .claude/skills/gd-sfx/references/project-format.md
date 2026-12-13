# Project file (schema `sound-effects/1`) - the parts this trimmed copy supports

One JSON file = one set of sounds. `sfx.py validate FILE` lists every problem with its path and the nearest known field.
Times are seconds (rounded to whole samples at 48 kHz). The validator is `scripts/sfxlib/project.py`; when this file and
the validator disagree, the validator wins.

```json
{"schema": "sound-effects/1", "title": "My set", "seed": 1, "variants": 4, "channels": 1,
 "level": {"mode": "match", "target_lufs": -16, "ceiling_dbtp": -1, "limit_db": 6},
 "style": {"tilt_db": -2},
 "sounds": [{"id": "step_wood", "category": "foley", "variants": 6, "trim_db": -15,
             "vary": {"pitch_cents": 90, "time_pct": 8, "cutoff_cents": 160, "gain_db": 1.5},
             "layers": [ ... ], "chain": { ... }}]}
```

## Project fields
`schema`, `title` (1-80 chars), `sounds` are required. `seed` (any draw repeats exactly), `variants` (1-16, default 4),
`channels` (1 or 2, default 1), `level`, `style` (`tilt_db` -12..12; `space` {size, decay, mix} = a room for every sound
with no `room` of its own; a sound opts out with `"style": false`), `notes`. (`flows` is accepted and ignored: there is no audition page in this copy.)
`level.mode`: `match` (default) levels sounds by loudness; `peak` puts each file's true peak at the ceiling plus its negative
`trim_db`. With `target_lufs` (-60..0) every sound sits at that loudness plus its `trim_db` and changing one sound moves no
other; without it the set rises as far as its peakiest file allows. `limit_db` (0-12) is how much the limiter may take off
a peaky file. One-shots are measured by their loudest 200 ms, loops integrated.

## A sound
`id` (`[a-z][a-z0-9_]{0,31}`, becomes the file name), `category` (`impact`, `foley`, `ambience`, `creature`, `ui`,
`stinger`: only a label; `ui` also asserts an immediate onset), then exactly one of `recipe` (+ `params`, `vary`) or `layers`
(+ `chain`, `vary`). Optional: `use` (`one_shot` | `loop`), `loop` {seconds 1-60, default 12}, `variants`, `channels`,
`trim_db` (-24..+6), `peak_at` (seconds where the main event must be loudest; the check flags a first variant that is
elsewhere), `crackle` (true = isolated clicks are designed, not flagged), `style`, `notes`.
Variant 0 keeps the written values. `vary` for layers: `pitch_cents` (<=1200), `time_pct` (<=50, not in loops),
`cutoff_cents`, `gain_db` (per layer), and in loops `scatter_s` (each event moves by up to that many seconds).
Noise, drops and wind also differ per variant through the seed.

## A layer
`source` (required: an object `{"type": "osc", ...fields}`, fields in the table below), `start`, `length` (required, <=30 s; <=60 in loops), `pitch` (Hz or curve; required for `osc`, `fm`,
`modal` - for `modal` the lowest mode), `vibrato` {rate_hz 0.1-40, depth_cents}, `tremolo` {rate_hz 0.1-200, depth 0-1},
`env` (curve, or {attack, hold, decay, curve}), `filter` {type: lowpass|highpass|bandpass|notch, cutoff: Hz or curve, q},
`drive` 0-1, `gain_db`, `pan` -1..1, `spread` 0-1 (noise/drops/wind in stereo sounds).
A curve is a number or points `[t, value]` / `[t, value, shape]`, shape = `lin`, `exp` (frequencies), `db` (gains), `cos`,
`hold`; it names the segment to the next point.

## Sources
| type | fields | use |
|---|---|---|
| `osc` | wave sine/triangle/saw/square/pulse, duty, phase | tones, creaks, hum, growl body |
| `fm` | ratio, index (number or curve) | bells, bellows, metallic screech |
| `noise` | color white/pink/brown | air, breath, scuffs, rumble (a narrow band of noise is quiet: +10..20 dB gain) |
| `modal` | material rubber/wood/glass/steel or `t_d` (1-3000), modes, hardness 0-1, detune_cents, shape bar/membrane or ratios | struck objects: decay time `t_d / f` per mode; wood ~3, rubber ~3, glass ~126, steel ~447; a loaded or held metal object ~12 |
| `drops` | rate, r_min_mm, r_max_mm, size_slope, gain_slope, depth, rise, rise_cutoff | rain, dripping |
| `wind` | band_hz, turbulence, gust_hz, whistle_hz, whistle_db, whistle_q | wind, gusts, whistle |

Removed from the upstream tool (not available here): recorded `sample` layers, `instrument`, `surge`, `voice`/`babble`/
`blips`/`call`, `chip`, banks, `surge_fx`.

## Chain (runs once on the summed layers, fixed order)
`eq` {low_cut_hz, high_cut_hz, peak {hz, gain_db, q}, low_shelf / high_shelf {hz, gain_db}} - `tilt` {db} (shelves at 1 kHz) -
`saturation` {drive, mix} - `compressor` {threshold_db, ratio, knee_db, attack_ms, release_ms, makeup_db, mix} -
`delay` {time, feedback<=0.95, mix, damping_hz} - `room` {size 0.2-3, decay s, mix} (a slow feedback delay network; it is what
makes renders take minutes) - `fade` {in, out} (not in loops). Every sound then goes through a 10 Hz high-pass; a one-shot ends
5 ms after its last sample within 70 dB of its peak, faded to silence.

## Loops (`"use": "loop"`)
The file is one period whose end runs into its start; the WAV `smpl` chunk marks the whole file as a forward loop.
- A layer with `start` 0 and `length` == loop seconds is a **bed**: only `noise`, `drops`, `wind`, `osc`, `fm`. Its `pitch`,
  `env`, filter `cutoff` and fm `index` curves must end on the value they start with; `env` shapes {attack, decay} are not
  allowed on beds. Tones snap to whole cycles per loop (they move by < 1/(2 x seconds) Hz).
- Any other layer is an **event**: rendered like a one-shot and folded onto the loop (what passes the end re-enters at the
  start); it must start inside the loop. Use events for creaks, chirps, a heartbeat.
- The chain runs circularly; no `fade`; `time_pct` variation is refused (the loop keeps its length).

## Recipes (python generators, `sfx.py recipes`)
Kept: `impact.punch`, `thud`, `wood_knock`, `metal_clang`, `metal_hit`, `glass_tink`, `swing`; `ambience.rain_light`,
`rain_heavy`, `breeze`, `wind_gusty` (loops). `sfx.py recipes --name X --layers` prints a recipe as editable layers;
`sfx.py expand project.json --output p2.json` writes recipe sounds out as layers.

## Scripts that build projects
`scripts/sfxkit.py`: `tone noise fm wind modal thump rumble crack whoosh` (layers), `hp lp bp` (filters), `clip decay swell
equal_power` (envelopes), `sound` (one sound), `muffled` (a darker copy), `save` (validates, then writes). Fields a builder
does not take (`pan`, `drive`) are set on the returned dict: `layer = tone(...); layer['pan'] = -0.4`.
