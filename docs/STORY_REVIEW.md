# CowHorror: story integration review (chapters 1-5)

Date: 2026-12-13. Reviewer: independent QA, read-only. Working tree as found on branch `stage-3-steam` (all chapter code is still uncommitted).
Method: code reading only. **No Godot process was started and no test was run** (a full suite run was in progress). Every finding below was checked by reading the cited lines. Line numbers are for the files as they are today.
Read: `docs/CHAPTERS_SPEC.md`, `docs/MECHANICS_AUDIT.md`, GDD 8/10.1/11/13/14/15, `game/flow/*`, `core/main.gd`, `core/level_loader.gd`, `game/checkpoints/*`, the four levels, `game/ch1..ch5`, the monster scripts.

Verdict: **PASS with remarks, on paper only.** Menu -> ch1 -> ... -> ch5 -> endings A/B/C is structurally reachable (see section 3 and 4). No hard blocker found. Four majors will make the real farm behave differently from what the per-chapter tests show, and must be fixed before human playtests.

Counts: **0 blocker, 6 major (SR-01..SR-06), 10 minor (SR-07..SR-16).**

---

## MAJOR

### SR-01 `Ch5World.monsters_of()` never finds Zorka in the real farm: the cow part of chapter 5 is dead
- `game/ch5/ch5_world.gd:91`: `elif node is Zorka and node.get_script() == Zorka:`. The farm's cow is `FarmZorka` (`game/ch4/farm_monsters.gd:34`, `farm_zorka.gd`), whose script is not `Zorka`, so `found["cow"]` stays `null`. The farmer is found (`node is Farmer`).
- Effect in the real farm: `_send_wave` (`ch5_controller.gd:313-315`) treats a missing cow as "sent" and counts the wave, so every cow wave of the hold-out (P13) is skipped; `_zorka_stares` (267-277) does nothing; `Ch5Ashes.enrage_zorka` (`ch5_ashes.gd:157-160`) does nothing; `_start_chase` (350-352) sends only the farmer backstage, the real cow keeps patrolling the yard while the chase starts. Hold-out becomes "hum noise + farmer waves only".
- Why tests are green: `tests/test_ch5_playthrough.gd:141-144` builds plain `Zorka.new()` / `Farmer.new()` and runs on `game/ch5/ch5_test_farm.tscn`, never on `levels/farm/farm.tscn`. `tests/test_ch4_playthrough.gd:324` only asserts `chapter == 5`, not that the `Ch5` node woke up.
- Fix: `elif node is Zorka and not node is Farmer:`. Add a test on the real `farm.tscn`: after `complete_chapter` the `Ch5` node exists, `stage == CHARGE`, `monsters_of()["cow"]` is the `FarmZorka`, the first wave moves her.

### SR-02 After any reload inside chapter 5 the chapter-4 exit zone ends the game (and no `complete_chapter` passes the expected chapter)
- `game/ch4/farm_scares.gd:73-87` `_check_exit`: completes when `keys` and `badge` are set and all living players stand in `YardExit` (x 26..42, z -27..-17). `_on_restored` (113-117) sets `finished = false`; a ch5 snapshot (or Continue) restores `Ch4Progress` flags with `keys` and `badge` true, and a new `FarmScares` starts with `finished = false` anyway. Then `complete_chapter()` is called with chapter == 5, and `ChapterDirector.complete_chapter` (`chapter_director.gd:93-95`) calls `finish_game()`: **a solo player walking into that yard patch after any death or Continue in chapter 5 gets an ending and skips the escape.** With 2-4 players it needs everybody inside at once, so rarer, same bug.
- Repro: finish ch4, die once in ch5 (or Continue from `cp5_x`), walk to (34, 0, -22).
- Contract miss: all four chapter ends call `complete_chapter()` with no argument: `game/ch1/ch1_story.gd:481`, `game/ch2/ch2_story.gd:377`, `game/ch3/ch3_finale.gd:168`, `game/ch4/farm_scares.gd:86`. The director already supports `complete_chapter(expected_chapter)` (`chapter_director.gd:84-89`). Only the 2.5 s cooldown and per-script one-shot flags protect them.
- Fix: pass 1, 2, 3, 4 respectively; in `farm_scares._check_exit` also `return` unless `ChapterDirector.current.chapter == 4`. Test: restore a ch5 snapshot, teleport a player to the exit zone, assert no ending.

### SR-03 Chapter 3 bike chase ignores client riders (host reads client-only state)
- `game/ch3/ch3_zorka.gd:311-313` `_speed_of`: `var ride: Vehicle = player.vehicle`. `Player.vehicle` is set only on the owner's peer (`game/player/player.gd:56`); on the host a client's body has `null`, so a client on a bike counts as walking (3.7 m/s). `_rearmost` (300-308) and `pursuit_speed` (222) then run the rubber band against that number: with a client as rearmost rider the cow slows down to a walker's pace and the chase has no pressure. Same class as MECHANICS_AUDIT MA-04 (fixed in `Zorka._can_reach` via `Player.is_riding()`, not here).
- Fix: `var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())`. Test with a fake remote player whose `vehicle` is null but sits in `occupants`.

### SR-04 Start kit is placed twice at the 4 to 5 hand-over, and the farm always places the chapter-4 kit
- `levels/farm/farm.gd:58` places `StartKit` for chapter 4 on every farm load (also when the level loads straight into chapter 5). `game/ch5/ch5_controller.gd:167` places the chapter-5 kit again in `_build_items()`, which also runs on the live 4 to 5 switch (`_on_chapter_changed` -> `_activate(true)`) when the team still holds the chapter-4 pistol and flares (the level is the same, nothing is freed, inventories stay).
- Result in ch5: up to two pistols ("one pistol for the team", GDD 10), the old ch4 kit and found flares plus 3 new plus 2 trunk flares. GDD 13.5 itself says "Chapters 4 and 5 are one level, so nothing needs carrying there".
- Fix: farm.gd: place the kit only if `ChapterDirector.current.chapter == 4`. Ch5Controller: place the kit only when the level was loaded into chapter 5 (`_activate(false)`), not on the live switch. Add a test counting `flare_pistol` items after the live switch (expect 1 in total, including carried).

### SR-05 Flare budget as placed is not GDD 10.1 (kit conflicts with the table)
- Found items match 10.1 exactly: flares ch2 3 + ch3 (n-1) + ch4 n + ch5 2 = 6/8/10/12; batteries 1+1+2+1 = 5 per player; firecrackers 1+2+1 = 4 per player (`ch2_police.gd:182-199`, `ch3_rules.gd:80-91`, `ch4_rules.gd:101-104`, `ch5_controller.gd:155-164`).
- But `Chapters.TABLE` kit (`chapters.gd:25,29,33`) adds a pistol + 3 flares at the start of ch3, ch4 and ch5, and nothing is carried between levels (items die with the old level, `world_item.gd:67`). Real flares available over a run: 3 + (3+0) + (3+1) + (3+2) = 15 solo, 21 with four players, plus the SR-04 duplicates. 10.1 says 6/12 and "Flares in the whole game" in section 14 says the same. GDD 13.5 (kit table) and 10.1 contradict each other; the code follows 13.5, so flares are never scarce.
- Needs a decision, not a code patch: either kit = 1 pistol + 0..1 flares (and the 10.1 numbers stay), or 10.1/14 are rewritten. Until then the "6 flares solo is harder" design goal does not exist in the build.

### SR-06 Chapter 5 started from the chapter list (or any fresh load into ch5) has no power, no farmer, restricted Zorka
- `Ch4Progress` flags are all false on a fresh farm (`ch4_progress.gd:26-31`); only a restore or a live ch4 sets them. `FarmFarmer` is invisible and `process_mode = DISABLED` until `reveal` (`farm_farmer.gd:24-28,49-61`); lights and the grinder follow `power`; `Ch4Rules.zorka_zones(elapsed, false)` keeps Zorka in the yard (`farm_monsters.gd:65-70`, `ch4_rules.gd:106`).
- Effect for "Chapter Select -> 5" (GDD 13.5 and `main_menu.gd:126-131` offer it): dark yard, the farmer never takes part in the hold-out waves (the wave is "sent" to a disabled node, `ch5_controller.gd:318`) or in Ashes (he walks invisibly, `ch5_ashes.gd:183-218`). Also affects a death in ch5 before `cp5_0` was recorded (offline reload path `main.gd:406-409`).
- Fix: in `farm.gd._ready` when `chapter == 5` and `not progress.has(&"done")`, set the full "chapter 4 finished" fact set silently (`is_restoring = true`, all flags true) and call `monsters.farmer.activate(FarmMonsters.FARMER_HOUSE)`; or a prepared ch5 snapshot (MA-23 mentions it).

---

## MINOR

### SR-07 Restore at `cp5_2` does not send the real monsters backstage
`_start_chase` (`ch5_controller.gd:346-355`) calls `go_backstage(9999)` on both monsters; the restore path `_run_restore` / `set_state` (392-401, 445-458) only restarts `chase.begin`. After a death in the chase the real cow (reset to `ZORKA_START`, `farm_monsters.gd:88-100`) and an active farmer are in the yard 12 m from the car. Fix: call the same backstage code in `_run_restore`.

### SR-08 `cp5_0` is a live trigger during all of chapter 4
`ch5_controller.gd:143` `point.monitoring = trigger` (true for cp5_0), and `SPAWN_CH5 = (13, 0.5, -3)` (`farm_layout.gd:12`) is the fuse-box room. `Checkpoint` area x 11..15, z -5..-1 overlaps the place where players stand to insert fuses. In ch4 the first visit writes a save labelled `cp5_0` (chapter 4, level 7), toast included, before `cp4_6` arms. Harmless to restore (state-based) but wrong label/spawn. Fix: `monitoring = false` until `_activate`.

### SR-09 Chapter 5 spawn for players 2-4 is in or behind the barn wall
`SPAWN_CH5 + RIGHT * slot` (`ch5_controller.gd:205`, `main.gd:487-488`): slot 0 x=13 inside the 8 m office (x 6..14); slot 1 x=14 is in the east wall (`farm_barn.gd:83`); slots 2, 3 are outside the barn at x=15, 16. Fix: spread along -x (or z) for this spawn, e.g. pass a custom offset vector from the level (`spawn_step`).

### SR-10 Stale objective after a restore at `cp3_2` and at every ch5 stage
- ch3: objective changes in `_on_checkpoint_reached` (`ch3_hunt.gd:314-316`) which fires after the snapshot (`checkpoint_service.gd:81-85`), so `Notebook.restore` brings back the old line.
- ch5: `_set_objective_later` (216-219) runs only in `_set_stage`; `_net_stage` (restore path) does not, and `Notebook.restore` runs after the world is put back. After `cp5_1`/`cp5_2` the notebook shows the previous stage ("Turn the key" while the car runs).
Fix: set the objective from the restored state (`Ch5Controller.set_state`, `Ch3Chase.set_state`) after the notebook restore (deferred), or store the objective before taking the snapshot.

### SR-11 Chapter 1 branch placement is host-only
`ch1_story.gd:100-102`: `_process` places branches only `if multiplayer.is_server()`; `_place_branches` writes `global_position` on the host. When the seed changes after `_ready` (Continue: `_apply_seed` arrives 0.6 s after the level, MA-43), clients keep the old positions and cannot interact with items they see. Ch2/ch3/ch4 do the same step on every peer. Fix: run the placement on every peer (the items are frozen at rest), as `ch2_story.gd:94-97` does.

### SR-12 `cpN_0` and early gated checkpoints stay live for the whole chapter
`CheckpointService.reach` (`checkpoint_service.gd:78-81`) only skips the same id. `cp4_0` sits in the barn aisle (`farm_checkpoints.gd:7`, x -3..3, z -28..-24, on the way to the hayloft) and `cp4_3` is armed from the start. A late visit overwrites `last` with an earlier spawn point (state stays current, position goes back). Target "never replay more than 8-10 min" (GDD 13.4) is weakened. Fix: order table per chapter; ignore a checkpoint whose ordinal is lower than the current `last` of the same chapter (MECHANICS_AUDIT MA-02 second half).

### SR-13 Ending C "barn burned" variant missing
GDD 15: "If the barn was burned, one epilogue line changes." `chapters.gd:38-42` / `flow.csv` have one `END_C_*` set; `ch5_finale.gd:166-177` has no C variant. Add an `END_C_2B`-style key chosen by `barn_burned`.

### SR-14 Chapter 2 event trigger reads UI state of remote players
`ch2_story.gd:330-334` `_someone_in_a_menu` checks `player.input_locked` and `player.vehicle == null` on the host; for client bodies these are never set (see SR-03), and `_radio.has_ui_open()` (270, 326) is the host's own UI. The visitor event can start while a client is tuning the radio. Minor because the event is non-lethal. Fix: report the menu state through `PlayerSync`, or use `Vehicle.of_peer` and drop the UI check for clients.

### SR-15 Save file survives the ending
`complete_chapter` clears `CheckpointService.last` (memory) but not `user://saves`; after the ending the menu's Continue loads `cp5_2` (chase start). MA-44 is the same family. Decide: delete the save at `finish_game`, or label it "chapter 5".

### SR-16 Test gaps that let SR-01/SR-02/SR-04 through
No test loads `levels/farm/farm.tscn` through the live 4 to 5 switch and then plays chapter 5 on it; `test_ch5_playthrough` uses `ch5_test_farm.tscn` with plain `Zorka.new()`. No test chains `complete_chapter` through real levels 1..5 with a restore in between. Add: (a) real farm: live switch, assert `Ch5` stage, kit count, spawn slots, cow found; (b) restore ch5 snapshot, walk into `YardExit`, assert chapter stays 5; (c) a headless chain 1->2->3 with `Main` swapping levels (offline) that checks `chapter`, `last`, spawn and objective after each.

---

## 1. Chapter hand-overs (what was checked)

| Step | Result |
|---|---|
| `new_game` -> level 4 | `_start_story` (`main.gd:300-305`) sets chapter 1 then loads `LEVELS[4]`; `on_level_ready` shows the card and the objective. OK |
| ch1 -> ch2 -> ch3 -> ch4 | `complete_chapter` clears `last`, sets chapter N+1 (call_local, synchronous) then requests `Chapters.level_index(new chapter)` (`chapter_director.gd:96-101`); client gets `_apply_state` before the load RPCs (same reliable channel). Spawn = level `spawn_point` read by `Main._level_spawn`. Each level places its own `StartKit` and its own `cpN_0` at the spawn. OK |
| ch4 -> ch5 inside the farm | `farm.gd:63` -> `FarmEscape.attach` -> `Ch5Controller` added as child "Ch5" (static call through `GDScript.call`; looks right, not executed). `chapter_changed` -> `_activate(true)` builds items on every peer, host sets stage `CHARGE` and teleports the team to `SPAWN_CH5`. Chapter-4 scripts keep running: `FarmMonsters` (zones, awake), `Ch4Progress.elapsed`, hints, `FarmScares` (see SR-02), monsters are reused (SR-01 breaks the cow). Kit duplicated (SR-04). Ch4 checkpoints stay live (SR-12) |
| `on_level_ready(7)` after the switch | card + `OBJ_CH5_START`; 0.3 s later `OBJ_C5_CHARGE` overwrites it (cosmetic) |
| ch5 -> ending | `Ch5Finale._finish` -> `finish_game()` once (`_done` flag, `ending != ""` guard) -> `_apply_ending` -> `EndingScreen` -> `_back_to_main_menu` |

Static / ordering facts verified: `MonsterDirector.scripted` is set in `Ch3._ready` and cleared in `Ch3._exit_tree` (`show_level` calls `remove_child` first, so exit runs before the next `_ready`); ch5 pauses the Director with `process_mode` and `_exit_tree` restores it (`ch5_controller.gd:64-65,323-328`). Seeds are static but replaced on each `new_game`/`start_chapter`. Inventory is emptied when the old level leaves the tree (`world_item.gd:67`); nothing but the kit and the evidence list carries over.

## 2. Co-op path

- Every `@rpc("any_peer")` in the new modules was read: `PhoneService._request` (sender mapped to a living player), `RadioSet._set_frequency` (sender + distance + finite check), `Ch5Chase._report_obstacle` (sender must be the driver). No unchecked any_peer found.
- Non-deterministic node creation: all `RandomNumberGenerator` uses in the level builders are seeded (`ch1_rules.gd:79`, `ch2_rules.gd:25`, `ch3_world.gd:211`, `ch4_rules.gd`); the only unseeded `_rng` is the monsters' own (host). Team size comes from `Net.registry.entries.size()` (ch2, ch4, ch5) or max(registry, players group) (ch3), equal on all peers.
- Host-only state on clients: SR-11 (ch1 branches), SR-14 (ch2), SR-03 (ch3). Ch5 uses `_net_stage` etc. correctly (authority RPCs).
- Stateful coverage: ch1 (story, campfire, props, items), ch2 (story, key locks, radio, locker via CodeLock, doors), ch3 (chase, fence, door leaves, items), farm (`Ch4Progress`, hoist, key locks, spark plug, generator via `Generator`), ch5 (controller, car, charger, gate, ashes). Monsters are not stateful (open MA-22); ch4 re-places them in `FarmMonsters._on_restored`, ch3 by rebuilding the level, ch5 by SR-07.

## 3. Evidence and endings

| Item | Placed | Count path |
|---|---|---|
| E1 whistle | `ch1_steppe.gd:227` on the well wall | `WorldItem.take` -> `collect_evidence` |
| E2 student card | `ch2_police.gd:236`, storage room behind the padlock (needs the desk key) | same |
| E3 Arman's phone | `ch3_hunt.gd:157`, guarded by `KeyItemGuard` | same; **required**: `Ch3Finale._finish` (160-164) refuses to end without it, and the chase gate waits for it |
| E4 watch | `ch3_hunt.gd:174` | same |
| E5 stethoscope | `farm_barn.gd:178` milking room | same |
| E6 earring | `farm_house.gd:194` | same |
| E7 badge | `farm_cellar` (hoist), item watched by `Ch4Progress` | **required**: `keys` and `badge` gate `FarmScares._check_exit` |

Each evidence item is counted once (`collect_evidence` ignores a known id); re-taking after a restore is harmless. `barn_burned` is set by `Ch5Ashes.ignite` (`ch5_ashes.gd:123-124`), restored with the flags. `Chapters.ending_for` gives C > B > A. All three endings are reachable on paper. Ending A/B needs nothing extra. Chapter Select starts clear evidence by design.
Note `REQUIRED_EVIDENCE` in `chapters.gd:11` is unused; the requirement is enforced only by the level scripts (fine, but Chapter Select -> ch4 lets a team finish without E3).

## 4. Softlocks

Checked: key items return by `WorldItem.is_lost` (core), `ItemKeeper` (ch1, ch2), `KeyItemGuard` (ch3), `KeyItemKeeper` (ch4), `_guard_items` (ch5). Dead and leaving players drop items (`drop_all`). Doors: ch3 leaves are not monster-breakable; the farmer breaks any locked door including puzzle doors (MA-19 still open): can skip P9 (shed key) but cannot lock progress. Hold-out: the charge only needs the battery inside a powered charger; taking it out keeps the charge; a car battery that falls out of the world is returned by `_guard_items` (30 s). Gate: re-press is allowed, `lock_open()` at chase start. Car has 4 seats (`vehicle.gd:68`), so four players can board (`chase_may_start`). 1 and 4 player paths were read for ch1-ch5; nothing found that needs a second person. Chapters 1 and 2 have a watchdog (ride limit, search limit, call fallback, event fallback).
Open risk: SR-02 (premature ending), SR-06 (ch5 without farmer/power).

## 5. Saves

Checkpoint `level_index` values are right: 4, 5, 6 and 7 (ch4 `farm_checkpoints.gd:24`, ch5 `ch5_controller.gd:127`). `chapter` comes from `ChapterDirector.chapter` at snapshot time. Continue (`main.gd:415-422`) restores chapter first, so the farm reads `chapter == 5` in `_ready` and uses `SPAWN_CH5`. `_card_shown_for` prevents a repeated card. Main-menu Chapters list reads `Profile.reached_chapter()`, written in `on_level_ready`. Remarks: SR-08, SR-10, SR-12, SR-15. Deaths: `_restart_team` -> `_enter_saved_game(last)`; a team death in ch5 before `cp5_0` reloads a bare farm (SR-06).

## 6. Resource budget

See SR-05. Per chapter, as placed (found items only): flares 3 / n-1 / n / 2 (ch2..ch5) = 6/8/10/12 OK; batteries n / n / 2n / n OK; firecrackers 0 / n / 2n / n OK. Hold-out 75/75/90/90 s (`ch5_rules.gd:13-14`) OK. Trunk box of 2 flares always (`ensure_flares`) OK.

## 7. Text and keys

524 keys in `strings`, `flow`, `ch1..ch5` CSVs, no duplicates, no empty en/ru cell, no Latin-only Russian cell. 361 key-like literals in `.gd` files were checked against the CSVs; every one resolves directly or through the `_G/_S/_DAN` suffix of `DialogueDirector.resolve` (31 base ids are dialogue lines). `.translation` files are newer than their CSV and are listed in `project.godot:219`. Visible stubs are marked: sunflower rustle (`ch3_hunt.gd:371`), tractor horn (`tractor_horn.gd:32`), TV advert and siren (`farm_scares.gd:177,229`), synth placeholders (`synth_sounds.gd:4`). Dev strings in `main.gd` ("NOT CONNECTED...", "Hosting") are old and English-only.

## 8. MECHANICS_AUDIT items still open that matter for the story

None blocks the happy path. Relevant: MA-19 (farmer unlocks puzzle doors), MA-22 (flashlight charge not restored: every death burns the 8-minute budget; monsters not in snapshots), MA-18 (hints count from level load, plain answer after 10 min), MA-16 (no resource planner, SR-05), MA-11 / MA-10 (hiding and escalation rules), MA-44 (clients' ending screen when the host closes first), MA-02 second half (checkpoint order, SR-12). MA-23 is now wired (all four `complete_chapter` calls exist) but the expected-chapter argument is not used (SR-02).

## 9. Prioritised fix list

1. SR-01 one-line fix in `ch5_world.gd:91` + real-farm test (without it ch5 has no cow pressure).
2. SR-02 `complete_chapter(1..4)` in the four callers and a chapter guard in `farm_scares._check_exit`.
3. SR-04 and SR-05: kit only where a level starts; decide the flare budget.
4. SR-06 farm "chapter 4 done" state for a fresh chapter 5.
5. SR-03 `Vehicle.of_peer` in `Ch3Zorka._speed_of`.
6. SR-08, SR-09, SR-07, SR-10, SR-11, SR-12 (small, each a few lines).
7. SR-13..SR-16.

## 10. Not verified

Nothing was run: no Godot start, no GUT, no screenshots. Not checked at runtime: `GDScript.call(&"attach")` on the static function (reads correctly), the `get_remote_sender_id()` value for local `call_local` RPCs (assumed own id, as MA notes), real navigation and door widths, collisions of spawn slots (SR-09), two-peer behaviour (SR-03, SR-11, SR-14 are reasoned from where the fields are written), removing the old level from inside its own `_physics_process` during `complete_chapter` offline (`level_requested` -> `show_level`), timing of the 0.6 s restore timer on slow machines.

---

## Краткое резюме (RU)

0 blocker, 6 major, 10 minor. Историю на бумаге пройти можно (меню, главы 1-5, три концовки), жёстких блокеров нет. Главное: в настоящей ферме Zorka не находится (`get_script() == Zorka`, а там `FarmZorka`), поэтому коровьи волны удержания, взгляд на фары и разъярение в главе 5 не работают; после любого перезагруженного чекпоинта в главе 5 зона выхода главы 4 завершает игру; стартовый набор дублируется при переходе 4 в 5; бюджет ракет по факту 15-21 вместо 6-12; глава 5 из списка глав стартует без света и фермера; клиентский велосипедист для коровы главы 3 «пешеход». Ничего не запускалось.
