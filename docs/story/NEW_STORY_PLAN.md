# NEW_STORY_PLAN: work packages for parallel builders

> **Кратко (RU).**
> 1. Работа разбита на фундамент (делает главный агент), семь пакетов для параллельных сборщиков (камера и доказательства; транспорт, топливо и дробовик; монстры, рации, щитки и свет; главы 1-4) и финальную интеграцию с полным прохождением.
> 2. У каждого пакета строго свои файлы и папки; общие файлы (project.godot, таблица глав, core, локализация strings.csv, катсцен-библиотека, инвентарь) правит только главный агент по «запросам изменений».
> 3. Порядок: сначала фундамент и контракты (сигнатуры классов), затем системы и главы параллельно, затем слияние систем, донастройка глав на слитой версии, слияние глав, интеграция.
> 4. Для каждого пакета указаны критерии приёмки: тесты GUT, скриншоты через gd-capture, линтер, шаг бота сюжета; итоговый бот проходит всю историю до концовки SIGNAL и отдельно до STATIC.
> 5. Правила имён классов (префиксы по пакетам), список рисков и что нужно от разработчика до старта (ответ на открытый вопрос 3 из NEW_STORY_DIFF).

Inputs: `NEW_STORY_DIFF.md` (decisions), `NEW_STORY_SPEC.md` (chapters), `NEW_MECHANICS.md` (rules M1-M20). Working rules of
`docs/CHAPTERS_SPEC.md` §3 apply to every builder (private copy, load the matching skills, design note first, typed GDScript,
tests + screenshots + full suite, no commits, no downloads except CC0 sounds with credits, report in Russian).

---

## 1. Phases and order

```
Phase 0  developer answers DIFF open question 3 (old tests)            [blocks WP0 step 9 only]
Phase 1  WP0 Foundations + contracts (main agent)                       -> merged into main tree
Phase 2  in parallel, each in a private copy of the Phase-1 tree:
         WP-B Tape   WP-C Vehicles   WP-D Monsters/Radio/Panels
         WP-E N1     WP-F N2         WP-G N3         WP-H N4   (build against the contracts)
Phase 3a main agent merges B, C, D (in that order), runs the suite
Phase 3b E, F, G, H refresh their copies from the merged tree, finish wiring, pass their playthrough tests
Phase 3c main agent merges E, F, G, H
Phase 4  WP-I Integration and full playthrough (main agent), then independent review (qa-engineer, security-auditor)
```

Dependencies: every package needs WP0. E needs B (camcorder, scripted clip) and C (bike surface caps). F needs B (Filmable),
C (fuel, repair points, breakable gate, shotgun, pursuit changes), D (`scripted_charge`). G needs B (score, playback), C (fuel,
siphon, engine), D (`scripted_charge`, chapter-3 tables). H needs B (upload), C (shotgun), D (walkies, panels, light fear,
edge patrol). Chapter packages code against the contract signatures (§4) in Phase 2; their full-path tests must pass in 3b.

---

## 2. Shared files (main agent only)

Builders never edit these. A needed change goes into the report under **"Requested shared changes"** with the exact diff;
the main agent applies it during the merge.

`project.godot`; everything in `core/` and `autoload/`; `game/flow/*`; `game/checkpoints/*`; `game/death/*`;
`game/items/item_data.gd`, `inventory.gd`, `item_tools.gd`; `game/world/search_spot.gd`; `game/notebook/*`;
`game/cutscene/*`; `game/audio/sfx.gd`, `music_director.gd`; `game/player/*` except `voice_chat.gd`; `ui/hud/*`, `ui/menus/*`,
`ui/notebook/*`; `localization/strings.csv`, `flow.csv`, `audit.csv`; `tests/story_bot_steps.gd`, `tests/test_story_bot*.gd`,
`tests/test_chapters.gd`, `tests/test_story_flow.gd`, `tests/test_contracts.gd`; all of `docs/` except a package's own
`docs/chapters/<pkg>_mechanics.md`.

---

## 3. Work packages

### WP0 Foundations and contracts (main agent, Phase 1)

| Step | Change | Files |
|---|---|---|
| 1 | Chapter table: 4 chapters, `permadeath`, kit by flags, endings SIGNAL / STATIC, `ending_for(flags)`, evidence E1-E7 and `REQUIRED_BY_CHAPTER` removed (`missing_evidence` returns []) | `game/flow/chapters.gd`, `chapter_director.gd` (`finish_game`, snapshot keys), `start_kit.gd` (M18.4) |
| 2 | Levels 8-11 appended; four minimal placeholder scenes (floor, `spawn_point`, a debug "complete chapter" zone) handed to E-H; `TapeLog` added as a Main child (interface file from step 10) | `core/main.gd`, `levels/n1_station/`, `n2_farm/`, `n3_village/`, `n4_forest/` (scene + script, then owned by E/F/G/H) |
| 3 | Permanent death: `DeathDirector.permanent`, `team_wiped` signal, no doom / no revive when permanent, `dead_chars` writing (M16) | `game/death/death_director.gd`, `game/checkpoints/checkpoint_service.gd` (patch of the save file), `save_data.gd` |
| 4 | Saves: `SaveData.VERSION` + 1, validation of `tape` entries and the stills folder, `dead_chars`; `CheckpointService.LINEAR_CHAPTERS = [1, 3, 4]` | `game/checkpoints/*` |
| 5 | Items: `ItemData.Tool` gains CAMCORDER, SHOTGUN, SHELLS, WALKIE; `ItemTools.register(tool, handler)` with the handler interface `use_pressed / use_released / aim_changed / secondary(player, item)`; `Inventory` dispatches LMB / RMB / R / N / wheel-in-aim to it | `game/items/item_data.gd`, `inventory.gd`, new `item_tools.gd` |
| 6 | `SearchSpot` (M7.1), `Notebook.set_page(id, title_key, text_key, codes)`, `Player.view_yaw_offset` and `Player.fov_override` (used by the camcorder zoom and the driver's look back), `Stamina.add(amount)` if no such method exists | `game/world/search_spot.gd`, `game/notebook/notebook.gd`, `game/player/player.gd`, `stamina.gd` |
| 7 | `CutsceneLibrary.register(id, builder)` (M19.3) | `game/cutscene/cutscene_library.gd` |
| 8 | Inputs `aim`, `reload`, `camera_mode` (M20) and their rebinding rows; translations `n1..n4.csv`, `tape.csv`, `vehicles.csv`, `radio.csv` registered (empty files with the header `keys,en,ru`, then owned by the packages); endings x/2 in `Profile`, `EndingScreen`, main menu; `ResourcePlanner` table (M18.5); chapter numbers in `MonsterDirector.SCARES_BY_CHAPTER` and `EscalationTracker` (rams chapter 2, weak barriers chapter 3) | `project.godot`, `core/control_bindings.gd`, `core/profile.gd`, `core/achievements.gd`, `ui/menus/*`, `game/flow/resource_planner.gd`, `game/monsters/monster_director.gd`, `escalation_tracker.gd` (one edit, then owned by WP-D) |
| 9 | Old story tests: per the developer's answer to DIFF open question 3 (default: move `test_story_bot.gd`, `test_ch1*`..`test_ch5*` playthrough tests that assert the old chapter table to `tests/legacy/`, excluded from the default run; nothing deleted) | `tests/` |
| 10 | Contract files: every public class of §4 with its signatures, doc comments and the smallest correct body (no fake behaviour: unimplemented paths `push_error` and return the neutral value); `tests/test_contracts.gd` asserts each signature exists | the owners' paths in §4 (handed over in Phase 2) |

**Acceptance.** Full suite green (minus the moved legacy tests); `test_contracts.gd` green; a headless run loads each of the
four placeholder levels from the chapter list; New Game → placeholder N1 → debug zone → N2 → ... → `finish_game(&"SIGNAL")`
shows the new ending screen (scripted test `test_story_flow.gd` updated); screenshot of the ending screen and the chapter list.

### WP-B Tape: camcorder, recording, scoring, gallery, playback, upload (Phase 2)

**Owns:** `game/evidence/` (new), `ui/tape/` (new), `game/items/data/camcorder.tres`, `localization/tape.csv`,
`tests/test_tape_*.gd`, `docs/chapters/tape_mechanics.md`, `assets/audio/sfx/tape/`.
**Builds:** M2-M6: `Filmable`, `ClipScorer`, `TapeLog`, `CamcorderTool` (ItemTools handler), phone video (`PhoneVideoTool`),
viewfinder and gallery overlays, `TapePlayback` (scene `tape_playback` via `CutsceneLibrary.register`), `TapeScreen` (police TV
and PC: connect, play, upload queue, progress), `TapeVerdict` (police 220, military 300 / 75).
**Acceptance:** unit tests for every M3 factor and the worked examples, the 3 s window, verdict edges, save round trip of
`tape`, stills path validation, request validation; a sandbox scene (`levels/test/tape_lab.tscn`, owned) with a Filmable cow
under a lamp: a headless probe records 5 s and gets a clip with quality in the expected band; screenshots: viewfinder (1×, 6×,
NightShot), gallery, playback scene, upload overlay (look at them); lint clean; full suite green.

### WP-C Vehicles, fuel, repair points, shotgun (Phase 2)

**Owns:** `game/vehicles/*` (incl. `vehicle.gd`, `car_pursuit.gd`), `game/ch5/ch5_chase_model.gd` and `ch5_rules.gd` (chase
numbers only), new `game/fuel/`, `game/weapons/`, `game/repair/`, `ui/vehicle/`, item data `shotgun.tres`, `shell.tres`,
`petrol_can_small.tres`, `canister_empty.tres`, `hose.tres`, `jack.tres`, `lug_wrench.tres`, `uaz_wheel.tres`, `rotor.tres`;
`localization/vehicles.csv`; `tests/test_veh_*.gd`, `test_fuel_*.gd`, `test_shotgun_*.gd`, existing `tests/test_vehicle*.gd`,
`test_ram_rule.gd`; `assets/audio/sfx/vehicles/`; `docs/chapters/vehicles_mechanics.md`.
**Builds:** M9 surface caps; M10 engine states, headlights, seat cycling, look back, glovebox, cabin search, trunk
(`VehicleStorage`), hood, `VehicleBreakable`, `CarPursuit.begin(keep_position)`, `shot_hit`, asphalt cap and `gave_up`; M11
generic `RepairPoint` (hold, required item in hands or in slots, assisted halving, step order hook); M12 `ShotgunTool`; M13
`FuelTank`, per-item litres (`FuelCan`), pour, siphon (`SiphonPoint`), dash overlay.
**Acceptance:** unit tests listed in M9-M13; existing vehicle tests green; a probe in the arena: drive the car with 0.55 L over
a road strip until it stalls within ±5 % of the computed distance; ram a `VehicleBreakable` at 4 and 6 m/s; `CarPursuit` on a
mixed grass/road strip gives up on the road; screenshots: headlights at night, dash overlay, shotgun muzzle flash, trunk with a
canister; lint clean; full suite green.

### WP-D Monsters, walkies, panels, light (Phase 2)

**Owns:** `game/monsters/*` (after WP0's one edit), `game/player/voice_chat.gd`, new `game/radio/`, `game/power/`,
item data changes to `walkie_talkie.tres`; `localization/radio.csv`; `tests/test_walkie_*.gd`, `test_panel_*.gd`,
`test_lightfear_*.gd`, existing monster tests (`test_zorka.gd`, `test_farmer*.gd`, `test_monster_*.gd`, `test_escalation.gd`,
`test_hiding_rules.gd`, `test_weak_barriers.gd`); `assets/audio/sfx/radio/`; `docs/chapters/radio_power_mechanics.md`.
**Builds:** `Zorka.on_shot`, `scripted_charge`, `release_script`, `patrol_ring`; `LightFearZone` (M17) used by Zorka's goal
picking; `WalkieTool`, `WalkieNet` (scripted broadcasts), `WalkieDock`, voice routing (M14); `FusePanel`, `TimeRelay`,
`LineSync`, `TowerPower` (M15, M17 power states).
**Acceptance:** unit tests listed in M8.6, M14, M15, M17; existing monster tests green; probes: (a) arena with a light-fear
zone: Zorka never enters in 10 simulated minutes and flees on activation; (b) panel lab with 3 panels: relays sync, a manual
throw 2.1 s late trips; (c) two-process walkie probe (host + client, `--host` / `--join`): channel filter and crackle noise on the
host; screenshots of a panel (states), the zone boundary at night; lint clean; full suite green.

### WP-E Chapter 1 "The Station" (Phase 2 + 3b)

**Owns:** `levels/n1_station/`, `game/story/n1/` (classes `N1*`), `localization/n1.csv`, `tests/test_n1_*.gd`,
`tests/bot/bot_n1.gd`, `docs/chapters/n1_mechanics.md`, `assets/audio/sfx/n1/`.
**Builds:** SPEC §1 and M1, M7, M8.1-M8.5: level (riverside via `RiversideKit.place`, road, station, shop, outhouse, elm,
culvert, corn and its nav mesh), `N1Rules`, `N1Story`, `N1Chase`, `N1Shop`, `N1Outhouse`, `N1Scenes` (`n1_opening`,
`n1_last_recording`, `n1_to_n2`).
**Acceptance:** rules tests (abduction rule, rubber table, edge line); playthrough test (`test_n1_playthrough.gd`): spawn → ride
(teleport-assisted) → station → toilet → crow → tree → scream → camera → recording → clip #1 in `TapeLog` → cow → chase
completes with the bot riding the track at 9-14 m/s → `complete_chapter(1)`; a rider stopped in the corn dies; save/restore at
each checkpoint; `bot_n1.gd` plays the chapter through Main; screenshots: forecourt at night, shop interior, the tree, the
recording scene, the corn track from a bike, the culvert detour; FPS in the corn on the dev PC ≥ 60 (read from the F3 overlay or
`Performance` in a probe); lint clean; full suite green.

### WP-F Chapter 2 "The Farm" (Phase 2 + 3b)

**Owns:** `levels/n2_farm/`, `game/story/n2/` (`N2*`), `localization/n2.csv`, `tests/test_n2_*.gd`, `tests/bot/bot_n2.gd`,
`docs/chapters/n2_mechanics.md`; **additive edits** to `game/ch4/farm_barn.gd`, `farm_house.gd`, `farm_cellar.gd` (the
`profile` parameter; default behaviour unchanged, `tests/test_ch4_*` must stay green).
**Builds:** SPEC §2, M11 (with WP-C's `RepairPoint`), M11.7 escape, field, ditch, road, sign; `N2Rules`, `N2Story`,
`N2Monsters`, `N2Repair`, `N2Escape`, `N2Field`, `N2Scenes`.
**Acceptance:** repair tests (order, assisted nuts, consumed only on success, all four needed, restore); escape timeline
triggers; chase: a car held at 11 m/s off-road gets rammed, on the road the cow gives up at 60 m; 4 rams kill the occupants and
reload `cp2_3`; fuel run-out lands between x 1,500 and the sign or at the sign; playthrough + `bot_n2.gd`; screenshots: the
UAZ on blocks, the hood open, the kill at K in headlights, the field at night, the stall with the village lights; lint; suite.

### WP-G Chapter 3 "The Village" (Phase 2 + 3b)

**Owns:** `levels/n3_village/`, `game/story/n3/` (`N3*`), `localization/n3.csv`, `tests/test_n3_*.gd`, `tests/bot/bot_n3.gd`,
`docs/chapters/n3_mechanics.md`.
**Builds:** SPEC §3: village plots, sheds, garage, Moskvich, shop, post (room table of `ch2_mechanics.md` §1), officers
(`N3Officer`), `N3Story` (talk, show, verdict, walk-out), `N3Attack`, `N3Scenes`.
**Acceptance:** fuel routes (full canister alone; hose + empty + siphon) reach 6 L; verdict BELIEVE at score 220 and
SCEPTICAL at 219 and without a showing; reward items only on BELIEVE; attack timeline kills both officers, wrecks both cars
(UAZ within 60 m), never kills a player before t27; run to the forest ends the chapter; restore at `cp3_3` replays the walk-out
only; playthrough + `bot_n3.gd`; screenshots: street at night with the cow, the siphon, the post interior with the TV playback,
the attack in the floodlight; lint; suite.

### WP-H Chapter 4 "The Forest" (Phase 2 + 3b)

**Owns:** `levels/n4_forest/`, `game/story/n4/` (`N4*`), `localization/n4.csv`, `tests/test_n4_*.gd`, `tests/bot/bot_n4.gd`,
`docs/chapters/n4_mechanics.md`.
**Builds:** SPEC §4: forest, trails, clearing, cabin, tower, kiosks, panels placement, Stepanych (`N4Worker`), CCTV, coffee,
`N4Story` (all phases incl. WIPE), `N4Scenes` (`n4_end_signal`, `n4_end_static`).
**Acceptance:** CCTV timeline; power cut; transmission; panels via relays alone (solo walk plan) and via manual throws within
2.0 s; trip and retry; POWER_ON makes the zone active; military verdict both ways (a 75+ cow clip filmed from the light by a
scripted camera holder converts); permanent death (3 of 4 dead: no doom; all dead: STATIC); dead stay dead after a restore;
playthrough + `bot_n4.gd` to SIGNAL and to STATIC; screenshots: the CCTV silhouette, the dark cabin after the cut, a panel with
the body, the lit clearing with the cow at the edge, the upload screen; FPS in the forest ≥ 60 on the dev PC; lint; suite.

### WP-I Integration and full playthrough (main agent, Phase 4)

1. Apply all "Requested shared changes" (sounds into `Sfx`, strings, inputs) and resolve conflicts; run `--import`.
2. Full GUT suite green; `godot-toolkit` lint clean on every new file.
3. **Story bot** `tests/test_story_bot_n.gd` (new; chains `bot_n1..bot_n4` through the real `Main`): (a) New Game solo → N1 → N2 →
   N3 → N4 → SIGNAL, asserting each `_assert_chapter_entered`, the tape has ≥ 4 clips, `police_believed` matches the score, the
   ending screen shows survivors 1/1; (b) chapter list → N4 → kill the player → STATIC; (c) N3 from the chapter list with the
   default kit → BELIEVE impossible without new clips (SCEPTICAL path) → N4 entered with no flare pistol.
4. Two-process probes (host + client on this PC): N1 chase (client rides, host sees the pursuer target switch), N2 repair with
   an assisted nut hold and a client passenger firing the shotgun, N4 panels synced manually by host + client within 2.0 s,
   walkie between them, permanent death of the client (spectates; host finishes; SIGNAL shows 1/2 survivors).
5. Visual tour with `gd-capture`: one screenshot per beat of SPEC (about 40), looked at and listed in the report; fix at least
   two rounds of visual defects that block readability (graybox only, no art).
6. Performance: F3 / `Performance` readings in the corn, the farm yard, the village street, the forest clearing: ≥ 60 FPS at
   1080p on the dev PC (GDD 17.3 gate).
7. Docs: `docs/PROJECT_CONTEXT.md` (new story section), a GDD addendum pointing at `docs/story/`, `docs/CUTSCENES.md` new rows,
   `assets/audio/CREDITS.md` for every new CC0 sound, a list of sounds nobody has heard.
8. Independent review: `qa-engineer` (playthrough, edge cases of M-sections), `security-auditor` (RPC validation of the new
   requests: record, fire, pour, siphon, panel, upload; save-file validation of `tape`, stills paths, `dead_chars`).
9. Report to the developer; no commit without the OK.

---

## 4. Contracts (signatures written by WP0, filled by the owner)

| Owner | Class (file) | Public surface |
|---|---|---|
| B | `Filmable` (`game/evidence/filmable.gd`) | `enum Category {ARMAN_TAPE, ZORKA, ZORKA_ATTACK, FARMER, REMAINS, WRECK}`; `@export category`, `height`, `active`; `var action_until: float`; `static func weight(category: int) -> float` |
| B | `TapeLog` (`game/evidence/tape_log.gd`) | `static var current`; `signal clip_added(uid: String)`; `func clips() -> Array[Dictionary]`; `func add_scripted_clip(category: int, quality: int, stills: Array[Image]) -> String`; `func score(uids: Array[String] = []) -> int`; `func top_uids(count: int) -> Array[String]`; `func best_quality(category: int) -> int` |
| B | `TapeScreen` (`game/evidence/tape_screen.gd`) | `enum Mode {POLICE_TV, UPLOAD_PC}`; `@export mode`; `signal shown(uids: Array[String])`; `signal upload_done(uids: Array[String], convinced: bool)`; `func is_busy() -> bool` |
| B | `TapeVerdict` (`game/evidence/tape_verdict.gd`) | `const POLICE_BELIEVE: int = 220`, `MILITARY_SUM: int = 300`, `MILITARY_CLEAR_COW: int = 75`; `static func police_believes(score: int, shown: bool) -> bool`; `static func military_convinced(sent: Array[Dictionary]) -> bool` |
| C | `Vehicle` additions | `enum Engine {OFF, CRANKING, RUNNING, STALLED}`; `var engine: Engine`; `var can_start: Callable`; `signal engine_changed(state: int)`; `func set_headlights(on: bool) -> void`; `var fuel: FuelTank`; `var storage: VehicleStorage` |
| C | `FuelTank` (`game/fuel/fuel_tank.gd`) | `var litres`, `capacity`; `var floor_litres: float`; `signal emptied`; `func add(litres: float) -> float` (returns what did not fit) |
| C | `RepairPoint` (`game/repair/repair_point.gd`) | `@export prompt_key`, `seconds`, `assisted: bool`; `var needs_in_hands: ItemData`, `needs_in_slots: ItemData`, `may_start: Callable`; `signal completed(player: Player)` |
| C | `VehicleBreakable` (`game/vehicles/vehicle_breakable.gd`) | `@export min_speed := 5.0`, `damage := 10.0`; `signal broken`; stateful |
| C | `CarPursuit` additions | `func begin(ride: Vehicle, monster: Node3D, keep_position: bool = false) -> void`; `func shot_hit() -> bool`; `signal gave_up`; `var road_top_speed := 15.0`, `give_up_gap := 60.0` |
| C | `ShotgunTool` (`game/weapons/shotgun_tool.gd`) | ItemTools handler; `const PELLETS := 9`, `SPREAD_DEG := 3.5`, `RANGE := 25.0`, `HITS_NEEDED := 3`, `NOISE := 60.0` |
| D | `Zorka` additions | `func on_shot(from: Vector3) -> void`; `func scripted_charge(point: Vector3, speed: float, ignore_players: bool) -> void`; `func release_script() -> void`; `func patrol_ring(centre: Vector3, radius: float) -> void`; `signal script_reached` |
| D | `LightFearZone` (`game/power/light_fear_zone.gd`) | `@export radius := 26.0`; `var active: bool`; `static func blocks(tree: SceneTree, point: Vector3) -> bool`; `static func project(tree: SceneTree, point: Vector3) -> Vector3` |
| D | `TowerPower` (`game/power/tower_power.gd`) | `enum State {ON, CUT, RESTORED}`; `var state`; `signal state_changed(state: int)`; `func cut() -> void`; `func restore() -> void`; `var lamps: Array[Light3D]` |
| D | `FusePanel`, `LineSync`, `TimeRelay` (`game/power/`) | `FusePanel`: `var is_open`, `is_on`, `relay_left`; `LineSync`: `const WINDOW := 2.0`, `RESET_SECONDS := 10.0`; `signal success`; `signal tripped`; `func panels() -> Array[FusePanel]`; `TimeRelay`: pure `static func step(left: float, delta: float) -> float` |
| D | `WalkieNet` (`game/radio/walkie_net.gd`), `WalkieDock` | `static func broadcast(tree: SceneTree, channel: int, line_id: String) -> void`; `WalkieDock`: `@export handsets := 4` |

---

## 5. Naming rules (no `class_name` collisions)

| Package | `class_name` prefix | Translation key prefix | Groups | Test files |
|---|---|---|---|---|
| WP0 | exact names `ItemTools`, `SearchSpot` | `PROMPT_*`, `MSG_*`, `END_*` in `strings.csv` / `flow.csv`, plus exactly `N<k>_TITLE`, `N<k>_SUB` and the four first objectives of `Chapters.TABLE` (`N1_OBJ_RIDE`, `N2_OBJ_HELP`, `N3_OBJ_FUEL`, `N4_OBJ_TRAIL`) in `flow.csv`; chapter packages must not redefine them | – | `test_contracts`, `test_chapters`, `test_story_flow` |
| B | `Tape*`, `Clip*`, `Cam*`, `PhoneVideo*`, exact `Filmable` | `TAPE_` | `filmables`, `tape_*` | `test_tape_*` |
| C | `Fuel*`, `Repair*`, `Shotgun*`, `Siphon*`, `VehicleStorage`, `VehicleBreakable` | `VEH_`, `FUEL_`, `GUN_` | `fuel_*`, `repair_points` | `test_veh_*`, `test_fuel_*`, `test_shotgun_*` |
| D | `Walkie*`, `Line*`, `Fuse*`, `TimeRelay`, `LightFear*`, `Tower*` | `RADIO_`, `PANEL_` | `walkies`, `fuse_panels`, `light_fear_zones` | `test_walkie_*`, `test_panel_*`, `test_lightfear_*` |
| E / F / G / H | `N1*` / `N2*` / `N3*` / `N4*` | `N1_` / `N2_` / `N3_` / `N4_` | `n1_*` ... | `test_n1_*` ... |

Before adding a `class_name`, grep the project for it (existing: `RadioSet`, `RadioUi`, `Ch1*`..`Ch5*`, `Farm*`, `Vehicle`,
`CarPursuit`, ...). Node names under one parent must be unique (lesson in PROJECT_CONTEXT). Run `--headless --path . --import`
after adding any class or CSV.

---

## 6. Risks and how to take them down

| # | Risk | Effect | Mitigation |
|---|---|---|---|
| R1 | Contracts change during Phase 2 | chapter packages break at merge | `test_contracts.gd` pins signatures; a change is a "Requested shared change" approved by the main agent and broadcast to all builders |
| R2 | Old story tests fail once `Chapters.TABLE` changes | red suite from day one | WP0 step 9 after the developer's answer (DIFF Q3) |
| R3 | Stills capture stalls the GPU (`get_image()` on a viewport) | hitches while filming | at most 4 captures per clip, 160 × 120, rate-limited to 1/s; measure in WP-B's lab |
| R4 | Forest (~3,500 trunks) and corn (MultiMesh) cost | FPS below 60 | MultiMesh visuals, static cylinder colliders only (no per-tree nodes beyond one body), fog distance 60 m; measure in E and H; fallback: halve density |
| R5 | Scoring feels unfair ("I filmed it and got nothing") | frustration | AF brackets in the viewfinder, worked examples as tests, a hint on the first bad clip (`TAPE_HINT_CLOSER`), the always-reachable military rule |
| R6 | Fuel run-out lands in the wrong place | chapter 2 end looks broken | chase floor 0.05 L + forced stall trigger; WP-F test drives the recommended line and a 300 m detour |
| R7 | Network: walkies, uploads, panels never tested with real people (developer's rule: people last) | hidden co-op bugs | two-process probes in WP-D and WP-I; list everything not tried with real peers in the report |
| R8 | Scope (phones as cameras, NightShot, gallery sharing) | late delivery | cut order: phone video → over-the-shoulder gallery → NightShot → trunk storage; none blocks the story |
| R9 | Sounds made or downloaded without anyone hearing them | bad mix | every new sound listed as "unheard" for the developer; CC0 only, credits in `assets/audio/CREDITS.md` |
| R10 | Permanent-death save patch (M16.3) corrupts a save | lost progress | write to a temp file and rename (existing `SaveData.write` pattern); test a crash between death and write |
| R11 | Builders edit the friend's barn kit or the riverside stretch | broken artist work | both are out of every package's file list; the riverside is only placed with `RiversideKit.place` |
| R12 | Kazakhstan naming (DIFF Q2) changes text late | string churn | all names live in CSVs; no names in code |

## 7. What the developer should answer before Phase 1

DIFF open question 3 (old tests: move to `tests/legacy/` or keep failing). Questions 1, 2, 4 and 5 can be answered any time
before WP-I; the defaults let work start.
