---
name: gd-capture
description: "Use to look at the running game visually or do visual QA: capture screenshots and short videos of a Godot 4.7 project from the command line (--write-movie), review frames and iterate on visual defects."
---

# gd-capture

Sources: Godot docs "Creating movies" (docs.godotengine.org, tutorials/animation/creating_movies), godogen's
engine-guide (godot.md, godot-gdscript.md), and runs on this machine (Windows 11, Godot 4.7.2, scratch project).
Marks: **verified** = I ran it here; **docs** = stated by the Godot docs; **godogen** = stated by godogen, not run here;
**untested** = not confirmed.

## Setup

Use the console exe so stdout/stderr are captured, and run Godot in a real window (not `--headless`):
`GODOT_BIN='D:/godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'`.
Import once first on a fresh clone and after adding a `class_name`: `"$GODOT_BIN" --headless --path PROJECT --import`.

## Capture commands

Movie Maker mode renders non-real-time at a fixed timestep: one saved frame per step, no dropped frames (docs).

```bash
# PNG sequence + WAV, 12 frames at 30 fps, main scene (verified)
"$GODOT_BIN" --path PROJECT --write-movie captures/run1/f.png --fixed-fps 30 --quit-after 12
# a specific scene as the positional argument (verified)
"$GODOT_BIN" --path PROJECT res://levels/test_room.tscn --write-movie captures/run1/f.png --fixed-fps 30 --quit-after 90
# single AVI (MJPEG + uncompressed audio, 4 GB limit; verified it writes). Extension picks the format (docs): .png, .avi, .ogv
"$GODOT_BIN" --path PROJECT --write-movie captures/run1/clip.avi --fixed-fps 30 --quit-after 90
```

- `--quit-after N` quits after N rendered frames, so seconds = N / fps (verified: 12 frames, 12 files).
- Relative output paths are relative to the **project folder**, not the shell's cwd (docs). Absolute paths also work (docs).
- PNG mode writes `f00000000.png`, `f00000001.png`, ... and `f.wav` beside them (verified; naming per docs).
  OGV (Theora/Vorbis, recommended by docs) records only in editor builds, which the standard exe is (docs; OGV run untested here).
- `--fixed-fps` overrides the project's Movie Writer FPS. Keep Movie Writer mix rate divisible by the fps to avoid audio drift (docs).
- Window size, not the scene, sets the output size. In my test `--resolution 640x360` did **not** change it (stayed 1152x648,
  the project default); the docs say it applies for `disabled`/`canvas_items` stretch mode. To change size, set
  `display/window/size/viewport_width` and `viewport_height` in the project (untested) or just downscale afterwards.
- Frames land in the folder you name. Old frames are **not** cleared: a re-run with fewer frames leaves the previous run's
  extra files (verified). Write each run to a fresh folder (`captures/run2/`).
- Keep captures out of tracked assets (e.g. `captures/` ignored by git) and never inside a folder Godot imports.

### Driving what gets recorded

- Do not record live play: the mode is not meant for real-time gameplay and audio is silent while recording (docs).
- The first movie frame renders before `_process` runs, so place the camera and set state in `_ready()` or earlier (godogen).
  Nodes added in a `SceneTree` script's `_initialize()` get their own `_ready()` later, which can overwrite values you set (godogen).
- Make a dedicated capture scene or script under `tools/` (not shipped) that loads the level, puts the camera at fixed
  viewpoints, and advances by frame count. Fixed viewpoints make before/after comparisons valid. Input is driven from that
  script, not live keys (godogen). Do not edit gameplay scenes to make capture easier.
- For CowHorror multiplayer code (ENet/Steam, host-owned world): capture solo/offline. Behaviour of network code under the
  fixed-fps non-real-time mode: untested.
- End the run with `--quit-after` or `get_tree().quit()`. Stopping with F8 or Ctrl+C can leave an AVI without duration (docs).

## Feeding frames back for visual review

1. Read the PNGs with the Read tool (it displays images). Do not read every frame: pick first, a few mid frames and the
   last, plus every frame where something changes.
2. A contact sheet of every 4th frame, 3 across (verified with ffmpeg 9.1 on this machine; ffmpeg is already installed):
   `ffmpeg -v error -y -framerate 30 -i captures/run1/f%08d.png -vf "select='not(mod(n\,4))',scale=384:-1,tile=3x1" -frames:v 1 captures/run1/sheet.png`
3. Video for the user (verified): `ffmpeg -v error -y -framerate 30 -i captures/run1/f%08d.png -i captures/run1/f.wav -c:v libx264 -pix_fmt yuv420p -shortest captures/run1/v.mp4`
4. Blank/empty check as numbers: godot-toolkit `inspect_image` (project-relative path) or a scenario `screenshot` step with
   `expect`. `run_scenario.py` switches to a real window by itself when a scenario has a screenshot step.
5. Software Vulkan (llvmpipe/lavapipe) is fine for stills but not for video (godogen).

## Silent-failure traps (pass the build, break at runtime)

- `--headless` with `--write-movie` crashes with a C++ backtrace and writes at most a `.wav` (verified on Windows; godogen reports the same on macOS).
- A GDScript `SCRIPT ERROR` aborts only that function; the game keeps running and exit code stays 0 (godogen). Capture
  stdout and grep it for `SCRIPT ERROR`/`ERROR:` (or use godot-toolkit `run_project.py --no-headless --log-file`), then fix before judging pictures.
- A shader that fails to compile renders as the default material with no draw-time error (verified in godot-toolkit work). Run
  godot-toolkit `lint_project.py` and `validate_project.py` before capturing.
- A new `class_name` is invisible to other scripts until `--import` has run (godogen).
- Missing/bad references (`$Path`, input action names, `res://` paths) fail only on the path that runs: lint first.
- `:=` on an untyped right-hand side (`load(...).instantiate()`, Dictionary/Array reads, `abs/clamp/lerp/min/max`) is a parse
  error; annotate the type or use `absf`, `clampf`, `lerpf`, `maxi` (godogen).
- Procedural meshes need normals (`SurfaceTool.generate_normals()`) to receive shadows; `CULL_DISABLED` as a fix hides the
  real winding bug (godogen).
- `.gdignore` in a folder silently excludes it from import (godogen). Never put it in `assets/`.
- Window size is clamped by the display resolution; use the viewport stretch settings to render higher (docs).
- CowHorror renders the 3D world into a 640x360 SubViewport with a PS1 shader and keeps UI sharp (README): judge pixel
  look at the final window size, and look at UI and world separately.
- On macOS a fatal error hangs (godogen): irrelevant here, but wrap runs in `timeout 120` anyway so a stuck run cannot block.

## Visual feedback loop

1. Render: validate (lint) -> capture to a new folder -> contact sheet.
2. Look: Read the sheet, then individual frames at full size for anything suspicious.
3. List defects as a numbered list, each with frame number and location: e.g. "f00000042: floor texture stretched on the
   left wall", "frame 0: black frame", "UI text overlaps the hotbar". Check at least: black/blank or flat-grey frames;
   too dark to read or blown-out highlights; missing textures (white, magenta, default grey); z-fighting and flicker between
   consecutive frames; objects floating, clipping, or camera inside geometry; texture scale mismatch between props; shadow
   absence; unintended aliasing or shimmer; UI overlap or cut-off text; PS1 warp/jitter that looks like a bug.
4. Fix the cause in the project (smallest change), lint, then re-render from the **same viewpoints** into a new folder.
5. Compare the same frame numbers old vs new; mark each defect fixed, still there, or new. Stop when the list is empty or
   after 3 rounds, and report what remains. Report paths of the final frames, the commands run, and anything untested.

Per the global rules, anything that goes to people gets reviewed by a different agent (qa-engineer): give it the final
frames and the defect list, not your conclusion.
