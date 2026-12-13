---
name: gd-sfx
description: "Use when creating, tuning or exporting sound effects, footsteps, ambience loops or stingers for the Godot game: layered synth designed as JSON, rendered to WAV, loop points, level, spectrogram checks, Godot 4.7 export with AudioStreamRandomizer."
---

# Synthesized SFX as data (Godot 4.7)

A trimmed, local-only copy of the MIT-licensed `sound-effects` tool (see `LICENSE`): sounds are JSON (layers of oscillators, FM,
noise, modal resonators, wind and drops, plus an effects chain). One command renders variants, levels the set, measures it and
exports files Godot imports. Python 3 with NumPy only; no network, no keys, no downloads, no other programs
(FFmpeg only if you pass `--ffmpeg PATH` for Ogg). In-engine playback, buses and 3D: `gd-audio-system`. Third-party files:
`gd-sfx-licensing`. Import settings and folders: `gd-assets-pipeline`.

`SFX = python -I <skill>/scripts/sfx.py`. Check once: `SFX doctor` (Python, NumPy, a test render).

## Workflow
1. **Brief**: what makes the sound, how it ends, mono (3D one-shot) or stereo (non-positional ambience), one-shot or loop, how loud
   relative to the others.
2. **Design as data**: start from `recipes/horror_psx.json` (32 sounds, see table), or build a file with `scripts/sfxkit.py`
   (`tone noise fm wind modal thump rumble crack whoosh`, `sound`, `muffled`, `save`) or write JSON by hand
   (`references/project-format.md`). Ready recipes: `SFX recipes` (impact, ambience; `--name X --layers` prints editable layers).
3. `SFX validate FILE` (every error has its path). `SFX render FILE --output NEW_FOLDER [--sound ID]`: the folder must be new;
   use a fresh name per iteration (`r1`, `r2`); never render into the game project. A render holds 24-bit 48 kHz masters, `check.json`,
   `resolved.json` and a `.gdignore`. Reverb makes a full set take about 80 s; one sound takes seconds.
4. **Inspect** (`references/checks.md`): `SFX check RENDER --traits`, `SFX spectrogram RENDER --sound ID` (PNG you can read
   with the image viewer), `SFX readout RENDER --sound ID [--from S --to S] [--view decay]`. Fix flags or mark designed exceptions.
5. **User listens.** You cannot hear: the numbers catch clicks, cut ends, loop seams, level and brightness, not whether it is scary
   or believable. Give the user the render folder and what to listen for; revise from their words.
6. `SFX export RENDER --target godot --output NEW_FOLDER --res-path res://assets/audio/sfx/synth`: 16-bit 48 kHz WAVs, one
   `AudioStreamRandomizer` `.tres` per sound with variants, `manifest.json` (loop points, levels after encoding). Copy the
   folder into the game, let Godot import, then record the files in the credits as own work.

## Authoring rules that matter
- One-shots: mono for `AudioStreamPlayer3D`; loops: `"use": "loop"`, `loop.seconds` 1-60; beds (osc/fm/noise/wind, whole length)
  must start and end on the same curve values; events (creaks, chirps, a heartbeat) are folded onto the loop and need a quiet
  bed under them (else `loop_halves`).
- Level: `level: {mode: match, target_lufs: -16, ceiling_dbtp: -1, limit_db: 6}` and `trim_db` per sound sets the mix hierarchy
  (loudest sound 0, quiet ambience -20). `trim_db` is -24..+6.
- Variants: `variants` 1-16 and `vary` (pitch_cents, time_pct, cutoff_cents, gain_db); variant 1 keeps the written values;
  the `seed` makes a render repeat exactly.
- Narrow noise bands are quiet: raise `gain_db` +10..20 dB after filtering. Low sounds need a harmonic one octave up to survive
  small speakers (`check --traits` `small` column). Roughness (growl, creak) = `tremolo` 15-150 Hz on a saw.
- Modal material: `t_d` decay (wood about 3, glass about 126, steel about 447); see `references/project-format.md`.

## Horror set `recipes/horror_psx.json` (details: `references/horror-sounds.md`)
Rendered with this tool (all 124 files), measured for level, loop seams and flags (3 left, all heartbeat `buried_event`: the beats are the whole loop, a false positive); spectrograms read for six of them. None heard.
| group | ids |
|---|---|
| footsteps (6 variants) | `step_wood` `step_concrete` `step_dirt` `step_metal` (+ `_muffled` of wood, concrete) |
| doors, handheld | `door_creak` `door_slam` `flashlight_on` `flashlight_off` |
| body | `heartbeat_slow` `heartbeat_fast` (loops) `breath_calm` `breath_panic` `gasp` |
| creatures, scares | `growl_near` `growl_distant` `bellow_cow` `stinger_swell_hit` `jumpscare_hit` |
| objects | `glass_shatter` `thrown_wood` `thrown_metal` `thrown_soft` |
| loops, stereo | `amb_barn_night` `amb_room_hum` `amb_night_outside` |
| muffled copies | `door_creak` `growl_near` `heartbeat_slow` `breath_calm` `breath_panic` (`_muffled`) |
Treat them as a starting layer or placeholder for organic sounds and as final candidates only for mechanical, low or abstract
ones; the weak points are listed in `references/horror-sounds.md`.

## Godot notes
- Verified by loading exported files in Godot 4.7.2 (headless): a WAV loop imports as `loop_mode` forward, `loop_begin` 0,
  `loop_end` = length, `mix_rate` 48000; the `.tres` loads as `AudioStreamRandomizer` with its streams. Not verified: how the
  loop seam sounds in the running game.
- Masters are 48 kHz only (no 44.1 kHz export); Godot resamples at playback. The project's `Sfx` class (`game/audio/sfx.gd`)
  loads `lib/<name>.ogg` and picks `name_N` itself: either play the exported `.tres` as the stream (it picks a variant without immediate repeats; it writes
  `random_pitch` 1.0 = no pitch jitter, so keep the player's own `pitch_scale` jitter) or convert and rename to that scheme; do not mix the two for one sound.
- Ogg: `SFX export RENDER --target godot --formats ogg --ffmpeg C:\path\ffmpeg.exe --output NEW` (explicit path only; the tool
  never looks for FFmpeg). Ogg carries no loop points: set Loop in the Import dock; the `seam` flag then is expected. Keep loops as WAV.
- Short one-shots stay WAV (no decode cost); long ambience as WAV only if memory allows (20 s stereo is 3.8 MB), else Ogg.

## Sources and licences
Synthesized sounds are own work (row `own` in `gd-sfx-licensing`). Real recordings for grounded sounds: Freesound with the CC0
filter, Kenney, OpenGameArt CC0, downloaded by hand into a separate folder, recorded in `assets/audio/CREDITS.md`, run through
`gd-sfx-licensing`'s gate. No script in this skill talks to the network.

## Music
Not generated here. The project has `tools/make_music.py` for drones and the farmer's hum; for loops with a sound-design
flavour, a `use: loop` bed (`amb_room_hum` style) works as a drone.

## Removed from the upstream tool
Network download (FSD50K), Surge XT and FluidSynth bridges, HTML audition pages, recorded-sample and voice layers, music and MIDI,
non-Godot export targets, UI/retro/sci-fi/magic recipes. `scripts/sfx.py` commands: `recipes validate expand render check
export spectrogram readout doctor`.
