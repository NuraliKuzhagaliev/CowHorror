# CowHorror: mechanics audit (code vs design documents)

Date: 2026-12-13. Auditor: independent QA, read-only. Branch `stage-3-steam`, working tree as found (uncommitted flow/chapter code included).
Compared: `docs/GDD.md` §9-§14, `docs/MOVEMENT_CONTROLS.md`, `docs/TECH_ARCHITECTURE.md` §5, §7, §10 against `game/monsters`, `game/noise`, `game/player`, `game/death`, `game/items`, `game/puzzles`, `game/checkpoints`, `game/vehicles/vehicle.gd`, `game/flow`, `core/main.gd`.

Method: code reading only. No test suite was run, no game was launched. Every claim below was verified by reading the cited lines; items that need a runtime check are listed in "Not verified". Line numbers are for the files as they are in the working tree today.

Counts: **2 blocker (MA-01..02), 27 major (MA-03..29), 17 minor (MA-30..46).**

Notation: "GDD" = `docs/GDD.md`, "MC" = `docs/MOVEMENT_CONTROLS.md`, "TA" = `docs/TECH_ARCHITECTURE.md`.

---

## BLOCKER

### MA-01 Key items are never returned, and nothing stops them leaving the level
- Doc: GDD §11 design rules: "Key items cannot be destroyed or lost. Dropped key items in unreachable spots return to their last valid spot after 30 s." GDD §13.1/§16: dead and leaving players drop items.
- Code: `game/items/world_item.gd` (whole file) has no home position, no timer, no out-of-bounds check; `grep -rn "return_home|home_pos|kill_plane|out_of_bounds|key_item"` finds nothing. Key items (`desk_key`, `shed_key`, `fuse`, `car_keys`, `wire_cutters`, `spark_plug`, `wrench`, `radio_fuse`) are `is_throwable = false` (good) but can be dropped with G (`inventory.gd:170 _request_drop`), are dropped at the body on death (`death_director.gd:45 drop_all`) and on disconnect (`core/main.gd:491-496`). A drop can land in a hiding spot (drop is not blocked while hidden), on a roof, in the canal, in a vehicle, or fall through geometry.
- Expected: every key item has a recorded last valid spot (its spawn, or the last place it rested on the navmesh/floor) and returns there after 30 s out of reach or below a kill plane. Heavy items (canister, car battery, ladder) likewise.
- Actual: the item stays wherever it is, forever. A dead player's key item dropped in a place the team cannot reach is a hard softlock; a solo player cannot even rely on the checkpoint, because the checkpoint restores the item to its snapshot position only after a team death.
- Fix: add `@export var home: Vector3` (set from `global_position` in `_ready`, plus update on every `_apply_rest` while the floor ray under it is valid) and a `is_key` flag in `ItemData`. In `WorldItem._physics_process` (host): if `is_key` and (y < level floor - 5 or unreachable for 30 s: no player within reach path / not on navmesh) then `_apply_released.rpc(home, Vector3.ZERO)`. Add a `WorldItem` test: key item thrown off the map returns in 30 s.

### MA-02 A reload overwrites the save file with a fresh-level snapshot (data loss)
- Doc: GDD §13.4 every chapter start is a checkpoint (`cpN_0`); "The node's position is where everyone appears after a reload" (`checkpoint.gd` header). TA §10 Continue = last checkpoint.
- Code: `game/checkpoints/checkpoint_service.gd:67-76 reach()` skips only when `checkpoint_id` equals `last["checkpoint_id"]`. `core/main.gd:441-446 _restore_when_bodies_are_there` waits 0.6 s *after* the level is in place; `_spawn_everyone` (main.gd:362-380) respawns players at the level spawn first. A `cpN_0` Checkpoint sits at the spawn, so its Area3D fires `body_entered` immediately.
- Sequence (Continue or team-death reload from e.g. `cp4_5`): fresh level loads, players appear inside `cp4_0` -> `reach("cp4_0")` (id differs from `cp4_5`) -> `snapshot()` of the **fresh** level -> `SaveData.write()` replaces `user://saves/save_1.json` -> 0.6 s later `restore()` puts memory (`last = save`) back but the **file on disk stays the chapter-start snapshot**. Quit now and Continue loses everything since the chapter start (up to 65 min in Ch4). Also `reached` fires, so `DeathDirector.on_checkpoint` and the "checkpoint" message run during the reload.
- Today this does not trigger in `barn_east` only because its first checkpoint is `cp4_1` at (0,0,-10), not at the spawn. It will trigger as soon as the real chapter levels carry the `cpN_0` the GDD requires.
- Fix: in `CheckpointService` add `var is_restoring: bool` set true from `_enter_saved_game` until restore finishes plus 1 s; `reach()` returns immediately while it is set. Also refuse to overwrite with an *earlier* checkpoint of the same level (keep an order table `cp4_1 < cp4_2 ...`). Replace the 0.6 s timer with a real signal (level ready + bodies placed).

---

## MAJOR

### Monsters and Director

**MA-03 Any noise re-arms ALERT: the cow freezes while a player keeps making noise.**
GDD §9.2 (Alert 1 s, then Investigate). `zorka.gd:239-261 _on_noise`: for every state except STUNNED/FLEE/BACKSTAGE/CHECK_SPOT/hunt states it picks a new goal (new 2-4 m error) and calls `_enter(State.ALERT, 1.0)`, which zeroes velocity (`_think` sets velocity.x/z = 0, ALERT only waits for `_timer`). Footsteps are emitted every 0.9 m (walk) or 1.25 m (sprint), i.e. every ~0.24 s; voice packets are emitted per audio packet (`voice_chat.gd:189`). So while a player walks or sprints inside the hearing radius (5 m / 14 m x 1.05-1.15) and is not yet seen, the cow stands still in ALERT forever and never reaches INVESTIGATE. It is also trivially exploitable (sprint behind her at 12 m).
Fix: if already in ALERT/INVESTIGATE, only replace the goal when the new noise is louder (radius) or closer than the current goal, with a 1.5 s debounce; never restart the ALERT timer.

**MA-04 Host reads client-only state for remote players (`is_sprinting`, `vehicle`).**
`player.gd:47,56,154`: `is_sprinting` is written only in `_physics_process`, which `_become_remote()` disables; `vehicle` is set only on the owner's peer (`_apply_occupants` skips non-authority players; the comment on line 55 says so). The host (which runs monsters) therefore sees `false`/`null` for every client player:
- `zorka.gd:557` `notices(..., player.is_sprinting)`: the "3 m all around for players moving fast" sight bubble never works for clients (GDD §9.2).
- `herd_cow.gd:66` herd alarm for a sprinting player (GDD §9.4) never fires for clients.
- `zorka.gd:518` `_can_reach` never applies `VEHICLE_REACH_BONUS` to a client riding a vehicle, so the cow cannot gore a client driver/passenger in the Ch5 chase.
Fix: use `PlayerSync.net_sprinting` and `Vehicle.of_peer(peer, tree) != null` on the host (as `footstep_emitter.gd:87` and `inventory.gd` already do), or expose `Player.is_sprinting_net()`/`Player.riding()`.

**MA-05 The Director manages only the cow; the farmer is outside every Director rule.**
GDD §9.5. `monster_director.gd:102-117 _apply_peak_rule`, `_update_menace` (80-99), the 40 s chase limit and `go_backstage` use only `zorka`; `_find_zorka()` (203-208) skips `Farmer`, and `_physics_process` returns early when there is no cow (Ch4B house: farmer only). Result: no menace, no peak rule, no 40 s chase give-up, no backstage pause for the farmer; with no cow in the level the Director does nothing at all (no scares, no single-hunter enforcement).
Fix: make the Director iterate over `monsters` group; keep per-player menace as a max over monsters; apply peak/long-chase rule to whichever monster hunts.

**MA-06 "No pincers" and dispatch rules are not implemented as written.**
GDD §9.5. `monster_director.gd:132-141 _dispatch_farmers`: the doc comment says "most pressured player", the code uses `least_pressured`; the farmer is dispatched only while the cow is in PATROL (line ~75-79: the dispatch block is inside `if zorka.state == PATROL`), so a backstage or searching cow suspends all farmer dispatch. There is no check "player still has a path to a hiding spot or exit outside that monster's senses". `_enforce_single_hunter` (143-152) makes "the one later in the group list" yield, not the one that started later. Dispatch toward recent noise is absent.
Fix: implement `can_dispatch(monster, player)`: refuse if every hiding spot / exit within 25 m of the player is within the other monster's sight/hearing range; track `hunt_started_at` for the enforcement.

**MA-07 Farmer lunge is a 2.5 s, 15 m charge, not "6 m/s for 0.6 s within 3 m".**
GDD §9.3. `farmer.gd:11-13,38-41` only changes the range/speed; `zorka.gd:288 _enter(State.CHARGE, CHARGE_MAX_SECONDS)` uses 2.5 s, plus a 0.8 s wind-up and a 2 s recovery. A lunge starting at 4.5 m therefore covers up to 15 m at 6 m/s, faster than a sprinting player (5.2 m/s): "a sprinting player escapes easily" is false. Lunge range 1.8-4.5 m vs doc "within 3 m".
Fix: per-monster `charge_seconds` (farmer 0.6), `charge_max_range` 3.0, recovery 1.0.

**MA-08 The farmer is a re-skinned cow: most §9.3 numbers are wrong or unused.**
`farmer.gd:10` `speed_scale = 0.6` gives walk 1.08, "stalk" 2.4, hunt 2.88 m/s vs doc 1.6 / 2.6 / 3.6. Sight uses the cow's constants (`zorka.gd:27-30`: 100 deg, 10 m dark, 20 m lit) vs doc 110 deg, 14 m, 30 m. `DifficultyTable.farmer_sight_seconds` is never read (`zorka.gd:584` uses `cow_sight_seconds`, 1.3 s vs 1.0 s). No "twice as fast within 5 m, half at max range". Hearing is the cow's (all noises, incl. footsteps) vs "only loud events". Memory 60 s vs `LOSE_SECONDS = 4` (`zorka.gd:31`). Attack range 1.5 vs 2 m. Door break 1.2 s (`farmer.gd:17`) vs 4 s; duck 0.5x for 1.0 s vs "0.8 m/s". Collision is a 0.9x2.5x0.9 box (`farmer.gd` `_build_body`), agent radius 0.5/height 2.6 vs doc capsule 0.35/1.9 (TA §7: separate navmesh). Hum "slower when hunting" absent.
Fix: introduce `MonsterStats` resources as TA §7 prescribes (`cow_stats.tres`, `farmer_stats.tres`) and read all numbers from them.

**MA-09 A monster returning from backstage can appear in view.**
GDD §9.1 rule 4 ("teleport only from out-of-sight backstage points"). `zorka.gd:484-488 _return_from_backstage` makes her visible at the point chosen 40-75 s earlier (`_backstage_point`, 491-510) without re-checking line of sight or distance; the team may have walked there. `_try_pending_backstage` checks view on the way out only.
Fix: on return, re-pick a point not in view of any living player (and >= 20 m away), and wait while none exists.

**MA-10 Escalation is not implemented at all.**
GDD §9.1 rule 5, §9.2 (after 2 escapes in the same zone she headbutts a locker she saw a player enter; Ch4 breaks weak barriers; Ch5 rams), §9.3 (farmer checks one spot per search with a weak cue, up to 3 per chapter). No escape counter, no zone tracking, no cap, no weak barriers (`grep escalat|headbutt|escape` over `game/`: none).
Fix: `EscalationTracker` in the Director: count "escapes" (chase ended by give-up while target alive) per zone; expose `cow.force_check_seen_spot` and `farmer.weak_cue_checks_left`; cap per chapter; reset on chapter change.

**MA-11 Hiding rules per monster, tall grass and instant invulnerability.**
GDD §9.7. (a) `HideSpot` has no kind: "tall grass beats the farmer's eyes, not the cow's ears" and "lockers beat the cow unless she saw you go in" are not modelled; crouching in tall grass/sunflowers hides nobody (`zorka.gd:546-574 _candidates` has no concealment test; grep `tall_grass|sunflower|concealment` empty). (b) `hide_controller.gd begin()` sets `spot` immediately, so `is_hidden()` is true at once while the doc says entering takes 0.8 s: a player 0.5 m from the cow presses E and `_can_reach` (zorka.gd:514-516) returns false instantly. (c) `has_cue` is never cleared while hidden: one whisper makes the spot unsafe for the rest of the stay, even if no monster was near (`voice_chat.gd:132-143`). (d) A dropped item inside the spot is not a cue (item noise has `source_peer = 0`, `world_item.gd _report_noise`).
Fix: `HideSpot.kind` enum and per-monster check tables; make `is_hidden()` true only after `blend >= 1` (use a separate `is_entering` that is still catchable); clear `has_cue` after a quiet period or only set it when a monster actually heard; attribute item noise to `holder_id`.

**MA-12 Doom sequence is just a 6 s timer.**
GDD §13.3: rage bellow, farmer runs, both monsters go for survivors, hiding spots ripped open, flares have no effect, lights flicker. `death_director.gd:12,105-136`: `_start_doom` -> `doom_changed` (HUD text only; the only listener is `ui/hud/hud.gd:116`) -> after `DOOM_SECONDS` survivors are killed. Monsters, hide spots, flares and lights ignore `is_doomed` (grep: no use outside the director and HUD).
Fix: `Zorka`/`Farmer` subscribe to `doom_changed`: enter forced hunt toward the nearest survivor at x1.3 speed, `HideSpot.ripped_open = true`, `Inventory._request_fire` ignores stun while doomed, lights flicker via `FlickeringLamp`.

**MA-13 DeathDirector does not re-evaluate doom when players leave.**
`death_director.gd:70-76`: on disconnect it only cancels an existing doom. If a living player leaves and `dead >= threshold` for the smaller team (3 players, 1 dead, 1 leaves -> 2 players, threshold 1), doom is never started, and with `3 players, 1 dead, 2 leave` the lone dead host spectates nobody indefinitely (spectator target null, no restart). Also `request_kill`'s debug check `get_remote_sender_id() == peer_id` fails for the host's own call path in some cases (debug only).
Fix: after the 0.5 s wait call `_check_doom()`; treat "all remaining players dead" as `_fail_team()`.

**MA-14 Dead player stays in the vehicle and keeps driving.**
`player.gd:182-192 set_dead` and `death_director.gd:39-48 kill` never call `vehicle.free_seat`/`leave_vehicle`; `player.gd:123 _ride()` runs before the `is_dead` check and `vehicle.gd:158 _simulate` only checks `driver() != 0`. A dead driver keeps steering with his own keys while living passengers cannot take seat 0 (occupied) - exactly the Ch5 car-chase scenario. Also `respawn()` (player.gd:283) does not clear `vehicle`.
Fix: in `DeathDirector.kill` call `Vehicle.of_peer(peer).free_seat_of(peer)`; in `_simulate` require `not rider.is_dead`; in `respawn` clear `vehicle`/`seat`.

### Items, resources, puzzles

**MA-15 Spare batteries do nothing.**
GDD §10, MC §5: spare battery refills 50 %. `ItemData.Tool` (item_data.gd:13) has no battery; `flashlight.gd` never increases `charge` (only `drain`); `game/items/data/battery.tres` exists but nothing consumes it; no level places one (grep `battery` over `levels/`: none). After 8 minutes every player is left with the 4 m last-ditch beam for the rest of the game.
Fix: `Tool.BATTERY`; in `Inventory` use action on the held battery: `flashlight.charge = minf(charge + 0.5, 1.0)`, consume item; sync `charge` to peers (see MA-35).

**MA-16 Resource totals and the difficulty table: columns exist but are unused or missing.**
**MA-16 Resource totals and the difficulty table: columns exist but are unused or missing.** *(FIXED 2026-12-13: `DifficultyTable.holdout_seconds` / `rams_to_crash`, `ResourcePlanner` (game/flow/resource_planner.gd) used by ch2, ch3, ch4, ch5, audited by tests/test_resource_planner.gd; the Ch5 trunk box existed already. The ram damage is now 100 / rams_to_crash. `DeathDirector.doom_threshold` still duplicates `doom_deaths` on purpose: the table says 0 for solo, the director needs 1.)*
GDD §10.1, §14. `DifficultyTable.flares_in_game` and `doom_deaths` are never read (`grep`: only the table itself); `DeathDirector.doom_threshold` duplicates the rule. The columns "Battery hold-out (P13): 75/75/90/90 s" and "Car rams to crash: 4" are absent from the table, and no hold-out/charger code exists. The flare/battery/firecracker totals per chapter and player count are not placed anywhere (the only placement is the fixed kit `chapters.gd:17-37`: 1 pistol + 3 flares for Ch3-5 for any team size; Ch5 trunk box absent). Solo is meant to get 6 flares in total; nothing enforces any total.
Fix: add `holdout_seconds`, `rams_to_crash` to `DifficultyTable`; a `ResourcePlanner` that, per chapter, spawns `flares_for(chapter, players)` etc. from GDD §10.1 and a unit test that sums to 6/8/10/12.

**MA-17 Generator (P10) does not match the puzzle.**
GDD §11 P10 and §8 4C. `generator.gd:13-15,36`: single 1.5 s cord pull starts it; no wrench/solo wedge, no co-op "one holds choke, one pulls", no 3 pulls each emitting a noise event, no spark plug requirement; running noise radius is 35 m (`RUN_NOISE_RADIUS`) vs "25 m continuous"; a successful start emits no noise at all (only the cough does, 22 m).
Fix: stage = FUELED -> PLUGGED (spark plug socket, 6 s hold, noisy) -> CHOKED (toggle that stays only while held or wedged with the wrench) -> 3 pulls with `NoiseSystem.report` each; radius 25.

**MA-18 Hint ladder: wrong clock, wrong rungs.**
**MA-18 Hint ladder: wrong clock, wrong rungs.** *(FIXED 2026-12-13: `HintDirector` keeps one clock per current objective and resets it on a new objective, a new item in anybody's hands, a solved puzzle or a checkpoint; rung 1 is a spoken line (`DialogueDirector.say`), rung 2 a notebook page, rung 3 a world nudge (`hint_nudge()` of the puzzle, default `HintNudge`) plus the plain answer; a puzzle may name its `objective_key`.)*
GDD §12. `hint_director.gd:7,24-37`: every unsolved puzzle in the `puzzles` group accumulates time from level load, regardless of whether the team has reached it. In a 65 min chapter the plain answer for the last lock appears in the notebook after 10 minutes of play while the team is still in the barn. The doc counts "per objective while the team makes no progress". Rung 1 should be a spoken vague line, rung 3 a nudge in the world (sound/light flicker); the code writes all three rungs as notebook pages (`_give`, line 42), the third being the plain answer.
Fix: key the timer to the current objective (`Notebook.objective_key`), reset it on any progress (item pickup, puzzle solved, checkpoint); add dialogue-line and world-nudge callbacks for rungs 1 and 3.

**MA-19 The farmer breaks any locked door he faces, including puzzle doors.**
`farmer.gd:68-84 _handle_doors` + `door.gd:138-150 monster_open(from, true)`: any closed door within 1.8 m in front of him is opened, and a locked one is permanently unlocked (`_apply_locked.rpc(false)`) without touching the `CodeLock`/key state. A farmer patrolling past an unsolved code-lock door bypasses P4/P9-style puzzles for the whole team. GDD §9.3 says he breaks locked doors "in 4 s (loud)"; code: 1.2 s.
Fix: `Door.breakable_by_monsters` export (false for puzzle doors); only break doors on his current path goal; 4 s break time with a repeating noise.

### Vehicles

**MA-20 Car/bike numbers and rules differ from the spec; the cow never "rams".**
GDD §9.2 (car chase), MC §10. `vehicle.gd:27` crash damage is `speed x 4` per m/s (a 9 m/s crash = 36 %, 17 m/s = 68 %) vs "hard crash -10 %"; `RAM_DAMAGE = 15` (line 24) and it is the player's vehicle ramming the monster, vs "each Zorka ram -25 %, four rams = crash"; the cow instead gores riders directly through `_can_reach` + `VEHICLE_REACH_BONUS` (zorka.gd:23,518), so the 4-ram rule, the 10-25 m trailing distance and "a flare hit makes her fall back 40 m" do not exist. A ram on an immune monster still costs the car 15 % (`vehicle.gd:222-227`). Bike `max_speed = 14` (line 30) vs 6.5 m/s road / 4.0 grass / 8.0 hard pedal (MC §10.1: with stamina); car 17 m/s (61 km/h) vs 70 km/h road / 40 km/h off-road. `engine_noise_radius = 30` for the bike (vehicle.gd:37) though a bike has no engine (only the 25 m bell); car 38 m vs "20 m continuous". No horn (60 m), bell (25 m), look-back. `_on_interacted`/`_request_exit` (285, 324) allow leaving at any speed (doc: only below 5 km/h). Crash detection and damage reporting are decided on the driver's PC (`_report_crash`, line 238-242), while MC §13 says the host decides.
Fix: implement Zorka chase-behind-car mode with ram events (host) -> `Vehicle.hurt(25)`; crash damage 10; bike speeds and stamina; per-surface speed cap; exit speed check; move noise numbers.

**MA-21 Vehicles are not stateful: CP5.2 restore leaves the car in the wrong place.**
TA §10 ("every node that can change ... is stateful"). `vehicle.gd` has no `get_state/set_state` and is not in group `stateful` (grep). The reload re-instantiates the level, so the car is back at its level start while players are put at the checkpoint spawn (chase start), and the `ItemSocket`s (stateful) say the battery is installed. Health, wreck, position and occupants are lost.
Fix: add `get_state/set_state` (position, rotation, health, is_wrecked; empty occupants).

**MA-22 Monsters, the Director, flashlight charge and hint state are not part of the checkpoint.**
GDD §13.4: "A checkpoint stores ... the monsters' starting positions". Only doors, items, locks, sockets, lamps, generator, lever are stateful (grep `add_to_group(&"stateful")`). On reload the level is rebuilt so monsters start at their level defaults (can be next to the checkpoint). Players' bodies survive a reload, so `Flashlight.charge` is never restored: every failed attempt burns the 8-minute budget permanently (GDD §10.1 light budget). `MonsterDirector._used_scares`, `_next_scare` are not saved either.
Fix: save `monsters` (position, state=PATROL/BACKSTAGE), per-player flashlight charge in the inventory snapshot, `used_scares` in `flags`.

### Flow and chapters

**MA-23 Story framework is not wired: nothing completes a chapter, the kit is never placed, nothing is carried over.**
GDD §13.5, TA §5.7. `ChapterDirector.complete_chapter()`, `finish_game()`, `collect_evidence()` have no callers in `game/`, `levels/` or `ui/` (only tests: `grep -rn "complete_chapter\|StartKit.place"`). `StartKit.place` (start_kit.gd:13) is called by nobody; the three chapter levels and the farm are 18-line placeholder floors. "Items carried between chapters" is not implemented anywhere: `complete_chapter` passes only `evidence`/`flags`; the old level (and every `WorldItem`) is freed, and the TA `CarryOver` node does not exist (grep `CarryOver`). The kit table (`chapters.gd:17-37`) also lacks what GDD §13.5 lists: Ch4 Arman's phone (E3); Ch5 car keys + Bekov's badge (E7); walkie-talkies. Chapter Select for Ch5 has no "prepared Ch5 start snapshot" (TA §5.7).
Fix: add a `CarryOver` child to each level with one pre-placed copy of each carried item, have `ChapterDirector` hand them out in `on_level_ready`; extend `kit` entries; add the Ch5 snapshot.

**MA-24 `complete_chapter()` is not idempotent: two triggers skip a chapter.**
`chapter_director.gd:81-92`: `_apply_state.rpc(chapter + 1, ...)` is applied synchronously (call_local), so a second call (two players entering the exit Area3D in the same frame, or a re-entry during the load) advances 3 -> 4 -> 5. `ending != &""` is the only guard.
Fix: `complete_chapter(expected_chapter: int)`; ignore when `expected_chapter != chapter`, and when a level change is pending.

**MA-25 Level/restart requests are dropped silently while the loader is busy.**
`main.gd:330-335 _change_level` returns if `_loader.is_loading`. Consequences: `_restart_team` (389-401, `restart_requested` is emitted exactly once, `death_director.gd:_fail_team`) leaves the team dead on a black screen; `complete_chapter()` has already moved `chapter` to N+1 but the level for N+1 never loads (and a retry would complete N+1); `_start_story` has already reset `last`, hints and chapter state when the load is ignored; `_restore_pending` stays set and is applied to whatever level loads next.
Fix: queue the request (`_pending_level`) and run it on `loading_changed(false)`; make `_start_story`/`complete_chapter` check `is_loading` first.

**MA-26 Run statistics and "new game" hygiene.**
(a) Deaths: `main.gd:389-391 _restart_team` calls `record_team_death()` (deaths+1) and then `_enter_saved_game` -> `ChapterDirector.restore(save["flags"])` (chapter_director.gd:149-163) overwrites `deaths` with the older value saved in the checkpoint. With any checkpoint on disk the counter returns to the saved value, so the summary screen (GDD §13.6) shows 0 deaths unless the team died before its first checkpoint. (b) `CheckpointService.play_seconds` increments on every frame while the host is up (`checkpoint_service.gd:30-32`), including the main menu and the sandbox, and `_start_story`/`_start_chapter` never reset it; the summary shows app uptime. (c) `_start_story`/`_start_chapter` do not clear `Notebook` entries: notes and hint pages of the previous run stay and `HintDirector._give` skips any hint whose key is already in the notebook (`has_note`), so a second run never gets those hints. `MonsterDirector._used_scares`/clock are not reset either. (d) `start_chapter()` reuses the current `SeedService.seed_value` (default 1 on a fresh launch), so every Chapter Select run has identical codes.
Fix: save/restore `deaths` separately from checkpoint flags (add on top of the restored value); reset `play_seconds`, `Notebook`, Director state, and pick a new seed in `start_chapter` for a fresh run.

**MA-27 `CheckpointService.last` survives a chapter change.**
`main.gd:296-315`: only New Game / Chapter Select clear `last`. `complete_chapter` -> `_go_to_level` keeps the previous chapter's snapshot. If the new level has no checkpoint reached yet (placeholder levels have none; real ones need `cpN_0` to be hit), a team death calls `_enter_saved_game(last)` and sends the team back to the **previous chapter's** last checkpoint, with the old level index.
Fix: clear `last` (or set it to a generated `cpN_0` snapshot) in `on_level_ready` when the chapter changes.

### Network authority / misc major

**MA-28 Voice: "Mic detection Off / Reduced / Full" is a boolean.**
GDD §9.8, MC §11. `settings.gd:33 var mic_detection: bool = true`, `voice_chat.gd:188-189`. "Reduced (default, radius halved)" does not exist; the default is effectively Full, so every shout is a 12 m noise.
Fix: enum `{OFF, REDUCED, FULL}`, default REDUCED, multiply `noise_radius` by 0.5; send the enum, not the bool. (Voice cap 12 m, the dead hear dead only, and the hold-breath mute are implemented correctly.)

**MA-29 Exhausted breathing and climb produce no noise.**
**MA-28 Voice: "Mic detection Off / Reduced / Full" is a boolean.** *(FIXED 2026-12-13: `Settings.MicDetection`, default Reduced, old bool migrated (true to Reduced, false to Off), a settings row, `VoiceChat._receive` sends the enum.)*
GDD §9.8, MC §11. `settings.gd:33 var mic_detection: bool = true`, `voice_chat.gd:188-189`. "Reduced (default, radius halved)" does not exist; the default is effectively Full, so every shout is a 12 m noise.
Fix: enum `{OFF, REDUCED, FULL}`, default REDUCED, multiply `noise_radius` by 0.5; send the enum, not the bool. (Voice cap 12 m, the dead hear dead only, and the hold-breath mute are implemented correctly.)

**MA-29 Exhausted breathing and climb produce no noise.** *(FIXED 2026-12-13: `BreathNoise` in `FootstepEmitter`, `PlayerSync.net_exhausted`, `NoiseSystem.Kind.CLIMB` at the start of `Player.climb_to`.)*
MC §3/§6: exhausted = 4 m noise for 4 s; climb = 4 m. `Stamina.exhausted` has only `HideController._on_exhausted` as a listener (grep); `footstep_emitter.gd:47` returns early while `player.is_climbing`. The exhausted state is also not synced (MC §13 says it is), so the host could not report it for clients.
Fix: add `net_exhausted` to `PlayerSync`; emit `NoiseSystem.report(pos, 4, Kind.GASP...)` every second while exhausted on the host; emit a 4 m noise at climb start.

---

## MINOR

- **MA-30 Lit = flashlight only.** TA §7 defines "lit" as flashlight on or inside a `LitArea` (yard floodlights, lit rooms, §8 4C floodlights). `zorka.gd:554` uses only `Flashlight.is_on`; no `LitArea` exists. Fix: add `LitArea` group check in `_candidates`.
- **MA-31 Farmer's flare reaction is wrong.** GDD §9.3: eyes covered 3 s, then he *hurries* for 10 s. `zorka.gd:313-318` makes both monsters FLEE for 10 s after the stun (`_enter(FLEE)` picks the farthest patrol point). Fix: per-monster post-stun state.
- **MA-32 Hand flare has no behaviour.** GDD §9.2/§9.3 [SHOULD]: the cow keeps 3 m from a burning hand flare, the farmer is drawn to it. `hand_flare.tres` is data only (grep `hand_flare` in `game/`: none). Same for `alarm_clock`, `walkie_talkie` (SHOULD).
- **MA-33 Target score inputs.** `zorka.gd:572` passes `"ignored": 0.0` always, so the 10 % `recently_ignored` weight is dead (the Director has `_last_pressed` but never feeds it); `target_selector.gd:48` requires the challenger to beat the already +20 % sticky score by 15 %, i.e. a 38 % lead instead of the doc's 15 %; re-scoring happens every 0.5 s but not "on events".
- **MA-34 Sight meter is shared** (`zorka.gd:578-597`): one meter for all players, so two players glimpsed alternately fill it as one; TA §7 says 3 raycast points (head/chest/feet), the code casts one (`_has_line_of_sight`, line 622).
- **MA-35 Flashlight battery is not synced.** MC §5/§13: battery level is sent when it changes; `PlayerSync` replicates only `net_flashlight`, so teammates never see a low-battery flicker. `Flashlight.is_monster_near` (flashlight.gd:73-78) counts monsters hidden backstage (they are still in group `monsters`, only `visible=false`), so a backstage cow within 10 m makes the beam flicker for no visible reason.
- **MA-36 Scare events are one global list, not per chapter.** `monster_director.gd:20` hard-codes 3 keys for the whole game; GDD §9.5 wants a per-chapter list. They play only while the cow is in PATROL.
- **MA-37 Hearing multiplier and difficulty change immediately** when the player count changes (`zorka.gd:161-164`, `monster_director.gd:70-74`); GDD §16/TA §5.8 say "at the next checkpoint".
- **MA-38 `Door._request_slam` trusts the client** (`door.gd:57-64`): only distance (<= 3 m) is validated, not that the sender sprints into the door, so a modified client can slam doors (15 m noise) at will; `Interactor._request_interact` (interactor.gd) also does not check `player.is_dead`.
- **MA-39 Door `_send_state` omits `is_locked`** (`door.gd:92-96`): a late-connecting peer sees an unlocked door. Joining is lobby-only, so low impact.
- **MA-40 Fuse of a thrown firecracker survives a reload.** `world_item.gd:121-123,170-176`: `_fuse_id` is not bumped by `set_state` -> `_apply_released`; a firecracker thrown after the checkpoint can still go off (35 m noise, consumed) 2 s after the restore.
- **MA-41 A ram counts against the car even when the monster is immune** (`vehicle.gd:222-227`: `on_stunned` returns silently during immunity but `hurt(RAM_DAMAGE)` and the cooldown still apply).
- **MA-42 `Zorka.checks_enabled` (Ch3 "no hiding-spot checks") is never set** by any level; nothing in `game/flow` configures per-chapter monster rules.
- **MA-43 `ChapterDirector.restore()` passes the stale `SeedService.seed_value`** (line 161); the saved seed is applied 0.6 s later in `CheckpointService.restore`, after the level's `_ready`. `barn_east.gd:101` re-checks the seed, but a future level that reads the seed in `_ready` will build the wrong puzzle.
- **MA-44 Ending path.** `main.gd:317-319 _back_to_main_menu` -> `_return_to_solo` does not reset `CheckpointService.last`/chapter state; when the host closes first, clients get `server_disconnected` -> `_drop_to_solo("MSG_HOST_LEFT")` underneath the ending screen (no main menu is built for them until they close it). GDD §16 wants clients back at the main menu on host leave.
- **MA-45 Reload while a player is hidden or climbing** is handled (`respawn` calls `hiding.reset()`), but `respawn` does not clear `vehicle` (see MA-14) and `_restart_team` calls `revive_all(_level_spawn())` with the *old* level's spawn before the level is swapped (`main.gd:389-391`).
- **MA-46 Evidence `REQUIRED_EVIDENCE` (E3, E7) is not enforced** anywhere (`chapters.gd:11` constant unused); GDD §15 says the story cannot go on without them. Possible once levels exist; note for the Ch4/5 exit conditions.
- **MA-40 (FIXED 2026-12-13: `set_state` bumps `_fuse_id`) Fuse of a thrown firecracker survives a reload.** `world_item.gd:121-123,170-176`: `_fuse_id` is not bumped by `set_state` -> `_apply_released`; a firecracker thrown after the checkpoint can still go off (35 m noise, consumed) 2 s after the restore.
- **MA-41 A ram counts against the car even when the monster is immune** (`vehicle.gd:222-227`: `on_stunned` returns silently during immunity but `hurt(RAM_DAMAGE)` and the cooldown still apply).
- **MA-42 `Zorka.checks_enabled` (Ch3 "no hiding-spot checks") is never set** by any level; nothing in `game/flow` configures per-chapter monster rules.
- **MA-43 `ChapterDirector.restore()` passes the stale `SeedService.seed_value`** (line 161); the saved seed is applied 0.6 s later in `CheckpointService.restore`, after the level's `_ready`. `barn_east.gd:101` re-checks the seed, but a future level that reads the seed in `_ready` will build the wrong puzzle.
- **MA-44 (FIXED 2026-12-13: `_back_to_main_menu` forgets the run, a host that leaves closes the ending screen and brings the menu back) Ending path.** `main.gd:317-319 _back_to_main_menu` -> `_return_to_solo` does not reset `CheckpointService.last`/chapter state; when the host closes first, clients get `server_disconnected` -> `_drop_to_solo("MSG_HOST_LEFT")` underneath the ending screen (no main menu is built for them until they close it). GDD §16 wants clients back at the main menu on host leave.
- **MA-45 Reload while a player is hidden or climbing** is handled (`respawn` calls `hiding.reset()`), but `respawn` does not clear `vehicle` (see MA-14) and `_restart_team` calls `revive_all(_level_spawn())` with the *old* level's spawn before the level is swapped (`main.gd:389-391`).
- **MA-46 (FIXED 2026-12-13: `Chapters.missing_evidence`, checked in `complete_chapter`: E3 for chapter 3, E7 for chapter 4) Evidence `REQUIRED_EVIDENCE` (E3, E7) is not enforced** anywhere (`chapters.gd:11` constant unused); GDD §15 says the story cannot go on without them. Possible once levels exist; note for the Ch4/5 exit conditions.

---

## Checked and consistent with the docs (no action)

- Zorka speeds 1.8 / 4.0 / 4.8 / 8.5, charge 2.5 s + 2 s recovery, stun 5 s + flee 10 s + immune 30 s, give-up patrol 60 s, bellow 1 s, gore range 1.5 m, 100 deg cone, 10/20 m, 3 m bubble (host-local), noise error 2-4 m (`zorka.gd:10-37`).
- Difficulty table values for 1/2/3/4 players match GDD §14 for hearing, sight times, backstage pause, check chance, search time, scare multiplier, flares, doom (`difficulty_table.gd:20-26`).
- Target-score weights 0.35/0.25/0.15/0.15/0.10 and the 1.5 s switch delay (`target_selector.gd`).
- Noise radii: crouch 1, walk 5, sprint 14, landing 6/8, surface multipliers, door 6/15, bottle 20, stone 8, firecracker 35 (2 s fuse), herd moo 30, flare shot 20 (`footstep_emitter.gd`, `noise_system.gd`, `.tres` data). Voice cap 12 m, voice mute while holding breath, dead hear dead only.
- Stamina 100, sprint 14/s, regen 20/s after 1.2 s, exhausted until 35, hold breath 12/s with a gasp at 0 (`stamina.gd`, `hide_controller.gd`); walk 3.74 / sprint 5.2 / crouch 1.4, jump 0.9 m / 10 stamina (`player.gd:35-39`).
- Flashlight: 480 s per charge, dim + flicker below 15 %, 4 m last-ditch beam, flicker when a monster is within 10 m (`flashlight.gd`).
- Doom thresholds 1 / 2 / 2 (`death_director.gd:29-31`), "saved before doom" respawn via `on_checkpoint`, dead hear everyone.
- Hint delays 180 / 360 / 600 s (`hint_director.gd:7`) as numbers.
- Host authority: inventory, throw, fire, drop, select, hide enter/leave, lock check, interact and slam are validated against `get_remote_sender_id()` on the host. `Player.respawn` accepts only sender 1. `DeathDirector.request_kill` is debug-only. Evidence double pickup is deduplicated (`collect_evidence`). Ending priority C > B > A matches GDD §15 (`chapters.gd:ending_for`).

## Not verified (and why)

- Nothing was executed: no GUT run, no headless probe. MA-03 (ALERT freeze) and MA-04 are by code reading only; a two-peer run is needed to confirm MA-04 on a real client.
- Assumption used in the authority review: for `call_local` RPCs Godot reports the caller's own id as `get_remote_sender_id()` (so `rpc_id(1)` from the host passes the sender checks). Not re-verified against engine source for 4.7.2.
- Whether a freed `Vehicle` stored in `Player.vehicle` compares equal to `null` after a level reload (MA-14/MA-45): untested.
- Navigation behaviour (agent radius vs doorways, farmer ducking), real lag, Steam transport, voice loudness thresholds: not testable by reading.
- Levels `ch1_steppe`, `ch2_police`, `ch3_hunt`, `farm` are 18-line placeholder floors; chapter content rules (P1-P6, P8, P9, P11-P15, hold-out, gate, "Ashes") have no code to audit.

## Recommended fix order

1. MA-01 key-item return + kill plane (softlock class, cheap to add before levels are built).
2. MA-02 checkpoint `is_restoring` guard and a deterministic "level ready" signal instead of the 0.6 s timer (save-data loss).
3. MA-04 host-side `is_sprinting` / `vehicle` for remote players (silently breaks every co-op client rule).
4. MA-03 noise handling in ALERT (core AI feel), then MA-09 backstage return in view.
5. MA-05/MA-06/MA-07/MA-08 farmer on `MonsterStats` + Director over all monsters + lunge fix.
6. MA-14, MA-21, MA-20 vehicle: dead rider, stateful, ram/crash numbers (before the Ch5 level).
7. MA-23, MA-24, MA-25, MA-26, MA-27 chapter flow: wiring, idempotent completion, queued level requests, run statistics, stale checkpoint, new-game reset.
8. MA-12, MA-13 doom sequence and re-evaluation on disconnect.
9. MA-15, MA-16, MA-22 battery refill, resource totals, checkpoint coverage of monsters and flashlight charge.
10. MA-10, MA-11 escalation and hiding rules; MA-18 hint ladder; MA-19 farmer vs puzzle doors; MA-17 generator.
11. Minor items MA-28..MA-46 as the matching levels are built.

---

## Краткое резюме (RU)

Найдено 2 blocker, 27 major (MA-03..MA-29) и 17 minor. Самое опасное: у ключевых предметов нет возврата через 30 с и нет «плоскости смерти» (софтлок), перезагрузка чекпоинта затирает сохранение стартовым снимком главы, хост читает `is_sprinting` и `vehicle` у клиентов (для них всегда false/null), любой шум перезапускает ALERT у коровы (она замирает), фермер вне Director и ломает любые запертые двери, а фреймворк глав не подключён (никто не вызывает `complete_chapter`, перенос предметов между главами отсутствует).

---

## Status of fixes (2026-12-13, main repo, 294 tests pass)

Fixed with tests: MA-01 (key items go home below the world or 700 m away; `ItemData.is_key`), MA-02 (`CheckpointService.quiet_for` while a reload runs), MA-03 (noise no longer re-arms ALERT), MA-04 (host copy of a client knows sprint and riding: `Player.is_riding()`), MA-05 and MA-06 in part (the Director now handles every monster: menace, peak rule, 40 s limit, dispatch; the later hunter yields), MA-07 and MA-08 (farmer numbers from GDD 9.3: speeds, 0.6 s lunge within 3 m, cone 110 degrees, 14/30 m, 60 s memory, 4 s door, own sight column and distance rate, hears only 9 m+ noise), MA-09 (no return from backstage in view), MA-12 (doom: both monsters hunt the nearest survivor at x1.3, flares ignored), MA-13 (doom re-checked when players leave), MA-14 (a dead rider frees the seat), MA-15 (spare battery, left mouse, +50 %), MA-24 (idempotent `complete_chapter`), MA-25 (a level asked for during a load is queued), MA-26 (deaths kept, play time and notebook reset on a new run, new seed for Chapter Select), MA-27 (the old chapter's save is dropped when a chapter completes).

Still open: MA-10 escalation, MA-11 hiding rules per monster (and the 0.8 s entering window), MA-16 resource planner and difficulty columns, MA-18 hint ladder timing, MA-19 farmer breaking code-lock doors, MA-22 monsters (and the Director state) in checkpoints, MA-23 chapter wiring (builders), MA-28 mic detection enum, MA-29 exhausted/climb noise, minor MA-30..46.

Fixed by the vehicles/generator/flashlight pass (with tests `test_vehicle_rules`, `test_generator_p10`, `test_flashlight_rules`, one added to `test_ch5_playthrough`): MA-17 (phases FUELED -> PLUGGED -> CHOKED -> RUNNING, plug and wedge refused out of order, every pull and the start make noise, running radius 25 m), MA-20 (crash -10 %, `Vehicle.take_ram` -25 % with four rams = crash, immune monsters cost nothing, car 70 / 40 km/h with a surface cap, exit only below 5 km/h for a car, car engine 20 m, bike none, horn 60 m, bell 25 m, optional `CarPursuit` hook; bike `max_speed` 14 kept by decision; the bike hard-pedal stamina cost is NOT done), MA-21 (`Vehicle.get_state/set_state`, group `stateful`, CP5.2 reload puts the car at the chase start with full health), MA-22 flashlight part (charge is in the inventory snapshot and restored; the owner syncs it to the host once a second). MA-22 monsters/Director part stays open.
Builder E3 (2026-12-13): MA-16, MA-18, MA-28, MA-29, MA-40, MA-44, MA-46 fixed with tests (tests/test_tools.gd, test_resource_planner.gd, test_mic_detection.gd, test_exhausted_noise.gd, test_flow_hygiene.gd, test_time_of_day.gd). Time of day of every chapter now comes from `game/rendering/time_of_day.gd`. Skipped as owned by other builders: MA-30..39, 41..43 (monsters, doors, vehicles, flashlight, checkpoint seed); MA-45 only cosmetic (the respawn after the load overwrites the old spawn).

Still open: MA-10 escalation, MA-11 hiding rules per monster (and the 0.8 s entering window), MA-16 resource planner and difficulty columns, MA-17 generator P10 (builder C), MA-18 hint ladder timing, MA-19 farmer breaking code-lock doors, MA-20/21 vehicle numbers and saving vehicles (builder D), MA-22 monsters and flashlight charge in checkpoints, MA-23 chapter wiring (builders), MA-28 mic detection enum, MA-29 exhausted/climb noise, minor MA-30..46.

Still open (MA-10, MA-11, MA-19 and the monster part of MA-22 are done, see the section "Monster AI and hiding pass" below): MA-16 resource planner and difficulty columns, MA-17 generator P10 (builder C), MA-18 hint ladder timing, MA-20/21 vehicle numbers and saving vehicles (builder D), MA-22 flashlight charge and hint state, MA-23 chapter wiring (builders), MA-28 mic detection enum, MA-29 exhausted/climb noise, minor MA-30..46.
### Monster AI and hiding pass (2026-12-13)
- **MA-10 done.** `game/monsters/escalation_tracker.gd` (counts escapes per zone, caps 3 headbutts and 3 farmer weak checks per chapter, reset on `ChapterDirector.chapter_changed`), wired in `MonsterDirector` (`escalation`, signal `escaped`). `Zorka.chase_lost` marks an escape (target alive; not in doom, not scripted). After 2 escapes in a zone (chapter 4+) a cow that is searching goes for a spot she SAW a player enter (`force_check`), the farmer may check one weakly cued spot per search. Level hooks: `MonsterDirector.weak_barriers_breakable()` (chapter 4 only), `MonsterDirector.rams_allowed()` (chapter 5 only), `escalation.zone_resolver` (a level may name its own zones; default is the nearest patrol point, else a 30 m grid). No weak-barrier node or ram code exists yet: the hooks are for the level builders. Escalation counters are not saved (a reload is calm).
- **MA-11 done.** `HideSpot.kind` (OTHER, LOCKER, UNDER_BED, DESK, HAY, TALL_GRASS) and `HidingRules` (locker beats the cow unless she saw you go in; tall grass and under-bed beat the farmer; farmer opens lockers). `HideController`: `is_entering()` (0.8 s, still catchable and visible) vs `is_hidden()`, `is_in_spot()` for movement/HUD/interaction; cues split into noise, habit and seen-by-monster; a noise cue fades after 8 s (`weak_cue` remains). `ConcealVolume.hides()` is now used by the base `Zorka._has_line_of_sight`, so crouching in tall plants hides from the farmer's and the cow's eyes in every level (the Ch3Zorka override is gone). An item dropped within 2.5 m of the spot a player hides in reports its noise with that player's id. The levels still place their spots with kind OTHER: set `kind` (lockers) in the level builders.
- **MA-19 done.** `Door.breakable_by_monsters`; the level builders (`Graybox.door`, `GrayBuilder.door`, barn east, Ch3 gate) make locked doors unbreakable unless asked (`breakable` argument); the farmer breaks only breakable doors on the line to his goal, standing 4 s, a 15 m bang each second; scripted `monster_open` calls (Ch2 visitor, Ch4 reveal) are unchanged.
- **MA-22 monsters part done.** `Zorka.get_state/set_state` (position, yaw, PATROL or BACKSTAGE + pause; a hunt is saved as a 20 s pause) in group `stateful`; `MonsterDirector.get_state/set_state` (`used_scares`, time to the next scare) saved under `"director"` by `CheckpointService` (2 small hunks). `FarmZorka`, `FarmFarmer`, `Ch3Zorka` opt out (`saves_in_checkpoint = false`): their levels still reset them. Flashlight charge and hint state are other builders' parts.
- **MA-30 done** (`LitArea` class and use in `_candidates`; no level places one yet). **MA-31 done** (farmer: eyes covered 3 s, hurries 10 s, immune after). **MA-33 in part** (the "ignored" input is fed from the Director; the 38 % sticky lead is left, the doc is ambiguous). MA-32, MA-34, MA-35 (monster part), MA-36, MA-37 not done.

### Builder F2 pass (2026-12-13): flashlight, vehicle ram, seed on restore, respawn, review-2 minors, sound list
- **MA-35 flashlight done.** The battery level was already synced by `Flashlight._publish_charge` / `_net_charge` (owner, once a second when it moved by 0.004; the remote copy drains by itself in between, so a teammate's low-battery flicker shows). New: `Flashlight.is_monster_near` ignores monsters that are invisible in the tree or in `Zorka.State.BACKSTAGE`. MOVEMENT_CONTROLS section 5 re-checked: 18 m / 30 degrees, 8 min, +50 % per spare battery, below 15 % dim and flicker, 4 m last-ditch beam, 10 m monster flicker, lit for monster sight, remote shadows within 20 m: all in the code. Tests: `test_flashlight_rules.gd` (backstage and hidden monster, remote low-battery flicker).
- **MA-41 vehicle ram verified.** `Vehicle._ram_monsters` / `take_ram` already skip an immune monster (no damage, no cooldown). New tests in `test_vehicle_rules.gd` drive the real `Zorka` (stunned, fleeing, flare-immune after the flee) and the real `Farmer` (stunned, hurrying, 30 s immunity, then a ram counts again).
- **MA-43 done.** `ChapterDirector.restore(saved, seed_value)` sends the saved seed with the story state; `Main._enter_saved_game` passes it BEFORE the level is built (offline and online; clients get it in the same reliable RPC that precedes the level change). The lobby path stores it in `Net.next_seed` and `Net.start_game` uses it once; `_on_game_started` now enters the saved game instead of starting a new story when a save waits. `CheckpointService.restore(level, save, with_story)`: Main passes `false`, so the story state goes out once (review m-09). Test: `tests/test_f2_mechanics.gd` builds the real Ch1 level after `_enter_saved_game` and checks that the branches lie where the saved seed puts them (it fails with the old call).
- **MA-45 done.** `Player.respawn` clears `vehicle` (test with a boarded car); `Vehicle._restore` empties the seats (test). `Main._restart_spawn()` gives `revive_all` the last checkpoint's spawn instead of the old level's `spawn_point`.
- **Review-2 minors done:** m-04 (`_unlock_players` remembers who was riding: a rider who left during the scene is not locked), m-05 (`Ch5Finale._finish` cancels the scene on every peer through `_end_scene` rpc), m-06 (`CutscenePlayer.skip_peers`: only peers that were told to start count for the skip), m-09 (restore goes out once), m-10 (`ChapterDirector.complete_chapter` removes the save file; `save_path` var, never the real file from a test). M-01 and M-02 climb noise were already fixed in the tree (`CutscenePlayer.ensure` in Ch1/Ch2 `_ready`, `Player._report_climb` rpc).
- **Skipped (not mine or a decision):** M-02 Ch4 climb `is_local`, M-03 HideSpot kinds, m-01, m-02, m-03, m-07, m-08, m-14 (monsters, doors, levels: F1); m-11 (mic detection is a per-player setting by design, MOVEMENT_CONTROLS section 11; a host-side override would be a design change); m-12 (GDD text edits), m-13 (git add of files, not a code change).
- **Sound placeholders:** listed in `docs/SOUND_TODO.md`.
### Wiring pass: hooks used in play (2026-12-13, builder F1)
Tests: `tests/test_mechanics_wiring.gd`, `test_weak_barriers.gd`, `test_monster_senses.gd`, `test_ram_rule.gd`, `test_door_requests.gd`.
- **MA-19 / m-14 wired.** The non-puzzle doors of the farm are built with `breakable = true` (barn: Hatch, Milking, Kitchen, Office; house: Kitchen/Living hall, Bedroom, Study, KitchenLiving; cellar: Cold). Puzzle doors (Niche, Back, Cellar, Closet, GeneratorShed) stay unbreakable. **Limit:** no plain door starts locked today, so in play the farmer opens them as before; the 4 s break happens only if a script locks one (tested with a locked plain door built by `GrayBuilder`). A broken door is `open` + unlocked in `Door.get_state`, so a checkpoint after the break keeps it open and one before it puts the lock back (tested).
- **MA-10 hooks wired.** `WeakBarrier` (`game/ch4/weak_barrier.gd`, group `weak_barriers`, `stateful`): barn north planks (a 4.2 m gap in the north wall that used to be a solid wall: nothing a player needs), yard hay stack, gate crates. They break only when `MonsterDirector.weak_barriers_breakable()` (chapter 4) and the barrier's zone is escalated (2 escapes); a charge breaks at once, pushing for 1.5 s otherwise; a bang of 18 m. Saved in checkpoints. A test keeps them 2.5 m clear of every item, door, checkpoint, the spawn, hatch, gate and bell. `rams_allowed()` now syncs the chapter itself.
- **Ch5 ram unified.** One rule: `CarPursuit.ram(vehicle, rammer)` (chapter 5 only through the Director; no Director or no story director = allowed; `Vehicle.take_ram` 25 %, four wreck; `shed_speed(ram_slow)`). `Ch5Chase` and `CarPursuit._on_ram` both call it; the old `vehicle.hurt(ram_damage)` and the second speed cut in `_ram_fx` are gone. A test pins `DifficultyTable.rams_to_crash`, `Ch5Rules.ram_damage`, `Vehicle.RAM_DAMAGE/RAMS_TO_CRASH` to the same numbers. The flare fall-back (40 m) lives in `Ch5ChaseModel.flare_hit`, used by both.
- **MA-30 done in play.** `LitArea` got `lamps` (it counts only while one lamp is on). Farm: 7 floodlight pools (16 m), `BarnLit`, `HouseLit`, `CellarLit`, all dark until the power is on. Chapter 2 has no monster that looks at the player (the visitor is scripted), so no area there.
- **MA-32 done (small).** `ItemData.burn_seconds` (hand flare 60 s); `WorldItem.throw()` lights it (`ignite`, group `burning_flares`, consumed at the end, put out by a restore); `HandFlares` helper; `Zorka._react_to_flares` keeps the cow 3 m away, `Farmer._flare_drawn` sends him to a burning flare within 35 m once per flare. No hand flare is placed in a level yet and there is no flame light or sound for it.
- **MA-34 done.** `Zorka._meters` (one sight meter per player; `sight_meter` reads the fullest, writing 0 empties all); a full meter picks that player. `_has_line_of_sight` casts head, chest and feet (lower when crouched).
- **MA-33 left.** The GDD names no "leader is ignored" rule (the only ignored players are the dead and the hidden and silent), so nothing was added; the 38 % sticky lead stays as documented above.
- **MA-36 done.** `MonsterDirector.SCARES_BY_CHAPTER` (3, 4, 5; chapters 1-2 none; no story director = the default list), used list cleared on `chapter_changed`; 6 new keys in `localization/audit.csv` (en+ru).
- **MA-37 done.** `MonsterDirector.difficulty_for` builds the table once; a changed head count is pending until a checkpoint (`CheckpointService.reached`), a restore (`set_state`) or a new chapter. `Zorka` reads the Director's table (own per-count table only when there is no Director).
- **MA-38 done.** `Door.may_slam` (alive, sprinting, on foot, not in a hiding spot, within 3 m) checked by `_request_slam`, which also matches the sender by authority instead of by name; `Interactor.accepts_request_from` (owner, host, alive) for interact and hold requests.
- **MA-39 done.** `Door._send_state` sends `is_locked` first.
