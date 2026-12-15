# Character audit: bodies, hands, held items, throw (2026-12-16)

Branch `feat/characters-items`. Scope: how a player's body looks to its owner (first person) and to the others
(third person) while standing, walking, running, crouching, with the flashlight, with items, throwing and pressing
things. Not in scope: the kill and dismemberment scene (chat 6), the bike/car mount code in `player.gd` (chat 2).

## How it was checked

- `tools/capture_character_audit.tscn` spawns the real `player.tscn` twice in one scene: the viewer's own body
  (peer 1) and a teammate as everybody else sees it (peer 2, driven through `PlayerSync` and the `NetInterpolator`
  like a real remote body). For each of 18 states it saves the own first-person frame and a third-person frame of the
  teammate taken in the same frame. Run for Timur (old 11-bone rig) and Alina (shared `rig_human`, same as Danil and
  Kira):
  `Godot_console.exe --path . res://tools/capture_character_audit.tscn -- <out_dir> <character 0-3> [state]`
- "Before" was captured from `stage-3-steam` with the same tool, "after" from this branch.
  Comparison sheets (left: before, right: after; each pair = first person + teammate):
  `docs/images/character_audit/before_after_c0.jpg` (Timur), `before_after_c1.jpg` (Alina).
  Rows: flashlight, flashlight looking up, bottle, shotgun, canister, walkie + flashlight, throw, press a button,
  one foot on a step, throw held ready.

## What looked bad before

| # | Defect (before) | Cause | Now |
|---|---|---|---|
| 1 | Flashlight: a second arm grows in first person | A box "viewmodel" arm with a torch was drawn over the body's own arm, which the flashlight pose also raised | Fixed: `ViewmodelArm` is gone. The torch is a real model in the body's own hand (right hand, or left when the right one holds an item) |
| 2 | One shared hand offset for every item; items float beside the hand | `HeldPose.HAND` for all, the arm was not aimed at the item | Fixed: `ItemGrip` table, a palm point, turn and style per item, the arm solved onto it with IK, the item then put exactly into the posed palm |
| 3 | Others saw items at the hip with the arm hanging (bottle), or nothing (camcorder, walkie) | Remote placement used a forearm attachment; the hold pose never ran on the human rig | Fixed: same placement code on every peer from the replicated view |
| 4 | The IK layer (hold, reach, throw, climb, hide) did nothing on Alina, Danil and Kira | `RigMeasure` looked for `upper_arm.r`, the human rig names it `upper_arm.R`; the rig also faces +Z | Fixed: `RigMeasure` reads both rigs into one canonical space (forward -Z, right +X) |
| 5 | Heavy items shown at 45 % size in first person, a "toy" canister floating at the chest for others | Heavy items were scaled down and stuck to the chest | Fixed: canister and ladder hang from the right hand at the side (`HANG`), car battery and wheel are hugged in both arms (`HUG`), full size |
| 6 | Throw only "in front": the item popped out of a fixed point, no swing, the arm just went up (Timur's baked clip) or the hand reached forward (human rig) | Release was immediate at chest height; no wind-up | Fixed: arm cocks back while the button is held (`net_throw_ready`, replicated), swings on every peer, the host lets the item go at the release moment (0.22 s) from where the hand is, along the full look pitch. Charge (`Inventory.throw_speed`) unchanged |
| 7 | Phone and flashlight on the human rig were baked "hold" clips over the legs, not aimed anywhere | `UpperBodyLayer` | Replaced by the same IK holds (layer deleted) |
| 8 | Feet float or sink on steps and slopes | No foot placement | Fixed: `FootPlanter` raises or lowers each ankle to the ground under it and drops the hips for the lower foot |
| 9 | Trunk stiff: no lean when sprinting, braking, cornering or walking up a slope | - | Fixed: lean from replicated movement (`InteractionDriver._plan_motion`) |
| 10 | Head turned alone up to 75 deg, chest frozen | `HeadLook` only | Fixed: the chest takes 35 % of the turn, the head the rest; with something held up the body follows after 15 deg instead of 50, so the arm never reaches across the chest |
| 11 | Owner's arm could not reach an item in front of the eyes | Own body sits 0.2 m behind the camera | Fixed: while something is held up it comes forward to 0.06 m (tests prove every grip is within reach for every body) |
| 12 | Old rig played a baked "carry" hug clip for a canister carried by one hand | Clip picked for any heavy item | Fixed: only for hugged items |

## Still not good (needs art or a decision)

1. **Timur's model is on the old 11-bone rig** (`timur_skater.glb`): no hand, finger or foot bones. His hand is a flat open
   hand, so held items sit in the palm but the fingers do not close; his feet cannot tilt. Fix: rebuild Timur on
   `rig_human` in Blender (the build scripts are in `art_source/`, not in git). Not done here: his face files are
   excluded from this branch.
2. Human-rig walk speed: the game walks at 3.74 m/s, the walk clip was drawn for 1.4 m/s, so above 2.3 m/s the run clip
   plays (no foot sliding: its pace follows the speed, but a walk looks like a jog). Needs a faster walk clip.
3. Feet are planted in height only; the foot does not tilt to match a slope.
4. The throw wind-up seen from the front reads as "hand raised"; a short baked overhand clip for the human rig would
   look better than the IK path.
5. Looking straight down, the owner sees mostly the feet (the body is moved back so the chest does not fill the view).
6. Hands open and close are not animated (no finger IK); grips rely on the clip's resting hand shape.
7. The beam of the owner's own flashlight still comes from the camera (gameplay readability); other players see it start
   at the torch in the hand and shine where the owner looks (not along the torch, which lags the look a little).
8. Other clients (not the owner, not the host) do not know that a player hides, so for them an item stays drawn in the
   hand of a hidden body. Hiding bodies are mostly out of sight; replicate the hiding flag if it shows.

## How it works now (short)

- `ItemGrip` (game/items/item_grip.gd): per item file name a style (`ONE_HAND`, `TWO_HANDS`, `HANG`, `HUG`), the right palm
  point (and left for two-handed), a turn and whether it aims with the look. Palm points are fractions of the model's
  bounds, so a remade model keeps its grip. Unknown flat things are held face up towards the eyes.
- `HeldPose` (game/items/held_pose.gd): pure functions from the view: where the palm is (30 % of the look pitch, all of
  it for aiming items), lowering by a wall or a steep look down, the pocket.
- `HeldHands` (game/player/pose/held_hands.gd): during each skeleton update it asks for the newest view, gives the arm
  targets to `InteractionPose`, and after the solve puts the item and the torch into the posed palms.
- `InteractionPose` + `InteractionDriver` + `PosePlanner`: both rigs, gestures (throw, reach, pick up, climb), hide pose,
  throw-ready pose, chest twist and lean (none of it in a seat: a rider's head takes the whole turn). Order on the
  skeleton: `FootPlanter` first (it lowers the hips onto a step), then `InteractionPose` (so the hands and what they
  hold follow the lowered body), `HeadLook` last.
- In a seat or a hiding place the hands are busy: the item goes back to the pocket and the torch down
  (`CharacterAnimator.hands_free`). A thrown or dropped item is never pulled back to the palm (only `HELD` items are
  placed).
- Network: nothing new is sent per frame except `net_throw_ready`. Everything else (holds, torch, lean, feet) is derived on
  every peer from the replicated position, yaw, pitch, crouch, flashlight and inventory, so every screen shows the same
  pose. Gestures stay one unreliable RPC; the throw's release is the host's.

## Limb bones for dismemberment (for chat 6)

The skeleton keeps clear limb names; cut at these bones (a cut takes the bone and its children):

| Part | `rig_human` (Alina/P2, Danil/P3, Kira/P4) | Old rig (Timur skater) |
|---|---|---|
| Head | `head` (child of `neck`; `camera` bone rides on it) | `head` |
| Neck | `neck` | - (head hangs from `spine`) |
| Upper arm | `upper_arm.L`, `upper_arm.R` (children of `shoulder.L/R`) | `upper_arm.l`, `upper_arm.r` |
| Forearm | `forearm.L`, `forearm.R` | `forearm.l`, `forearm.r` (the hand is weighted to it) |
| Hand | `hand.L`, `hand.R` (with `fingers.*`, `thumb.*`, `hand_item.*`) | - |
| Thigh | `thigh.L`, `thigh.R` | `thigh.l`, `thigh.r` |
| Shin | `shin.L`, `shin.R` | `shin.l`, `shin.r` |
| Foot | `foot.L`, `foot.R` (with `toe.L/R`) | - |

`RigMeasure` already finds both spellings (`.r` / `.R`). Held items must be dropped before an arm is cut (the hold reads
`forearm` and `hand_item`).

## Tests

- New: `test_item_grip.gd`, `test_body_motion.gd` (lean, chest turn, foot on a step for both rigs, the torch stays in
  the final palm when the hips come down a step, a rider's chest does not turn),
  `test_hands_two_peers.gd` (host + client in one process over ENet: the host sees the bottle where the client holds it,
  the client's flashlight is a torch in the hand with the beam from it aimed along the client's look (< 10 deg), a
  throw swings, leaves at 0.22 s within 0.15 m of the palm the host showed, upwards along the look, the client sees it
  fly).
- Rewritten: `test_held_pose.gd`, parts of `test_interaction_pose.gd` (every grip within reach for all 7 bodies, hug),
  `test_human_rig.gd` (torch in the model's own right palm, no floating arm), `test_character_animator.gd`.
- Runs: the 7 files above, 66 tests, 1002 asserts, no engine errors; related files (movement, death, flashlight,
  items, hotbar, tools, vehicles, hiding, walkie, physics, sandbox) 216/217: `test_tools.gd`
  `test_a_firecracker_bangs_after_its_fuse` fails only after other files (a tween lambda of a freed `Theme` script) and
  passes alone (15/15); not touched here.
- Not checked: two real game processes or Steam, a human playing it, any sound (no sound was changed).
