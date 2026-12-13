# Physics audit (Godot 4.7.2, Jolt, 60 Hz, physics interpolation on)

**Кратко по-русски**
1. Слои названы в `project.godot`: 1 world, 2 player, 3 items_and_interactables, 4 monsters. Рассогласований, из-за которых что-то не сталкивается, не найдено.
2. Туннелирование: машина 19,4 м/с, велосипед 14 м/с, брошенные предметы до 33 м/с не проходят стену 5 см, дверь 8 см и плоскость без толщины (с лицевой стороны). Дыр нет.
3. Найдено и исправлено: 12 видов предметов (бутылка, камень, батарея...) падали за мир вечно (возврат домой был только у ключевых); игрок и транспорт, упавшие с края карты, не возвращались; при посадке и высадке камера «скользила» сквозь машину (нет `reset_physics_interpolation`).
4. Старт у реки проверен реальной физикой: велосипед проезжает 420 м за 31,3 с, горка (до 1,6 м) пройдена, шов у начала координат ровный, невидимые стены держат (56 бегунов в 8 направлениях).
5. Не проверить без людей/двух копий: сетевое сглаживание предметов на клиенте (20 Гц без интерполяции), клиентская физика транспорта (водитель — авторитет), задержки RPC.

Tests: `tests/test_physics_audit.gd` (fast, about 2 min, real physics frames) and `tests/test_physics_route.gd` (the riverside start, about 1.8 min).
Note for test authors: GUT's `wait_physics_frames(n)` waits **n + 1** physics ticks. For an exact tick count use `await get_tree().physics_frame`.

## 1. Collision layers and masks

| Layer | Value | Name | Who is on it |
|---|---|---|---|
| 1 | 1 | `world` | all static level geometry (graybox, glb `-col`/`-colonly`), door panels (AnimatableBody3D), vehicles (CharacterBody3D), herd cows, weak barriers, gates, props with `collision_layer = 1` |
| 2 | 2 | `player` | `Player` (0 while dead) |
| 3 | 4 | `items_and_interactables` | `WorldItem` (RigidBody3D, `LAYER`), `HideSpot`, chapter 5 props (`Ch5World.PROP_LAYER`) |
| 4 | 8 | `monsters` | `Zorka` (0 while stunned-away or backstage), farmer, chase cow hitbox |

Masks that matter:

| Body / query | Mask | Collides with | Verdict |
|---|---|---|---|
| Player (CharacterBody3D, default mask) | 1 | world, doors, vehicles | players walk through items, monsters, other players (intended: "players walk through them") |
| Vehicle | 1 | world, doors, other vehicles | does not stop for players/monsters/items; monster hits are code (`_ram_monsters`, `RAM_REACH`) |
| Zorka | 1 | world, doors, vehicles | cannot pass a door panel (tested at 11 m/s); a vehicle stops her, she does not stop the vehicle (asymmetric, by design) |
| WorldItem | 1 + 4 | world, doors, vehicles, other items, hide spots | an item lies on a car roof (tested), does not touch players |
| Interactor RayCast3D | 5 (1 + 4) | world + items/hide spots/props | `collide_with_areas` is false: triggers (Area3D) are never hit; monsters and players are not in the mask, so they do not hide an item (tested) |
| Monster sight rays (`zorka.gd`, `zone_route.gd`) | 1 | world, doors, vehicles | items, hide spots and triggers do not block sight; a closed door and a parked car do |
| Flare pistol ray | all layers | everything incl. items and monsters | an item lying in the line of fire catches the flare (not stunning anything): noted, not changed |
| Area3D triggers (checkpoint, slam zone, story zones) | layer 0, mask 2 | players only | consistent; Ch5Obstacle mask 1 (vehicles) |
| `HeldPose.wall_distance` | the player's mask (1) | world | fine |

Defects / observations:
* Layers 3 and 4 had no names; only 1 and 2 did. Fixed (names added). A test scans every `collision_layer/mask = N` in `game/`, `levels/`, `core/` and fails if a body is put on a fifth layer.
* Hide spots (`hide_spot.gd:47`, layer 4 = bit 3) and items share one layer by design; the E ray needs both.
* Trimesh one-sidedness: a `ConcavePolygonShape3D` face collides only from its front (Godot front = clockwise winding). A car at 19 m/s drives straight through the back of a one-sided plane. The riverside `-colonly` bounds walls were checked from the playable side with real bodies (section 3) and hold. Any new invisible wall made as a single plane must face the playfield, or be a closed box.

## 2. Tunnelling at speed (tests with real physics ticks)

| Case | Result |
|---|---|
| Car at `CAR_ROAD_SPEED` (19.4 m/s, 0.32 m per tick) into a 0.2 m and a 0.05 m box wall | stops, counts a crash |
| Car into a zero-thickness trimesh plane (front side) | stops |
| Bike at 14 m/s into a 0.1 m wall | stops |
| Car into a real `Door` (8 cm AnimatableBody3D panel) | stops |
| Zorka-like CharacterBody3D at `CHARGE_SPEED * DOOM_SPEED_FACTOR` (11 m/s) into the door | stops |
| Player falling 50 m onto a 0.1 m slab | lands |
| Every item kind (32 `.tres`, incl. 3.5 cm thick ones) thrown at 13.5 + 19.4 = 33 m/s into a 5 cm wall | stays behind it |
| Bottle, stone, canister thrown at 33 m/s into a 0.1 m wall | stay behind it |

`WorldItem` already sets `continuous_cd = true` (`world_item.gd:61`); a test pins it. `CharacterBody3D` motion is a swept shape cast, so vehicles, monsters and the player need no extra setting. Area3D triggers detect by overlap per tick: a trigger thinner than 0.32 m (a car per tick) could be skipped; no such trigger exists today (smallest slam zone 0.9 x 1.1 m, checkpoint 8 x 6 m).

## 3. The riverside start of chapter 1 (real level, real physics)

The level `levels/ch1_steppe` with `RiversideKit` (glb turned a quarter), the route `Ch1Rules.arman_route()`.

| Measurement | Number |
|---|---|
| Bike (`Vehicle.create(BIKE)`, `Bike0`) from the start to z = 0.5 at full throttle, steering by pure pursuit | 31.3 s (route 420 m / 14 m/s) |
| Bike height on the way | y 0.01 .. 1.61 (hill of about 1.6 m, never below the ground) |
| Worst distance from the route line | 0.20 m (the path is 3 m wide) |
| Height at the seam (z < 30 to the origin) | 0.011 constant, 0.000 spread |
| Crashes | 0 |
| Walker sprinting (5.2 m/s) over the full route (one-off run) | 82.5 s, y -0.14 (the first drop from the spawn) .. 1.61, stalled 0, worst 0.12 m from the line |
| Walker over the hill, z 374 -> 190 (test) | 35.9 s, y 0.09 .. 1.61, 0.07 m off the line |
| Walker across the seam, 60 m before to 30 m after (test) | 17.7 s, no step, 0.16 m off the line |
| Ground along the route, a ray every metre | 449 samples, 0 holes, largest height change 0.022 m per metre (1.3 degrees) |
| 56 runners (box 0.5 x 1 x 1.9) from 7 points on the path in 8 directions, 14 m/s, 15 s | nobody falls below -6.5 (riverbed), the west wall stops at z = 479, the north wall at about x = -58, the far bank at x = 85..107 |

Notes:
* The four parked bikes stand single file in the middle of the path at the start (x -20.9..-21.5): a walker aiming straight along the route is stopped by `Bike3`. Players walk round them (the path is 3 m wide); the test parks them away.
* The wall of the south bank (`bounds_s`) ends 13 m before the seam; at z < 13 the bank opens into the huge steppe floor. This is open ground, not a hole.
* The river has no collision (the artist's note); the riverbed at -6 m is walkable. There is no "drowned/swam out" zone yet. Not a physics defect, but a player can wander into the river and not come back by walking up the sand (slopes are walkable up to 45 degrees; not tested on the real banks).
* The ground of the steppe is one 2400 x 1654 m box; its edge (x = -700 and 1700, z = -1650) has no wall. A body that leaves it used to fall for ever: now it is put back (below).

## 4. Player controller

Tested with real ticks: a normal staircase (8 steps of 0.18 m) is walked up; a 0.5 m ledge is not (E climbs it); slopes of 30 and 40 degrees are walked, 55 degrees is not; crouch under a ceiling at 1.2 m works, standing up under it is refused and the body stands up by itself after leaving; a ceiling lower than the crouched body (1.0 m) stops the player; a 90 degree corner can be left again; a 1.2 m gap (door is 0.98 m, capsule 0.6 m) is passed.

Read by code:
* Camera: the head is `top_level`, interpolation off, positioned each `_process` from `get_global_transform_interpolated()`; correct.
* **Fixed** `player.gd` `board()` / `leave_vehicle()`: the body jumped to the seat or to the ground without `reset_physics_interpolation()`, so for one tick the interpolated body and the camera slid through the vehicle (2.8 m in the test). Now reset.
* **Fixed** `player.gd`: no recovery from the void (below).
* `climb_to()` moves the body by a tween that ignores collisions; only the landing spot is checked with `fits_at()`. A ledge under an overhang would clip; no such ledge is built today. Noted.
* Heavy carried items have layer/mask 0 while carried: they pass through doors and walls; `HeldPose.tuck` hides the clipping only for the carrier. Noted (a 1.9 m ladder carried through a door looks clipped for the other player).
* `Vehicle.exit_point()` is a fixed point beside the vehicle; it is not checked against walls (a bike parked at a fence can put the rider into the fence; Jolt pushes the capsule out). Noted, not changed.

## 5. Items (RigidBody3D)

Tested: every item kind falls from 1 m, rests on the floor (never sinks, y > -0.02) and **falls asleep within 5 s** (32 kinds, including 3.5 cm flat ones); a pile of 6 bottles settles and sleeps; an item inside the player's capsule neither moves the player nor is moved (layers do not touch); the throw speed is clamped to 7..13.5 m/s whatever `charge` the client sends (`Inventory.throw_speed`, NaN/inf are rejected in `_request_throw`); an item released inside a 0.5 m wall comes out without a flight (under 8 m/s).

Defect, **fixed** (`world_item.gd:151`): `is_lost()` returned false for anything that is not a key, evidence or heavy item. 12 of the 32 kinds (bottle, stone, battery, flashlight, phone, note, firecrackers, hand flare, flare round, alarm clock, walkie-talkie, branch) that left the map fell for ever (a live RigidBody3D forever, and gone for the story). Now every item below `VOID_Y = -50` goes home on the host; key items keep their earlier, stricter rule (12 m below the start, 700 m away).

## 6. Multiplayer physics consistency (code reading, nothing here could be run with two peers)

| Thing | Who simulates | What clients see |
|---|---|---|
| `Player` | the owner (CharacterBody3D on its own peer) | others: `NetInterpolator`, 0.1 s behind, set in `_physics_process`; the host's copy of a client's body is only a puppet |
| `Vehicle` | the driver's peer is the authority; with nobody aboard the host | `_apply_pose` unreliable-ordered every 2 ticks (30 Hz), others `interpolate_with(_target_pose, 12 * delta)`; crashes are reported by the driver and believed above `CRASH_SPEED * 0.9` |
| `WorldItem` | the host only (`freeze = not is_server`) | `_apply_motion` unreliable-ordered every 3 ticks (20 Hz) while moving, `_apply_rest` reliable at rest; node interpolation is OFF, **no smoothing** |
| Monsters (`Zorka`) | the host | `_apply_pose` + `interpolate_with(.., 12 * delta)`, `reset_physics_interpolation()` on teleports |
| Doors | the host decides, every peer plays the same tween (physics process mode) | identical |

Risks that need two copies of the game and a human:
1. Items in flight look steppy on a client (20 Hz snapshots, an item at 13 m/s jumps 0.65 m per snapshot, no interpolation). Proposed: store the last snapshot as a target and `interpolate_with` it in `_physics_process` on clients (as vehicles do). Not done: cannot be judged offline.
2. A driver with a bad connection moves the vehicle on their own peer; the host's ram test (`_ram_monsters`) uses the replicated pose, so rams can be missed or doubled under lag.
3. The driver is authoritative for crash damage reports; the host only checks speed and a 1 s cooldown.
4. A thrown item is created on the host from `_clear_point`, which uses the host's copy of the thrower (the puppet, 0.1 s behind). The spawn point can be a little behind the real hand.
5. Door slam: a client asks the host; the panel moves on all peers by a tween (not by the host's physics), so a door that closes on a player is a visual race on the client side.
6. Void recovery runs on the authority of the body: for a client's player on their own peer, for a vehicle on the driver's peer, for items on the host. Untested with a second peer.

## What was changed

| File | Change |
|---|---|
| `project.godot` | names for physics layers 3 and 4 |
| `game/items/world_item.gd` | `VOID_Y`; `is_lost()` for every item kind |
| `game/player/player.gd` | void recovery (`VOID_Y`, `_last_floor_point`); `reset_physics_interpolation()` on boarding and leaving a vehicle |
| `game/vehicles/vehicle.gd` | void recovery (`VOID_Y`, `_last_floor_pose`) |
| `tests/test_physics_audit.gd`, `tests/test_physics_route.gd` | new |

Two existing tests were adjusted to the new rules: `tests/test_items.gd` (an ordinary item is "lost" in the void, not at -90 m in general) and `tests/test_player_movement.gd` (the 40 m test floor became 200 m, because the player walked off its edge during the 8 s stamina test and is now put back at -50 m).
