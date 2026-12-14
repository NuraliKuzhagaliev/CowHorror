# NEW_STORY_SPEC: chapters 1-4 of the new story (graybox build contract)

> **Кратко (RU).**
> 1. Контракт для сборки четырёх новых глав как грейбокс-уровней: для каждой главы фазы сюжета, триггеры, реплики, задачи, подсказки, карта с координатами в метрах.
> 2. Гл. 1: велопоездка из города (карта художника), АЗС с магазином и туалетом, исчезновение Армана, запись, корова, погоня по дороге и кукурузе до фермы.
> 3. Гл. 2: ферма, фермер охотится, ремонт УАЗа из четырёх частей, корова убивает фермера, погоня (сначала поле, потом асфальт), бензин кончается у села. Гл. 3: село Карагаш, поиск бензина, пост полиции, показ видео, нападение, бегство в лес.
> 4. Гл. 4: вышка лесника, Степаныч, отключение света, три щитка с синхронным включением по рациям, перманентная смерть, свет как безопасная зона, связь с военными и отправка видео.
> 5. Для каждой главы указано, какие существующие файлы и классы переиспользуются и что именно надо построить или изменить; все числа с источником или с пометкой [D].

Conventions: metres, level space, **x east, z south, y up** (the same frame as `levels/ch1_steppe` and `FarmLayout`).
Speeds used for sizing: bike top 14 m/s with `Vehicle.BIKE_ACCELERATION` 3.2 m/s² (0 to 14 in 4.4 s), car 19.4 m/s on road and
11.1 m/s off-road (`Vehicle.CAR_ROAD_SPEED`, `CAR_OFFROAD_SPEED`), walk 3.74, sprint 5.2, crouch 1.4 m/s (MOVEMENT_CONTROLS §2),
Zorka walk 1.8 / trot 4.0 / chase 4.8 / charge 8.5 m/s (GDD 9.2, `Zorka` constants). Every rule referenced as "M<n>" is in
`NEW_MECHANICS.md`. Decisions are marked [D]. Line ids are translation keys; the English gist is given, the final text goes into
the chapter CSV (EN + RU).

---

## 0. Global

### 0.1 Levels and the chapter table

`Main.LEVELS` keeps indices 0-7 (sandbox, arena, barn slice, old chapters) and **appends** (main agent, WP0):

| Index | Scene | Chapter | Level script owner |
|---|---|---|---|
| 8 | `res://levels/n1_station/n1_station.tscn` | 1 "The Station" | WP-E |
| 9 | `res://levels/n2_farm/n2_farm.tscn` | 2 "The Farm" | WP-F |
| 10 | `res://levels/n3_village/n3_village.tscn` | 3 "The Village" | WP-G |
| 11 | `res://levels/n4_forest/n4_forest.tscn` | 4 "The Forest" | WP-H |

`Chapters.TABLE` (rewritten by WP0) has four entries `{id, level, title, subtitle, objective, checkpoint, kit, permadeath}`:

| id | level | title / subtitle keys | first objective | checkpoint | kit (M18.4) | permadeath |
|---|---|---|---|---|---|---|
| 1 | 8 | `N1_TITLE` / `N1_SUB` | `N1_OBJ_RIDE` | `cp1_0` | none | false |
| 2 | 9 | `N2_TITLE` / `N2_SUB` | `N2_OBJ_HELP` | `cp2_0` | camcorder | false |
| 3 | 10 | `N3_TITLE` / `N3_SUB` | `N3_OBJ_FUEL` | `cp3_0` | camcorder; shotgun if `has_shotgun`; shells = `shells` | false |
| 4 | 11 | `N4_TITLE` / `N4_SUB` | `N4_OBJ_TRAIL` | `cp4_0` | camcorder; shotgun if `has_shotgun`; shells = `shells`; flare pistol + `flares` if `police_believed` | **true** |

Endings: `Chapters.ENDING_SIGNAL = &"SIGNAL"` and `ENDING_STATIC = &"STATIC"`; `ending_for(flags)` returns SIGNAL when
`military_convinced`, else STATIC. `REQUIRED_BY_CHAPTER` and `EVIDENCE` (E1-E7) are removed; `missing_evidence()` returns an
empty list (kept for callers) [D].

### 0.2 Level contract

`docs/CHAPTERS_SPEC.md` §2 still holds (graybox built in code on every peer in `_ready()`, `spawn_point`, group `stateful`,
`StartKit.place`, `ChapterDirector.current.complete_chapter(<chapter>)`, checkpoint ids `cp<chapter>_<n>`, no hard-coded text,
nothing may make the chapter impossible), with these changes:
- Evidence items are gone; place `Filmable` markers (M2.2) on everything worth filming.
- `StartKit.place(level, at, chapter)` now also reads the story flags for dynamic kit counts (M18.4).
- Every chapter has a host beat machine `N<k>Story` with `enum Phase`, `get_state()/set_state()` in the same style as `Ch1Story`
  (phases that are one long scene restart at their beginning on restore).
- Every chapter registers its cutscenes through `CutsceneLibrary.register(id, builder)` from its own `N<k>Scenes` file (M19.3).

### 0.3 Transitions

| From | Trigger (host) | Scene | Then |
|---|---|---|---|
| Menu | New Game | `n1_opening` (M19.3) | N1 RIDE |
| N1 | all living players in the farm-edge zone, or 12 s after the first (old `Ch1Rules.END_COUNTDOWN`) | `n1_to_n2` fade 2.2 s (pattern of `CutsceneLibrary._chapter_out`) | `complete_chapter(1)` loads index 9 |
| N2 | the UAZ stalls (fuel 0 or the village-sign trigger) after the chase is over | `n2_to_n3` (car coasts, engine dies, village lights, fade) | `complete_chapter(2)` loads index 10 |
| N3 | all living players in the forest-trail zone, or 12 s after the first | `n3_to_n4` fade | `complete_chapter(3)` loads index 11 |
| N4 | military convinced | `n4_end_signal` | `finish_game(&"SIGNAL")` |
| N4 | every player dead (solo: the one player) | `n4_end_static` | `finish_game(&"STATIC")` |

Players left outside a zone when the 12 s run out are moved by the level change like everyone else (Main spawns all players at
the next level's spawn).

### 0.4 Saving (what a checkpoint stores in every chapter)

`CheckpointService.snapshot()` as today: stateful nodes, inventories by character, notebook, seed, Director state, and
`ChapterDirector.snapshot()` (chapter, flags, deaths). New story flags (all inside `flags`, written by the host with `set_flag`):

| Flag | Type | Set by | Used by |
|---|---|---|---|
| `tape` | Array of clip dictionaries (M4.1) | TapeLog (WP-B) | gallery, police, military, ending summary |
| `has_shotgun`, `shells` | bool, int | N2 / N3 / N4 | StartKit of the next chapter |
| `car_health` | float | N2 end | N3 (the UAZ starts with it) |
| `police_believed` | bool | N3 verdict | N3 reward, N4 kit, ending summary |
| `flares` | int | N3 reward | N4 kit |
| `dead_chars` | Array of character keys | DeathDirector permanent mode (N4) | N4 restore, ending summary |
| `military_convinced` | bool | N4 | `Chapters.ending_for` |
| `n<k>_phase` | int | each `N<k>Story.get_state()` (also saved as a stateful node) | restore |

Stills of clips are PNG files under `user://saves/tape/` named by clip uid (M4.3). `SaveData.VERSION` is bumped by WP0; an old-story
save is reported as "Save from an older version" and Continue is hidden [D].

### 0.5 Player count

One difficulty, scaled by players (GDD 14, `DifficultyTable.for_players`). Per chapter only these change with the team size:
monster hearing, sight fill time, backstage pause, hiding-check chance, search time, scare frequency (table), resource counts
(`ResourcePlanner`, M18.5), the doom threshold in N1-N3, and nothing else. Every task has a solo path (listed per chapter).
Team size = `Net.registry.entries.size()` (1 offline), fixed for the Director at checkpoints (MA-37 rule kept).

### 0.6 Target length [D]

N1 ~14 min, N2 ~24 min, N3 ~18 min, N4 ~22 min: about 80 minutes (DIFF open question 1).

---

## 1. Chapter 1 "The Station"

### 1.1 Map (level `levels/n1_station/n1_station.tscn`)

| Place | Coordinates / size | Notes |
|---|---|---|
| Riverside start | `RiversideKit.place(self)`, spawn `RiversideKit.SPAWN + (0, 0.4, 0)` = (-23, 0.5, 423) | Artist's map, not modified. Bike path `RiversideKit.ROUTE` (~430 m) ends at (0, 0, 0). |
| Steppe ground | box x -400..600, z 0..-1700, top y 0 | Starts where the riverside ends (z = 0). |
| Road R1 | polyline `N1Rules.ROAD` = (0,0,-9), (0,0,-400), (30,0,-700), (30,0,-1330); 8 m wide asphalt, surface `road` | Posts every 50 m (as `ch1_steppe.gd`). Length to the station ~951 m. |
| Petrol station "АЗС № 7" | forecourt x 36..66, z -930..-970 (concrete) | Canopy 16 × 10 m, 4.5 m high, centre (46, -950); pumps (44, -947), (48, -953). |
| Shop | x 54..66, z -954..-946, 3 m high; door 1.0 m in the west wall at (54, -950) | Counter, 3 shelves, dead fridge, cash register, storeroom x 62..66 behind a 1 m door. Zorka cannot enter (door < 1.4 m). |
| Outhouse | 1.3 × 1.3 × 2.2 m at (74, 0, -944), door facing west | Toilet scare (M7.3). |
| Rusty Moskvich wreck | (62, 0, -966) | Cover; trunk searchable (one bottle). |
| Bike rack | bikes `Bike0..3` at (40, 0.1, -935 - 1.5 i), facing -z | Lamps as in `ch1_steppe._build_bikes`. Arman's bike leans at (41, 0.35, -941). |
| Elm on a mound | trunk (96, 0, -982); mound radius 8 m, 1 m high | Bushes x 100..112, z -985..-995. **Abduction point AB** = (101, 0, -988), hidden from the forecourt by trunk and bushes. |
| Cow appearance point | C0 = (30, 0, -770) on the road, 180 m north of the forecourt | Between the team and the city. |
| Washed-out culvert | road gap z -1330..-1336, 3 m deep with water; barrier + sign "ОБЪЕЗД →" at (30, 0, -1288) | Bikes cannot cross; a rider that hits the barrier at 9 m/s or more crashes (`Vehicle.CRASH_SPEED`). |
| Corn field | block x 34..380, z -1270..-1620, corn 2.6 m tall, `ConcealVolume` boxes | Visuals as MultiMesh cards; no collision for stalks. |
| Corn track (ruts) | `N1Rules.CORN_TRACK` = (36,-1290), (80,-1300), (130,-1350), (150,-1410), (200,-1440), (240,-1490), (290,-1510), (330,-1560), (365,-1590); 3 m wide, surface `ruts` | Length ~465 m. |
| Junctions | J1 (150,-1410): dead end to (134,-1422), 20 m, ends at a broken harvester; J2 (240,-1490): dead end to (258,-1500), 21 m, ends at a ditch; J3 (330,-1560): a 60 m loop to the east that rejoins at (365,-1590) | Dead ends are visible from the junction in the bike lamp (28 m). |
| Farm-edge zone | box x 380..440, z -1560..-1640 | Chapter end. Cow stop line: x = 372 (corn edge). |
| Farm backdrop | fence line x 470, water tower silhouette (520, 0, -1640) | Not enterable (chapter 2 is its own level). |

Distances: road from the station to the detour 340 m (~25 s at 14 m/s); corn track 465 m (~52 s at the 9 m/s rut cap).

### 1.2 Beat machine `N1Story` (host)

| Phase | Enters when | What happens (lines: id = gist) | Objective | Hints / fallbacks |
|---|---|---|---|---|
| OPENING | level ready | Scene `n1_opening`: card "August 2006", "They wanted proof". | – | – |
| RIDE | scene over | Arman (`ScriptedMover` + `ArmanNpc`) rides `N1Rules.arman_route()` = riverside route + R1 to the forecourt at 8 m/s, slowing for the rearmost rider (`Ch1Rules.arman_speed` reused). Lines by distance: 0 m `N1_ARM_001` "Tonight we film the Rassvet cow. Fifty thousand views."; 150 m `N1_ARM_002` "Old men at the bazaar say something eats dogs out by the old farm."; 420 m `N1_ARM_003` (only with Danil) teases Danil; 780 m `N1_ARM_004` "Old petrol station ahead. Pit stop, nature calls." | `N1_OBJ_RIDE` "Follow Arman" | 1 s `MSG` "E: get on a bike", 7 s "W: pedal". Watchdog 330 s (`Ch1Rules.RIDE_LIMIT`) puts Arman at the end. |
| STATION | Arman reaches the forecourt | He dismounts, `N1_ARM_010` "Nobody's been here since the nineties. Look around. I'm off to the... facilities." He walks to the outhouse (2.5 m/s). `cp1_1` arms. | `N1_OBJ_STATION` "Look around the station" | – |
| TOILET | Arman inside the outhouse | 20 s inside. A player who taps the outhouse door gets `N1_ARM_011` "Occupied! Go away!" (once per 8 s). The shop is searchable (M7). | same | – |
| SCARED | 20 s passed | Door bangs open, Arman runs to the forecourt: `N1_ARM_012` "There's something in there. In the hole. It breathed at me." | `N1_OBJ_TOILET` "Check the toilet" | 45 s: Arman `N1_ARM_012b` "Go on, look! I'm not going back." |
| CHECK | a player opens the outhouse door | Crow bursts out (the chapter's one cheap scare, M7.3). Looking into the hole: dark, a drip. 4 s later a player line `N1_GRP_013` "Nothing in here, Arman." | same | 120 s without a check: Arman checks himself, the crow still bursts for the nearest player. |
| TREE | check done | `N1_ARM_014` "Then you use it. I'll go behind that tree." He walks to AB at 2.5 m/s (~25 s). Abduction rule (M1.3): at AB for 20 s and no living player within 15 m of AB; if a player hovers, `N1_ARM_015` "Do you mind? Turn around!"; at 90 s he walks 25 m further into the bushes (`N1_ARM_016` "Fine. Further. Perverts.") and the rule applies there. | `N1_OBJ_WAIT` "Wait for Arman" | – |
| SCREAM | abduction | Scream at AB (positional, 1.5 s), a thud, dragging through bushes eastward for 4 s, silence. `N1_GRP_020` "Arman?! ARMAN!" | `N1_OBJ_FIND` "Find Arman" | The camera at AB beeps every 3 s (low battery, 15 m audible). 60 s: line "Over by the tree!" |
| FIND | – | At AB: bloody torn windbreaker (`StoryProp` + `Filmable` REMAINS), blood trail 6 m east into the bushes, the camcorder in the grass with a blinking REC light (`WorldItem`, key item). Inspect clothes: `N1_GRP_021` "That's his jacket. That's blood." | same | – |
| TAPE | camcorder picked up | Holder: `N1_GRP_022` "His camera. It was still recording." Prompt "RMB: play the last recording" for the holder; auto-start after 8 s. Scene `n1_last_recording` (~22 s, M5.1) for everyone. Clip #1 ARMAN_TAPE added (quality 35). | `N1_OBJ_TAPE` "Watch the recording" | – |
| COW | scene over | `cp1_2` saved (spawn at the bike rack). 3 s later a wet tearing sound and one bell at C0 (reach 250 m). Cow timeline (M8.2): stands 4 s, head up, walks 1.8 m/s 6 s, then trots 4.0 m/s along the road toward the nearest player. `N1_GRP_030` "Guys... a cow. On the road." then `N1_GRP_031` "It's covered in blood." | `N1_OBJ_FLEE` "Get to the bikes!" | 8 s after appearing: `N1_GRP_032` "To the bikes! Now!" |
| CHASE_ROAD | the cow is within 50 m of the nearest player, or any player rides faster than 2 m/s | Bellow + 1.0 s wind-up, then the scripted pursuer (M8.3, road numbers). Arman's bike is a fifth usable bike (a spare if one is wrecked). | same | At the barrier: `N1_HINT_DETOUR` "The road's gone. Follow the detour into the field!" |
| CHASE_CORN | the first rider passes (36, -1290) on the track | Pursuer switches to corn numbers, moves through the corn by navigation (M8.3). Bell + snapping stalks follow her position. | `N1_OBJ_CORN` "Get through the field" | First off-track second: `N1_HINT_RUTS` "Stay in the ruts!" |
| EDGE | the first living player crosses x = 372 | Cow stops at the corn edge, bellows, backs into the corn and goes backstage when unseen. Players out of the corn are safe. | `N1_OBJ_FARM` "Get to the farm" | – |
| DONE | all living players in the farm-edge zone, or 12 s after the first | Scene `n1_to_n2`, then `complete_chapter(1)`. | – | – |

Solo vs group: lines with `_S` variants (one player addressed as "ты"), Arman's line 003 only with Danil present
(`Ch1Rules.ride_line_applies`), player lines through `StoryNarrator.player_line` (nearest suitable character speaks).

### 1.3 Monsters and danger

Only the scripted pursuer (a real `Zorka` node with its AI parked: process off, moved by `N1Chase`) acts in chapter 1. No
Director dispatch, no hiding checks. The abduction is off-screen. Kill = `DeathDirector.kill` when the pursuer is within 3.8 m
(`Zorka.ATTACK_RANGE` 1.5 + `VEHICLE_REACH_BONUS` 2.3) of a rider or 1.5 m of a player on foot, with line of sight (corn ignored).

### 1.4 Checkpoints and saves

| id | Where | Armed / reached | Spawn |
|---|---|---|---|
| `cp1_0` | riverside spawn | level start | (-23, 0.5, 423) |
| `cp1_1` | forecourt zone 30 × 40 | phase ≥ STATION, first player in the zone | (40, 0.5, -945) |
| `cp1_2` | bike rack | reached by the story when TAPE ends | (40, 0.5, -945) |

Saved: `N1Story` phase, Arman visibility and the props (clothes, camera), shop containers (searched or not), bikes
(`Vehicle.get_state`), items, the tape. Restore: RIDE restarts the ride; TOILET/SCARED/CHECK/TREE restart at STATION's end
(Arman by the outhouse); SCREAM/FIND restart at FIND (props in place); TAPE restarts at TAPE with the scene; COW and chases
restart at COW with the cow at C0.

Death: chases only. Solo: reload the last checkpoint. Co-op: the doom rule (`DeathDirector.doom_threshold`).

### 1.5 Resources (M18.5)

Shop: 1 spare battery per player, 3 bottles, 1 box of matches, 1 hand flare, the district road map (note `N1_DOC_MAP`: the
farm "Rassvet", village Karaagash, the forestry). Moskvich trunk: 1 bottle.

### 1.6 Reuse and build

| Reuse as is | Build or change |
|---|---|
| `RiversideKit`, `ScriptedMover`, `ArmanNpc`, `PathWalker`, `StoryNarrator`, `StoryTimeline`, `StoryProp`, `Graybox`, `ItemKeeper`, `ConcealVolume`, `ChaseRubber`, `Vehicle`, `CutscenePlayer`, `TimeOfDay.build_dusk/apply_dusk`, `Ch1Rules.arman_route/arman_speed/ride_line_applies` | New: `N1Rules` (numbers above), `N1Story`, `N1Chase` (pursuer: rubber speed + navigation in corn, kill rule, edge stop), `N1Shop` (search containers, M7), `N1Outhouse` (scare), `N1Scenes` (`n1_opening`, `n1_last_recording`, `n1_to_n2`), level script and corn builder, `localization/n1.csv`, tests. Needs from WP-B: camcorder item, `Filmable`, `TapeLog.add_scripted_clip`; from WP-C: bike surface caps `ruts` 9 m/s and `corn` 3.5 m/s. |

---

## 2. Chapter 2 "The Farm"

### 2.1 Map (level `levels/n2_farm/n2_farm.tscn`)

All farm numbers are `FarmLayout` constants (not moved).

| Place | Coordinates | Contents in chapter 2 |
|---|---|---|
| Arrival (corn edge) | spawn (40, 0.5, -84), corn band x -80..120, z -70..-160 | 4 bikes lie at the spawn; north fence gap x 36..42 at z -60. |
| Yard + fence | `FENCE_X` ±60, z -60..50 (`FarmYard.build`) | Dark (no farm power in chapter 2). |
| Barn | `BARN_MIN/MAX`, built by `FarmBarn` geometry | 16 `HerdCow`s; bloody stall (-11, 0, -24) with a torn shirt (`Filmable` REMAINS); feed trough with clothes and bones; wheel spot W1 (-10, 0, -12); petrol spot P1 in the feed kitchen (10, 0, -12). |
| Farmhouse + cellar | `HOUSE_MIN/MAX`, `FarmHouse`, `FarmCellar` geometry | Office closet with `DateLock` (P9 reused): the **distributor rotor**; photo, calendar, note (the P9 clues); petrol spot P2 in the back hall (34, 0, -48); cellar pantry remains (REMAINS); Kremen's diary note `N2_DOC_DIARY`. |
| Machinery shed | `MACHINERY_SHED` (-46, 0, -30), open front as built by `FarmYard` | **The UAZ on blocks** at the shed centre, nose to the open front; tractor with the battery; workbench. |
| Generator shed | `GENERATOR_SHED` (-46, 0, -4), door unlocked | Workbench: **lug wrench**. |
| Burnt Lada | at `POLICE_CAR` (14, 0, 18) (the shell slot) | Trunk: **jack**; hiding spot under it (kind UNDER_BED, capacity 1: the farmer cannot reach under). |
| Water tower | `WATER_TOWER` (-24, 0, 22) | Wheel spot W2 behind it (-24, 0, 26). |
| Gate | `GATE_CENTRE` (0, 0, 50), 5 m wide, chained | `VehicleBreakable` (M10.9): breaks when the car hits it at 5 m/s or more. |
| Kill point | K = (-22, 0, -38), north-west of the barn, 18 m east of the shed mouth | Scripted farmer death (2.2, ESCAPE). Zorka enters through the north fence at (-20, 0, -60): `WeakBarrier` planks broken by the script. |
| Stubble field (off-road) | x -60..300, z 56..800, surface `grass` | Recommended line: gate → (40, 300) fence gap (10 m wide in a fence across the field) → (120, 520) ditch crossing (irrigation ditch z 515..525, ramps 12 m wide, ditch cap 9 m/s) → (200, 820) road. ~800 m. Hay bales and a dead tractor as obstacles (`Ch5Obstacle` reused: 10 % damage). |
| District road (asphalt) | z = 820, x -200..2000, 8 m, surface `road` | Junction (200, 820). |
| Village sign | (1700, 0, 826), turn-off north | Forced-stall trigger box 20 × 20 at the sign. Village lights backdrop x 1850..2000, z 600..700. |

Distances: shed → gate ~110 m; field ~800 m (~75 s at 11.1 m/s with obstacles); road junction → sign 1500 m (~78 s).

### 2.2 Beat machine `N2Story` (host)

| Phase | Enters when | What happens | Objective | Hints |
|---|---|---|---|---|
| ARRIVE | level ready | `N2_GRP_001` "Is it gone?... Where are we?" Herd silent. | `N2_OBJ_HELP` "Find someone at the farm" | – |
| EXPLORE | – | Finds bark once each: `N2_BARK_STALL` "Is that a shirt? In the trough?", `N2_BARK_HERD` "Why are they all looking at us?" | same | – |
| REVEAL | first player inside the farmhouse, or 150 s after ARRIVE | Farmer reveal timeline of `ch4_mechanics.md` §4.2 (creak, chain snaps 3.0 s, farmer at the stair shaft 4.0 s, AI 5.0 s). If nobody is in the house he leaves by the back door. `N2_BARK_FARMER` "What IS that? Hide!" | `N2_OBJ_HIDE` "Hide. Find a way out." | First death or 60 s: `N2_HINT_DARK` "He sees light. Torches off." |
| FIND_CAR | first player within 6 m of the UAZ | `N2_GRP_010` "A UAZ. If we get it running..." Notebook page `N2_NOTE_CAR`: the checklist (M11.1). `cp2_1` arms in the shed. | `N2_OBJ_CAR` "Get the UAZ running" | M11.6 hint ladder per missing part. |
| REPAIR | – | Four parts in any order (M11). Each installed part: bark, checklist line ticked, the farmer is sent toward the shed zone 15 s later (Director dispatch). After 2 parts: `cp2_2`. Searching the cabin: the shotgun (2 loaded) and 4 shells in the glovebox (`N2_BARK_GUN`). | `N2_OBJ_PARTS` (the checklist) | – |
| START | all four parts in | Driver holds "Start" 1.5 s: first try coughs (`N2_BARK_START1`), second runs (`N2_BARK_START2` "YES! Everyone in!"). Each crank: 20 m noise. `cp2_3` on RUNNING. | `N2_OBJ_START` | – |
| ESCAPE | engine running | Host timeline (M11.7): the farmer walks (3.6 m/s, navigation) to K; Zorka appears at the north fence when the farmer is within 12 m of K or when the car leaves the shed (whichever first; at most 20 s after RUNNING); bell 1 s, bellow 0.8 s, charge 8.5 m/s, gores him at K (death within 4 s of appearing), stands over the body 2 s. `N2_GRP_020` "It's the cow... it's eating him." `Filmable` ZORKA_ATTACK active for 6 s. | `N2_OBJ_GATE` "Ram the gate!" | Gate hit below 5 m/s: `N2_HINT_GATE` "Faster!" |
| CHASE | 2 s after the kill, and every living player aboard (else `N2_MSG_ALL_IN` and the chase waits; the cow stays at K) | `CarPursuit.begin(car, zorka, keep_position = true)`; rams allowed (chapter 2); 4 rams wreck the car (M10.8). `N2_HINT_GUN` "Passengers: shoot out of the window (left mouse)." | `N2_OBJ_DRIVE` "Get away!" | – |
| ROAD | car on asphalt (surface `road`) | Pursuer top speed 15 m/s (M10.10); at a 60 m gap she stops, bellows, turns back: `N2_GRP_030` "She stopped. She's not following." `cp2_4` when the car passes x = 600 on the road. | `N2_OBJ_ROAD` "Follow the road" | – |
| STALL | fuel 0 after ROAD began, or the car enters the village-sign box | Engine sputters 2 s and dies (M13). `N2_GRP_040` "No... we're out of petrol." `N2_GRP_041` "There's a village. Lights." Scene `n2_to_n3`. | – | – |
| DONE | scene over | `set_flag`: `car_health`, `has_shotgun`, `shells`; `complete_chapter(2)`. | – | – |

### 2.3 Monsters

- **Farmer** (`FarmFarmer`, `Farmer` rules: sight-based, opens doors, breaks breakable doors in 4 s, lunge 6 m/s for 0.6 s
  within 3 m, hears only noises of 9 m or more) after REVEAL; zones = whole compound. `MonsterDirector` normal: menace, peak
  rule, backstage pauses from the table, dispatch every 20 s. Puzzle doors (closet) unbreakable (`Door.breakable_by_monsters`).
- **Zorka** is not in the world until ESCAPE (one hunter rule trivially kept). During ESCAPE and CHASE she is scripted
  (`MonsterDirector.scripted = true`, peak rule off, as `Ch5Controller` does).
- The herd's moo (30 m) is heard by the farmer.

### 2.4 Checkpoints

| id | Where | Armed | Spawn |
|---|---|---|---|
| `cp2_0` | arrival | start | (40, 0.5, -84) |
| `cp2_1` | machinery shed | FIND_CAR | (-40, 0.5, -24) |
| `cp2_2` | machinery shed | 2 parts installed | (-40, 0.5, -24) |
| `cp2_3` | machinery shed | engine RUNNING (saved as "repaired, engine off": one crank restarts it; the ESCAPE timeline re-arms) | (-40, 0.5, -24) |
| `cp2_4` | road x 600 | ROAD | car placed at (600, 0, 820) facing +x, everyone seated |

`CheckpointService.LINEAR_CHAPTERS` does not include 2 (the repair is a hub) [D]. A wreck in the chase kills every occupant
(M10.8) and reloads `cp2_3`.

### 2.5 Solo and co-op

Solo: carries the wheel and battery alone at ×0.7 speed; does every hold; searches the cabin before starting; drives without a
gunner (the solo driver may fire with look-back, M12.6). Co-op: two-person carry (full speed), parallel parts, one player keeps
watch, passengers shoot in the chase. Difficulty only from the table.

### 2.6 Reuse and build

| Reuse as is | Build or change |
|---|---|
| `FarmLayout`, `GrayBuilder`, `FarmYard.build`, `FarmBarn`/`FarmHouse`/`FarmCellar` geometry, `DateLock`, `NoteSheet`, `HerdCow`, `FarmFarmer`, `FarmZorka`, `WeakBarrier`, `KeyItemKeeper`, `HideSpot`, `Ch5Obstacle`, `CarPursuit`, `Vehicle`, `MonsterDirector`, farmer reveal timeline pattern | Change (WP-F, additive, behaviour unchanged by default): `FarmBarn.build`, `FarmHouse.build`, `FarmCellar.build` get `profile: StringName = &"ch4"`; profile `&"n2"` builds the geometry, notes, `DateLock` and herd but not fuses, shed key, ladder puzzle, hoist, keys/badge, and puts the rotor in the closet. New: `N2Rules`, `N2Story`, `N2Monsters` (nav bake + farmer + scripted Zorka, from the `FarmMonsters` pattern), `N2Repair` (the UAZ repair state machine, M11), `N2Escape` (kill timeline), `N2Field` (field, ditch, road, sign), `N2Scenes`, `localization/n2.csv`, tests. Needs from WP-C: `FuelTank`, repair points API, `VehicleBreakable`, headlights, seat cycling, cabin search, shotgun, `CarPursuit.begin(..., keep_position)`, asphalt cap. From WP-B: `Filmable`. From WP-D: Zorka scripted-charge helper (`Zorka.scripted_charge(at)`). |

---

## 3. Chapter 3 "The Village"

### 3.1 Map (level `levels/n3_village/n3_village.tscn`)

| Place | Coordinates | Notes |
|---|---|---|
| Spawn | the UAZ at (0, 0, 10) on the district road shoulder (road z = 10, x -300..200), facing +x; players at (-4, 0.5, 14) | Car health from `car_health`, fuel 0. |
| Main street | x = 0, z 0..-320, 6 m dirt, surface `dirt` | |
| Plots (8) | west W1..W4 centres (-30, z) and east E1..E4 centres (30, z) for z = -40, -110, -180, -250; each 36 × 50 | House 10 × 8 (1 m doors), shed 6 × 5 (1.2 m door), outhouse, wooden fence 1.5 m with a 3 m gate to the street (Zorka can enter yards, not buildings). Back fences: `WeakBarrier` boards (break after escalation). |
| Fuel A: full 10 L canister | in one shed of W2 (-40, 0, -125), E3 (40, 0, -195), W4 (-40, 0, -265), by seed | Heavy item (M13.4). |
| Garage | E2 plot (40, 0, -100), 6 × 4, 2.5 m door (Zorka CAN enter) | Siphon hose + empty 20 L canister. |
| Dead Moskvich | W3 yard (-20, 0, -185) | Siphon point: 6 L (M13.5). |
| Village shop | (19, 0, -145), 10 × 6, locked door, one breakable window | Inside: 2 shells, 1 spare battery per player, bottles. Window break = 20 m noise (glass). |
| Kennels | 3 empty kennels with chains (E1, W2, E4) | Scare sources. |
| Road to the post | (0, 0, -320) → (120, 0, -560), 6 m | ~268 m. |
| Police post | footprint x 110..130, z -566..-554 (room table of `ch2_mechanics.md` §1, shifted), front door south | Duty room: desk, CRT TV + VCR (show video), safe (shells, flare pistol). Parking zone 20 × 16 in front (z -552..-536). Floodlight pole (126, 0, -540), `LitArea` 16 × 16. |
| Patrol car | Niva (`Vehicle.create(CAR)`, locked to players [D]) at (114, 0, -540) | |
| Forest edge | z -600 northwards; trail head zone box 24 × 20 at (120, 0, -640) | Chapter end. Forest backdrop trees x 40..200. |

### 3.2 Beat machine `N3Story` (host)

| Phase | Enters when | What happens | Objective | Hints |
|---|---|---|---|---|
| ARRIVE | level ready | `N3_GRP_001` "We need petrol. There must be some in the village." Dogs absent; a far window light. | `N3_OBJ_FUEL` "Find petrol (6 litres)" | – |
| VILLAGE | 45 s after ARRIVE | Zorka arrives from the east fields (bell from (120, 0, -150)); normal AI + Director. `N3_GRP_002` "That bell... she's here." | same | 180/360/600 s hint ladder: `N3_HINT_FUEL_1` "Sheds and garages...", notebook "Siphon from the old Moskvich with a hose", nudge: the full canister's shed door creaks. |
| SEARCH | – | Players split or stay together; fuel sources (M13.4-13.5). The tank shows litres (M13.2). | same | – |
| REFUEL | tank ≥ 6 L | `cp3_1` saved at the car. `N3_BARK_FUEL_OK` "That's enough. Let's go." | `N3_OBJ_POST` "Drive to the police post" | – |
| DRIVE | engine started (1 crank, 20 m noise) | Normal AI; the cow may chase the car; rams not allowed in chapter 3 (she gores slow occupants with the vehicle reach bonus). | same | – |
| POST | a living player inside the post | Zorka sent backstage (unseen) and held there [D]. Officers at the desk. `cp3_2`. TALK timeline: `N3_BEK_001` "What are you kids doing out at this hour?"; `N3_GRP_002` (player) "Something took our friend. And the cow killed a man at Rassvet."; `N3_BEK_003` "Kremen? ..."; `N3_SAD_004` "Drunk students, Sergeant."; `N3_BEK_005` "You filmed it, you say? Show me. There's a VCR." | `N3_OBJ_SHOW` "Show the recording (camera in hands, E on the TV)" | 90 s: `N3_BEK_006` "Well? Nothing to show?" 150 s: verdict without a showing = SCEPTICAL (M5.4). |
| SHOW | camera holder holds E 2 s on the TV | Scene `tape_playback` with the host's top 4 clips (M5.3). | – | – |
| VERDICT | scene over | Score ≥ 220 → BELIEVE: `N3_BEK_010` "...Daulet, the flare pistol and the shells from the safe. Give them to the kids." Items appear on the desk (flare pistol, 2 flares, 4 shells); `police_believed = true`. Else SCEPTICAL: `N3_BEK_020` "Cows. Kremen. You and your video tricks. Fine, I'll drive you to the district." Both: `N3_BEK_030` "Come. To the car." `cp3_3`. | `N3_OBJ_FOLLOW` "Follow the sergeant" | – |
| WALK_OUT | officers walk to the Niva (1.4 m/s) | Trigger ATTACK: every living player within 12 m of the Niva, or 30 s. | same | – |
| ATTACK | trigger | Scripted, players keep control (M8.6 rules for the cow): t0 bell far; t2 `N3_SAD_040` "Sergeant, what is that?"; t3 charge from (60, 0, -520) into the UAZ (if within 60 m of the post, else the Niva) → UAZ wrecked (health → 10 %, smoke); t5 Sadykov fires 3 pistol shots (`bang`, 40 m noise); t6 she rams the Niva (wreck); t8 gores Sadykov; t9 `N3_BEK_042` "RUN! Into the forest!"; t11 Bekov fires twice; t13 gores Bekov; t15-27 stands over the bodies (feeding). Players are ignored until t27; one in her charge path is knocked down 1 s (not killed). `Filmable` ZORKA_ATTACK and WRECK active. | `N3_OBJ_RUN` "Run to the forest!" | – |
| RUN | t27 | Normal AI from the post toward the nearest player. | same | – |
| DONE | all living players in the trail-head zone, or 12 s after the first | Scene `n3_to_n4`; flags `has_shotgun`, `shells`, `flares`; `complete_chapter(3)`. | – | – |

### 3.3 Monsters

Zorka full AI (`checks_enabled = true`), Director dispatch, peak rule, escalation (weak back fences in chapter 3), scares
`SCARE_DOG_CHAIN`, `SCARE_WINDOW_LIGHT`, `SCARE_GATE_CREAK` (new list in `MonsterDirector.SCARES_BY_CHAPTER[3]`). Hiding
spots: wardrobes (LOCKER, 1), under beds (UNDER_BED, 1), hay in sheds (HAY, 2), root-cellar hatches (LOCKER, 2), outhouses
(LOCKER, 1). Patrol points: the street every 40 m, each yard; backstage points: fields 80 m east and west of the plots.

### 3.4 Checkpoints

| id | Where | Armed | Spawn |
|---|---|---|---|
| `cp3_0` | the car | start | (-4, 0.5, 14) |
| `cp3_1` | the car (wherever it stands) | tank ≥ 6 L | beside the car |
| `cp3_2` | post duty room | POST | (120, 0.5, -558) |
| `cp3_3` | post duty room | VERDICT done (reload replays WALK_OUT, not the talk) | (120, 0.5, -558) |

`LINEAR_CHAPTERS` includes 3. Death: doom rule; solo reload.

### 3.5 Solo and co-op

Solo: either fuel route works alone (the full canister at ×0.7 speed, or hose + empty canister + siphon 10 s). Co-op: split
up to search three sheds at once; one siphons while another watches; two carry the full canister at full speed.

### 3.6 Reuse and build

| Reuse as is | Build or change |
|---|---|
| `Graybox`, `GrayBuilder`, `Door`, `HideSpot`, `WeakBarrier`, `KeyItemKeeper`, `Zorka` (full AI), `MonsterDirector`, `LitArea`, `Vehicle`, `StoryNarrator`, `CutscenePlayer`, `SeedService`, `HintDirector`, `TimeOfDay.build_night` | New: `N3Rules`, `N3Story`, `N3Village` (plots builder), `N3Post` (post building, TV, safe), `N3Officer` (graybox NPC body: capsule + cap, walk/idle by tween; no model yet), `N3Attack` (timeline), `N3Scenes` (`n3_to_n4`), `localization/n3.csv`, tests. Needs from WP-B: `TapeLog.score()`, `TapePlayback` scene builder, `Filmable`. From WP-C: `FuelTank`, canister pour, siphon, engine start rule, shotgun. From WP-D: `Zorka.scripted_charge`, chapter-3 scare and barrier numbers. |

---

## 4. Chapter 4 "The Forest"

### 4.1 Map (level `levels/n4_forest/n4_forest.tscn`)

| Place | Coordinates | Notes |
|---|---|---|
| Spawn | trail head (0, 0.5, 0), facing -z | |
| Forest | x -320..320, z 60..-620; pine trunks 0.5 m, one per ~120 m² (~3,500), jittered | MultiMesh visuals; static cylinder colliders (risk R4 in the plan). Fog. |
| Trail | 3 m from (0, 0) to the clearing, 260 m | Surface `dirt`. |
| Tower clearing | centre T = (0, 0, -260), radius 40 m | |
| Station cabin | x -6..6, z -266..-258, 3 m high, door 1 m at (0, -258) | Radio room: desk + PC + CRT (CCTV), base radio, walkie dock (4 handsets), wall diagram `N4_DOC_LINE`, signal-pistol locker (flare pistol + flares, M18.5). Kitchen: kettle (hot coffee), food, bunk. Zorka cannot enter. |
| Lookout tower | base 4 × 4 at (10, 0, -268), 25 m, ramp stairs, top cabin with the antenna | Optional climb (view of the panels' lights after power-on). |
| Outhouse | (16, 0, -250) | Where Stepanych is at the start. |
| Floodlights | 4 poles at T + (±16, 0, ±16), aimed outward, light pool to 36 m | `LitArea` 72 × 72 at T (the pool); `LightFearZone` radius 26 m at T (M17). |
| Line clearings | three 8 m spokes from T to the panels | Surface `grass`. |
| Panel A (north-east) | (150, 0, -380), 192 m from T | Kiosk 3 × 2.5 m with a 1 m door beside it. **Stepanych's body** at A + (2, 0, 1.5), his torch on, his walkie (channel 2). |
| Panel B (west) | (-170, 0, -230), 173 m from T | Kiosk. |
| Panel C (south-east) | (120, 0, -150), 163 m from T | Kiosk. |
| Hiding | 6 fallen trunks (HideSpot OTHER, 1), 8 young-pine thickets (`ConcealVolume` 10 × 10), 3 hunter's high seats (`Climbable`, 3 m; the cow cannot climb), the kiosks (rooms) | |
| Monster points | patrol: a ring at 60-150 m around T and 20 m around each panel; backstage: forest corners (±280, ±560) | |

Walking times (3.74 m/s): T→A 51 s, T→B 46 s, T→C 44 s; sprint ×0.72.

### 4.2 Beat machine `N4Story` (host)

| Phase | Enters when | What happens | Objective | Hints |
|---|---|---|---|---|
| TRAIL | level ready | Zorka not in the world. 30 s: far bell (reach 400 m). | `N4_OBJ_TRAIL` "Follow the trail" | – |
| ARRIVE | a player within 30 m of T | Clearing and cabin lit; door unlocked. | `N4_OBJ_TOWER` "Get inside" | – |
| CCTV | first player inside the cabin | `cp4_1`. Coffee steams; nobody here. t+12 s: CCTV camera motor whirr, the monitor's door view pans; t+16 a black silhouette fills the monitor; t+19 the door opens: Stepanych (graybox NPC) enters. `N4_STE_001` "Whoa! Who are you? Scared me half to death." | – | – |
| WORKER | t+22 | `N4_GRP_002` "There's a cow... it killed the police!"; `N4_STE_003` "A cow. Right. Sit down, have some tea, you're shaking."; `N4_STE_004` "Use the radio if you like. Channel three is the district." Coffee: +30 stamina once per player [D]. | `N4_OBJ_RADIO` "Call for help on the radio" | 60 s: Stepanych tries the radio himself. |
| RADIO_TRY | a player uses the base radio (or Stepanych at 60 s) | Static; no answer. `N4_STE_005` "Nobody at night. Odd." | – | – |
| POWER_CUT | 20 s after RADIO_TRY | Every light, PC, CCTV and the base radio die (`TowerPower` CUT). `N4_STE_010` "Again. The line trips every week. Stay inside, I'll reset the panel." He walks out along spoke A at 1.8 m/s. | `N4_OBJ_WAIT` "Wait for Stepanych" | – |
| WAIT | – | 50 s later (or at once when a player is more than 40 m from T): the dock handset left on channel 2 plays `N4_STE_RADIO` "...the panel's fine... hold on... something big in the trees—" static, a bell. Zorka enters from backstage (farthest point from players). | `N4_OBJ_PANELS` "Restore the power: read the diagram" | – |
| PANELS | – | M15. Walkies from the dock (M14). The first player within 8 m of A finds the body: `N4_GRP_020` "It's Stepanych... oh god." (`Filmable` REMAINS). | same, then `N4_OBJ_SYNC` "Switch all three panels at once" after the diagram is read | 180/360/600 s: `N4_HINT_SYNC_1` "We have to throw them together, on a count.", notebook "Each panel has a time relay: set them so they all finish together.", nudge: the dock handset crackles a countdown hint. |
| POWER_ON | `LineSync` success | Floodlights, `LitArea`, `LightFearZone`, PC, radio, CCTV on. Zorka inside 26 m flees to 40 m. `N4_BARK_POWER` "The lights! Back to the tower!" `cp4_2` when a player is within 20 m of T. | `N4_OBJ_RETURN` | – |
| MILITARY | a living player uses the base radio (emergency channel) | `N4_KOR_001` "Kordon, duty officer. Identify yourself." ... `N4_KOR_002` "A cow. ... If you have footage, send it to our duty mail. The forestry PC has a satellite link." | `N4_OBJ_UPLOAD` "Send the recordings from the PC" | – |
| UPLOAD | camera holder holds E 2 s on the PC | Selection of up to 4 clips, 15 s each (M6). Zorka circles the light edge. | same | – |
| VERDICT | upload done | Convinced (M6.2) → `N4_KOR_010` "...Copy. Stay in the light. A helicopter at first light. Kordon out." `military_convinced = true` → scene `n4_end_signal` → `finish_game(&"SIGNAL")`. Not convinced → `N4_KOR_020` "Can't make anything out. We need a clear shot of the animal." → FILM_MORE. | – | – |
| FILM_MORE | – | Zorka's edge patrol (M17.4) keeps her filmable at 28-34 m, lit. Next UPLOAD allowed at once. | `N4_OBJ_FILM` "Film the cow clearly from the light" | 120 s: `N4_HINT_ZOOM` "Zoom in. Hold still." |
| WIPE | every player dead, any phase | Scene `n4_end_static` → `finish_game(&"STATIC")`. | – | – |

### 4.3 Monsters and death

Zorka full AI from WAIT on (Director, peak rule, escalation; checks enabled). Doom is **off** in chapter 4; death is permanent
(M16). The cow never enters the light while power is on (M17). Scares `SCARE_BRANCH_SNAP`, `SCARE_BELL_CIRCLE`,
`SCARE_WALKIE_BREATH`. Hand flares and the flare pistol work as in GDD 9.2.

### 4.4 Checkpoints (for Continue only; no team reload in chapter 4)

| id | Where | Armed | Spawn |
|---|---|---|---|
| `cp4_0` | trail head | start | (0, 0.5, 0) |
| `cp4_1` | cabin | CCTV | (0, 0.5, -262) |
| `cp4_2` | clearing | POWER_ON | (0, 0.5, -250) |

`dead_chars` is rewritten into the save file at every death (M16.3). Restore: phases before POWER_CUT restart at CCTV's end
(Stepanych inside); WAIT and PANELS restart at PANELS with the transmission already heard (panel latches as saved, relays reset); after POWER_ON restart at MILITARY (uploads not done are lost).

### 4.5 Solo and co-op

Solo: relays (M15.4); walkie receives only scripted transmissions. 2 players: one relay plus a radio count, or relays. 3-4:
one per panel; a fourth guards or reads the diagram over the radio. Permanent death: the survivors finish; the ending card
lists who lived.

### 4.6 Reuse and build

| Reuse as is | Build or change |
|---|---|
| `Graybox`, `GrayBuilder`, `Door`, `HideSpot`, `ConcealVolume`, `Climbable`, `LitArea`, `Zorka`, `MonsterDirector`, `DeathDirector` (permanent mode from WP0), `Spectator`, `NoteSheet`, `FlickeringLamp`, `StoryNarrator`, `CutscenePlayer`, `TimeOfDay.build_night`, `Inventory` flare pistol | New: `N4Rules`, `N4Story`, `N4Forest` (trees, trails, kiosks), `N4Station` (cabin, CCTV, dock, PC, radio desk), `N4Worker` (Stepanych graybox NPC), `TowerPower` (ON / CUT / RESTORED), `N4Scenes` (`n4_end_signal`, `n4_end_static`), `localization/n4.csv`, tests. Needs from WP-D: `WalkieTalkie`, `WalkieDock`, `FusePanel`, `TimeRelay`, `LineSync`, `LightFearZone`, Zorka edge patrol. From WP-B: `TapeUpload` (PC selection + progress + verdict). From WP-C: shotgun. |
