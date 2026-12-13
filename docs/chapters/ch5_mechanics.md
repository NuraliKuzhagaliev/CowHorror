# Chapter 5 "The Escape": mechanics (builder D)

Sources: GDD 8 (Ch5), 9.2, 9.3, 9.5, 10.1, 11 (P13-P15), 13, 14, 15; SCRIPT 7 and 9; MOVEMENT_CONTROLS 8, 10.2.
`[D]` = a number or rule decided here because the docs are silent. Code: `game/ch5/`, `levels/farm/farm_escape.gd`.
All numbers live in `game/ch5/ch5_rules.gd` (and `ch5_track.gd` for the road); tests read them from there.

## 0. Architecture in 10 lines
1. `FarmEscape.attach(farm)` adds one node `Ch5` (class `Ch5Controller`, group `stateful`) to the farm. It builds its static
   world (road, bridge, charger, fuel spots, button, hood) at once and the chapter items when chapter 5 is active.
2. Chapter 5 is active when `ChapterDirector.current.chapter == 5`: at attach, or on `chapter_changed(5)`.
3. Live 4 -> 5 change: living players are teleported to `FarmLayout.SPAWN_CH5`, `StartKit` lies there. A load into chapter 5
   (Continue or reload) does not teleport: the checkpoint puts players back.
4. The host decides everything. All progress is in `Ch5Controller` fields; every change is one reliable RPC with the whole
   state (`_net_apply`), so a late or reloaded peer converges. `get_state()/set_state()` save and restore it.
5. WorldItems created by Ch5 (battery, flares, canister, matches, kit) are children of `Ch5` with fixed names, so the
   checkpoint code finds them by path.
6. Scripted sequences (hold-out, chase) pause `MonsterDirector` (peak rule exempt) and restore it on exit; the
   one-hunter rule still holds because `may_hunt()` is a method call, not a process callback.
7. The car chase pursuer is a scripted node (`Ch5ChaseCow`), not the real Zorka. The real Zorka and the farmer are sent
   backstage at chase start. Her movement is pure maths (`Ch5ChaseModel`) on the track (`Ch5Track`).
8. Shell nodes from builder C (`PoliceCar`, `KremenTruck`, `GeneratorShed`, `MachineryShed`, `Gatehouse`, `Gate`, `Barn`)
   are found by name; the module only reads their position/visibility and lifts `Gate`.
9. Positions inside C's buildings (charger, shelf, canister) are constants in `Ch5Rules` (offset from the building centre).
10. Text: `localization/ch5.csv` (prefix `C5_`), existing keys are reused.

## 1. Stage machine (stateful, `Ch5Controller.stage`)
| # | Stage | Enters when | Objective key | Leaves when |
|---|---|---|---|---|
| 0 | INACTIVE | chapter < 5 | - | chapter becomes 5 |
| 1 | CHARGE | chapter 5 starts | OBJ_C5_CHARGE | battery fully charged |
| 2 | INSTALL | charge complete | OBJ_C5_INSTALL | battery installed (hood hold 5 s) |
| 3 | START | installed | OBJ_C5_START | engine runs (second key turn) |
| 4 | READY | engine runs = **CP5.1** | OBJ_C5_GATE | car crosses the chase line south of the gate |
| 5 | CHASE | line crossed = **CP5.2** | OBJ_C5_DRIVE | car reaches the bridge trigger |
| 6 | FINALE | bridge trigger | - | `finish_game()` |
| 7 | DONE | ending shown | - | - |
Stages only go up. Restoring a save sets the stage from the save.

## 2. P13 battery hold-out (stage CHARGE)
### 2.1 Objects
Battery (`car_battery.tres`, heavy, two-person carry) lies behind the police car with two flares (the "trunk box": see 7).
Charger in the machinery shed (`MACHINERY_SHED + CHARGER_OFFSET`): two interactables, SOCKET and SWITCH, a "charge %" lamp.
### 2.2 Charger state table (host)
| State | battery_in | powered | Charge counts? | Hum noise | SOCKET (E) | SWITCH (E) |
|---|---|---|---|---|---|---|
| EMPTY | no | - | no | no | put the battery in (if you carry it) -> CHARGING | none |
| CHARGING | yes | yes | **yes** | 25 m every 1 s | take the battery out -> EMPTY (charge kept) | switch off -> PAUSED |
| PAUSED | yes | no | no | no | take it out | switch on -> CHARGING |
| DONE | yes | any | stopped | no | take it out (battery is charged) | none |
Putting the battery in switches power on automatically ("plug it in").
### 2.3 Timer rules
* Required time `T` = 75 s for 1-2 players, 90 s for 3-4 (`Ch5Rules.holdout_seconds`), **fixed at the first insertion**
  from `Net.registry.entries.size()` (1 when offline) and stored (`required`). A disconnect later does not change it.
* `charge` (s) grows only in CHARGING, on the host, by physics `delta`. It is pushed to peers every 0.5 s.
* Pause, resume: SWITCH off/on. Removing and reinserting the battery keeps `charge` (the battery holds the charge) [D].
* A player dies: nothing changes in the charger; a dead carrier drops the battery where he stood (inventory rule). If the
  battery is lost (below the world, more than 30 s unreachable) it returns to the car trunk spot after 30 s (item guard).
* Everyone hides far away: charge continues, the hum keeps pulling the monsters to the shed (that is the cost).
* Team wipe: reload from CP5.0, the charge is lost (battery back at the car). CP5.1 is the next checkpoint.
* Host only: clients send nothing; the E interaction already runs on the host (`Interactable`).
* Completion: lamp green, bell, `charged = true`, stage INSTALL, hum stops.
### 2.4 Monster script during CHARGING (host)
`MonsterDirector` is paused (process mode disabled) while CHARGING, restored when it stops or the node leaves the tree.
Waves at charging seconds `5, 25, 45, 65, 85` alternating Zorka, farmer, Zorka, farmer, Zorka (`Ch5Rules.WAVE_FIRST/WAVE_EVERY`).
A wave calls the monster's own noise handler once with a charger-position noise (it goes to the zone with the usual 2-4 m error,
then must see or hear the players by its normal rules). A monster that is already hunting or backstage is skipped and the
wave is retried 5 s later (at most 3 tries). Only one monster is sent per wave (no pincer). Tools: flares, hiding, bottles,
firecrackers, switching the charger off.
### 2.5 Timeline (75 s run, one player count 1-2)
| t (charge s) | Event |
|---|---|
| 0 | hum starts, 25 m noise every 1 s |
| 5 | wave 1: Zorka sent to the shed |
| 25 | wave 2: farmer |
| 45 | wave 3: Zorka |
| 65 | wave 4: farmer |
| 75 | done (1-2 players) |
| 85 | wave 5: Zorka (only the 90 s run, 3-4 players), 90 done |

## 3. The car (stages INSTALL, START, READY)
* Hood (`PoliceCar` position + `HOOD_OFFSET`): HOLD 5 s (`Interactable`). Needs the carried battery and `charged`.
  Completion without the battery: message `C5_MSG_NEED_BATTERY`; with an uncharged battery: `C5_MSG_BATTERY_DEAD`
  (the battery stays in hand). While the ring is above 0 the host reports a clank noise of 8 m each second [D].
  Success: battery consumed, `installed`, stage START.
* Ignition (TAP, prompt "Turn the key"): attempt 1 coughs (20 m noise, bark `BARK_CAR_FAIL`), attempt 2 starts the engine:
  headlights on, a `Vehicle.create(CAR)` appears at the car's place (the shell is hidden), real Zorka is placed 30 m away by
  the barn in her ALERT state (the headlights find her), stage READY, **CP5.1** is reached (spawn beside the car).
* Car keys: not needed (they are in the ignition, Bekov's car) [D].
* Dead players: respawn at CP5.1 beside the car (`DeathDirector.on_checkpoint`).

## 4. P15 "Ashes" (optional, any time while stage < CHASE)
### 4.1 Objects
Canister (heavy, one, at the generator shed) holds 3 pours. Matches (box on the machinery-shed shelf, never consumed).
Three marked spots in the barn aisle (`FUEL_SPOTS`): HOLD 3 s each with the canister in hands. A pour uses one charge.
Light: TAP on a poured spot with matches in the inventory, or a pistol flare hitting the spot (the spot has `on_stunned`).
### 4.2 State table (host, `burn`)
| Condition when lit | Result |
|---|---|
| 0 spots poured | nothing: "Nothing to burn" (match is not used up; a flare is wasted) |
| 1 or 2 poured | the fuel flickers for 3 s and goes out: "It does not catch: all three spots." Pours stay; 12 m noise. [D] |
| 3 poured | the barn burns: `burn = FIRE`, flag `barn_burned = true`, everything below |
Fire timeline after ignition (`Ch5Rules.FIRE`): 0 s flames at spots, herd moos (each cow once, staggered over 6 s, 30 m noises,
Zorka comes), 8 s flames fill the barn (lethal inside from now), farmer leaves for the barn (3 s after ignition, walks at 3.6 m/s
via scripted pose, snaps in after 45 s at most), at the barn he is removed for the rest of the chapter, 60 s fire ends
(`burn = DONE`, embers). Zorka hearing x1.15 for the rest of the chapter.
* Standing inside the barn footprint while flames are lethal: 6 s of cumulative presence = death (`BURN_DEATH_SECONDS`),
  the counter drains at 1 s per s outside. Dead players respawn at the last checkpoint as usual.
* Items inside the barn at ignition are moved to a pile at the south doorway (nothing is lost, rule 9 of the spec).
* Fuel spots after FIRE/DONE and from stage CHASE: inert.
* Lit too early (before the car runs): allowed. Cost: Zorka is angrier for the hold-out, benefit: the farmer is gone.
* Solo path: shelf (matches) -> canister (generator shed) -> three pours (the canister slows to x0.7) -> light with matches
  from the doorway, run out in 8 s (the nearest spot is 4 m from the south doorway).
* Co-op split: the canister can be dropped for a teammate; two pour at once only with one canister at a time (one carrier).
* Save: poured spots, charges left, `burn` (a save taken during FIRE comes back as DONE: embers, farmer gone, flag kept).

## 5. P14 electric gate (stage READY)
Button on a post beside the gatehouse (`GATEHOUSE_CENTRE + BUTTON_OFFSET`), TAP. `Gate` is lifted 4.6 m (1.5 s).
| Gate state | Button | Timer |
|---|---|---|
| CLOSED | stage < READY: refused, message `C5_MSG_GATE_CAR_FIRST`. Else -> OPENING, motor noise 20 m | - |
| OPENING (1.5 s) | ignored | - |
| OPEN | when <= 10 s remain: timer back to 20 s; else ignored | 20 s from fully open; the last 5 s a 1 s buzzer (15 m) |
| CLOSING (1.5 s) | ignored | - |
Safety sensor: while a player or the vehicle stands in the gate footprint (|x| < 3, |z - 50| < 2) the gate stays OPEN.
Once the chase starts the gate stays open for good.
Farmer (if not gone): when the gate opens first he gets a noise at the gate (he walks there at his normal speed, 25-40 s from the
house, so he arrives after the window unless players dawdle). Flare: 3 s stun (his share of the flare stun).
Solo: park the car 25 m from the button, press, run (5 s), drive out (about 4 s): total about 10 s of the 20 s.
Players left behind: the chase starts only when every living player is in the car (see 6.1).

## 6. Car chase (stage CHASE, about 3 min)
### 6.1 Start (CP5.2)
Line: the car crosses `z >= 62` (south of the gate) with the driver in seat 0 and **all living players aboard**. Then:
stage CHASE, **CP5.2** (spawn = the car's place, 4 m south of the gate), the gate locks open, real Zorka and the farmer go
backstage, `Ch5ChaseCow` appears 30 m behind the car on the track after 2 s, bark `BARK_CAR_CHASE`. On a reload from CP5.2 the
car is rebuilt at the checkpoint with full health, everyone alive is seated, the chase restarts after 3 s.
### 6.2 Track (`Ch5Track`)
Farm road (0,56) south to z 140, a quarter turn, then 7 long legs along the steppe (x -180..180, z 170..530, 60 m apart,
hairpins of radius 30), a quarter turn to x 0, then straight south over the bridge (0,640). Length about 3000 m, so 17 m/s
flat out is about 175 s; with bumps and rams about 3 min. Fences (collision) on both sides stop shortcuts.
### 6.3 Numbers (`Ch5Rules.CHASE`)
| Name | Value |
|---|---|
| start gap | 30 m |
| target gap / band | 17.5 m at 15 m/s or more (she stays 10-25 m behind), shrinking to 3 m as the car slows to 6 m/s or less |
| rubber: gain, boost, ease | 0.6 per m, +5 m/s, -4 m/s (reuses `ChaseRubber`) |
| closing floor speed | 7 m/s: a slow car is caught at (7 - v) m/s |
| top speed | 21 m/s |
| lunge | every 25 s (first at 20 s): bellow 1.2 s before, then +4 m/s for 2.5 s |
| ram | gap <= 4 m, cooldown 2.5 s: car -25% (`Vehicle.hurt`), car speed x0.6, she falls back to gap 12 m |
| crash | 4 rams (health 0) = wreck: every rider dies, team reload at CP5.2 |
| obstacle hit | -10% (cow, power line), ditch only slows (speed cap 9 m/s) |
| flare hit | she falls back 40 m over 1.5 s, flare-immune 8 s, then the rubber brings her back (about 8 s) |
| firecracker bang within her hearing (35 m) | startled: falls back 12 m, cooldown 3 s |
| bottle smash within 20 m | falls back 5 m, same cooldown |
Driving flat out (>= 15 m/s) a lunge never closes to the ram gap (17.5 - 4 x 2.5 = 7.5 m); a car at 9 m/s is rammed by the next lunge, one under 7 m/s at once.
### 6.4 Timeline (flat-out reference run, seconds from the line)
| t | Event |
|---|---|
| 0 | CP5.2, gate locked open |
| 2 | she appears 30 m behind, closes to 17.5 m in about 6 s |
| 20, 45, 70, ... | lunge warnings (bellow), lunge 1.2 s later |
| 30-60 | first obstacles (dead cow, ditch) |
| about 150 | track enters the final quarter turn |
| about 165 | bridge trigger (z >= 560 on the final straight) |
### 6.5 Passengers and the solo driver
Flares: Inventory ray (25 m), hits the cow's hitbox (it has `on_stunned`). Firecrackers and bottles: noise events.
Solo: `look_back` (right mouse) turns the rider's view back while held (`Ch5LookBack`); steering still works; the left mouse
uses the held item. Two flares are always available (section 7).

## 7. Resources (GDD 10.1, chapter 5)
| Item | 1 / 2 / 3 / 4 players | Where |
|---|---|---|
| Flares | 2 always (+3 from the start kit) | trunk box: two `flare_round` items behind the car; if not picked up by the chase start, they are placed in the car |
| Flare pistol | 1 (start kit) | spawn |
| Spare battery (flashlight) | 1 per player | on the ground near the shelf |
| Firecrackers | 1 per player | shelf in the machinery shed |
| Bottles | 4 | shelf and yard |
| Matches | 1 box | shelf (always) |
| Canister | 1 (3 pours) | generator shed |
| Car battery | 1 | behind the police car |

## 8. Finale at the bridge (stage FINALE)
Trigger: the chase car crosses track length `s >= BRIDGE_TRIGGER_S` (z about 560). Timeline `Ch5Rules.FINALE` (s from trigger):
| t | Event |
|---|---|
| 0 | chase cow vanishes (field shortcut), bell rings once to the left, car limited to 14 m/s |
| 1.5 | Zorka appears 60 m ahead on the bridge, bellow, headlights on her |
| 2.5 | she charges at 8.5 m/s straight along the bridge |
| about 6 | impact (distance <= 3 m): red crack overlay, car speed 0, she goes over the bonnet |
| 7 | she falls into the canal, bell rings once, splash |
| 8-9 | the car limps on (top speed 6 m/s), bark `CH5_GRP_050`/`CH5_SOLO_050` |
| 10 | 3D end beat (A: dawn light and a cattle truck stops, B: fire glow behind, C: none, cards only) 6 s |
| 16 | `ChapterDirector.finish_game()`: the director picks C > B > A, EndingScreen shows the cards |
Players are never killed in the finale (kills are ignored while stage FINALE).
### 8.1 Ending conditions (the rule is `Chapters.ending_for`, not reimplemented)
| Evidence | barn_burned | Ending |
|---|---|---|
| 7 of 7 | any | C (if burned: epilogue line 2 variant, key `C5_END_C_2_BURNED`, needs a core change, see report) |
| 6 of 7 or fewer | true | B |
| 6 of 7 or fewer | false | A |
Corner cases: evidence is the team's run total (counted when picked up), so a player who died or left keeps the count.
A dead player or a disconnected one does not change the ending. Only one alive: finale as normal. Everyone dead before the
trigger: team reload at CP5.2. `barn_burned` is a flag of the run: set at ignition, saved in checkpoints.

## 9. Checkpoints
| Id | Where | When |
|---|---|---|
| cp5_0 | `SPAWN_CH5` | chapter start (Checkpoint area at the spawn) |
| cp5_1 | beside the car | engine runs |
| cp5_2 | south of the gate | car crosses the chase line |

## 9a. Decisions and implementation notes
* Gate button sits on a post 3 m west of the gatehouse centre (`Ch5Gate.BUTTON_OFFSET`); the shell's `Gate` node is lifted 4.6 m.
* Charger, shelf, canister, trunk positions are offsets in `Ch5Rules` (`CHARGER_OFFSET`, `SHELF_OFFSET`, `CANISTER_OFFSET`,
  `TRUNK_OFFSET`); the real shell of builder C may need these moved (the machinery shed is assumed 12 x 10 m centred on its position).
* The team size for the hold-out is `Net.registry.entries.size()`, or the number of player bodies when the registry is empty (tests, solo).
* Monsters are steered during the hold-out by calling their own noise handler once with a charger-position noise. This is a
  call to `Zorka._on_noise` / `Farmer` (a private method) because `game/monsters/` may not be edited; see the report.
* The farmer's burn walk freezes his brain (`process_mode` disabled on every peer) and moves him by RPC along a navigation path.
* A flare hit on the pursuer comes through the normal pistol ray: her hitbox has an `on_stunned` parent.
* Thrown firecrackers and bottles reach her only as noise events (source peer 0, kind ITEM, radius 35 / 20), which also keeps
  the pistol shot (radius 20, has a source peer) from counting as a bottle.
* Look-back: `Ch5Chase` sets the rider's view to face backwards while `look_back` is held and back to forward on release.
* The 3D end beats: A has dawn light and a cattle truck that stops beside the car (6 s before the cards), B has a fire glow
  behind the car, C has none (its cards are the desk scene). The cards themselves are `EndingScreen`.

## 10. What could break (and the answer)
| Risk | Answer |
|---|---|
| Battery dropped into a place nobody reaches | item guard: back to the car after 30 s |
| Battery carrier dies in the shed | it drops where he fell, others take it |
| Charger switched off and forgotten | objective stays, the lamp shows "paused" |
| Barn burned with evidence inside | items moved to the doorway pile |
| Player stays in the barn | 6 s of fire = death, reload at the last checkpoint |
| Flares all used before the chase | 2 flares are placed in the car at chase start |
| Someone left behind at the gate | chase waits for all living players; gate can be pressed again (CLOSED) |
| Car wrecked by obstacles only | same rule, reload at CP5.2 |
| Reload during FIRE | comes back as DONE (embers) |
| Zorka busy with flares before the finale | the finale uses a scripted Zorka; the real one is backstage |
| Host-only logic on clients | clients only run the visuals of `_net_apply` and `_net_fx` |
| Late shell nodes (C renames something) | missing shell nodes are built as plain boxes by the module |

## As-built: vehicle rules and the optional pursuit hook (MA-20, MA-21)
* `Vehicle` now follows MC 10: car top speed 70 km/h (`CAR_ROAD_SPEED` 19.4 m/s), 40 km/h on soft ground (floor metadata `surface` = grass/hay, or a
  `surface_probe` callable; `Ch5Car` gives one from `Ch5Track`: more than 4 m from the road axis is soft), a hard crash -10 %, `take_ram()` -25 % (four rams wreck it,
  an immune monster costs nothing), exit only below 5 km/h (car), engine noise 20 m, horn (H) 60 m, bike bell (R) 25 m, a bike makes no engine noise. The bike keeps `max_speed` 14 (developer decision).
* `Ch5Chase` is unchanged and still drives its scripted `Ch5ChaseCow` with `Vehicle.hurt(ram_damage)`; nothing in chapter 5 needs to switch.
* Hook for any other level or a real Zorka: add a `CarPursuit` node (host) and call `begin(vehicle, pursuer)`. It runs `Ch5ChaseModel` on the car's odometer and puts the pursuer on the
  road the car drove (10-25 m behind, 40 m fall-back after `flare_hit()` or after a real Zorka is stunned, rams through `Vehicle.take_ram`, signals `rammed(count)` and `crashed`).
  The caller must park the pursuer's own AI first (`process_mode = DISABLED` or `hold_at`).
* The car is stateful (`Vehicle.get_state/set_state`, group `stateful` for named vehicles). On a CP5.2 reload `Ch5Car` rebuilds the vehicle and the checkpoint puts it back at the chase start,
  unseated, speed 0; `restore_health = false` on the chapter 5 car gives full health (and 0 rams) so a dented car is never reloaded.

## As-built: one ram rule (F1, 2026-12-13)
`Ch5Chase` no longer hurts the car itself. Its ram event calls `CarPursuit.ram(vehicle, cow)`, the same function the optional pursuit hook uses: allowed only when `MonsterDirector.rams_allowed()` (chapter 5; no Director or no story director means allowed), costs the car 25 % through `Vehicle.take_ram` (four rams wreck it), and slows it by `Ch5Rules.CHASE["ram_slow"]` through `Vehicle.shed_speed`. `DifficultyTable.rams_to_crash`, `Ch5Rules.ram_damage` and `Vehicle.RAM_DAMAGE/RAMS_TO_CRASH` are pinned equal by `tests/test_ram_rule.gd`. A flare hit makes her fall back 40 m (`Ch5ChaseModel.flare_hit`) in both. The scripted `Ch5ChaseCow` stays outside the `monsters` group; the Director's `scripted` flag is still not set in chapter 5 (the controller disables the monsters' processing).
