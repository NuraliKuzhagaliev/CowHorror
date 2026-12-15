# Zorka: the five bodies (S0 to S4)

Source art: `assets/models/zorka/` (copied from `Zorka_Skull`, originals left in place; the art notes are in
`assets/models/zorka/ASSETS.md`). Made with OpenAI Codex (mesh, textures, skeleton, animation), no outside game assets.
Code: `game/monsters/zorka_clips.gd` (rules and tables), `game/monsters/zorka_form.gd` (the node), `Zorka` (wiring).
Tests: `tests/test_zorka_form.gd`. Look-check tool: `tools/capture_zorka.tscn`.

## What is in the project

| Stage | Model | Atlas of the body and eyes | Parts shown |
|---|---|---|---|
| S0 normal | `models/char_zorka_quadruped.glb` | `tex_zorka_body_s0.png` | all `zorka_hide_*` |
| S1 wounded | same | `tex_zorka_body_s1.png` | hide right, face, glint; the `_s1` wound, ribs, shin, neck flap |
| S2 skull | same | `tex_zorka_body_s2.png` | no `zorka_hide_*`; the `_s1` and `_s2` parts (skull, spine, socket, rim, flaps) |
| S3 spider | `models/char_zorka_s3_spider.glb` | `tex_zorka_body_s2.png` | everything the model has |
| S4 biped | `models/char_zorka_s4_biped.glb` | `tex_zorka_body_s4.png` | everything the model has |

All small parts use `tex_zorka_parts.png`. All 28 clips are in the three models (15 + 8 + 5).

## How it works

- `ZorkaForm` builds a stage's model the first time it is needed, hides the other models, shows the parts of the stage,
  sets the textures and plays the clip. Each instance duplicates its materials, so two Zorkas can be in different stages.
- The models look down +Z; the node turns them by PI so the face is at -Z like everything else in the game.
- PS1 look: the body goes through `PsxMaterial` (vertex snapping, affine warp, nearest). The exporter marks every material
  double-sided, but only the cut-out small parts really are, so the body is set to single-sided to let the PS1 shader take it.
  The glowing eyes and the cut-out parts cannot use the shader, they keep nearest filtering.
- Clips: the imported clips are all one-shots and carry one key more than the cycle. The table (`ZorkaClips.CLIPS`) says
  which loop and how long; loops are cut to the table length so the seam is clean.
- Walking speed is matched to the feet: the clip plays at `real speed / the clip's ground speed` (0.5 to 2.6 times).
- The collision box changes with the stage (`ZorkaClips.BOX_SIZE`): S0 and S1 1.1 x 1.7 x 2.8 (wider than a 1 m door, goes
  through 1.4 m), S2 1.1 x 1.85 x 2.95, S3 2.45 x 2.2 x 3.15 (folded legs 1.35 x 1.9 x 3.25), S4 1.3 x 3.1 x 1.3.
  `Zorka` listens to `box_changed` and resizes its `CollisionShape3D`. The navigation agent radius was not changed.

## States of the brain and the body

| Zorka state | Body |
|---|---|
| moving (any state) | walk, trot or run by speed (`_s2` clips in S2); the spider `run_spider`; the biped walk or run |
| still and attentive (alert, chase, charge, windup, search, investigate, check spot, stunned) | `idle_stare` (spider and biped: their idle) |
| still otherwise | `idle` |
| enters ALERT | one-shot `alert` |
| enters WINDUP, and every bellow | one-shot `scream` (`scream_spider`, biped scream) |
| enters SEARCH after CHASE or CHARGE | one-shot `lose_target`; from other states `sniff` |
| catches a player | one-shot `attack` (`attack_spider`, biped attack), sent to every peer |
| BACKSTAGE | the node is hidden as before |

The state of the brain is already replicated, so every peer derives the body from it; only the stage and the attack cue
are sent. Unused on purpose: `graze` and `bash_door` (call `form.cue(Intent.BASH_DOOR)` from a door; grazing is a loop),
`turn_spider_l` and `turn_spider_r` (the body turns with the node).

## Stages and the story

- The host chooses the stage: `zorka.set_form(stage, animated)`. It is sent to every peer by a reliable RPC and repeated a
  few times a second (unreliable) for a peer that joins late. A checkpoint keeps it (`"form"` in `get_state`).
- By default the chapter chooses it (`ZorkaClips.CHAPTER_STAGE`): chapter 1 S0, 2 S1, 3 S2, 4 S3. **This table is an
  assumption of mine; change the four numbers to change the story.** `zorka.auto_form = false` switches the rule off for a
  story that sets the body by hand.
- S2 to S3 with `animated = true` plays `transform` (3.6 s): she stands still (the brain pauses), the collision grows with
  the legs, `transform_finished` is emitted, and then she idles as the spider. Every other change swaps at once; S4 pops
  in from 60 % size with a scream. When S4 appears is left to the story (ASSETS.md says the same).
- The spider with legs folded: `zorka.form.set_folded(true)` for narrow places (clip `run_spider_folded`, 1.35 m wide).
  Nothing calls it yet; a level can when the path is narrow.
- `ZorkaForm.stride(touch)` reports the foot falls of the spider (0 and 0.2 s of a cycle, folded 0 and 0.267 s). Nothing
  plays a sound or shakes the camera on it yet.

## Combat form (2026-12-16)
A hunting cow (S0-S2) decays within 10 m of her prey on one 5.6 s timeline (`zorka_combat.gd`): S0->S1 tear, S1->S2 skull
(her face falls off as a `ZorkaHead` prop and stays), spine, then the S3 spider model unfolds its legs. She trots meanwhile,
stands for the legs, then runs at `DifficultyTable.combat_chase_speed`. Alone (25 m) for 4 s she regenerates back (4 s, the
face melts). Hooks: `Zorka.caught_player`, `reach_for`/`retract` (S3 leg bones), `release_hold`. Tests: `test_zorka_combat*.gd`.

## Not done or not checked

- Chapter 5's chase cow (`Ch5ChaseCow`) and the herd cows still use the old models; the farmer is untouched.
- Real two-peer play: the stage and cues are RPCs tested only offline.
- Sound of the new moves (no new sounds), feel of the walk and the transformation in a real chase, frames per second with
  several spiders (3197 triangles and 39 bones each).
- The three small stitches the art notes list (feet under the ground in `transform` up to 6.4 mm, tight 7 mm headroom of
  `run_s2` under a 1.9 m opening) are not handled.
