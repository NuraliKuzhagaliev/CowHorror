# Character interaction layer

**Кратко (RU).**
1. Слой взаимодействия работает в коде поверх готовых запечённых клипов и не трогает ни одну модель: аналитический 2-костный IK (`TwoBoneIk`) ставит руки и ноги на метки (маркеры `Node3D`, созданные кодом).
2. Велосипед: таз на седле, корпус наклонён к рулю, обе руки на грипах (метки на узле `Front`, руки поворачиваются вместе с вилкой), ноги крутят синтетический шатун (каденс ограничен, накат при торможении), наклон в поворот, плавная посадка и высадка.
3. Машина: водитель держит руль (дуга по значению руля) и жмёт педали, пассажиры кладут руку на колено/дверь. Предметы: переноска двумя руками, предмет в руке, фонарик по взгляду, бросок, подъём с земли, нажатие, лазание, укрытие.
4. Всё считается локально из реплицируемых данных (позиция, взгляд, место в транспорте, предмет в руках, `speed` транспорта); единственное расширение сети: жест несёт точку цели (`Vector3`) и один новый жест `climb`.
5. Проверка: юнит-тесты солвера и достижимости на 4 персонажах, скриншоты в реальном окне (`tools/anim/stage.tscn`). Не проверено: ощущение в движении и вид удалённых игроков в реальной сетевой игре.

All code is under `game/player/pose/`. No `.glb`, atlas, or Blender file is touched. Wired in with small edits to
`character_animator.gd`, `player_sync.gd`, `player.gd`, `interactor.gd`, `vehicle.gd` and one sign fix in `limb_animator.gd`.

## Architecture

| File | Role |
|---|---|
| `two_bone_ik.gd` | Pure solver: `solve(root, target, len_a, len_b, pole) -> Solution(joint, end, reached, interior)`; `aim_basis()` turns a bone so its segment points along a direction. Limb never locks (99.5 % of its length), never folds under 18 degrees. |
| `rig_measure.gd` | Reads a skeleton's rest pose: bone indices, segment vectors, arm and leg length, scale (hips height over 0.93). Nothing is hardcoded per character. |
| `pose_targets.gd` | Data: hips position, trunk pitch/roll, a target and a pole per hand and foot, blend weights. |
| `pose_planner.gd` | Pure functions: pose per situation (bike, car driver, passenger, carry, hold, flashlight, throw, reach, pick-up, climb, cower). |
| `interaction_pose.gd` | `SkeletonModifier3D` (added before `HeadLook`): applies a `PoseTargets` over the baked animation. |
| `interaction_driver.gd` | State: which mode, blends in/out, crank, roll, gesture clock, mount slide. Finds targets from markers. |
| `bike_crank.gd` | Synthetic crank: two pedals on a 0.12 m circle, cadence capped at 1.5 turns/s, coasting when braking or slow. |
| `ride_markers.gd` | Marker `Node3D`s added to the vehicle models by code. |
| `interaction_context.gd` | What the driver needs to know about the body this frame. |

Rig facts (from `cast.py` and measured in engine): 11 bones, all rest rotations identity, the model faces -Z, a bone's
forward swing is a **negative** rotation about X. Arm: upper arm 0.288 m + forearm to grip 0.37 m (Timur, scale 1);
leg: thigh 0.375 m + shin to ankle 0.415 m; the sole is 0.09 m below the ankle, the ball of the foot 0.13 m ahead of it.
Scale for the others: Alina 0.945, Danil 0.90, Kira 0.92. The foot is skinned to the shin bone, so the shoe keeps its angle
to the shin (no ankle joint): a known visual limit.

## Real vehicle dimensions (measured from the .glb vertices, `tools/anim/dump_mesh.gd`)

Bicycle (origin on the ground, forward -Z): saddle top 0.925 m high, 0.10 to 0.37 m behind the origin (marker at z 0.235);
bar grips at x = +-0.25, y 0.955, z -0.466 (markers are children of the steering node `Front`, origin (0, 0.80, -0.44), so
they turn with the fork); the baked crank is 0.24 m tall at (0, 0.31, 0.05), pedals at x = +-0.17 (our circle: radius 0.12).
Car: floor deck at 0.775, belt line 0.91, dash plate 0.97, roof 1.38; seat origins (-0.4/0.4, 0.1, -0.2/1.0). The
steering wheel is no mesh: marker `SteeringWheel` at (-0.4, 1.03, -0.62), tilted 30 degrees, radius 0.19 for the hands.

## Every interaction

| # | Interaction | Pose | Targets | Driven by | Replicated how |
|---|---|---|---|---|---|
| 1 | Bike ride | pelvis on the saddle, trunk leaned so arms stay at 86 % of their length (10 to 62 degrees, split 30/70 hips/spine), head pitch compensated so it still looks where the player looks, body faces the bike (only the head follows the look) | grips (markers on `Front`), pedals (synthetic crank), saddle | seat of this peer in `Vehicle.occupants`, `Vehicle.speed`, `Vehicle.limb.steer` | nothing new: occupants and speed are already replicated; steer is measured from the vehicle's yaw rate |
| 1a | Pedalling | feet follow the pedals by 2-bone IK, knees bend forward; pelvis lowered when a short rider cannot reach the lowest pedal | `BikeCrank` phase | speed; coasting when speed < 0.5 m/s or deceleration > 2 m/s2 (pedals stop level) | derived locally |
| 1b | Lean into turns | roll up to 9 degrees, smoothed (4 /s) | steer, speed | measured steer | derived locally |
| 1c | Mount / dismount | pose weight 0 to 1 in 0.35 s (1 to 0 in 0.30 s); the snap to the seat is hidden by sliding the model from the old spot with a 10 cm hop | `slide()` | seated flag edge | derived locally |
| 2 | Car driver | both hands on the wheel at 3 and 9 o'clock, turned by steer (1.4 rad at full lock); right foot on gas, left on brake | `SteeringWheel` marker | seat 0, `speed`, steer | derived locally |
| 2a | Car passenger | one hand on the lap, the one by the door on the door | spine-relative points | seat 1 to 3 | derived locally |
| 3 | Carry (heavy) | both hands in front of the chest | spine-relative | `inventory.model.heavy` | already replicated (held item) |
| 3a | Hold a small item | right hand in front of the chest, relaxed elbow | spine-relative; `hand_point` follows | held item | already replicated |
| 3b | Flashlight | right arm raised along the look direction (limited to 25 left / 75 right, -55 to +65 degrees) | shoulder + look * 0.74 arm | `net_flashlight`, `net_pitch`, `net_yaw` | already replicated |
| 3c | Throw | snap back, whip forward, release at 0.22 s, follow through; 0.5 s | shoulder-relative, look direction | `gesture(&"throw")` | existing gesture rpc |
| 3d | Pick up | bend knees and back, feet planted, hand down to the item | the point | `gesture(&"interact", point)` when the point is below the hips | gesture rpc now carries the point |
| 3e | Press / open door | right hand to the point, hold, retract; 0.7 s | ray hit point | `gesture(&"interact", point)` | same |
| 3f | Climb | both hands on the ledge edge, trunk leans, one knee up; 0.7 s | ledge edge from `climb_to` target | `gesture(&"climb", target)` from `Player.climb_to` | same rpc |
| 3g | Crouch walk | baked clips (already there) | | crouch flag | existing |
| 3h | Hiding | hands up by the head | spine-relative | `hiding.is_in_spot()` (owner and host copies only) | not replicated |
| 3i | Death | the body is hidden by `set_dead` (no dead pose exists in the game) | | | existing |
| 3j | Cutscene ground sit | not used: the cutscenes only ask `walk`/`idle` of an NPC (`cutscene_library.gd`) | | | |

## First person (own body)

The owner's head is hidden; the camera follows the rider's real head bone **on the bike only** (the rider leans low
and forward; the old standing eye height would be inside the torso). The mount slide moves the camera too. A car keeps the
standing eye height: the car's cabin is closed and the view is meant to be over its roof, so a driver's hands are not
visible in first person there (unchanged behaviour). Hands on the bars are visible when looking down (checked on screen).
Lean is limited to 62 degrees, pelvis height is smoothed (8 /s), roll smoothed (4 /s).

## Replication summary

No new properties. The `_apply_gesture` rpc gained a `Vector3` point (INF when none; ignored when not finite or further
than 8 m from the body) and the clip `climb`. The rest is derived from data every peer already has.

## Verification

Unit tests: `tests/test_two_bone_ik.gd`, `tests/test_interaction_pose.gd` (reach for all four characters at the bike's real
dimensions at eight crank phases, hands on grips and wheel after a real skeleton update, feet on pedals, mount blend,
state selection, throw timeline, climb). Screenshots: `tools/anim/stage.tscn` with the shot lists in `tools/anim/*.json`.
