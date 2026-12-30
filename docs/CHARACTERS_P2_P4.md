# Characters 2, 3 and 4 (shared rig `rig_human`)

Slots 1, 2, 3 of `PlayerRegistry.CHARACTERS` (Alina, Danil, Kira) now wear `assets/models/characters/p2|p3|p4/char_pN.glb`
(copied from the art folder; originals untouched; `ASSETS.md` of each is beside the model). Slot 0 (Timur) is unchanged.

- `game/player/human_rig.gd` (`HumanRig`): bone names, the 24-clip table (loops, seconds, drawn speeds), clip choice by speed, material prep
  (single-sided, nearest filter, so `PsxMaterial` can put the PS1 shader on). The model stands half a turn inside a holder (it faces +Z).
- `CharacterAnimator`: a human rig plays the baked clips instead of the IK layer. idle/walk/run/crouch/jump by speed
  (walk 1.4 m/s, run 4.5 m/s drawn: the game's 3.74 walk plays the run clip at 0.83x), `bike_ride`/`bike_idle` on a bike (speed scaled to
  5 m/s), `bike_idle` in a car seat, `hay_hide` / `locker_idle` in a hiding spot, `climb_ledge` for a climb.
  The bone `bike_seat` is put on the saddle marker (car: seat + 0.42 m); `camera` is the eye while riding; `hand_item.R` carries held items.
- `UpperBodyLayer`: `hold_flashlight` / `hold_phone` / `interact` play only on the chest and arm bones over the legs.
- First person: only `p2_head` / `p3_head` / `p4_head` is hidden (shadow kept) for the owner; the others see the whole body.
- p4's `hair_01`/`hair_02` are animated by her clips.
- Tests: `tests/test_human_rig.gd`. Capture helpers: `tools/capture_chars.tscn`, `tools/capture_ride.tscn`.

## Clean and dirty clothes (2026-12-30)

- `game/player/hero_look.gd` (`HeroLook`) holds one table: clean picture -> dirty picture, for the bodies and the hands of all four.
  `LevelLoader.show_level` calls `HeroLook.enter` on every peer before a level is put in place; clean are the levels in
  `CLEAN_LEVELS` (menu, chapter 1), all others are dirty. Nothing is sent over the network and nothing is saved.
- Whoever builds a hero's model calls `HeroLook.dress(model)` after `PsxMaterial.apply_to` (and before a copy of the material is made):
  `Player`, `KillBody`, `DeathScene`, `DreamFigure`. `KillPieces` caches a torn arm per set. The model and its UV are untouched.
- The pictures are painted by `python tools/heroes/make_hero_looks.py` (NumPy and ffmpeg; about a minute). Sources, never
  written to and not exported: `pN/tex_pN_body.png`, `timur_skater/skater_*.png`. Run it again for `hands` when a hand picture in a
  model changes, and correct the UV-bound places in the script when a UV changes.
- The dirty bodies of Timur, Alina and Danil replace the pictures the import took out of their glb. Their `.import` files have no
  `generator_parameters`, so importing the glb again leaves them alone.
- Look: `tools/capture_heroes.tscn` (`plain|park|steppe|farm|hands|first`). Tests: `tests/test_hero_look.gd`.

Not done / unverified: `carry`, `throw` have no clip (carry uses the walk; throw uses `interact`), `bike_mount`/`bike_dismount`/`talk`/
`phone_check`/`idle_scared`/`caught`/`locker_enter|exit`/`climb_ladder`/`bike_ride_talk` are loaded but no game state triggers them yet;
car seats reuse `bike_idle`; real two-peer play, sounds and FPS not checked.
