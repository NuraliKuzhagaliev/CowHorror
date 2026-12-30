# Timur: the skater model

Source: `Skater.glb` and `Skater.blend` by the artist (`...\full-length-3d-character-model-render\outputs\`, left in place).
The scan was made with an image generator from the prompts in `Prompts.txt` of that folder (fictional 19-year-old, no real
person). Files in the project: `assets/models/characters/timur_skater/`

- `skater.glb`: the original scan, copied byte for byte (about 100 separate rigid meshes, no bones, A-pose with arms at 45 degrees).
- `timur_skater.glb`: what the game loads. The same meshes and the same two scan images (941 x 1672, front and back) on the
  game's skeleton, with the game's 10 clips.
- Built by `art_source/characters/timur_skater/build_timur_skater.py` (run with Blender, the command is in the script header).
  `inspect.py` next to it prints the scan's parts and bounds.

## What was done

- **Skeleton:** the 11 bones of every character of the game (`hips, spine, head, upper_arm.l/r, forearm.l/r, thigh.l/r,
  shin.l/r`), same names, axes and parenting as `alina.glb` (read only, only its armature and clips are used). The bones are
  moved to the skater's joints (hips 0.93 m like the tallest character, shoulders 1.385 m, elbows 1.095 m, hips of the legs 0.861 m,
  knees 0.494 m), so `RigMeasure` and the pose layer (bike, car, carry) work as for the others (scale 1.0).
- **Pose:** the arms of the scan are turned about the shoulders from 45 degrees to about 15, the game's rest pose. The scan is
  turned 180 degrees about Z so it looks down -Z like everybody.
- **Skinning:** by part and by place, not automatic. Head parts 100 % to `head`; hands and cuffs to the forearm; sleeves blend
  upper arm and forearm over the elbow; trousers blend hip, thigh and shin over the hip and the knee; shoes, laces, socks, cuffs
  to the shin; jacket, shirt, zips blend hips and spine over the waist; neck and collar blend spine and head.
- **Meshes:** two skinned meshes, `Body` and `Head` (cap, hair, face, ears, earring). The game hides `Head` in the first-person view.
- **Clips:** `idle, walk, run, crouch_idle, crouch_walk, jump, sit, carry, throw, interact`, the same lengths and tracks as
  the other characters (`CharacterAnimator` loops them).
- **Textures:** since 2026-12-30 he has a clean and a dirty set (`docs/CHARACTERS_P2_P4.md`). The dirty one is the artist's drawing with a
  flat wall behind it, 160 colours, 944 px wide instead of 941 (three columns said twice: the graphics card packs blocks of four); the
  original stays in `skater_*.png`, which is only for the script and the test and is not exported. Materials are set single-sided so `PsxMaterial` can
  swap them for the PS1 shader (nearest filter, vertex snapping, affine warp). The glTF exporter marks materials double-sided
  unless backface culling is on; the scan's cloth shells were checked from all sides in the game after the change.
- **Game:** `Player.BODY_MODELS[0]` (character 0, Timur) loads it. The collision is the player's capsule, unchanged.
  The old `assets/models/characters/timur.glb` (with the face photo) is not used any more and was not touched.
- **Tests:** `tests/test_timur_model.gd` (bones, clips against the donor, meshes, textures, PS1 shader, facing, a Player wearing it).
  Look-check tools: `tools/capture_timur.tscn` (all clips in a row; second argument `turn` shows him from 8 sides).

## Limits

- **13 400 triangles** (the scan's own count) against the project's 800 to 1500 for a character, and two 941 x 1672 images against
  one 256 atlas. Kept as the artist made it; it will cost on four players plus the cow. A cut-down version would need
  a decision (lower the polys, resample the scan, or both).
- Whole-limb skinning with eleven bones: the baggy sleeves and trousers bend as a tube, the jacket hem and the pouch follow the
  hips. The four fingers bend as one.
- The tattoo is on his right forearm and the bag on his right hip as in the art; the sleeve of the left arm is long over the hand.
- Not checked: all clips played in a real chase, remote players, frames per second with four of them, sound.

## Hands (added 2026-12-16)

The scan's palms, fingers and thumbs are separate parts, so the model now also has the other characters' hand bones
(`hand`, `fingers`, `thumb`, `hand_item`, `.L` and `.R`; 19 bones in all). `RigMeasure` turns and closes them as on the
human rig, so the torch, items and the handlebar sit in a closed hand instead of beside a flat one.

