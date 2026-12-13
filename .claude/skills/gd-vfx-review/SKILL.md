---
name: gd-vfx-review
description: "Use after an effect is built to judge it from rendered frames: capture a filmstrip with --write-movie, score nine criteria (read, timing, layering, shape change, motion, placement, tail, identity, coherence) in a fresh reviewer context, return a JSON verdict with one fix."
---

# gd-vfx-review (independent filmstrip review)

Distilled from the `vfx-review` skill of kanaworksai-hue/effekseer-vfx-skill (MIT). The Effekseer, Seedance and video-model parts were
dropped; only the rubric and the verdict format remain. Pair with gd-vfx (building effects) and gd-capture (frame capture). The
reviewer judges pixels, never the author's code or intent: the author does not score their own effect.

## 1. Render the filmstrip

Use a dedicated capture scene under `tools/` (not shipped): fixed camera framing the effect from a gameplay distance, the effect
triggered in `_ready()` or on a frame count, a dummy at player height when placement matters, the game's real lighting (dark) and the
real 640x360 low-res pipeline with dither on. Run it in a real window (never `--headless`) with Movie Maker mode, as in gd-capture:

```bash
GODOT='D:/godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'
OUT=D:/CowHorror/captures/review/blood_splash_r1          # a fresh folder per round: old frames are not cleared
timeout 120 "$GODOT" --path D:/CowHorror res://tools/capture/effect_room.tscn --write-movie "$OUT/f.png" --fixed-fps 60 --quit-after 120
```

(`--write-movie`, `--fixed-fps`, `--quit-after`, relative paths relative to the project folder: verified in gd-capture.) Frames are
`f00000000.png`, `f00000001.png`, ... at 60 FPS from the effect's start. Build a strip, one tile every STEP frames (STEP 4 = 15
tiles per second of effect; use STEP 2 for flashes under 0.3 s):

```bash
ffmpeg -v error -y -framerate 60 -i "$OUT/f%08d.png" -vf "select='not(mod(n\,4))',scale=320:-1,tile=6x3" -frames:v 1 "$OUT/strip.png"
```

(`ffmpeg` is installed on this machine; the same select/scale/tile pattern was verified at 30 fps in gd-capture; 60 fps and the 6x3 grid
are untested.) Tile *i*, counting from 0 left to right and top to bottom, is frame *i x STEP*. Tiles are not labelled: give the reviewer
the STEP. Optional second strip: darker or brighter ambience (the clean preset, or the brightest room the effect appears in) to see
glow and contrast. If the effect was made with gd-vfx, its own render sheet (12 frames, high camera row, 60 fps motion strip) can
serve as the strip. For individual full-size frames, hand over the PNGs by path (`f%08d.png` numbers, `i x STEP`).

Check stdout first: `SCRIPT ERROR`, `SHADER ERROR`, a blank or magenta strip means fix the build before reviewing (gd-capture
"silent-failure traps").

## 2. The brief for the reviewer

Start a fresh subagent (qa-engineer or a general agent) with only: the strip path(s), STEP and fps, the effect's id, its category
(hit, blood, light, fog, scare flash, ambient, post effect...), its duration, the intended peak frame and the one-sentence design.
Do not pass code, specs, node names or your own opinion of the result. The reviewer opens every image with the image reader,
scores from what is visible, and if an image is missing says so rather than scoring from the text.

## 3. Rubric (each 0-3)

0 missing or wrong; 1 present but weak, a player would not notice; 2 clearly works; 3 reads instantly and has its own identity.

| id | Question | Look at |
|---|---|---|
| `read` | From the first lit tile alone, what is it (blood hit, flare, light dying, fog, scare)? | first 2-3 lit tiles |
| `timing` | Anticipation, contact, body, secondary, dissipation? Contact is the brightest moment, only 2-5 frames? (Slow build for fades, charges and dying lights.) | tile index against the intended peak |
| `layering` | At the strongest tile: a hot core, a saturated body, a darker rim or residue, not one flat colour? | peak tile; the second strip |
| `shape_change` | Does the main shape erode, sweep or distort, or only scale and fade like a sticker? | main shape across consecutive tiles |
| `motion` | Do secondary particles burst fast then slow and move as the element should (blood falls, dust drifts, embers rise, smoke billows)? | secondary particles across tiles |
| `placement` | Do decals, mist and impacts sit on or under the surface rather than beside it or floating, at the right scale next to the 1.8 m player dummy? | all tiles |
| `tail` | Does the last third still show deliberate dissipation, or is it empty or cut off? | last third |
| `identity` | Distinguishable from other effects of its category if recoloured grey? | whole strip |
| `coherence` | One palette family, one shape language, one motion vocabulary, matching the PS1 look (chunky pixels, limited colours, no smooth modern gradients that the dither will wreck)? | whole strip |

Purpose exceptions: looping ambient effects (fog, dust, torch) have no contact beat, so score `timing` on the loop seam and the
breathing, and judge `tail` as the fade after release if it has one; a full-screen flash judged on `timing` (1-3 tiles), `read`
and the no-more-than-three-flashes-per-second photosensitivity rule; heals, shields and charges build inward and need no white flash;
a projectile strip ends at arrival.

## 4. Output and what the author does with it

The reviewer returns exactly one JSON object (the author saves it as `captures/review/<id>_rN.json`, git-ignored):

```json
{"id": "blood_splash",
 "scores": {"read": 2, "timing": 3, "layering": 1, "shape_change": 2, "motion": 3, "placement": 3, "tail": 2, "identity": 2, "coherence": 3},
 "worst": "layering",
 "fix": "At tile 3-5 the splash is one flat red; add a bright wet core for 2 frames and a near-black rim on the decal.",
 "verdict": "iterate",
 "observed_tiles": [0, 2, 3, 5, 8, 11, 17]}
```

- Every criterion gets an integer 0-3; `worst` names a lowest one; `verdict` is `iterate` if any score is below 2, else `ship`.
- `fix` is ONE concrete change for the worst criterion in build terms (which layer, which timing, which texture), naming tiles.
  One class of problem per round.
- `observed_tiles` lists what the reviewer actually looked at. The reviewer's id is its own agent name, never `author` or `self`.

Loop: apply the single fix, re-render into a new folder, re-review (a fresh reviewer, or send the comparison strip with the previous
round above the new one). Stop at `ship` or after 3 rounds and report the remaining scores. A `ship` verdict is not an art
sign-off: the user judges the art; this only catches what a distracted author misses.
