# Chapter 1 "The Disappearance" - mechanics (graybox build)

Sources: `GDD.md` 8 (Ch1), 9, 10.1, 11 (P1), 13, 14; `SCRIPT.md` 3, 8 (D1-1), 10; `MOVEMENT_CONTROLS.md` 10.1.
Code: `levels/ch1_steppe/ch1_steppe.gd` (world), `game/ch1/ch1_story.gd` (host beat machine), `game/ch1/ch1_rules.gd`
(pure rules). Mark **[D]** = my decision where the docs are silent. All times are seconds on the host clock.

## 1. Scale and speeds (the map is built from these numbers)

| Quantity | Value | Source |
|---|---|---|
| Bike top speed in code | 14.0 m/s (`Vehicle.max_speed`), accel 8 m/s^2 | `vehicle.gd` (MOVEMENT_CONTROLS says 6.5; the code wins, see report) |
| Arman's scripted speed | 8.0 m/s **[D]** | slower than top speed, so players can keep up and overtake |
| Ride 1 target | 180 s (GDD "~3 min") | GDD 8 |
| Road 1 length | 1434 m (`Ch1Rules.ROAD_1`) = 179 s at 8 m/s | built from the polyline |
| Riverside start | about 430 m of bike path (`RiversideKit.ROUTE`) = 54 s at 8 m/s, then road 1: the whole first ride is 1864 m, about 233 s (3.9 min) **[D]** | the artist's stretch `env_riverside_seg01` (docs/ASSETS_riverside.md), turned so the bike path ends at the world origin where road 1 begins; it replaced the empty field at the start |
| Ride 2 target | 120 s (GDD "~2 min") at a cruise of 10 m/s **[D]** | GDD 8 |
| Road 2 length | 1200 m = 120 s at 10 m/s, 86 s flat out at 14 m/s | |
| Fiction vs map | the fiction says 15 km; the map is compressed (1.4 km) **[D]** | graybox |

Layout (x east, z south, metres; road 1 runs to -z): the riverside stretch fills z = 0..520 (spawn under the bridge at (-23, 0.1, 423), the bike path climbs a 2 m hill and reaches (0, 0, 0)); old spawn (0, 0.5, 0) is now the join; camp C = (0, 0, -1440); windbreak (tree line)
along z = -1468 from x = -48 to 48 with gaps at x [-12,-8] and [20,24]; dry pond (32, -1445); well (14, -1425);
kurgan centre (-180, -1360), 197 m from the camp, 9 m high, 13 degree slope, top zone radius 7; far ridge (-300, 10, -1500);
road 2 from (6, -1440) to (1206, -1440); Sukhodol lights and the police post from x = 1150; end zone x >= 1190.

## 2. Beat table (host)

`Ch1Story` has one phase at a time; `get_state()` stores the phase and counters (section 6).

| # | Phase | Trigger (enter) | What happens | Exit |
|---|---|---|---|---|
| 1.1 | RIDE | level ready | HUD hints at t=1 ("E: get on the bike") and t=7 ("W: pedal"). Arman rides `ROAD_1`. Lines by distance he has covered: `ARM_001` 0 m, `ARM_002` 150 m, `ARM_003` 420 m (only if Danil is present), `ARM_004` 780 m, `ARM_005` 1100 m (+ bark AGREE 3 s later). Solo/group text variants (`_S`/`_G`). Sunset to night over 200 s (cosmetic). | Arman reaches the end of `ROAD_1` |
| 1.2a | ARRIVE | Arman at the end | He parks, walks to the blanket (4 s). `ARM_010` when a player is within 30 m of the camp or 15 s after arrival (whichever first). Objective `C1_OBJ_BRANCHES`. 3 branches appear (section 3). | `ARM_010` said |
| 1.2b | FIREWOOD | `ARM_010` | Branches are carried to the fire pit. First branch placed: `ARM_011`. Third: `ARM_012` and objective `C1_OBJ_FIRE`. | 3 branches in the pit |
| 1.2c | FIRE | 3 branches placed | E on the pit with the matches (from Arman's backpack, a world item) lights it. `ARM_013`. | fire lit |
| 1.3 | CALM | fire lit | 20 s of campfire (Arman idles by the fire). | 20 s |
| 1.3 | WATCH | CALM over | T=0: `ARM_015`, Arman walks into the tree line gap at 3.4 m/s, out of sight at T=12, his flashlight appears lit in the grass. T=10 first meteor (before he is gone) + bark METEOR; meteors at T=10,16,23,29,36,41,48,54. T=60 `ARM_016`; T=66 `ARM_017`; T=72 one bell ring (3D, at the find spot) and 5 s of silence. A player entering the tree-line zone before T=60 jumps the clock to T=60. | T=72 reached |
| 1.4 | WAIT_SEARCH | bell | 45 s of meteors (T=72..117). A player in the tree-line zone ends the wait at once. | 45 s or zone entry |
| 1.4 | SEARCH | wait over | `GRP_020` (any player, solo variant). Objective `C1_OBJ_FIND`. Props (flashlight, cap, sneakers) are inspected with E: bark FIND_ARMAN_ITEM on the first; sneakers: `021` (Danil, else Alina, else Timur/Kira); solo: `SOLO_022` 3 s later. | sneakers AND flashlight inspected, or 120 s |
| 1.5 | CALL | search over | Objective `C1_OBJ_CALL`. Phone (Q): "No network" everywhere. First Q here, or 45 s into the phase: hint `C1_HINT_HIGHER`. On the kurgan top (zone radius 7), Q: "1 bar" 1.2 s, "Dialling 02", 2 s of static, "Call failed" + bark NO_SIGNAL. | call failed (or fallback 420 s) |
| 1.5 | SILHOUETTE | call failed | +3 s: a black cow stands on the far ridge for 4 s, or until a switched-on flashlight points within 8 degrees of it. `GRP_030` (nearest player) when it appears; bell far away when it is gone; `GRP_031` / `SOLO_031` 3 s later. Objective `C1_OBJ_RIDE`. | `031` said |
| 1.6 | RIDE_OUT | `031` said | Arman's bike lies by the camp. Halfway on road 2 (x >= 600) the first rider hears a cowbell 10 m to their left, moving with them for 6 s. | a player in the end zone |
| end | DONE | player enters x >= 1190 | countdown 12 s, or at once when every player is in the zone. Then `ChapterDirector.complete_chapter()`. | - |

The optional well scare and E1 are independent of the phase (section 3).

## 3. Puzzle and optional tables

### P1 campfire (tutorial)

| Item | State | Rule |
|---|---|---|
| Branch (x3) | `IN_WORLD`/`HELD`/`CONSUMED` (WorldItem) | exactly 3 branches exist, on the 3 spots chosen by the seed out of the 6 listed in `Ch1Rules.BRANCH_SPOTS`; `Ch1Rules.branch_spots(seed)` picks 3 different ones |
| Matches (x1) | WorldItem next to the backpack | consumed when the fire is lit |
| Campfire | `branches` 0..3, `lit` | E with a branch in hands/pockets: `branches+1`, branch consumed. Fire needs `branches == 3`; E with matches lights it. E with nothing: message "branch needed" / "matches needed". Wrong item (anything else): ignored, message. Lit fire cannot be put out |

Solo: collect all 3 (spots are all within 45 m of the fire). Co-op: split up; the pit is a shared counter. Hints (HintDirector,
group `puzzles`, id `c1_fire`): 3 min "the fire needs dry branches", 6 min "branches lie around the camp", 10 min
"carry 3 branches to the pit, then use the matches by the backpack". The 6 spot positions are in `Ch1Rules`.

### Optional

* **Well**: within 6 m of the well, once: `ARM_014`. E on the well rim "Look down": heavy wet breathing from far below (cow breath, pitch 0.5, 3D at the
  shaft), 8 s cooldown. **E1 whistle** lies on the rim; picking it up counts as evidence (existing item data).
* **Trip plan D1-1** (`NoteSheet`) next to the backpack.

### Phone service

Local per peer: action `phone` (Q). Host validates the zone. Outside the kurgan top: message "No network". Inside, in phase CALL or later, the
call sequence runs once for the team; before CALL "No network" only.

## 4. Solo and 2/3/4 players

| Item | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Arman line variants | `_S` | `_G` | `_G` | `_G` |
| `ARM_003` (Danil joke) | never (needs Danil) | if Danil | if Danil | if Danil |
| `GRP_020/030/031` | solo variant, the player | `{ANY}`/`{NEAREST}` within 15 m else any | same | same |
| `SOLO_022`, `SOLO_031` | yes | no | no | no |
| Extra solo barks (ALONE) | yes (x1.5 scare rule, GDD 14) | no | no | no |
| Bikes | 4 exist, 1 used | 4 | 4 | 4 |
| Branches | collect 3 alone | 3 shared | 3 shared | 3 shared |
| End countdown | immediate | all or 12 s | all or 12 s | all or 12 s |

Team size = `maxi(Net.registry.entries.size(), players in group, 1)`.

## 5. Failure and edge cases

| Case | Behaviour |
|---|---|
| A player never gets on a bike / walks | Arman slows (below), never stops: speed `lerp(8, 3, clamp((gap-40)/60, 0, 1))` with `gap` = distance from Arman to the rearmost player. A walker (3.74 m/s) catches up at 3 m/s |
| Players overtake Arman | allowed; the line triggers use Arman's own distance |
| Bike crashes (health 70, crash damage 4 per m/s) | a wrecked bike is repaired by the story after 6 s so the ride cannot be lost |
| Item falls out of the world (y < -3) | returns to its spawn point within 1 s (host check every second) |
| Branch/matches carried away, player disconnects | `Inventory.drop_all()` (Main) puts them down where he stood |
| Fire lit before the trigger order | the story reads the counters, not the order: lighting needs 3 branches anyway |
| Players miss the trees / the props | `SEARCH` ends after 120 s, the objective moves on, the props stay inspectable |
| Nobody finds the kurgan | after 420 s in CALL the story proceeds to RIDE_OUT without the call and the silhouette |
| Players ride off before RIDE_OUT | the end zone shows "We can't leave yet" and does nothing |
| Disconnect of any player incl. the host's guests | all checks use the live player group; zero players freezes the timeline |
| Chapter restart (`cp1_0`) | the level reloads; everything is back at the start |

## 6. Save, checkpoints, resources

* Checkpoint: only `cp1_0` (Area3D at the spawn, level index 4). `Ch1Story`, `CampFire`, `StoryProp`, items are `stateful`.
  `Ch1Story.get_state()` = `{phase, branches_ok, props_found, call_failed}`; `set_state` rebuilds the scene for that phase silently
  (Arman placed, fire, meteors off).
* Budget: flares 0, spare batteries 0, firecrackers 0 (GDD 10.1). Key items: 3 branches, 1 matches (1 whistle, optional).

## 7. What could break (and the guard)

1. A line triggered twice (restore/skip): each beat id is stored in `fired`; the timeline fires every step once.
2. Skip-ahead while a step is mid-way: the timeline jumps; every skipped step still fires in order (no step is lost).
3. Arman never arrives (stuck): speed floor 3 m/s, path has no obstacles; watchdog: `RIDE` ends after 330 s anyway.
4. Camp player count changes mid-chapter: variants chosen at the moment a line plays.
5. Fire lit with the third branch dropped into the pit by a disconnecting player: counter is on the host; fine.
6. Host quits: the session ends (Main), nothing persists in the level.
7. `ChapterDirector.current` null (single-level test): guarded, completion only logs.


## 9. Implementation notes (what the code does where this doc was silent)
* Ride line `ARM_001` fires only when `phase_time >= 2 s` (so a second player has time to appear and the group variant is chosen).
* `Ch1Story._enter(phase, silent)`: a restore (checkpoint) enters the phase without its entry actions. WATCH and WAIT_SEARCH are restored as CALM, SILHOUETTE as CALL, so a reloaded save never lands in the middle of the meteor show.
* The ride starts on the first tick (flag `_started`), not in `_ready`, because players may not exist yet.
* A second well line `C1_ARM_014` is optional flavour; the well prop gives the heavy-breathing cue once.
* Items that fall out of the world (y < -3) return to their remembered home (`ItemKeeper`, host, once per second); wrecked bikes are repaired after 6 s.
* Not implemented: the "crickets stop" beat (no asset), sound-cue captions, a Shift "pedal hard" hint (no such control in `vehicle.gd`). Static, chewing and ring sounds are synthesised (`SynthSounds`), a placeholder until real recordings exist.
