# Chapter 3 "The Hunt" — mechanics (builder B)

Status: written before the code, updated after it. Sources: `GDD.md` 8 (Ch3), 9.2, 9.5, 9.7, 9.8, 10, 11 (P5/P6), 13, 14;
`SCRIPT.md` 5 (Beats 3.1-3.5); `MOVEMENT_CONTROLS.md` 10.1. Anything marked **(D)** is my decision where the docs are silent.
Code: `levels/ch3_hunt/ch3_hunt.gd` (root), `game/ch3/*` (rules, layout, world, chase, zorka, yard, finale), tests `tests/test_ch3*.gd`.

## 1. Map (metres, level space; travel direction is -Z; the level origin is the spawn)

| Zone | Where | Length | Notes |
|---|---|---|---|
| Road (Sukhodol -> fork) | x=0, z 0 .. -468 | 468 | 6 m wide dirt road, invisible corridor walls at 35 m |
| Roadside stop | (4, -60) | | crate: spare batteries + firecrackers (1 per player), bottles, stones |
| Arman's phone (E3) | (1.4, -380) | | on the road; blood trail to (-11, -386); "trampled stalks" end |
| Phone gate + encounter line | z = -450 | | invisible fog wall until E3 is collected; the encounter fires when the lead rider crosses it |
| Fork | (0, -468) | | field track leaves to the west; lantern marks it |
| Zorka's place | (0, -500), facing south | | stands still, bell silent, 32 m past the fork |
| Field track (chase) | 13 waypoints, `Ch3Layout.TRACK` | ~750 | 6 m wide; everything further than 4.5 m from road/track is soft ground |
| Bridge + canal | canal z -1146 .. -1154 (8 m), floor y=-2.5, bridge at x=-95 | | south half of the deck has collapsed |
| Sunflower field | x -150 .. 10, z -1162 .. -1352 | 190 | tall plants (`ConcealVolume`) |
| Machinery yard | x -120 .. -20, z -1360 .. -1465 | 105 | combine, tractor, tanks, 2 toolbox spots |
| Farm fence | z = -1475 | | solid; boost wall (x=-100), cuttable panel (x=-40), small barred gate (x=-70) |
| Farm yard run | z -1475 .. -1515 | 40 | open ground, Zorka charges from the dark |
| Barn | front z=-1515 (doors, 4.4 m), x -84 .. -56, back z=-1555 | | ends the chapter |

Total playable path: road 468 + track ~750 + canal/field/yard ~330 + run 40 = about 1.6 km.

## 2. Beat list (who triggers what; host decides)

| # | Beat | Trigger | Effect |
|---|---|---|---|
| 0 | Start | level ready | `StartKit` (pistol + 3 flares). One bike per player, everyone seated automatically 1 s after the level is ready. Checkpoint `cp3_0` at the spawn. Objective `OBJ_CH3_START`. |
| 1 | Phone | a player picks up E3 | `ChapterDirector.collect_evidence(E3)`; the phone gate opens; bark `C3_BARK_ARMAN_PHONE`; objective "ride toward the lights". The phone buzzes (sound + blue pulse) until picked up. |
| 1b | Phone gate | a rider touches the fog wall at z=-450 without E3 | message `C3_MSG_PHONE_BUZZ`, objective `C3_OBJ_PHONE`. Nothing else happens until E3 is in the team's hands. |
| 1c | Blood trail | first player within 2 m of the trail end | message `C3_MSG_TRAMPLED` (once). |
| 2 | Encounter | lead rider crosses z=-450 and E3 is held | see 3.1 |
| 3 | Chase | after the encounter | see 3.2 |
| 4 | Crash | each bike crossing z=-1138 | see 3.3; stage -> CANAL; `cp3_1`; bark `C3_CRASH` (group/solo variants) |
| 5 | Canal lesson | Zorka's route | see 3.4; hint `C3_HINT_BELL`; objective `C3_OBJ_CANAL` |
| 6 | Field | first player north of z=-1162 | stage FIELD; objective `C3_OBJ_FIELD`; rustle scare once (3.5) |
| 7 | Yard | `cp3_2` at z=-1362 | objective `C3_OBJ_YARD`; combine, horn, toolboxes, P5 |
| 8 | Run | first living player north of z=-1480 | stage FINALE; Zorka is placed in the dark (4.3); objective `C3_OBJ_BARN` |
| 9 | Doors | both leaves latched | two final slams, then `complete_chapter()` (needs E3) |

### 3.1 Encounter timeline (T = lead rider crosses z=-450; rider speed 6.5 m/s)

| T (s) | Event | Players can |
|---|---|---|
| 0.0 | Far bell: 3 rings, 0.5 s apart, from Zorka's place (she is 50 m ahead, silent, in fog) | brake, look, shout |
| 2.8 | Lead rider reaches the fork (18 m after the line) | turn west onto the track |
| 1.5 | Zorka bellows and lowers her head: `WINDUP` 1.5 s, she does not move (telegraph) | |
| 3.0 | Chase starts: Zorka leaves her place towards the fork and then follows the track | ride |
| 3.0 + ~6 | she reaches the fork; the lead rider is ~25 m down the track; rubber band pulls her to the 12 m gap | |
Riding straight on instead of turning means riding at her: at 32 m she is visible in the lamps; at <3.8 m (reach) she kills the rider.
Telegraph rules kept: bell while she moves, bellow before she starts, heavy breathing in `CHASE`.

### 3.2 Chase (about 100-110 s on the track) and the rubber band (decisions **(D)**)

`ChaseRubber` data used (`Ch3Rules.make_rubber()`): `desired_gap` 12 m, `gain` 0.5 (m/s per m of error), `max_boost` 3.0, `max_ease` 4.0,
`min_speed` 2.0, `top_speed` 18.0. Plus `FLOOR_SPEED` 5.5 m/s: while chasing she never goes slower than this, so a rider
slower than 5.5 m/s is overtaken. Pursuit speed = `max(rubber.speed_for(rider_speed, gap), 5.5)`.

| Situation | Rider speed | Gap change per second | Result |
|---|---|---|---|
| Steady road/track pedalling | 6.5 | equilibrium at 12 m | she stays ~12 m behind |
| Hard pedalling | 8.0 | equilibrium 12 m | she keeps up (top 18) but cannot gain |
| Big gap (after a flare or at the start) | 6.5 | she runs 9.5 m/s: -3 | closes to 12 m |
| Slow down (pothole 0.55x for ~0.5 s) | 3.6 -> 6.5 | -1.9 m/s while slow | loses ~1 m |
| Soft ground (field, 4.0 m/s cap) | 4.0 | -1.5 m/s | 4.0 s of it is survivable: 12 -> 6 m; she kills at 3.8 m |
| Stopped | 0 | -5.5 m/s | caught in ~1.5 s from 12 m |

- She never teleports: she runs the polyline `[ZORKA_START, FORK, TRACK...]` with velocity, collision on. Gap = path progress of the rearmost living
  rider minus hers. Rearmost rider = her target; on-foot players count too (their progress, their speed).
- Obstacles (per peer, on the authority of the bike): 8 potholes (speed x0.55, once per 1.5 s), 3 fallen posts (x0.35). Visible shapes on the track; no hard collision.
- Bike top speed: 6.5 m/s, 8.0 while the sprint key is held (a stamina cost for hard pedalling is NOT in `Vehicle`: requested core change; the speed caps are applied locally by the rider's own peer in `Ch3Chase`).
- The Director's peak rule would end a >40 s chase: `Ch3Zorka.go_backstage()` ignores the call while she is scripted (spec: scripted chase is exempt).
- Zorka's hearing/sight and noise reactions are off while scripted (`HOLD`, `RUBBER`); hiding checks are off for the whole chapter (`checks_enabled = false`).
- Flare hit while chasing: she is stunned 5 s, flees 10 s; then the chase resumes where she is, at the same gap rule (big gap -> +3 m/s). The bridge crash does not wait for her.
- Hit by a vehicle: `Vehicle` stuns her 3 s at >= 6 m/s (existing); same resume rule.

Edge cases in the chase:

| Case | Rule |
|---|---|
| A rider falls behind | he becomes the target; she gains per the table; caught at <= 3.8 m (1.5 + 2.3 vehicle reach, line of sight) -> `DeathDirector.kill` |
| A rider gets off (E) | he is on foot (walks 3.74 m/s): he is the rearmost soon and she overtakes; he can re-board (E) while she is > 12 m away |
| A rider dies | his seat is freed (`Ch3Chase` frees seats of dead riders), the bike stays where it is; the chase goes on for the others. Duo: 1 death = doom (6 s) unless the survivor reaches `cp3_1` first (existing `DeathDirector`). Solo: restart at the last checkpoint. |
| A player leaves | `Vehicle` frees his seat; chase continues with the rest; if nobody is left on a bike alive, the chase ends when she reaches the bridge edge |
| Solo | exactly the same Zorka and numbers as duo (GDD 14), one bike |
| Everybody dead | restart at the last checkpoint (`cp3_0` before the crash); the level reloads, phone and bikes are back (phone stays "collected": the evidence list is part of the save) |
| Rider reaches the crash line while she is far (flare) | crash happens anyway; she walks to the edge, then the canal lesson starts when she arrives |

### 3.3 Crash (scripted end)

Per bike, when its position crosses z=-1138 (8 m before the broken edge) while moving: camera trauma 0.9, bike `hurt(max)` -> wreck, seats freed;
the former rider is moved to a landing spot in the canal (x = -97 + 1.5*i, y=-2.4, z=-1149), nobody takes damage; the wreck is placed at (x+1, -2.4, z-2) in the canal.
Players who walk across the line on foot are not moved (they can climb down the ramps). First crash sets stage CANAL. `cp3_1` (6 x 3 x 6 box on the landing) saves.
Zorka stops 4 m before the edge (z=-1142), bellows (`ALERT` 1 s) and holds 3 s.

### 3.4 Canal lesson (Zorka route, seconds after her arrival A)

| t | Zorka | Notes |
|---|---|---|
| A+0..3 | at the edge, bellow, bell silent | players get up (1.5 s), see the hide spot / reeds |
| A+3..34 | walks west on the south bank top at 1.8 m/s to the ramp at x=-150 (55 m), bell ringing | she is moving AWAY; players can leave north now |
| A+34..39 | down the ramp into the canal | |
| A+39..65 | east along the canal floor to x=-103 (47 m) | the bell comes closer |
| A+65..71 | stops 5 m from the hide spot, bell **silent** 6 s (listening) | hint "when the bell stops she is listening" |
| A+71..95 | east, up the north ramp (x=-70) | route ends, normal AI (patrol, Director) |
Her senses stay on in the route: if she sees (10 m dark cone, line of sight, sight meter 1.3 s) or hears a player (hearing x1.05) the route is cancelled and she chases (normal AI).
Hidden players (under the bridge, 2) are not targets. Crouching in the reeds hides from sight, not from hearing. Visible players in the canal are hunted.

### 3.5 Sunflower field

`ConcealVolume`: a player inside the box and crouched is invisible to `Ch3Zorka._has_line_of_sight` when more than 2.5 m away
(**(D)** inside 2.5 m she notices you: she is standing on you). Noise events are unchanged (crouch 1 m, walk 5 m, sprint 14 m, x1.05 hearing; grass x0.7 is not applied by the core).
Scare (once): 8 s after the first player is in the field, a rustle runs in a line 12 m towards the nearest player over 4 s and stops (3D sound); message `C3_MSG_RUSTLE`.

### 4. Yard, P5 and P6

#### 4.1 Machinery yard objects
| Object | Rule |
|---|---|
| Tractor horn | TAP. 60 m noise (`Kind.ENGINE`), cooldown 45 s **(D: the SCRIPT says once, the task says cooldown)**. Cooling down: message `C3_MSG_HORN_COOLDOWN`. Risky: the cow comes to the tractor. |
| Combine cab | `HideSpot`, capacity 2, no checks (Ch3). Wristwatch E4 lies on the cab step (outside the hide volume so the E ray reaches it). |
| Toolboxes | two crates (A at (-100,-1370), B at (-45,-1445)); the wire cutters lie in one of them: `Ch3Rules.toolbox_spot(seed)` |
| Flares | found rounds: `players - 1` (0/1/2/3) on the crate near the yard entrance |
| Hand flares [SHOULD] | NOT implemented (no effect code exists for the item; not placed, to avoid a dead item) |
| Bottles/stones | 8 + 8 on the ground, noise lures (existing items) |

#### 4.2 P5 fence state table (host decides; state saved in `stateful`)

| State | Cutters in hand | Action | Result |
|---|---|---|---|
| CLOSED | no | E hold on the wire panel | message "needs wire cutters", nothing changes |
| CLOSED | yes | hold E 3 s on the panel | panel removed (gap 1.2 m), state CUT; stays open (saved) |
| CLOSED | - | A: E "boost" at the marked spot, B: E "climb" on the wall within 2 s | B on top of the 2.0 m wall; (without boost the wall is too high: nothing) |
| CLOSED, B inside | - | B: E on the latch (north side only) | gate unbarred (state LATCHED); everybody can use the 1.0 m gate |
| CUT or LATCHED | - | - | fence open for everybody; P5 solved |
Solo: cutters only (the boost needs two). 2/3/4 players: either way; both can be mixed. Cutters can't be lost: if they lie
unreachable (below y=-3 or beyond the level box) for 30 s they return to their toolbox. Zorka cannot pass the gap or the gate (1.0 / 1.2 m < 1.4 m): the fence is her limit.
Wrong inputs: boosting a wall nobody climbs does nothing (2 s window); the latch from the south side is not reachable (the fence blocks the E ray).

#### 4.3 Finale (barn run) timeline (T from the run trigger)

| T (s) | Event |
|---|---|
| 0 | first living player north of z=-1480: stage FINALE; objective "run to the barn"; Zorka is put in the dark at one of 3 points (>= 30 m from every player, out of every line of sight; if none qualifies she waits up to 4 s) and hunts (state `CHASE`, normal charge: 0.8 s windup + bellow, 8.5 m/s for <= 2.5 s, 2 s recovery) |
| first charge ends OR T=10 | she breaks off: route to the slam point (-70, -1520 outside the doors), 4 m/s, bell ringing |
| arrival + 1.5 | slam 1; then one slam every 6.5 s |
| both leaves latched | slams 2 more times (thuds), 2 s later `complete_chapter()` |

A sidestep or a flare (stun 5 s) saves a rider from the charge. Her body hits the fence/wall: `RECOVER` 2 s.

#### 4.4 P6 barn doors (two leaves, each its own hold)

| Pushers on the leaf | Time to shut that leaf | Rate/s |
|---|---|---|
| 1 | 6 s | 1/6 |
| 2 or more | 3 s | 1/3 |
`PushInteractable` counts distinct holders within 3.5 m; releasing drains the ring at 3x (existing rule). A shut leaf is latched forever (the bar drops).
Slam (every 6.5 s while the leaf is not latched): its progress -0.30 (floor 0), sound, camera trauma 0.5 for people inside.

| Players | Best case (everyone useful) | Typical |
|---|---|---|
| 1 | 12 s + 1.5 s walking, slams cost ~1.2 s each | ~16 s |
| 2 | 6 s (one per leaf) or 3 + 3 (both on one leaf) | ~8 s |
| 3 | 3 s (2 on A) + 6 s alone on B in parallel = 6 s, or all three 3 + 3 | ~7 s |
| 4 | 3 s (2 per leaf in parallel) | ~5 s |
Breach **(D)**: the 5th slam after her arrival without both leaves latched kills every living player inside the barn (she tramples in), then `cp3_2` restart.
Solo needs ~16 s of the 4 s + 4 * 6.5 s = 30 s allowance: margin 14 s. Wrong order: finishing the leaves without E3 in the team's hands does not complete the chapter (message `C3_MSG_NEED_PHONE`, completes the moment E3 is held).

## 5. Resource budget (GDD 10.1)

| Resource | 1 | 2 | 3 | 4 | Where |
|---|---|---|---|---|---|
| Bikes | 1 | 2 | 3 | 4 | at the spawn, auto-seated |
| Flare pistol + flare rounds (kit) | 1 + 3 | 1 + 3 | 1 + 3 | 1 + 3 | `StartKit` |
| Flare rounds found | 0 | 1 | 2 | 3 | crate at the yard entrance |
| Spare batteries | 1 | 2 | 3 | 4 | roadside stop |
| Firecrackers | 1 | 2 | 3 | 4 | roadside stop |
| Bottles, stones | 8 + 8 | | | | stop and yard |
| Wire cutters | 1 | 1 | 1 | 1 | toolbox spot by seed |
| Horn | 1 (cooldown 45 s) | | | | tractor |

## 6. Checkpoints

| Id | Where | Stage saved | On reload |
|---|---|---|---|
| `cp3_0` | spawn | ROAD | fresh level, bikes seated |
| `cp3_1` | canal landing (-95, -2.5, -1149) | CANAL | bikes wrecked in the canal, nobody on a bike, Zorka at the edge starting the lesson route |
| `cp3_2` | yard entrance (-70, 0, -1362) | FIELD | Zorka back in AI patrol in the field (never on top of the players: start point >= 40 m away) |
Death -> the last checkpoint (existing `Main`). Not stored by `cp3_2`: fence cut/gate/doors (the player redoes about a minute).

## 7. What could break (and what the code does)

| Risk | Handling |
|---|---|
| Nobody picks up the phone | the road is closed by a fog wall; messages explain; E3 is also checked before `complete_chapter` |
| Phone dropped in an unreachable place | key-item recovery: 30 s unreachable -> back to its home |
| A rider is dead on a bike | seat freed by `Ch3Chase` |
| The Director's 40 s peak rule in the chase | `go_backstage` is ignored in scripted modes |
| Zorka stuck on geometry during the route | stuck timer (3 s, < 0.4 m) skips to the next waypoint |
| Reload mid-chase | fresh level; `cp3_0` re-seats the bikes; stage restored by `set_state` |
| Player count changes | bike count = team size at start; the rest of the numbers read the count live |
| Seed arrives after the level | toolbox spot follows the seed in `_process` until the cutters are touched |
| Players split | chase target = rearmost; finale trigger = first player over the line |
| Disconnect of the booster | the boost window is 2 s; nothing persists |

## 8. Implementation notes (as built)

- Hazards: 11 marked spots (potholes and posts) at +-2.2 m from the track centre, radius 1.2 m; a pothole takes the speed
  to 55 %, a post to 35 %, with a 1.5 s cooldown between hits.
- The slam point is (-70, 0, -1509), just outside the doors (inside the barn would put her in the push zone).
- Boost wall: the navigation mesh sees a copy 1.9 m high (the real wall is 2.0 m), so she cannot walk through it.
- Sunflowers: 16000 stalks + heads as two MultiMeshes; concealment is the `ConcealVolume` rule, not the mesh.
- Light: moon 0.9, ambient 1.0, fog density 0.012 (graybox readability; the PS1 post shader comes on top in the game).
- NOT implemented: hand flares (SHOULD), a stamina cost for hard pedalling, real sounds for the phone buzz, the horn and
  the field rustle (STUBs: a click, a low metal slam, a row of clicks).
- Tests: `test_ch3_rules` (pure rules), `test_ch3_layout`, `test_ch3_level` (what is in the level), `test_ch3_keys`
  (translation keys), `test_ch3_edges` (edge cases, checkpoints), `test_ch3_playthrough` (scripted solo run from the road
  to `complete_chapter`, at a faster clock).
