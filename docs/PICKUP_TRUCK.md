# The old pickup (2026-12-20, branch `feat/pickup`)

The farmer's truck of chapter 2 is a model of the owner's (made in Blender with Codex, folder `Pickup_Truck_Aged`): the body, five
repair parts and seated poses of the four players. Nothing was rescaled: 1 unit is 1 m, the characters are the ones of the game.

**Кратко по-русски.** Сломанный пикап чинится пятью предметами, каждый появляется на своём месте на машине. В кабине четыре места,
в кузове ещё четыре. Садятся через свою дверь (какую видишь перед собой, та и твоя), в кузов через задний борт. Водитель держит
руль, правая нога переходит на тормоз, колёса, двери, педали и подвеска настоящие. Пока кто-то лезет, машина не едет.

## Files

| File | What |
|---|---|
| `game/vehicles/pickup_truck.gd` | `PickupTruck`, a `Vehicle`: collision, steering, who gets which seat, getting in and out |
| `game/vehicles/truck_body.gd` | the look: springs, wheels, doors, bonnet, tail gate, steering wheel, pedals, key, parts, jack |
| `game/vehicles/truck_layout.gd` | pure numbers: seats, doors, the way round the truck to a door, timings (tests read these) |
| `game/vehicles/truck_move.gd` | one person on the way in or out: walk, clip, wait, step back |
| `game/vehicles/truck_clips.gd`, `truck_spots.gd` | the seat clips per character; the spots are generated |
| `game/player/truck_rider.gd` | stands the model on the truck and plays the clip; where the owner's eyes are |
| `game/farmstead/farm_pickup.gd` | the repair in chapter 2 |
| `assets/models/vehicles/pickup/` | `pickup.glb`, the five parts, `seats_<who>.glb` (clips `seat_0` to `seat_7`) |
| `art_source/pickup/` (not in git) | the Blender scripts that build the model and the clips |

## Repair

| Part | Steps (hold E) | What is seen |
|---|---|---|
| jack, wheel | jack up, wheel on, jack down | the truck hangs on the corner without a wheel; the jack stands under it and lifts it |
| battery, belt | one each, under the bonnet | the bonnet stands open until both are in |
| keys | one, at the driver's window | the key is in the lock and turns with the engine |

Nobody can get in while the tarp is on. The engine starts at the third try, as before.

**When it will not start (2026-12-21).** The owner put the wheel on, left the jack under the truck and cranked three times:
the wheel only counts when the jack is down, so every try failed with "something is missing". Now a crank with a part
missing names it (`FarmsteadRules.wont_start`: "the truck is still on the jack. Lower it.", "there is no battery", ...).
Such a try is not one of the three: the two coughs ("It coughs and dies. Again.") come only with everything in.

## Hints (2026-12-21)

- **Objective card.** When the notebook's objective changes, every player sees a card at the top of the screen,
  "Objective updated. Press [Tab] to see it." with the new objective (`ui/hud/hud_notice.gd`, `Hud.show_notice`). One card
  at a time, the same words not again within 60 s, of several objectives in a row only the last; it waits through a scene
  and is dropped when the notebook is open.
- **Stuck on a step.** `StepHints` (`game/story/step_hints.gd`) counts how long the team is on one step; after 10 minutes
  the host sends a hint to everybody (`Notebook.give_hint`, shown on the same card for 9 s), and again every 5 minutes on
  the same step. Chapter 2 asks `FarmsteadRules.stuck_hint`: lift the tarp, put the wheel on, **lower the jack**, the next
  missing part and where it lies, how to start it (with everything in, after 3 minutes), ram the gate.

## Seats

0 driver, 1 beside the driver, 2 and 3 behind them; 4 and 5 in the bed with the back to the cab, 6 and 7 with the back to the tail gate.

- **Which seat**: where the player's look meets the side of the truck (`TruckLayout.meant`), front or rear door, left or right. A
  taken seat is full; nobody is sent to another door. In the bed the two places by the cab go first.
- **The host decides** (`occupants`); every peer plays the move for itself (`moves`). One person at a door at a time. The truck does not drive
  off while somebody climbs. Getting out needs room beside the door; without it, after a death or at a checkpoint a person is put
  down at once (`exit_point`).
- **No climbing from seat to seat** (key C does nothing here): it would go through the people in between.
- `Vehicle.carries(peer)` is true until the feet are on the ground; `occupants` is free as soon as the exit begins.

## Clips

`seat_clips.py` solves every frame and tests it against the truck, triangle by triangle; `neighbours.py` tests everybody against
everybody. To build again (Blender, from the project root, `<folder>` is the owner's `Pickup_Truck_Aged`):

```
blender -b --factory-startup -P art_source/pickup/seat_clips.py -- <folder> --who p2 --write
blender -b --factory-startup -P art_source/pickup/neighbours.py -- <folder> --mover p2
python art_source/pickup/write_spots.py
```

State on 2026-12-20:

- Seated, nobody goes through anybody else, on any pair of seats, whoever sits there. In the bed nobody touches the truck.
- Timur, the broadest, presses about 1 cm into the cushion of the cab. Fingers close round the steering wheel.
- The driver, all four, at any turn of the wheel: nothing through the windscreen or the door (measured on the skinned mesh in the game).
- On the way in there are touches of one to four frames (a shin at the edge of a seat or a door); Timur's knee
  brushes the lower edge of the steering wheel for 0.2 s.
- **Whoever climbs to the cab past two people who already sit at the tail gate brushes their arms with the legs** for about 0.15 s: the bed is
  too narrow for three.

## Things to know

- **The steering wheel** of the original reached through the windscreen. `build_pickup.py` moves it 5.5 cm to the driver and straightens
  it by 14 degrees. It turns less than in other cars (`TruckBody.RIM_SHARE`) and the hands rest low on it (`HANDS_AT`), so that no hand comes to
  its top; the left elbow stays by the body (`ELBOW_AT_DOOR`). The way of the driver past it is tuned apart (`--tune drive`).
- The right foot is put at the pedals in the game (`TruckClips.GAS_ANKLE`), not by the clip.
- Who stands on the truck (in the bed, on the bonnet) or has a wall at the door sits down at once, without the way in.
- The steering is a bicycle model about the rear axle: standing still only the wheels turn.
- The sheet metal has one layer. `PsxMaterial.two_sided` shows its back (open bonnet, inside of the mudguards).
- The import of `pickup.glb` has `use_node_type_suffixes` off: Godot would cut `_wheel` off the node names. The clips keep their
  immutable tracks.
- The wheel of the "repaired" model lay across its axle; `build_pickup.py` turns it by 90 degrees.
- The host measures the reach of a request to the nearest side of a long vehicle (`Interactor._distance_to`), not to its middle: a
  client at the tail gate was refused without a word.

## Checking

- `tests/test_pickup_truck.gd`, `tests/test_pickup_truck_net.gd` (host and client in one process).
- Pictures: `godot --path . --resolution 960x540 res://tools/capture_truck.tscn -- OUT.png full 0 1 2 3 0 1 2 3`; other modes: `board`, `eyes`,
  `repair`, `tarp`, `drive` (see the head of `tools/capture_truck.gd`).
- Bots: `farm`, `farm_house`, `farm_gate`, `farm_full` (all of it with real keys, the jack left up, the hint, the start and
  the gate) and `net_farm` with two copies (the client rides in the bed).
