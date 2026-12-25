# Chapter 3 "The Village" (N3) - mechanics (graybox build, WP-G)

> **Кратко (RU).** Глава 3: ночное село Карагаш (8 дворов, гараж, магазин, мёртвый Москвич), корова охотится, нужно 6 л бензина (канистра 10 л в одном из трёх сараев по сиду или шланг + пустая канистра + слив из Москвича), заправить УАЗ, доехать до поста, показать видео (счёт клипов >= 220 = верят), нападение (27 с, игроков не трогают), бегство в лес. Код: `game/story/n3/`, уровень `levels/n3_village/`, тексты `localization/n3.csv`, тесты `tests/test_n3_*.gd`.

Sources: `docs/story/NEW_STORY_SPEC.md` section 3, `NEW_MECHANICS.md` M5.4, M8.6, M13, M18.5. **[D]** = my decision. Metres, x east, z south.

## Files

| File | Role |
|---|---|
| `levels/n3_village/n3_village.gd` | level: builds everything on every peer, nav mesh, UAZ (`Vehicle.create(CAR, true)`), officers, Zorka, story nodes |
| `game/story/n3/n3_rules.gd` (`N3Rules`) | pure numbers: map points, fuel, clocks, attack timeline, verdict, restore mapping |
| `n3_village.gd` (`N3Village`) | plots, houses, sheds, garage, Moskvich, shop (+ `ShopWindowPane`), kennels, resources, patrol/backstage points, lights, forest backdrop |
| `n3_post.gd` (`N3Post`) | the post (ch2 room table shifted to 120, -560), TV (`TapeScreen` POLICE_TV), reward items, floodlight + `LitArea`, the locked Niva, zones |
| `n3_items.gd` (`N3Items`) | item data lookup in `res://game/items/data/` (hose, empty canister, canister: work package C) |
| `n3_officer.gd` (`N3Officer`) | capsule + cap officer, `ScriptedMover` walk, talk prompt, death, stateful |
| `n3_story.gd` (`N3Story`) | host beat machine |
| `n3_attack.gd` (`N3Attack`) | host attack timeline |
| `n3_scenes.gd` (`N3Scenes`) | `n3_attack` (subtitles, no camera) and `n3_to_n4` (fade) in `CutsceneLibrary` |

## Beats (`N3Story.Phase`)

| Phase | Enters when | Does | Objective |
|---|---|---|---|
| ARRIVE | level ready | cow sent backstage 45 s; line `N3_GRP_001`; fuel objective | `N3_OBJ_FUEL` |
| VILLAGE | 45 s | bell at (120,-150), line `N3_GRP_002` | same |
| SEARCH | a fuel item (canister, hose, empty can) first picked up | hint ladder runs from VILLAGE on: 180 s spoken, 360 s notebook page (Moskvich siphon), 600 s the canister shed's door creaks | same |
| REFUEL | tank >= 6 L (any phase before) | checkpoint `cp3_1` beside the car, bark `N3_BARK_FUEL_OK` | `N3_OBJ_POST` |
| DRIVE | a player is the UAZ driver | 20 m engine noise | same |
| POST | a living player in `PostZone` | cow backstage (3600 s), Director `scripted`, `cp3_2`, TALK timeline (0/6/12/18/24 s), 90 s `N3_BEK_006`, 150 s no showing = verdict SCEPTICAL | `N3_OBJ_SHOW` |
| VERDICT | `TapeScreen.shown(uids)` or 150 s | `score = TapeLog.score(uids)`; BELIEVE if >= 220 and shown: gifts appear on the desk (flare pistol, 2 flares), flags `police_believed`, `flares`; else SCEPTICAL; once | - |
| WALK_OUT | 6 s after the verdict | `N3_BEK_030`, officers walk to the Niva at 1.4 m/s, `cp3_3`; attack when all living are within 12 m of the Niva or after 30 s | `N3_OBJ_FOLLOW` |
| ATTACK | trigger | `N3Attack` 27 s, officers placed at the Niva, players ignored | `N3_OBJ_RUN` |
| RUN | t27 | cow released (normal AI), Director on | same |
| DONE | all living in `TrailheadZone`, or 12 s after the first | flag `police_believed`; `n3_to_n4` fade; `complete_chapter(3)` | - |

## Weather

A quiet rain under the clouds of the farm's storm (`Storm.begin(_, 0.45)` over `SkyRig` NIGHT_CLOUDS), pale and rare flashes. Within
130 m of the post it stops in 14 s, for each player by where they are; the ground stays wet, a light mist lies (`AfterRain`).

## Fuel (M13.4, M13.5)

- The UAZ is `Vehicle.create(Vehicle.Kind.CAR, true)`: ignition, engine states, burn per metre, stall. The tank starts at 0 L; a dry crank fails with `VEH_MSG_NO_FUEL`, 6 L start (the crank is the vehicle's own hold on E).
- Route A: full canister (`FuelCan` 10 L, in shed W2 / E3 / W4 by seed). Hold E at the vehicle's own `FillerPad` with it in the hands: `VehicleRules.pour_seconds(litres)`. All or nothing; the can stays the same item at 0 L. A full tank keeps the petrol in the can.
- Route B: hose + empty canister (garage bench, plot E2) in the slots; hold E 10 s at the Moskvich `SiphonPoint`: the empty can is used up, a 6 L `SiphonedCanister` appears; once. Pour it: exactly 6.0 L = enough.
- Litres are saved by C (`FuelTank` inside the vehicle state, `FuelCan` per item); the story saves none.

## The attack (SPEC 3.2, M8.6)

Timeline (host seconds): 0 bell far, 2 `N3_SAD_040` + bellow, 3 charge at the UAZ (only if it stands within 60 m of the post; otherwise at the Niva), 3.8 UAZ wrecked, 5 / 5.3 / 5.6 Sadykov shoots (bang, 40 m noise), 6 charge the Niva, 6.6 Niva wrecked, 7 charge Sadykov, 8 Sadykov dies, 9 `N3_BEK_042` "RUN!", 11 / 11.5 Bekov shoots, 12 charge Bekov, 13 Bekov dies, 15 cow stands over the bodies, 27 release.
Safety: `Zorka.scripted_charge(point, speed, true)` parks her AI and shoves a player in her way aside, never kills, until `release_script()` at t27; the Director is `scripted`. Before each blow the host snaps her next to the victim if the path did not get her there ([D]: the beats must happen whatever the navigation does). Lines go through the `n3_attack` cutscene, or the narrator when scenes are off. `Filmable`: `ZORKA_ATTACK` live during the attack (action_until = now + 27), `WRECK` on both cars after the hit, `REMAINS` on each dead officer, `ZORKA` live otherwise.
She is driven only through WP-D's `scripted_charge` / `release_script`; the 12 s speed 8.5 m/s charges are straight lines.

## Monsters

Full `Zorka` AI (`checks_enabled`), Director dispatch, weak back fences (`WeakBarrier` 8 m board wall in every plot). Patrol points: street every 40 m + every yard; backstage points: fields 130 m east and west. Hiding: wardrobe (LOCKER) and bed (UNDER_BED) per house, hay (HAY, 2) per shed, cellar hatch (LOCKER, 2) in W1 and E4, outhouse (LOCKER) per plot. Nav: baked at 0.5 m cells, radius 0.7 (1 m doors keep her out, the 2.5 m garage door lets her in).

## Resources (M18.5, team of n)

8 bottles (one per house drawer, `SearchSpot`), n batteries (shop counter, `SearchSpot`), n firecrackers and 1 hand flare in sheds. Shop: locked door; a window pane (tap with something in hands, 20 m noise) opens the way in.

## Checkpoints and saves

`cp3_0` start; `cp3_1` tank >= 6 L (beside the car); `cp3_2` POST; `cp3_3` WALK_OUT. Stateful: `Story` (`phase, verdict, shown, score`), officers (alive, position), siphon, shop window, vehicles. Restore: ARRIVE restarts (cow away again), REFUEL/DRIVE keep the phase (litres come back with the vehicle), POST/SHOW/VERDICT replay the talk, WALK_OUT/ATTACK/RUN replay the walk-out only (the verdict and the gifts stay). Level is rebuilt on reload, so the wrecks are gone.

## Solo and co-op

Solo: either fuel route works alone (full canister at x0.7 speed). Co-op: split up to search three sheds; one siphons while another watches; two can carry the can. Verdict and the attack are the same for any team size.

## What could break

Cow stuck on fences (nav not verified in a long run); the real `scripted_charge` run over fences and the 27 s attack on two peers are not verified; the Niva is locked with `MSG_LOCKED`.
