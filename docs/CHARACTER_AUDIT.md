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

## First-person hands, bike grips, own neck, bob, texture crawl (2026-12-16, branch fix/first-person-hands)

Pictures: `docs/images/first_person_hands/` (top row before, bottom row after; character 1, Alina, rig_human).
Captured with `tools/capture_character_audit.tscn` (new states 19-38: eight more items, run and crouch bursts, the bike
straight, steering, from the side and looking down at the bars).

| # | Problem | Cause | Fix |
|---|---|---|---|
| 1 | The hand floated over the held thing; a fist beside the item | The hand kept the clip's turn; the item's middle sat on the palm bone | `ItemGrip.hand_axes`: from the item's shape a fist round its long side (palm from the hand's own side, knuckles along it), a flat hand under flat things, a pinch for small ones, a hook for a carried handle. `RigMeasure.hand_basis` turns the hand bone so the palm faces the thing, the forearm takes 70 % of the roll, the arm is re-solved so the palm (not the wrist) lands on the target, and the thing touches the palm at its own surface (`ItemGrip.contact`, 8 mm skin). Fingers and thumb bend per grip (`fingers`/`thumb` bones) |
| 2 | Hands above the bike's bars (human rig) | Its rides are baked clips; the bar IK ran only for the old rig | `InteractionDriver._plan_ride_hands`: the arms go to the grip markers (palm 2 cm above the bar, palm down, thumb inside, fingers round), turning with the steering; the trunk leans up to 42 deg on top of the clip to reach |
| 3 | Own chin, neck, headphones and shoulders at the bottom of the view when running or looking down | The camera sits inside the head; the clip's bounce and lean bring the neck into view | The own body (only the viewer's, only while its own camera is on) draws with a copy of the PS1 shader made at run time (`OwnBodyLook`) that skips fragments inside a ball round the posed neck (0.20 m, 0.13 m riding), moved every posed frame; the shadow stays. The world shader itself is unchanged (no `discard` for level meshes) |
| 4 | Camera jolting at a run | Head bob 0.035 m either way (7 cm peak to peak) at every speed, rate-limited with `move_toward` | `BOB_HEIGHT` 0.015 m walking down to `RUN_BOB_HEIGHT` 0.006 m sprinting (1.2 cm peak to peak), followed smoothly; still off with the "head bob" setting |
| 5 | Body and held item "stepping" while moving | Physics interpolation: the body is drawn between ticks, but the arm and item were placed from `global_transform` (the newer tick), up to 5.1 cm a frame off in the view at a sprint (measured, `test_viewmodel_steady`); the held item itself was interpolated though placed every frame | `RigMeasure.shown` (the drawn transform) for every per-frame placement, on the owner and for other peers' bodies (`Player.view_transform` of a remote player is its drawn head); the hand torch is not interpolated (placed every frame). The PS1 vertex snap and affine warp already fade out within 1-2.5 m of the camera, so they were not the cause |

Numbers: the drawn palm and bottle move 0.0 mm a frame in the view at a sprint (was up to 51 mm for the palm); on
another peer, against the drawn body, 0.0 mm (was 76 mm);
rider palms within 5 cm of the grips for characters 1-3, also with the bars turned.

Still not good:
- Timur (old 11-bone rig) has no hand, finger or thumb bones: his hand is not turned onto items and does not close.
  The bike IK holds his bars as before. Needs the rig rebuild (see above).
- One bone for all four fingers: a fist is one curl, no separate finger tips.
- Flat holds put the thumb on the face of a phone or a note (as people hold them); a car's steering wheel gets hands but
  no hand turn or finger curl yet.
- The neck ball is a sphere: cut edges of the collar can show for a frame in extreme poses (not seen in the captures).

## Five-finger hands that hold things (2026-12-19, branch feat/hands)

Replaces rows 1 and 2 of the table above and the first three "still not good" points.

- **Model.** `tools/hands/build_hands.py` puts the same low-poly hand (five digits of three bones, a palm bone)
  on all six characters, welded to the old wrist, in that character's skin colour. It can be run again on its own output.
- **Grips are worked out once, not while playing.** `tools/hands/bake_grips.tscn` lays the hand on the real mesh of every item,
  the bike's bar, a wheel's rim, a level and an upright bar, closes each finger joint until it touches and writes
  `game/items/grip_book.tres` (`HandGrip`: contact point, palm, thumb, 16 angles). **Run it after changing an item's model, its
  line in `ItemGrip.TABLE` or the hands**: everything about a minute, `-- bottle` only that one. A thing that is not in the book gets
  a plain guess, and `test_item_grip` fails.
- **Holding:** `HandRig` sets the finger bones, `PoseTargets.put_hand` places a palm on a thing, `InteractionPose` turns the wrist.
- **Doors.** Every door has a `DoorHandle` on both faces (lever, pull, or the cage's own bar; `MapDoors.handle_kind` by the leaf's
  name). The hand closes on it, rides along and lets go; a door opened by a player waits 0.16 s for the hand. Nobody who
  stands still can follow a leaf a metre wide all the way, so `Door.swing_share` moves it slowly where the hand holds it (the first
  part of opening, the last part of shutting) and quickly where it goes by itself. Out of reach the open palm goes out to meet it.
  The gesture is `&"door"` (`Interactor.gesture_of`): a note beside a door is touched, not the handle.
- **Reaching further than the arm** (`InteractionDriver._come_closer`): a teammate's body leans, goes ahead and puts the shoulder
  out; the viewer's own body hardly moves (its chest would come into view), only the shoulder, which is out of sight, goes ahead.
- **Busy hand:** with a torch or an item in the right hand the left one opens doors, takes and works; it puts the torch away for
  that or leaves the barrel of a long gun. Both arms round one thing: no gesture. The item never leaves the right hand.
- **Lowered hand** (looking down, a wall ahead): the item tips with the forearm (`HeldPose.LOWERED_TILT`), wrist 13 to 62 degrees.
- **What the viewer holds** is on their own body's light layer, so it is lit like the hand, not black or burnt.
- **Steering wheel:** no car model had one; `RideMarkers.add_car` builds it, it turns with the steering.
- **Torch:** the own beam leaves out the own body (it burnt the hand white); a weak light by the eyes shows the hands instead.
- **Patches in the beam on grass** were a shader error, not shadows: `psx_foliage` turned the normal of back faces a second time
  (the engine already does it), so half of the cards were lit from behind. Their normals now also lean up and to the eye.
- To look at it: `tools/capture_hands` (grips close up), `capture_holds` (items in game, wrist bend in degrees), `capture_doors`,
  `capture_rides` (bike, car, truck), `capture_gestures`; QA bot scenario `beam`.

### The bike at night (2026-12-20)

- **Headlamp** (`BikeLamp`, on every bike, Arman's too): a housing with a glowing glass on the stem; the light comes out of the glass
  and turns with the bars. Levels no longer hang a light in the air. Off on a wreck and on Arman's parked bike.
- **One hand for the torch.** With the torch on, a rider's right hand leaves the bars for it, on every peer. `BikeBalance` (driver's
  peer): the bike leans, turns that way and has to be steered against; 93% of the speed (Arman's pace), 75% of the steering; left alone for a few
  seconds the rider puts a foot down. Both hands back: steady at once.
- **Speed:** players' bikes are 8% faster than Arman (`VehicleRules.FRIEND_LEAD`; 6.48 against 6.0 m/s); on his bike he never goes over 6.
- **Looking aside on a bike** the eye goes out over the shoulder (`CameraFeel.SIDE_LOOK_*`), else the own shoulder filled the view.
- **Goal card** (`GoalHint`): 120 s on one objective without opening the notebook, then every 240 s, for 9 s; off with the hints setting.
- To look at it: `tools/capture_bike_torch`, `capture_friend`; QA bot scenario `one_hand`.

Still not good: the farmer and the cows have no new hands.

### The wrist (2026-12-30, branch feat/wrist)

The owner: "the wrist is stuck to the arm somehow unnaturally". Measured and seen before the fix (`tools/capture_wrist.tscn`):

- **Two separate tubes.** Every point of the forearm hung on `forearm` alone and every point of the hand on `hand` alone. The forearm
  ended in an open (Timur: capped) pipe that reached 1 to 3 cm over the hand: a square edge at any bend, a hole at a strong one.
  Timur's left cuff was 7 cm wide in radius round a wrist of 2; Danil's hands had another colour than his forearm.
- **Angles no wrist has.** Holds and gestures bent it to 153 degrees and 83 sideways, clips to 74 and 72; the skater's hand was rolled up to
  half a turn against his forearm, because the roll was measured from a bone that is upside down in his rig.

Now:

- **Models.** `tools/hands/build_hands.py` (moved into git from `art_source/`) joins them: the forearm ends in the wrist, or its cuff closes
  round it; hand and forearm share the joint's weights by one rule; `forearm_twist.L/R` (new bones, not in any clip) roll the
  forearm's lower end. UVs, materials and textures of the body are unchanged. On a bare arm (Timur right, Alina both, Danil left)
  the hand begins with the forearm's own last points, with one normal for both skins (`seam_loop`, `weld_light`); a ring of its own,
  sampled round that edge, cut its corners and left a ledge of 2 to 4 mm.
- **Tone.** The first rows of the hand's picture have the colours the forearm has at the same place round the wrist: `tex_hand` those of
  the clean body picture, the dirty hand those of the dirty one. So after a change of a body picture: `make_hero_looks.py <hero>`,
  `build_hands.py`, import, `make_hero_looks.py hands`; the import turns mipmaps on again in `*_tex_hand.png.import` (put them off).
- **Limits.** `WristJoint`: 65 degrees to the palm and the back, 22 to the thumb, 30 to the little finger. `InteractionPose` turns the elbow up to
  28 degrees round for a wrist that needs more; what is still too much the hand gives up, and what it holds goes with it.
  A hold before the eyes gives it up by the view alone (`WristJoint.eased`, from `HeldHands`): the first try used the living
  shoulder, and a bottle swayed with the breathing and leaned differently on another player's screen.
- **Roll.** `RigMeasure.ease_wrist`, the last step for every arm, clips too: the upper arm, the elbow and the forearm share the roll. Whoever
  poses a hand after `InteractionPose` (as `EarTag` does) calls it again.
- `test_wrist` goes through every item, every light, 200 random palms and every clip on five bodies.

## Bodies passing through each other (2026-12-16, branch fix/first-person-hands)

Pictures: `docs/images/body_collision/` (top row before, bottom after): a still cow 0.5 m and 1 m in front (flank), walking
into her end-on, walking into a standing teammate, a teammate put half inside the own body.

- **Player vs player: hard collision.** A standing, living player's body is also on layer 5 `player_bodies`, which only
  players scan: capsules (radius 0.3) meet at 0.6 m and slide off each other at any angle (`wall_min_slide_angle` 0).
  Whether a body is solid is the owner's word (`Player.wants_solid`, sent as `PlayerSync.net_solid`): off while hidden
  (including the last moment in the slot), riding, climbing or dead, so every peer agrees; layer 2 stays for triggers
  and monsters. Bodies put on one spot (spawn, revive, the shared exit of a hiding place) are not shoved: each owner
  passes through and eases its own body out at 1 m/s. A player hemmed in at both sides (a teammate standing in a
  doorway) who keeps pressing for 0.5 s passes through; in the open he walks round. Checked with a host and a client
  over ENet (`test_body_collision_two_peers`).
- **Cow and farmer vs player: soft separation (`BodySeparation`), not hard collision.** Two kinematic bodies colliding
  can trap one against a wall. Each body slides itself out on the peer that moves it (the monster on the host, the
  player on its owner): the move into the other is dropped (already 3 cm before the edge, so nobody jitters in and
  out), a capped push (3 m/s) takes it out, and afterwards it keeps what it wanted, slid along what it hit. Nobody is
  pushed, so nobody goes through a wall. The zone is her box footprint plus the player's radius, so the eye never gets
  inside her. While she hunts (chase, wind-up, charge) it is also cut to a circle 5 cm inside her catch range, so the
  catch fires at its normal distance from any side (a sidestep does not dodge a charge); only then can a player stand a
  few centimetres inside the ends of her longest boxes (S2, S3), and only where she can catch him. Not for a player on
  another floor (height gap 1.5 m, as the catch), and off while she holds a caught player (the kill scene) or runs a
  scripted move.
- **Camera:** near plane 0.05 -> 0.03 m (the kill scene's own camera is not touched). Models keep back-face culling:
  the see-through came from the eye being inside a mesh.

Edits outside game/player and game/items: `game/monsters/zorka.gd` (+7/-1 lines around `move_and_slide`),
`project.godot` (layer 5 name), `tests/test_physics_audit.gd` (the layer audit now expects layer 5).
