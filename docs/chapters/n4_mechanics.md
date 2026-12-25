# N4 mechanics: Chapter 4 "The Forest" (WP-H)

> **Кратко (RU).** Глава 4 собрана как грейбокс: лес (~3 600 стволов, тропа 260 м), вышка лесника (рация, ПК, камера наблюдения,
> кофе, шкафчик с ракетницей), Степаныч, отключение света, три щитка в лесу, перманентная смерть, свет вышки как безопасная
> зона и звонок военным «Кордон» с отправкой видео. Сюжетная машина `N4Story` работает по контрактам WP-B и WP-D: щитки,
> рации и загрузка видео сами собраны не здесь. Ниже: фазы, числа, сохранения, что нужно от других пакетов, что не проверено.

Sources: `docs/story/NEW_STORY_SPEC.md` section 4, `NEW_MECHANICS.md` M6, M14-M17, M19. Numbers marked [D] are my decisions.

## Files

| File | What |
|---|---|
| `levels/n4_forest/n4_forest.gd` (+ `.tscn`) | level root, builds everything on every peer in `_ready()`, bakes the navigation on the host |
| `game/story/n4/n4_rules.gd` | map numbers, tree scatter, the solo relay plan, pure rules |
| `game/story/n4/n4_forest.gd` | ground, trunks (2 MultiMeshes, one body with the colliders), trail, spokes, kiosks + panels, high seats, hiding places, markers, nav mesh |
| `game/story/n4/n4_station.gd` | cabin, radio room, kitchen, outhouse, lookout, floodlights, `TowerPower`, `LitArea`, `LightFearZone`, CCTV (a real second camera into a SubViewport) |
| `game/story/n4/n4_worker.gd` | Stepanych (graybox figure, torch, lying body) |
| `game/story/n4/n4_story.gd` | the host beat machine (`N4Story`) |
| `game/story/n4/n4_scenes.gd` | `n4_end_signal`, `n4_end_static` |
| `localization/n4.csv` | EN + RU text |
| `tests/test_n4_level.gd`, `test_n4_story.gd`, `test_n4_rules.gd`, `tests/bot/n4_harness.gd`, `tests/bot/bot_n4.gd` | tests |

## Weather

A night under clouds after the rain: no rain, wet ground, a light mist (`AfterRain`). In the last scene of those who lived
(`n4_end_signal`) day breaks on every peer: `is_morning` of the level, `SkyRig.change_to(DAWN)`.

## Phases (host)

| Phase | Enters when | Does |
|---|---|---|
| TRAIL | start | objective `N4_OBJ_TRAIL`; cow parked (hidden, physics off, Director `scripted`); far bell at 30 s |
| ARRIVE | a living player within 30 m of the tower | objective `N4_OBJ_TOWER` |
| CCTV | first player inside the cabin | `cp4_1` armed. +12 s motor whirr and the monitor view pans, +16 s black silhouette on the monitor (layer 21: only the CCTV camera draws it), +19 s door opens inward, Stepanych enters, `N4_STE_001`; +22 s group line, then WORKER |
| WORKER | CCTV end | `N4_GRP_002`, `N4_STE_003`, `N4_STE_004`; objective `N4_OBJ_RADIO`; coffee (hold 2 s, +30 stamina once per character) |
| RADIO_TRY | a living player uses the base radio, or 60 s | static, `N4_STE_005` |
| POWER_CUT | 20 s later | `TowerPower.cut()`: lamps, zone, PC, monitor, radio die; `N4_STE_010`; he walks out along spoke A at 1.8 m/s and never returns |
| WAIT | 3 s later | until 50 s after the cut, or a player further than 40 m from the tower |
| PANELS | WAIT ends | broadcast `N4_STE_RADIO` on channel 2; he disappears, the body appears at A + (2.8, 0, 2.0) with a torch; the cow wakes at the backstage corner farthest from the players; diagram read turns the objective to `N4_OBJ_SYNC`; hints at 180 / 360 / 600 s (line / notebook / notebook + walkie countdown); body found within 8 m or by E |
| POWER_ON | `LineSync.success` | `TowerPower.restore()` (never fails again), zone active, `N4_BARK_POWER`, objective `N4_OBJ_RETURN`, `cp4_2` armed (box 40 x 40 m at the tower) |
| MILITARY | a living player uses the base radio while the power is on | `N4_KOR_001`, player line, `N4_KOR_002`; then the PC accepts the upload, objective `N4_OBJ_UPLOAD`; the cow gets `patrol_ring(T, 31)` |
| UPLOAD | the PC reports `is_busy()` | (the selection and the 15 s per clip belong to WP-B) |
| VERDICT | `TapeScreen.upload_done(uids, convinced)` | convinced: `N4_KOR_010`, flag `military_convinced`, 5 s, scene `n4_end_signal`, `finish_game(SIGNAL)`. Not convinced: `N4_KOR_020`, FILM_MORE |
| FILM_MORE | not convinced | objective `N4_OBJ_FILM`, `N4_HINT_ZOOM` at 120 s, the next upload is open at once |
| WIPE | `DeathDirector.team_wiped` | 2.5 s, scene `n4_end_static`, `finish_game(STATIC)` |

Doom is off (permanent death); a checkpoint revives nobody; `dead_chars` is written by `DeathDirector` (WP0).

## Checkpoints and restore (Continue only)

`cp4_0` trail head (always), `cp4_1` cabin (gated, armed at CCTV), `cp4_2` clearing (gated, armed at POWER_ON). The story is a
stateful node: it saves the phase, the coffee drinkers, found body, diagram, heard transmission, the cow's position. A restore:
TRAIL / ARRIVE restart at TRAIL; CCTV..RADIO_TRY at WORKER (worker inside, cabin checkpoint armed); POWER_CUT..PANELS at PANELS (power cut,
transmission not repeated, body placed, cow in); POWER_ON and later at POWER_ON (power restored). Panels' relays reset (WP-D).
The cow is not saved by the checkpoint itself (`saves_in_checkpoint = false`), the story puts her back.

## Resources (ResourcePlanner, chapter 4)

Locker: flare pistol + 2 / 3 / 4 / 5 flares for 1 / 2 / 3 / 4 players; batteries 1 per player; bottles 2; firecrackers 1 per
player; hand flares 2. Counts use `Net.registry.entries.size()` (1 offline), the same on every peer.

## Hiding and the cow

6 fallen trunks (`HideSpot`, 1 person), 8 thickets (`ConcealVolume` 10 x 10, crouch), 3 high seats (3 m, climbable steps; the
cow's `MAX_HEIGHT_GAP` stops her gore), the kiosks (1 m door, the navigation mesh keeps her out), the cabin (1 m door).
Patrol points: 14 in a ring of 60-150 m around the tower plus 3 around every panel; backstage points: 4 forest corners.

## Solo walk plan (M15.4), tested with the map's distances

Relay on the first panel = walk time to the others + dial seconds + 10 s margin, rounded up to 5 s (<= 240); on the next panels the remaining time.
At walking speed 3.74 m/s with a 1.4 x forest detour the plan is feasible (`N4Rules.solo_plan`).

## Systems used (real, from WP-B/C/D; nothing of them is faked any more)

- `FusePanel` x3, `LineSync` (window 2.0 s, reset 10 s; `line_sync.power = station.power`, so the line itself restores the tower),
  `TowerPower` (`add_zone(zone)` makes the light-fear zone follow the power), `LightFearZone`, `LitArea`.
- `WalkieDock` (spare handset on channel 2) and `WalkieNet.broadcast` for the last words and the countdown hint.
- `Zorka.patrol_ring(tower, 31)` at MILITARY; the cow is drawn to an arc by `LineSync` itself.
- `TapeScreen` UPLOAD_PC with `power_check = station.is_powered`; verdict by `TapeVerdict` (300 total or one 75). The story only keeps
  the PC shut (`process_mode`) until the call is made. Start kit: camcorder data from WP-B/C.

Tests drive the real objects: `N4Harness.throw(i)` calls `FusePanel.throw_on()`, `N4Harness.upload(clips)` puts scripted clips
on the `TapeLog` and starts a real upload with a camcorder in the hands. `story.transmitted` / `story.rings` are only records.

## What could break

The PC is gated by `process_mode` (disabled until the call is done and while the power is cut): if WP-B's screen needs `_process`
for its own state it will wake up at MILITARY. Walking the real hold on a switch/dial (UI) is not driven by the tests (`throw_on` is). Navigation: the map syncs on a thread; the first path query after the load needs real
time (about 1-2 s). 3,600 trunk colliders: bake ~1 s on the host.
