# WP0_NOTES: where WP0 differs from NEW_STORY_PLAN, and what the packages must know

> **Кратко (RU).** Фундамент и контракты готовы; здесь только отличия от плана и то, что нужно знать пакетам B-H.
> Исправлены контракты: `Vehicle.Engine` -> `EngineState` (имя `Engine` занято движком), обработчик инструментов получил
> `secondary(player, item, action)`, LMB в диспетчере это `throw_item`, а не `use_item`. Пустые csv не создают переводов,
> поэтому в каждом по одной служебной строке. Старые тесты сюжета лежат в `tests/legacy/` и не запускаются командой по умолчанию.

## Contract fixes (the plan was wrong or ambiguous against the real code)

| Plan said | Real code / fix |
|---|---|
| `Vehicle`: `enum Engine {OFF, CRANKING, RUNNING, STALLED}`, `var engine: Engine` | `Engine` is a native class (the engine singleton): GDScript refuses the name. It is **`Vehicle.EngineState`**; `var engine: EngineState`. |
| `ItemTools` handler `secondary(player, item)` | One method cannot tell R, N and the wheel apart: it is **`secondary(player, item, action: StringName)`** with `ItemTools.RELOAD`, `CAMERA_MODE`, `ZOOM_IN`, `ZOOM_OUT`. The handler base class is the inner class `ItemTools.Handler` (no new `class_name`); it also has `tool_kind()` for `register_defaults()`. |
| LMB is `use_item` (M2.1, M20) | `use_item` is read by nobody. The left button of the inventory is `throw_item`; the dispatch uses it. A held item with a handler never starts a throw charge. |
| `ItemTools.register(tool, handler)` called by each package | Packages cannot edit `Main`. `ItemTools.register_defaults()` (called by `Main._ready`) loads the provider scripts that exist: `game/evidence/camcorder_tool.gd`, `game/evidence/phone_video_tool.gd`, `game/weapons/shotgun_tool.gd`, `game/radio/walkie_tool.gd`. Each must be an `ItemTools.Handler` with a no-argument constructor and a `tool_kind()`. Tests that register fakes call `ItemTools.clear()` and afterwards `register_defaults()`. |
| Pad: `camera_mode` D-pad up | D-pad up is the phone. `camera_mode` = D-pad right, `reload` = D-pad left, `aim` = left trigger. Reload on Y-hold is not built (needs a hold detector). |
| `reload` R vs the bike bell R | The dispatch skips `reload` while the player sits on a **bike**; in a car it goes to the handler. |
| `localization/n1..n4.csv`, `tape.csv`, `vehicles.csv`, `radio.csv` "empty files with the header" | Godot's CSV importer writes **no** `.translation` for a header-only file, and the registered path then errors. Each file has **one service row** (`N1_FILE`, `TAPE_FILE`, ...). Owners add their rows and may keep or delete that row (the file must keep at least one row). |
| `StartKit` kit entries are `[file, count]` | `[file, count_or_"flag:<name>", condition_flag?]`, resolved by `Chapters.kit_for(chapter, flags)`. A flag that is **absent** takes `Chapters.KIT_DEFAULTS` (chapter picked from the list); a flag that is present (even `false` / `0`) wins. N2 must therefore write `has_shotgun` and `shells` explicitly at its end (SPEC 2.2 DONE) and N3 `police_believed` / `flares`. Kit items whose `.tres` does not exist yet are skipped with a warning (`camcorder`, `shotgun`, `shell` land with WP-B / WP-C). |
| `ending_for(flags)`, evidence removed | Done. `Chapters.EVIDENCE` / `REQUIRED_BY_CHAPTER` are gone. The evidence plumbing of `ChapterDirector` (`collect_evidence`, `evidence`, `has_evidence`) stays **inert** (`Chapters.LEGACY_EVIDENCE`) so the retired levels still compile; the new story never calls it. `Chapters.legacy_ending_for(evidence, burned)` serves the retired `Ch5Finale`. Old ending cards A/B/C stay in `ENDING_CARDS`. |
| `TapeLog` data layer | Written for real (flag `tape`, `score`, `top_uids`, `best_quality`, `add_scripted_clip`), because chapters 1, 3 and 4 need it at once. **Stills are not stored** (clip `stills` = 0, a warning if images are passed): that, `ClipScorer`, recording and the files are WP-B's. Clip format and validation: `SaveData.clean_clip` (category keys are `Filmable.Category` names). |
| Profile | `Profile.reached_chapter` reads the new key `reached_v2`, so progress in the retired five chapters unlocks nothing. `endings_found()` counts only `SIGNAL` and `STATIC` (x / 2). |
| `DifficultyTable.flares_in_game` (6/8/10/12) | Stale (old story). Not touched (WP-D's file); `ResourcePlanner.total_flares` is now 2/3/4/5 and no longer compared with it. |

## What is a real body and what only reports "not implemented"

Real (small and correct): `Filmable`, `TapeLog` (data), `TapeVerdict`, `FuelTank.add`, `VehicleBreakable.try_break` + state,
`LightFearZone.blocks/project`, `TowerPower` (ON -> CUT -> RESTORED, RPC), `TimeRelay.step`, `LineSync.panels`, `SearchSpot`,
`Notebook.set_page`, `Stamina.add`, `Player.view_yaw_offset/fov_override`, `CutsceneLibrary.register`.

`push_error` and a neutral return (a package test that calls them goes red until the owner lands): `Vehicle.set_headlights`,
`CarPursuit.shot_hit` and `begin(keep_position = true)`, `Zorka.on_shot / scripted_charge / release_script / patrol_ring`,
`WalkieNet.broadcast`, `RepairPoint` (the hold), `ShotgunTool.use_pressed` and reload.

Only declared, nothing sets them yet: `Vehicle.engine`, `can_start`, `engine_changed`, `CarPursuit.gave_up`, `Zorka.script_reached`,
`road_top_speed`, `give_up_gap`, `TapeScreen.shown/upload_done/is_busy`, `FusePanel` fields, `LineSync.success/tripped`.
`Vehicle.create(Kind.CAR)` already gives the car a `FuelTank` (child "Fuel", capacity 60, 0 litres) and a `VehicleStorage`
(child "Storage"); a bike has `fuel == null`.

## New files and shared behaviour the packages rely on

- `WorldItem.dormant` / `set_dormant(on)` (additive edit): an item shut away in a `SearchSpot`. Do not use it for anything else.
- `SearchSpot.build(parent, name, size, at, colour, item_names)`; items are `WorldItem`s of the same parent, named in `items`.
- `DeathDirector.permanent` follows `Chapters.is_permadeath(chapter)` (set by `ChapterDirector._apply_state` on every peer).
  `team_wiped` is **not** wired to `finish_game`: `N4Story` plays `n4_end_static` and then calls `finish_game(&"STATIC")`.
  `CheckpointService.record_dead_chars(dead)` patches `flags.story.dead_chars` of the save file at once; a restore calls
  `DeathDirector.apply_saved_dead()` after placing the players.
- `SaveData.VERSION` = 2; a version-1 file gives `MSG_SAVE_OLD` and the main menu hides Continue (`SaveData.is_old_version`).
  `load_save` sanitises `flags.story.tape` and `dead_chars` (bad entries dropped, wrong types removed) instead of refusing the save.
  Stills: `SaveData.still_path(uid, slot)`, `is_safe_still_path(path)`, folder `SaveData.STILLS_DIR`.
- `Chapters.TABLE` levels 8-11 are in `Main.LEVELS`; indices 0-7 are unchanged. `EscalationTracker`: escalation from chapter 3,
  weak barriers chapter 3, rams chapter 2. `MonsterDirector.SCARES_BY_CHAPTER`: 3 and 4 only (keys added to `strings.csv`).
- The four placeholder levels are plain scripts (`levels/n<k>_*/n<k>_*.gd`) with `spawn_point`, `Checkpoint0` and a `DebugCompleteZone`
  (Area3D; N4's zone calls `finish_game(SIGNAL)`). Their owners replace them whole.
- Test layout: the default command scans `tests/` only (GUT `-gdir` does not descend). The retired story's tests are in
  `tests/legacy/` and are run by hand with `-gdir=res://tests/legacy`; many of them fail by design (the table changed).
  Packages put new bots in `tests/bot/` (not scanned by the default command either: they are helpers, not tests).
- Translation keys WP0 added to `strings.csv`: `PROMPT_SEARCH`, `MSG_NOTHING_HERE`, `MSG_SAVE_OLD`, `MSG_DEBUG_ZONE`, `ACT_AIM`,
  `ACT_RELOAD`, `ACT_CAMERA_MODE`, six `SCARE_*`; to `flow.csv`: `N<k>_TITLE`, `N<k>_SUB`, the four first objectives, `END_SIGNAL_1-3`,
  `END_STATIC_1-3`, `END_TO_BE_CONTINUED`, `END_STAT_SURVIVORS/CLIPS/BEST_CLIP`, `MENU_ENDINGS`. The ending texts are a first draft for the developer to rewrite.

## Not done / for the next packages

- The camcorder, shotgun and shell `.tres` files (WP-B, WP-C) do not exist; `ItemData.Tool` has the values.
- `Zorka` and `LightFearZone` are not connected (WP-D). `Chapters.KIT_DEFAULTS` for chapter 4 gives 2 shells and no flare pistol.
- Nothing was tried with real peers (two-process probes belong to WP-D and WP-I).

## Found while testing

- `ChapterDirector.set_flag` compared `old == new` and raised a script error when a flag changed type (text -> array); fixed (compares only equal types). `Chapters.ending_for` no longer calls `bool()` on a loaded flag of the wrong type.
- Tests share the real `user://` of the game. Any test that ends a game must set `ChapterDirector.profile_path` to a temp file, or `STATIC=true` lands in the developer's real profile (`test_cutscene_story` did; fixed).
- Lint: the "new" `input_action` errors in `inventory.gd` are the same runtime-registered `throw_item` / `slot_previous` false positives as before (two more call sites); nothing new in reality.
- `tools/capture/shot.tscn` is the screenshot helper (`-- card|summary|chapters OUT.png`), not shipped.
- `tests/legacy/` holds the retired story's tests that depend on the old table (ch1/2/3/4/5 level and playthrough tests, story bot, old chapters/story_flow/flow_hygiene/resource_planner). Run by hand: `-gdir=res://tests/legacy`.
