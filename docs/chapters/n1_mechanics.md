# Chapter 1 "The Station": mechanics as built (WP-E)

> **Кратко (RU).** Глава 1 собрана как грейбокс: поездка по набережной и дороге, АЗС с магазином и туалетом, Арман и дерево,
> похищение, камера и запись (клип №1), корова и погоня по дороге и кукурузе, конец у фермы. Сюжетом управляет хост (`N1Story`);
> числа и чистые правила в `N1Rules`; корова `N1Zorka` (настоящая `Zorka` с отключённым мозгом) и её погоня `N1Chase`.
> Ниже: фазы с триггерами и числами, сохранение, что нужно от пакетов B/C, что не проверено.

Source: `docs/story/NEW_STORY_SPEC.md` section 1, `NEW_MECHANICS.md` M1, M7, M8, M9. Coordinates: x east, z south (the road runs to -z).

## Files

| File | Role |
|---|---|
| `levels/n1_station/n1_station.gd` | builds the world on every peer, sky, corn fog, sets `MonsterDirector.scripted` |
| `game/story/n1/n1_rules.gd` (`N1Rules`) | numbers, surfaces, abduction rule, rubber table, reach, restore phases |
| `n1_story.gd` (`N1Story`) | host beat machine, save state |
| `n1_chase.gd` (`N1Chase`), `n1_zorka.gd` (`N1Zorka`) | the cow: approach, pursuit, kill, edge stop |
| `n1_outhouse.gd`, `n1_shop.gd`, `n1_world.gd`, `n1_corn.gd` | geometry and interactables |
| `n1_scenes.gd` (`N1Scenes`) | `n1_opening`, `n1_last_recording`, `n1_to_n2` through `CutsceneLibrary.register` |
| `localization/n1.csv` | EN + RU |
| `tests/test_n1_*.gd`, `tests/bot/bot_n1.gd`, `tests/bot/n1_capture.*` | tests, bot, screenshot helper |

## Beat machine (host)

`OPENING -> RIDE -> STATION -> TOILET -> SCARED -> CHECK -> TREE -> SCREAM -> FIND -> TAPE -> COW -> CHASE_ROAD -> CHASE_CORN -> EDGE -> DONE`.

| Phase | Enters / leaves | Numbers |
|---|---|---|
| RIDE | scene over; Arman reaches the forecourt | 8 m/s, slows for the rearmost rider (`Ch1Rules.arman_speed`), watchdog 330 s, lines at 0/150/420/780 m, 003 only with Danil |
| STATION | Arman dismounts; `cp1_1` armed; unoccupied bikes parked in the rack | walks 2.5 m/s to the outhouse |
| TOILET | Arman inside, door "Occupied" | 20 s; knock line once per 8 s |
| SCARED | Arman out, runs to (60,-938) at 3.4 m/s | nudge at 45 s, fallback at 120 s: door opens by script and the crow flies for the nearest player |
| CHECK | a player opened the door by hand: crow (once per run) | line `N1_GRP_013` after 4 s |
| TREE | Arman walks to the tree (101,-988) | rule below |
| SCREAM | abduction | scream 1.5 s, snarl, thud, 3 drag sounds, 5 s; then jacket, blood trail, camcorder appear |
| FIND | camcorder picked up -> TAPE | beep every 3 s, hint at 60 s |
| TAPE | recording scene (22.4 s), auto after 8 s | clip `ARMAN_TAPE` quality 35 into `TapeLog`; bikes parked; `cp1_2` saved on COW entry |
| COW | tearing + bell at C0 (30,-770) after 3 s | stand 4 s, walk 6 s at 1.8, then trot 4.0 toward the nearest player |
| CHASE_ROAD | cow within 50 m, or a rider above 2 m/s | 1 s wind-up, then rubber chase |
| CHASE_CORN | first living player inside the field | corn numbers |
| EDGE | first living player at x >= 372 | cow bellows, backs off 10 m, hides unseen after 6 s |
| DONE | all living in the farm zone, or 12 s after the first | `n1_to_n2` then `complete_chapter(1)` |

**Abduction rule** (`N1Rules.abduction_step`): at the spot for 20 s and nearest living player farther than 15 m -> fire; a player closer -> "hover" (line 015 every 15 s); at 90 s total he walks 25 m on to (125,-995) (line 016) and the rule restarts there; at 150 s total it fires regardless.

**Rubber table**: road gap 16, gain 0.5, boost 3, ease 4, floor 6, top 16; corn gap 12, gain 0.5, boost 2.5, ease 4, floor 4.5, top 12. Target = the nearest hunted living player (the rearmost one). Kill: 3.8 m from a rider, 1.5 m from a foot player. Players inside the shop are not hunted: she paces 20 m from the door and bellows every 20 s (hint at 60 s).

**Corn**: 40,000 clump MultiMesh in 50 m chunks, visibility range 90 m, no stalk collision, one `ConcealVolume` (hiding in the corn does not save you from the scripted cow), fog x1.5 for the local player inside. Surfaces through `Vehicle.surface_probe = N1Rules.surface_at`: `road`, `grass`, `ruts`, `corn`.

## Way through the map

The creek (x -400..34, z -1336..-1330, 3 m deep) cuts the road; the barrier stands at (30,-1288). North and south fences and the farm fence make the corn the only way (the steppe is otherwise open). A player who falls into the creek is put back at (30,0.5,-1280).

## Save and restore

`N1Story.get_state` = phase, move-on flag, talk count. Restart points (`restore_phase`): RIDE -> RIDE; STATION..TREE -> STATION end (Arman by the outhouse, crow reset); SCREAM/FIND -> FIND (props in place); TAPE -> TAPE with the scene replayed; COW and later -> COW with the cow at C0. `cp1_2` is saved after the phase is already COW so a reload does not replay the recording. Stateful: story, outhouse, shop search spots, doors, props, bikes, items.

## Resources (M18.5)

Shop: batteries 1 per player, 2 + 1 bottles, matches, 1 hand flare, map note in the drawer; Moskvich trunk 1 bottle (4 bottles in all).

## Needs from other packages

- WP-B: `res://game/items/data/camcorder.tres` (until then a STUB item with `Tool.CAMCORDER` and a box model is used), `TapeLog.add_scripted_clip` (used, stills passed empty), the handler for RMB playback. The holder's "RMB: play the last recording" prompt is not wired: the recording starts by itself after 8 s (`N1Story.play_recording_now()` starts it at once if WP-B offers a trigger).
- WP-C: bike caps by surface (`ruts` 9, `corn` 3.5 with steering x0.6, `grass` 8) in `Vehicle.surface_speed_cap`; the level already feeds the surfaces.
- WP-D: none (the chapter's cow is its own `Zorka` subclass).

## Known limits

- The pursuer steers straight at the target in the corn (open ground), no navigation mesh: the field has no obstacles for her.
- Sounds are existing library sounds (scream = `hurt` pitched, crow = `monster_snarl` pitched): nobody has heard them.
- Not tried with real peers.
