# PROJECT_CONTEXT — memo for future chats (keep it to one page)

Last updated: 2026-12-10 · **Current stage: Stage 1, in progress.**

**Stage 0 status**
- **0.1 Tools: done.** Git 2.55, Git LFS 3.7.1 and Godot 4.7.2 Standard. The console exe for headless checks is `D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`.
- **0.2 Project: done.** `project.godot` is in `D:\CowHorror`, with the full folder tree from TECH §2. `.gdignore` is in `docs`, `art_source`, `audio_source` and `builds`.
- **0.3 Settings: done and verified headless.**
  - Typed warnings: untyped = Error.
  - 60 Hz physics with interpolation; 1280×720.
  - 34 input actions with physical keys.
- **0.4 Git: done.**
  - LFS is installed locally (`.gitattributes`).
  - Commit `b6d3d4f` is on `main` and pushed to the private repo https://github.com/NuraliKuzhagaliev/CowHorror.
  - **No backup of `art_source` / `audio_source`, by the developer's decision** (revisit at Stage 6).
- **0.5: done, committed on branch `stage-0-setup` (not pushed).**
  - `README.md` is written.
  - **GUT 9.7.1 is installed and enabled** (`addons/gut`, `[editor_plugins]` in `project.godot`).
  - First test `tests/test_sanity.gd`: 3/3 passed from the CLI and in the GUT panel, Output panel 0 errors / 0 warnings (2026-12-10).
  - Optional gdtoolkit: not installed (ask first: it's a pip install).
- **0.6 Pipeline test: done.** `levels/test/pipeline_test.tscn` (the main scene) shows the Blender cube with the Krita 64×64 texture and Russian text in PT Sans, PT Mono and Caveat.
- **Stage 0 check (2026-12-10):** independent review passed and its findings are fixed; `stage-0-setup` is merged into `main` and pushed.
- **Stage 1: done** (2026-12-11), committed and pushed on `stage-1-player` (not merged into `main`). `core/main.tscn` is the main scene (640x360 SubViewport). Walk 3.74 m/s, jump 0.9 m after the developer's feel checks. Review findings fixed, GUT 43/43. Deferred: interaction outline and hold actions, noise events, dither/fog, settings menu.
- **Stage 2: in progress** on `stage-2-network`. Done: `Net` autoload, spawning one player per peer, position/turn/crouch sync with `NetInterpolator`, a development Host/Join menu (shown after Esc), `--host` / `--join` arguments; checked with two processes on one PC, GUT 51/51 (uncommitted beyond `net.gd`). Doors, slam, the switch, locked-door messages and flashlights are shared (host decides), checked with two processes (2026-12-11); the developer confirmed movement sync works. Lobby (task 3) done: 4 character slots, Ready, host Start, no joining after Start; checked with two processes and real clicks, GUT 58/58 (2026-12-11). Level switching with a loading screen (task 9, two sandbox rooms, host's 'Next room' button) and leave messages (task 10) done, checked with two processes, GUT 59/59. ENet timeouts (5-10 s), ping in the status line and the F3 overlay v1 (task 11) done, GUT 60/60. 4-player test on one PC passed (task 13 locally; 2026-12-11). Timur has a temporary prototype model, to be replaced by our own low-poly models (Meshy, reduced in Blender to 4,000 triangles / 512 px, above the style budget of 800-1,500 / 256 so the face reads; no skeleton yet, `assets/models/characters/timur.glb`; licence row in `RISKS_BUDGET.md`). Independent networking review (2026-12-11) done; fixed: red errors on room switch (bodies are now moved, not respawned), refused joiners are told why, stale HUD prompt, lobby buttons before joining, silent host/join failures; GUT 62/62. Left open: `_request_interact` allows 3.5 m with no line-of-sight check (design says range + 0.5 m); one harmless ENet 'Unable to send' line can appear on the host when several players quit at the same instant. Not yet: remote animation (task 6), internet test (12), 4-player test (13), stage review (14).

- **Outside help (2026-12-11):** a friend of the developer builds the Stage 6 art "Barn — East Wing" kit in Blender (no Godot), following `docs/briefs/barn_kit_brief_ru.md`. Deliveries are zips with `.glb`, `.png`, `.blend`, previews and `ASSETS.md`; check each against the brief. The friend's credit name and any AI or third-party sources go into the `RISKS_BUDGET.md` §4 license table.

## What we're making

**CowHorror** (working title) is a co-op first-person PS1-style horror game for Steam.

| Item | Decision |
|---|---|
| Players | **1–4.** Solo = the host alone, same code. |
| Length | 2–2.5 h, 5 chapters |
| Price | **$2.99** |
| Languages | EN + RU, text and voice |
| Release | Full release, no public demo |
| Setting | A fictional steppe, August 2006 |
| Monsters | **Zorka** (the cow: hunts by ear, bell, can't fit through doors) and **the farmer** (a 2.5 m hulk: hunts by sight, opens doors) |
| Characters | 4 playable (Timur, Alina, Danil, Kira) + NPC Arman (disappears in Ch1) |

## Key technical decisions

- **Engine:** Godot **4.7.2** Standard, GDScript static typing (untyped declaration = error), Forward+ / D3D12 (Vulkan if the Steam overlay fails), Jolt physics, physics interpolation on. **Don't upgrade to 4.8 mid-project.**
- **Network:**
  - Host-authoritative. Players own their own bodies (authority in `_enter_tree`); the host owns monsters, items, doors and puzzles.
  - Transports: Offline (solo) / ENet (development) / `SteamMultiplayerPeer` (GodotSteam GDExtension ≥ 4.24, app 480 until our own ID).
  - Levels swap inside a fixed `Main` scene through a `LevelSpawner`, with a ready handshake.
- **Voice:** Steam Voice through GodotSteam, sent by RPC, played in 3D; the host measures loudness for the monsters. Fallback: TwoVoip.
- **Look:** a SubViewport at 640×360 with integer scaling; one `psx_lit` shader (snap + UV affine); per-pixel lights; dither post-process in 2D; volumetric fog.
- **Saves:** checkpoint snapshots of `stateful` nodes → `user://saves/save_1.json` (host). Continue = the last checkpoint. Chapters 4 and 5 share one level; items carry over between chapters through `CarryOver` nodes.
- **Vehicles:** arcade first; physics only if it passes the Stage 8 test.
- **Death (owner, 2026-12-22; replaces every older doom rule below):** a dead player watches a living friend and gets up at the next checkpoint; the last checkpoint loads only when nobody is alive (alone: at once). Code: `DeathDirector`.
- **Approved rules (2026-12-10):** solo has the same monster strength as a duo, fewer flares and more scares.

## Developer profile

- **Experience:** a beginner. Programming 0, Blender modeling 1, rigging 0, Krita 1, audio editing 2, music 2.
- **Time:** 20+ h/week, sessions as long as needed.
- **PC:** i7 13th gen, RTX 4060 8 GB, 16 GB RAM, Windows 11.
- **Testing:** 1–3 friends available weekly. Has GitHub.
- **Budget:** $0 except the $100 Steam fee. AI-made content (art, sound, text, translation, voice) is allowed for now. The developer will say when a human takes over the work (changed 2026-12-10).

## Working rules (from the developer)

- **Language:** chat in **English**, with a **short Russian summary after each document**. Documents, code and comments in English. No jargon; exact click-by-click steps.
- **Who does the work (2026-12-10):** Claude does all the hands-on work (Blender, Krita, Godot) and reports the result; click steps only for what only the developer can do. Don't ask unnecessary questions; continue. Approvals for commit, push, merge, downloads and payments still apply.
- **Work style:** small pieces. After each step or stage: what you should see when you run it, and what to do if you don't.
- **Honesty:** if unsure about Godot 4.7, check the docs and say so. Don't inflate the scope; warn when an extra would break the timeline.
- **Records:** write every decision into the docs. All files live in `D:\CowHorror`.
- **Git:** a branch per stage, Conventional Commits, no commit, push or merge without the developer's OK. An independent review agent checks each stage.
- **Godot's editor is in Russian.** Name both versions: the plugins tab is «Модули», AssetLib is "Asset Store", Output is «Вывод». The developer sends screenshots; read them.
- **Godot must be closed** before editing `project.godot` by hand.

## Documents (in `docs/`)

| File | Contents |
|---|---|
| `GDD.md` | Design, monsters, puzzles, difficulty, scope/MVP |
| `SCRIPT.md` | Beats, dialogue, documents, endings |
| `MOVEMENT_CONTROLS.md` | Player numbers, controls, network ownership |
| `ART_AUDIO.md` | Look, assets, sound |
| `TECH_ARCHITECTURE.md` | Code structure |
| `ROADMAP.md` | Stages 0–21 with tasks |
| `RISKS_BUDGET.md` | Risks, budget, **license table**, Steam checklist |
| `RESEARCH.md` + `research/` | Sources |

## Open items (waiting on the developer)

1. **Steam payout country and route.** Must be confirmed **before** paying the $100 fee (target: Stage 9). See `RISKS_BUDGET.md` §2.
2. Voice scope: about 200 lines per language, or the lean version (barks only).
3. The final title (before Stage 13).
4. Voice actors for EN and RU (before Stage 16).
5. A short prologue demo only if wishlists stall below 3k. **This is the developer's call.**

## Stage log

| Date | Stage | Result |
|---|---|---|
| 2026-12-10 | Planning (Steps 1–5) | Docs v1.0 written; research saved |
| 2026-12-10 | Step 5 review | Independent review found no blockers; its 19 findings were fixed in docs v1.1 |
| 2026-12-10 | Decisions | The developer approved the four plan changes (Continue, doom for 3–4, vehicles, solo tuning) |
| 2026-12-10 | Stage 0 | Done: project, Git, GUT, art pipeline test; review passed |

## Player models (2026-12-11)

- All four characters have their own low-poly model, skeleton and six animations (idle, walk, run, crouch_idle, crouch_walk, jump) in `assets/models/characters/`. No photographs are used. The developer approved Timur's face; the other three are waiting for their OK.
- Built by `art_source/characters/lowpoly/` (`build_psx.py`, `head.py`, `cast.py`). Run in Blender: `blender -b -P art_source/characters/lowpoly/build_psx.py -- <render_dir> assets/models/characters`. `art_source/` is not in git, so these scripts exist only on this computer.
- `game/player/character_animator.gd` picks the animation for other players' bodies. Checked with four copies on one computer.
- Open: about 2,400-2,650 triangles and several textures per character (ART_AUDIO asks for 800-1,500 and one 256x256); no first-person hands.
- Done (2026-12-11): own body and legs in first person (head hidden, its shadow kept); others see the head turn first and the body follow after 50 degrees (`body_turn.gd`, `head_look.gd`). Each model has a separate `Head` mesh.
- Next: Stage 3 (Steam and voice). The developer's friend is building the map; the file is not here yet.

## Stage 3 - Steam and voice (started 2026-12-11, branch `stage-3-steam`)

- GodotSteam GDExtension 4.24 (MIT) in `addons/godotsteam/`, Windows 64-bit files only; its updater plugin is not installed. `steam_appid.txt` (480, development only) must never ship with a build.
- Done: `autoload/steam_service.gd` (a child of `Net`, not its own autoload), friends-only lobby, invitations (overlay and an in-game friends list), `SteamMultiplayerPeer` transport, push-to-talk on V, 3D voice from the character (10 m to 30 m).
- Checked on this PC only: lobby creation, hosting, starting and leaving through Steam; direct-IP play still works. 72 tests pass.
- Not checked: a second person joining through Steam, hearing real voice (the microphone was never started), the overlay, bandwidth.
- Later the same day: microphone modes (hold V / always open / off), mic meter and "Monsters hear me" in the temporary menu, voice loudness to a noise radius (`VoiceChat.heard`, not used until NoiseSystem). An independent review ran; its findings 1-6 are fixed.
- Not done: dead/alive voice routing (needs Stage 4 death), the Steam Voice decision (needs a real call), a ping/bandwidth reading over Steam.
- **Developer's decision (2026-12-11): tests with other people wait until the end.** Deferred: joining by invitation, hearing voice, the overlay, Steam host leaving, internet and bandwidth tests, export builds for a friend.

## Stage 4 - Core gameplay systems (started 2026-12-11)

- Tasks 1-3 done in the sandbox: `ItemData` and `WorldItem` (`game/items/`), four slots plus hands, drop (G) and throw (hold left mouse), heavy canister (speed x0.7), items fall where a leaving player stood. The host decides everything.
- Item noise is emitted as `WorldItem.made_noise`; nothing listens until NoiseSystem (task 5).
- Checked with two copies on one PC. 83 tests pass. In 1 of 7 runs the client's bottle slot stayed empty; not reproduced since, cause unknown.
- Item models: all 31 carriable items and evidence E1-E7 have own scripted low-poly models (`art_source/items/build_items.py`, git-ignored; it writes `assets/models/items/*.glb` and `game/items/data/*.tres`). All lie in the sandbox for review. The flashlight, phone, flare pistol, matches and other items have a look only; their use is not implemented yet. The look outline from MOVEMENT_CONTROLS section 7 is not made, so tiny items are hard to spot.
- Task 4 finished: two-person carry for the ladder and car battery (E on the carried item; both walk at full speed; G or walking more than 3 m apart lets go).
- Task 5 done: `NoiseSystem` (host only, F3 shows spheres in debug builds), `FootstepEmitter` on every peer, surfaces from the `surface` metadata of a floor (test strips in the sandbox, east side), noise from doors, items and voice. Step sounds are our own placeholders (`tools/make_step_sounds.py`). Nothing listens to the noise until the monsters.
- The object in view now glows faintly (MOVEMENT_CONTROLS section 7 asks for an outline; refine in the art pass).
- Tasks 6-8 done (2026-12-11), checked with two copies on one PC:
  - Hiding: `HideSpot` (locker, bed, hay: placeholder boxes in the sandbox, north wall) + `HideController` on the player. E enters (0.8 s) and leaves (0.6 s), the look is limited to +-60 degrees, the flashlight is forced off, Space holds the breath (12 stamina per second), running out gasps (6 m noise). `has_cue` on the controller is set on the host when a hidden player talks or gasps; monsters will read it in Stage 5. Not done: "monster saw you enter" and "same spot 3 times" cues (need monsters).
  - Interactable kinds: `TAP`, `HOLD`, `COOP_HOLD` (two players at once); the host measures time, a ring shows on the HUD. Test levers in the sandbox west side. Boost: `BoostSpot` + `Climbable.boost` (a 2 m block in the sandbox).
  - `SeedService` (the host picks a seed at game start; same seed, same codes) and `CodeLock` with a keypad: the code never leaves the host, 5 wrong tries lock it for 10 s, a solved lock opens its door (sandbox: door at the north wall, code from the seed, shown nowhere until the notes in task 9).
- Tasks 9-10 done (2026-12-11), checked with two copies:
  - `Notebook` (team-wide, host fills it): objective + notes. Hold Tab to see it; E on a note (`NoteSheet`) opens a reader page, E or Esc closes it. A note may show a lock's code as {code}, taken from the seed (sandbox: the paper near the north door, code for the keypad).
  - `DialogueDirector` + `BarkLimiter`: one bark per 8 s per character, one per 3 s for the team, skipped while that player talks, solo/group and per-character line variants (`BARK_X_S`, `_G`, `_TIM`...). Subtitles show the speaker's name in colour (setting `Settings.subtitles`). No voice files yet: lines play `assets/audio/voice/<locale>/<id>.ogg` once they exist.
  - Lesson: two nodes with the same name under one parent crash the test run (I named a new sandbox node `Note1` next to an existing item `Note1`). Check names when adding nodes by hand.
- Tasks 11-12 done (2026-12-12), checked in two copies and across two solo launches:
  - Everything that changes in play is in the group `stateful` with `get_state()` / `set_state()` (doors, world items, code lock, levers and switches). New stateful objects must do the same. Inventories are saved by character; the notebook and the seed too.
  - `CheckpointService` + `Checkpoint` (an Area3D, sandbox south-west corner) write `user://saves/save_1.json` (temp file, then rename). `SaveData` checks the version and every field's type; a broken file gives "Save damaged" and never a crash.
  - Temporary menu buttons: Continue (from the file) and Reload checkpoint (host). A reload puts the world back for every peer and places players at the checkpoint; items of a missing character are put down at the spawn.
  - Not done: Chapter Select, monsters' start positions (no monsters yet), profile.json.
- Tasks 13-14 done (2026-12-12), checked in two copies:
  - `DeathDirector` (host decides) + `Spectator`: a dead player has no body or collision, drops what they carried, and sees through a living teammate's eyes (left/right mouse button switches). The dead hear everyone, the living never hear the dead, and dead players make no noise for monsters.
  - Doom: dead players at least half of the team (2 -> 1, 3 -> 2, 4 -> 2). Placeholder sequence of 6 s with a message, then the survivors are caught, fade, and the last checkpoint is reloaded. Reaching a checkpoint first revives everyone and cancels the doom. Solo: death restarts at once. Temporary menu button "Kill me (debug)". No checkpoint yet means a restart of the level.
  - Not done: the monsters' doom behaviour (bellow, ripped hiding spots), the first-person attack animation, a console command `kill`/`doom`.
- Tasks 15-17 done (2026-12-12): 134 tests pass; menus checked by screenshot, tools by unit tests only (no two-copy probe).
  - Pause menu (Esc): Resume, Settings, Multiplayer (opens the old test tools), Quit. Settings (volumes, mouse, FOV, invert Y, crouch toggle, head bob, shake, subtitles, hints, PS1 jitter/affine/dither/vignette) save at once to `user://settings.cfg` via `Settings.apply()`. Buses SFX/Voice/Music are created at runtime. PS1 values are stored and set as global shader parameters, but no shader reads them until Stage 10.
  - Hint ladder: `HintDirector` (host) writes a notebook page for a puzzle unsolved after 3, 6 and 10 minutes (`hint_keys` on the puzzle; only the code lock has them so far). Reload of a checkpoint restarts the waiting.
  - Tools: `ItemData.tool` (FLARE_PISTOL, FLARE_AMMO, FIRECRACKER). Left mouse with the pistol in hands fires a hitscan of 25 m that calls `on_stunned(5.0)` on the first hit object or parent that has it (monsters will implement it); it spends one flare from the slots. A firecracker bangs 35 m 2 s after it leaves the hands. Bottles and other items now really report their noise to `NoiseSystem` (it was not wired before).
  - Not done: hand flare fire/light, the flare's visible trail, hints for more puzzles, `build_items.py` does not know the new `tool` fields (art_source is not in git; the .tres files were edited by hand).
- Independent review of Stage 4 (qa-engineer, 2026-12-12) found 7 issues; all fixed, 140 tests pass:
  saves are validated much harder (level range, finite spawn, inventory and notebook types, no `..` or absolute paths, `set_state` tolerates missing or wrong keys); Continue/Reload now revive the dead and cancel a doom; only a throw lights a firecracker (dropping or dying with one is safe, one fuse per item); the dead cannot use item RPCs and the pistol has a 0.6 s cooldown; `request_kill` only works on yourself (and in debug builds); doom is rechecked when a player leaves; spectators see the watched player's view direction; settings reject NaN.
  Still open (speculative, not seen in play): the reload waits a fixed 0.6 s for the new level instead of the loader's signal; a late joiner would not get doom/dead state (joining after Start is refused anyway).
- Next: 18 (network test with friends, postponed to the end), then Stage 5 (cow AI, herd, Director).

## Stage 5 progress (2026-12-12)
- Done so far: tasks 1 (own box-built placeholder cow, no download, so no license to record), 2 (arena nav mesh baked at load, agent 0.7 / 1.9, patrol points in group `patrol_points`), 3, 4, 5, 6, 11, 14 and the base of 7, 10 and 15.
  - `game/monsters/zorka.gd`: states PATROL, ALERT, INVESTIGATE, CHASE, WINDUP, CHARGE, RECOVER, SEARCH, STUNNED, FLEE. Host thinks; clients get the pose by unreliable RPC every 3 ticks and interpolate. Debug label over her head in debug builds.
  - Hearing = `NoiseSystem.noise_made` x the table multiplier, investigates with a 2-4 m error. Sight = 100 deg cone, 10 m dark / 20 m lit, 3 m all around for runners, line of sight ray, meter fills in the table's cow time. Hidden or dead players are not seen.
  - Chase 4.8 m/s, charge 8.5 m/s straight (0.8 s wind-up, 2.5 s max, wide turns, 2 s recovery, 6 s cooldown), kill within 1.5 m through `DeathDirector.kill`. Flare: stun 5 s, flee 10 s, immune 30 s.
  - `TargetSelector` (score weights, +20% sticky, 15% lead for 1.5 s) and `DifficultyTable` (1-4 players) with unit tests.
  - Test level `levels/arena/arena.tscn` (third entry of `Main.LEVELS`; wall with a 7 m gap and a 1 m gap).
  - Checked: 13 unit tests; one solo run (she heard noise, went through the wide gap, charged, killed); two copies (client sees the same states and positions).
- Not done yet: bell and bellow/breathing sounds (only the `bell_ringing` flag), backstage points, hiding checks and locker headbutt (tasks 8-9), distraction lures beyond plain noise, Director (12), herd cows (13), friends playtest (16).
- Tasks 9, 12, 13 done (2026-12-12), 167 tests pass; in-game only a smoke run (arena loads, no errors; the herd alarm by sprinting was NOT reproduced in a run because the probe cannot fake sprinting, only unit-tested):
  - Hiding checks: cues = she saw the player enter, a noise she heard from inside (voice, gasp, dropped item), or the same spot 3 times in a row (`HideController.REPEAT_CUE`). While searching or investigating within 8 m of a spot with a cued occupant she rolls once per 20 s against `DifficultyTable.hide_check_chance`; success = state CHECK_SPOT, she goes to the spot and the occupant dies. A noise 6 m or more from the spot pulls her away (the teammate distraction). `Zorka.checks_enabled = false` is for Chapter 3. The locker headbutt escalation (after 2 escapes) is not done.
  - `MonsterDirector` (host, child of Main): menace per player (+15/s seen within 15 m, +30/s chased, -5/s otherwise), peak rule (above 85 or a chase over 40 s -> `Zorka.go_backstage`, pause from the table, she teleports to the backstage point that no player can see), dispatch of an idle cow every 20 s to the patrol point nearest the least recently pressured player, and three placeholder scare events (messages only, once each, ×1.5 solo). Backstage points are group `backstage_points`. Not done: "no pincers" (only one monster exists), real scare events with sound/visuals, chapter lists.
  - `HerdCow`: box cow, head follows players within 8 m, moos (30 m noise, kind HERD, 8 s cooldown) when a player within 4 m sprints, shines a light at her, or a thrown item lands near. Five in the arena at the south wall (too far from Zorka to draw her in the test arena). Ear tags exist as a number only (puzzle P7 later).
- Still open in Stage 5: sounds (bell, bellow, breathing, moo), distraction lures (beyond noise), friends playtest and tuning (16), independent review and docs (17-18).
- Independent review of Stage 5 (qa-engineer, 2026-12-12): 175 tests pass after the fixes; arena run still ends with her catching the player.
  Fixed: hidden players can no longer be caught by walking up (and are dropped from candidates); gore needs same level (1.5 m), line of sight and 1.5 m; INVESTIGATE times out (15 s), stuck detection while walking, SEARCH starts at the noise position; a noise at the checked spot no longer saves the hider; sight meter resets after a catch or stun and a fresh chase starts from the seer's position over visible players only; Director rates retuned (seen +4/s, chased +3/s, fall -2/s: peak after ~28 s of chase) and menace of dead players forgotten; menace rises within 15 m OR with sight; give-up now patrols the nearby zone 60 s then rests backstage; she vanishes backstage only when no player can see her; body box 1.4 m; only the nearest herd cow moos for an item noise; difficulty table cached.
  Left open: `recently_ignored` input of target score is always 0; every hiding spot type is treated alike (no per-monster rule); the same-spot counter is not reset per chapter; sticky bonus makes the real switch lead about 1.38x (ambiguous in GDD); a pose RPC may reach a client before its level is loaded (log noise only); arena bakes the nav mesh on clients too.
- Task 8 sounds (2026-12-12): `tools/make_cow_sounds.py` makes our own placeholder sounds (cow_bell, cow_bellow, cow_breath, cow_moo; no downloads). Zorka plays them from her state on every peer (bell every 0.5 s while moving and not listening, bellow on ALERT and WINDUP, breath while hunting); herd cows moo. Checked by tests only (`sound_log`, `moo_count`); not listened to by ear. Bus SFX, so the settings slider works.

## Stage 6 progress (2026-12-12)
- Tasks 1-5 done as a graybox (no separate paper sketch; the layout is in the header of `levels/barn_east/barn_east.gd`): level `levels/barn_east/barn_east.tscn` (4th entry of `Main.LEVELS`, dev menu button "Barn slice (East Wing)"). The level is built by script like the arena: yard 80x75, barn 28x30 with a 2.4 m open far-end doorway (south, where players spawn) and the gate (north), six stalls with herd cows, milking room and office with 1 m doors (too narrow for Zorka), hayloft above the northern stalls, nav mesh baked at load, patrol and backstage points, hiding spots (office locker, loft hay, straw bed), CP4.1 in the aisle (saves level index 3).
  - Flow: read the milk board (3 cow names) -> read their ear tags -> type the 3 digits on the tank lock (P7) -> niche opens -> Fuse A. Lean the ladder (heavy, two-person item from the west corridor) at the loft foot (P8; the ladder is a ramp that appears, after the nav bake, so she cannot climb it) -> Fuse B at one of 3 loft spots by the seed. Both fuses in the office fuse box (`ItemSocket`, simplified P11, no colours) = power on = lamps + gate opens -> walking out through the gate = win card with the time.
  - New pieces: `ItemSocket` (counts placed items, stateful, saved), `Inventory.find_item`, `NoteSheet.extra_codes`, seed-driven ear tags (`BarnEast.ear_tags/chosen_cows`, follow the seed even if it changes after load).
  - Checked: 12 unit tests incl. save round trip, nav path through the far doorway and no path into the office, power/gate/win; screenshots of the yard, aisle, milking room and stalls. Not checked: a full playthrough by hand, two copies, Zorka behaviour inside the barn, FPS.
- Still to do in Stage 6: playtests (6, 19, 20), the PS1 shader and atmosphere (6a, 6b), art (7-13), audio (14-16), main menu (17), performance (18), clip (21), review (22-24). Art tasks that need Blender/Krita work are done by me as scripts (own models, no downloads).
- Held items fixed (2026-12-12, after a developer report: an item sank into the player's groin): the item was glued to the camera, so looking down pushed it into the body. Now `HeldPose` holds it in front of the body: the hands follow the turning fully but only 30% of the up/down tilt (`HeldPose.PITCH_FOLLOW`), so it stays ahead of the body and above the knees at any pitch (tested). Own view: `ViewmodelArm` (own boxes, only for the owner) shows nothing while the hands are empty; with an item selected the right hand rises from below the picture and holds it (both hands for a heavy item, carried against the chest); with the flashlight on and nothing in hand a small torch is shown in the hand. Others' view: the item is at the right hand of the model (`CharacterAnimator.hand_point`, a point on the `forearm.r` bone; checked by screenshot) or against the chest if heavy. Putting an item away slides it to the hip/below the picture and shrinks it over 0.2 s; drawing reverses that. Not done: walls still cut through a held item when the player stands against them (no separate viewmodel layer); other players' carry pose has no arm animation (arms hang while the item floats at the hand); the character's own hand does not close around the item.
- Task 6a (PS1 shader v1, 2026-12-12): `assets/shaders/psx_lit.gdshader` (vertex snapping to the 320x180 grid, affine UV warp, nearest filter, per-pixel light so flashlight shadows work) and `PsxMaterial.apply_to` (swaps plain StandardMaterial3D for it when a level loads and when a character model is built; transparent, glowing, both-sided, tri-planar and normal-mapped materials stay). Lesson: in a Godot vertex() `POSITION` must be written on every path once it is used, or the vertex lands at the origin and the picture tears into fans. Meshes longer than 6 m are not snapped (`PsxMaterial.MAX_SNAPPED_SIZE`): their corners would sweep across the screen. `Settings` now remembers its own shader globals (the list call works only in the editor).
- Item bar (2026-12-12): `ui/hud/hotbar.gd` replaces the text line at the bottom: four slots with the number and item name, the chosen one lifted and bright (0.15 s tween); a heavy item shows one wide slot. `Hud._show_inventory` feeds it. No item icons yet (names only).
- Arman, the fifth friend (NPC who dies in the opening cutscene): model `assets/models/characters/arman.glb` (built by the same Blender pipeline: `art_source/characters/lowpoly/cast.py`, entry in LOOKS/BUILD/painter; orange windbreaker, dark jeans, white trainers; not in `PlayerRegistry.CHARACTERS`, so nobody can pick him), scene script `game/npc/arman_npc.gd` (`ArmanNpc.play(&"idle"|&"walk"|...)`). No death animation yet: the cutscene will need one (a fall/ragdoll) when it is written.
- Music (placeholder, math-made by `tools/make_music.py`): drone, chase layer, barn ambience; `game/audio/music_director.gd` (child of Main) fades the chase layer in with the local player's tension (distance to Zorka, hunting states), every peer on its own from the replicated cow state.
- Stage 6 task 6b (2026-12-12): `assets/shaders/psx_post.gdshader` is set on the `Screen` container in `Main._ready`: 5-bit colour with Bayer dither (`psx_dither`) and vignette (`psx_vignette`), both from Settings. The barn level has thin depth fog (not volumetric: cheaper; flashlight beam fog can come later). LUT slot not done.
- Graphics levels (2026-12-30): `Settings.quality` is `Quality.VERY_LOW/LOW/MEDIUM/HIGH` (0 to 3), chosen by name in the settings menu; everything a level changes stands in one table, `core/graphics_levels.gd`. Files from before (no `settings_version`) counted Low as 0 and are moved up by one when read. Frame limit (60 by default, 60 at most in menus), vertical sync and a frame counter: `core/frame_pace.gd`. A first start takes the level from the kind of graphics card. No level may show more in the dark than another. How to measure and what costs what: `docs/research/polish_2026-12-30/P1_performance.md`, `tools/bench/`.
- `RoomReverb` (game/audio) puts a reverb on the SFX bus while the barn level exists. Footsteps per surface already existed.
- Main menu (`ui/menus/main_menu.gd`): shown only on a real launch (not for tests/probes, which run with `-s` or headless): Play solo (barn slice), Continue, Host through Steam, Join by address, Settings, Quit. The Esc pause menu and dev menu stay.
- Stage 9 start (2026-12-12): `game/monsters/farmer.gd` (`Farmer extends Zorka`, same brain with `speed_scale` 0.6, a lunge instead of the charge (1.8-4.5 m, 6 m/s), 2.5 m grey placeholder body, hum sound from `tools/make_music.py`). `Door.monster_open(from, breaks)` and group `doors`: the farmer opens doors in front of him, breaks locked ones (stands 1.2 s, loud, `doors_broken`), and is slowed to half for 1 s after a doorway (stand-in for ducking: no animation). One-hunter rule: `MonsterDirector.may_hunt(monster)` blocks a second monster from starting a chase, `_enforce_single_hunter` makes a late second hunter yield; the farmer is sent to the least-pressured player only while the cow is not hunting. Arena has `with_farmer`. Checked by a solo probe in the arena (cow + farmer, 40 s, noise bursts): 0 ticks with two hunters, the farmer did hunt. NOT done from Stage 9: navmesh layer for his size (he uses the cow's mesh), hand-flare lure/stun tuning for him, the two-monster doom sequence, balance with friends, a real model.
- Stage 8 start, arcade vehicles (2026-12-12): `game/vehicles/vehicle.gd` (`Vehicle.create(Kind.BIKE|CAR)`; bike 1 seat, car 4). E sits you in the first free seat, E again (or the interact key while riding) gets you off; the driver's peer is the network authority and sends the pose (unreliable, every 2 ticks), others smooth it; riders are carried by their own peer (`Player.board/leave_vehicle/_ride`), can turn their head up to ±2.4 rad. Seats are decided by the host (`_apply_occupants`), freed when a peer leaves. Engine noise reaches the monsters (`NoiseSystem.Kind.ENGINE`, host-side from the replicated speed). A head-on hit at 9 m/s or more stops the vehicle and throws a bike's rider off ("MSG_CRASH"). Arena has a bike and a car. Checked: unit tests, solo drive/steer/crash probe, two-copy probe (host drives, client takes seat 2, both see the same car and riders, client gets off). Decision so far: arcade version only; the physics (VehicleBody3D) attempts, throwing from the window, car health/ramming and Zorka speed matching are NOT done; not tried with lag.
- Extras added 2026-12-12: vehicle health (bike 40, car 100; crash damage 4 per m/s, ramming a monster above 6 m/s stuns it 3 s for 15 damage, wreck throws everybody out and cannot be boarded: `Vehicle.hurt`, `_ram_monsters`); Zorka matches a vehicle's speed (x0.9, cap 12.5 m/s: `Zorka.chase_speed_for`); items thrown from a vehicle keep its speed; the farmer's flare stun is 60% of the cow's; `ChaseRubber` (game/monsters) is the pursuer speed rule for the Chapter 3 bike chase (data, untuned, no pursuer scene yet); `Generator` (game/puzzles, P10): fuel item, choke lever, cord (hold 1.5 s); cord before choke coughs and is heard (noise 22 m); running makes noise 35 m every 2 s; `running_changed` for consumers; not placed in any level yet; herd coat colours (5) by cow name; `ArmanNpc.die()` (a tween fall, no death clip). Everything is unit-tested only: no probe of the generator or ramming in a live level, nothing tried over the network.
- Models for the new things (2026-12-12), all our own, scripted in Blender (`art_source/creatures/build_creatures.py`, same pipeline and look as the items; run `blender -b -P art_source/creatures/build_creatures.py -- <render_dir>` from the repo root; `build_items.py` now has a `__main__` guard so it can be imported): `assets/models/creatures/{zorka,farmer,herd_cow_0..4}.glb` (Zorka 3 m, spotted, blood-soaked, broken horn, bell strap; farmer 2.58 m grey hulk with milky eyes; five herd coats, head is a separate node `Head` that `HerdCow` turns), `assets/models/vehicles/{bicycle,car}.glb`, `assets/models/props/generator.glb` (lever and cord sit where `Generator` puts its interactables). `PsxMaterial.spawn(scene, scale)` adds a model with PS1 materials. 360-1090 triangles each, 256 or 512 px atlases. NOT done: animation (the monsters slide, legs and arms do not move; bicycle wheels and car wheels do not turn), real physical sizes of the collision boxes were left as before, no art for the pursuer.
- Stage 17 start (2026-12-12): `core/control_bindings.gd` adds an Xbox-style pad to the actions in code (left stick moves, right stick looks through new actions `look_*` read in `Player._process` at 900 px/s, A jump, B crouch, X use, Y flashlight, bumpers slots, RT use item, Start pause, Back notebook) and keeps key rebinding in `user://bindings.cfg` (13 actions; Esc/pause cannot be rebound; a key taken from another action unbinds it). Controls screen (`ui/menus/controls_menu.gd`) from Settings. Accessibility: subtitle size slider and a "Clean preset" button (no dither/vignette/wobble/shake/bob, big subtitles). Credits screen (`ui/menus/credits_screen.gd`, main menu) reads `THIRD_PARTY_NOTICES.txt` (add the file to the export filter). NOT verified: a real gamepad (none connected; only the InputMap contents are tested), menu navigation with a pad, contrast ratio measurement, achievements, chapter select, the Vehicle keys do not use the `vehicle_*` actions listed in project.godot (they use the move actions).
- Stage 18 (2026-12-12): self-check by an independent QA agent found a blocker (the ladder ramp was mirrored, so the hayloft and fuse B were unreachable), doors with the wrong closed angle after `rotation_degrees` was set after `add_child` (checkpoint reload turned doors to 0), a stopped car being a safe house from Zorka (now `Zorka.VEHICLE_REACH_BONUS`), invisible unchecked boxes in Settings (now On/Off toggle buttons), the dev menu showing through the main menu backdrop, car/pillar overlap in the arena and a 40 HP bike. All fixed; the ramp, door angle and reach have tests. Also found and NOT changed: Zorka stood idle in SEARCH 14 s beside a visible player once (probably sight cone), nav mesh warnings about cell height (cosmetic).
- Sound (2026-12-12): CC0 recordings from OpenGameArt (list and licences in `assets/audio/CREDITS.md`, conversion in `tools/import_sfx.py`, played through `game/audio/sfx.gd`): doors, item impacts, glass, firecracker bangs, flashlight and button clicks, car/bike engine loops that follow speed, generator hum, Zorka snarl, death grunt, and real music loops (drone, chase layer, hall ambience) in `MusicDirector`. NOT verified by ear (no speakers in this environment): loudness balance, whether the chosen recordings fit the mood, loop seams, the click of the generator loop. A test only checks that every name has a file.
- VFX (`game/rendering/vfx.gd`): sparks and flash for bangs and flares, glass shards, impact dust, vehicle crash sparks, exhaust and wreck smoke, generator smoke, dust motes in the barn. Looked at in a probe screenshot; flare shot and vehicle smoke not seen in a live game.
- Animation: `game/rendering/limb_animator.gd` swings cow and Zorka legs, the farmer's legs and arms, rolls and steers car and bike wheels (from how the body really moves, so no network traffic). Models were rebuilt in Blender with separate limbs. Characters got `sit`, `carry`, `throw`, `interact`; `sit` (in a vehicle) and `carry` (heavy item) are wired, `throw` and `interact` exist but nothing plays them yet.
- Profile and Steam: `core/profile.gd` keeps escapes and best time (main menu shows it), `core/achievements.gd` + `SteamService.unlock_achievement` unlock `ACH_FIRST_ESCAPE` and `ACH_ESCAPED_BARN`. The ids must be created in Steamworks first; untested against real Steam. Colour grade added to `psx_post.gdshader` (uniform `grade`).
- Timur's face (2026-12-13): at the user's request his head texture is made from a photo of a real person (the user's own face, as they said). `art_source/characters/lowpoly/head.py` projects the photo straight onto the face (landmarks in `PHOTO_MARKS`), keeps only feature-scale detail (eyes, brows, nose, lips) on the game's skin colour, and gives the whole head and hands the face's colour. The photo itself is NOT in the repository: rebuild with `COWHORROR_FACE_PHOTO=<path to photo> blender -b -P build_psx.py -- <out> <glb dir> timur`. Without the variable the face is painted as before. The baked face texture is in `assets/models/characters/timur_head_skin.png`. Limits: PS1 resolution, the model's head shape is not his, hair is still the buzz cut (his is long), one hair strand of the photo shows over the right brow.

## Whole-story graybox push (started 2026-12-13, goal from the developer)
- Goal: the full story (menu -> chapters 1-5 -> ending A/B/C -> menu) playable on raw graybox maps; no 3D art and no tests with real people. The contract for every chapter level is `docs/CHAPTERS_SPEC.md`; per-chapter exact mechanics are written first in `docs/chapters/chN_mechanics.md`.
- Framework (done, 283 tests pass): `game/flow/chapters.gd` (table of the five chapters, ending rule C > B > A, `ending_for`), `chapter_director.gd` (`ChapterDirector.current`: chapter, evidence E1-E7, story flags, `complete_chapter()`, `finish_game()`, saved in the checkpoint's `flags`), `start_kit.gd` (pistol + 3 flares lie at the spawn at chapters 3-5), title card and ending screen (`ui/menus/chapter_card.gd`, `ending_screen.gd`), chapter list in the main menu (`Profile.reached_chapter`). `Main.LEVELS` index 4-7 = ch1 steppe, ch2 police post, ch3 hunt, farm (chapters 4 and 5 share it). A level may define `spawn_point`; `ItemData.evidence_id` makes picking an item count as evidence.
- Small fixes the same day: throw/interact gestures play on every peer; hall ambience only in levels with `ambience_hall = true`; restored door locks no longer click; Zorka turns while searching on the spot (she stood still 14 s beside a visible player); wait_frames flake in test_barn_east fixed.
- Levels `ch1_steppe`, `ch2_police`, `ch3_hunt`, `farm` start as placeholders and are replaced by builders A-D (see the spec).

### Story integration review (2026-12-13)
Independent review: `docs/STORY_REVIEW.md`. Fixed: SR-01..05, SR-06 (ch5 from the list), SR-07..09, SR-11, SR-13, SR-15 and the test gap SR-16 (a, partly). Decisions: bike stays arcade at 14 m/s; the start kit is on top of the flares found (GDD 10.1 note).
SR-10, SR-12, SR-14 fixed afterwards (objective kept in the save, checkpoint order rule, ch2 menu check on own body). Still open: real two-peer tests, all sound by ear, PS1 look of the new levels.

## Starting location: riverside (2026-12-13)

The developer's friend delivered the riverside stretch (`assets/riverside/models/env_riverside_seg01.glb`, kit in the same folder,
notes in `docs/ASSETS_riverside.md`, sources in `art_source/riverside/`). It is now the opening of chapter 1: the players start under
the big bridge (`RiversideKit.SPAWN`), take the four bikes and ride Arman's bike path to the steppe road. Code: `game/riverside/`
(`RiversideKit.place` turns the stretch a quarter and moves it so its bike path ends at the world origin, applies the PS1 material,
hangs the lights on the model's `light_*` points, runs the bridge LED and the flickering lamps), `levels/ch1_steppe/ch1_steppe.gd`,
`Ch1Rules.arman_route()` (river path + road 1). Known rough spots: the river ends in a straight cut where the stretch ends (z = 0),
the first ride is now about 3.9 minutes instead of 3 (the GDD number), the stretch was not re-textured to the PS1 palette of the game.
The barn kit in the same archive was not used (left to the friend's map work).

## The two on the bench (2026-12-20, branch `feat/bench-couple`)

- Batarkhan and Karina sit on a bench on the grass left of the first ride, halfway to the time skip, hold hands and look at each other
  (`game/npc/bench_couple.gd`, the pose in `sitting_pose.gd`). Two lines of theirs and a remark of Timur, Alina or Danil
  (Kira only when none of them is near): `BC_AGAIN`, `BC_LATER`, `BC_WONDER`, subtitles only, started by the host when somebody is within 28 m.
- Their models are put together in the game from the friends' (the body of one, the head of another, one shared skeleton) with atlases
  painted by `tools/riverside/paint_couple.py`. They are there only in the evening half.
- See them: `tools/riverside/couple_view.tscn`; ride past them: QA bot `run=bench`, two players `run=net_bench`.

## Arman is lost at the tree, the sky, waiting for players (2026-12-19, the tree again on 2026-12-23)

- **The stop** (`game/story/steppe/steppe_story.gd`): flat tyres, Arman leaves at once ("I will go and pee behind that tree"). He
  is behind the trunk in 7-8 s, the quickest repair takes 9.6 s (`tests/test_tree_loss.gd` measures both). The fog is
  thicker than anywhere (`RoadFog.THICK`) and closes behind him (`RoadFog.CLOSED`).
- **Nobody goes after him** while a bike is flat, and there is no wall: `FogLeash` (`fog_leash.gd`) brings whoever walks
  20 m from the bikes or to the tree back out of the fog by the bikes, with a short black of that one player.
- **The scream** (`TreeLoss`, `tree_loss.gd`): 2 s after the last bike is mended, and never before he is behind the trunk. Nobody
  sees what happens. His torn hand, a piece of his jacket, blood and the recording camcorder lie there; his body is on the farm.
- **His voice** is made with ElevenLabs (`assets/audio/voice/{ru,en}/arman_take_{run,hit}.ogg`, sources in `assets/audio/SOURCES.csv`).
- **Clouds and grass jumped** because the shaders multiplied TIME by the wind strength. Never do that: the clouds have one
  constant drift, the waves use `wind_travel`, summed step by step in `WindField`.
- **Nobody holds up the chapter**: `TeamPatience` brings missing players over after 45 s (still in the saddle; until
  they move by themselves nobody waits for them again), a vote takes silence for a yes after
  20 s, whoever stands in the toilet for 40 s is put outside, the cow on the hill is given up after 40 s.
- **Continue** goes on in the story: `cp1_1` (after the time skip), `cp1_3` (the bikes are mended, he is behind the tree), `cp1_4` (after the tape).
  `RiversideStory` and `SteppeStory` are in the group `stateful`. `cp1_2` starts the steppe ride again.
- **Both road levels call `CutscenePlayer.ensure`**; without it only the host saw the camcorder tape.
- F3 shows the longest frame and the shaders compiled while drawing. `tools/maps/sky_still.tscn` films
  the sky. Research behind this: `docs/research/06_methods_and_gap_analysis.md`.
- **The cow in the steppe**: the host hides her through `Zorka.is_kept_hidden` (her own pose updates used to show her again on
  clients). She passes the invisible wall of the herd, a charge ends after 8 s, the corn is always the way out, and nothing
  hunts anybody from a catch until 1.5 s after the team stands at the retry point. At a watch point she stands 18-33 m from
  the nearest player, where that player can really see her.
- **Menu**: a hidden `MainMenu` is replaced by a new one; "Continue" without a save, a lost host and a failed join come back to
  it with the reason on it. The pause menu has "Main menu" and opens on a bike.
- **Loading alone** goes through the loading screen: read in the background, then 6 frames are drawn under cover
  (`Main._show_alone`); a joined game draws 4 (`LevelLoader.COVERED_FRAMES`). Scripted runs still load at once.
- **The QA bot** (`tools/qa/qa_bot.tscn`, not shipped) plays the real game with real key presses and logs phases, long frames and
  screenshots: `godot --path . res://tools/qa/qa_bot.tscn -- out=<folder> run=<scenario> speed=1`, scenarios are the functions of
  `tools/qa/scenarios.gd` (`story`, `steppe_only`, `bike_chase`, `camera_files`, `steppe_places`, `continue_from save=<json>`, `menus`, `esc`; the
  steppe ones live in `steppe_bot.gd`). Two players: one process with `host --host`, one with `join --join` (`net_steppe`).
- **Light (the developer's word, 2026-12-19)**: the first location is just after sunset as in his photo (pink, lavender on one side,
  long peach veils, dusty mauve horizon, no sun disc): `DUSK_*` in `riverside_road.gd`, `dusk_amount` in `night_sky.gdshader`. At
  night the moon is seen but lights next to nothing (0.03-0.12), the ambient light is about half of what it was, so the
  flashlight matters. A figure that must be seen in the dark gets `FigureLight`: a light that reaches only it, never the ground.
  `run=looks` of the QA bot photographs the sunset and every night.

## Maps v8.1 of the map author (2026-12-19, branch `feat/maps-v8`)

- **In the game**: the start, the station with the broken bridge, the steppe with the river, the barn kit, 12 vehicles. The author's
  notes: `docs/ASSETS_riverside.md`, `ASSETS_steppe.md`, `ASSETS_vehicles.md`. The farm (location 4) is chapter 2, see below.
- **The author wrote for another script** (points 13-23: a ball of darkness, bursting lamps, a stress effect) that the project does not
  have. The maps stand under the story as it is; `SteppeKit.NOT_PLAYED` takes the props of that script out, `OWN_MARKS` puts back four
  markers the author removed and the story uses.
- **Cars** (`game/riverside/city_traffic.gd`): scenery that every peer drives by itself, so two players may see different cars. They
  keep to the lights, keep their distance and brake for players, bikes and Arman. They are solid for players and bikes only
  (physics layer 6, `CityTraffic.CAR_LAYER`) and stop dead before a body, so they never push or pin anybody.
- **The bridge** (`game/story/road/bridge_collapse.gd`): Arman hops down onto the sunken span, and so do the players. When everybody is
  over, the edge behind them falls (the host decides); whoever falls off the bridge dies (`docs/MAP_EDGES.md`); bikes still missing after 25 s, and any bike
  left on the falling edge, are put at the foot of the hill.
- **There are no invisible walls on the bridge.** Falls, the checkpoint before it, what is seen past each cut and the change from the
  field to the farm without a loading screen: `docs/MAP_EDGES.md`.
- **Small cracks in the ground** are closed by `PLUGS` in `riverside_road.gd`; the flood test of the map finds new ones.
- **The river** flows (`RiverWater`, `psx_water.gdshader`). The signs of the model glow three times over; `NEON_GLOW` calms them.
- The QA bot has `bridge` (only the crossing) and `gap` (the blocks from six sides, on foot and with the bike in hand).

## Chapter 2 on the author's farm (2026-12-19, branch `feat/farm-v8`)

- `docs/chapters/ch2_farmstead.md` is the authority. Level index 14, `Chapters.TABLE` id 2. The old chapter (`n2`, level 9) stays in
  the repository, retired.
- Decided where the script and the map disagree: the truck stands outside by the garage, the jack lies in the slaughterhouse, the
  calf pen is not a cage. Not built: the four dreams (only darkness), voices of the new lines.
- **Changed after the playtest of 2026-12-20** (branch `feat/farm-playtest`): the farmer is a 3.2 m giant, 1.5 times as fast,
  never vanishes, carries the caught to a cage on his shoulder; only a friend lets them out; the third catch kills (lifted by the throat, `FarmChoke`). Numbers and
  decisions: `docs/chapters/ch2_farmstead.md`. `Player.be_carried` / `put_down` is the way to take a player off their feet.
- **Monsters and thresholds**: the farmer is the first monster that steps up (`FarmsteadFarmer._step_up`) and keeps his way
  (`Zorka.keeps_way`): setting the goal of a `NavigationAgent3D` every tick asks for a new way every tick, and between two equally
  long ways he stood still for ever. The other monsters still work the old way.
- **`Player.vehicle` is only set on that player's own machine.** On the host ask `Vehicle.occupants` or `Vehicle.of_peer`.
- **Fixed for every chapter**: when a partner left and one living player remained, the host was thrown back to the checkpoint
  (`DeathDirector._on_peer_left`).

## Hands (2026-12-19, branch `feat/hands`)

- All six characters have five-finger hands; grips are baked (`game/items/grip_book.tres`). After changing an item's model or its line in
  `ItemGrip.TABLE` run `godot --headless --path . res://tools/hands/bake_grips.tscn -- <item>`. How it works: `docs/CHARACTER_AUDIT.md`.
- Bikes: the torch takes one hand off the bars and the bike must be balanced (`BikeBalance`); the headlamp is `BikeLamp`, never a loose
  light; players ride 8% faster than Arman (`VehicleRules.FRIEND_LEAD`). After 2 minutes on one goal a card says which key shows it.
- A packed array inside a `const` typed Dictionary stays a plain Array, and reading it as packed gives zeros. Use one flat packed array.
- Bone poses after the modifiers can be read only during `Skeleton3D.skeleton_updated`.
- In a shader with `cull_disabled` the engine turns the normal of back faces itself: never flip it again.

## The cow's voice, entrances and exits (2026-12-20, branch `claude/cow-sounds-a9b16c`)

- `docs/COW_VOICE.md` is the authority: the layers of `CowVoice`, why she was never heard, the levels at the ear.
- **Never show or hide her by hand**: `CowStage.appear` / `leave` (the host asks `CowSight` whether anybody sees the place). `cut`
  and `cut_to` are for a black screen only. On clients a cow is moved with `Zorka.snap_to`, or she glides there in view.
- `StoryNarrator.cue` speakers are at full level at 4 m: a sound meant for 100 m needs about +25 dB. Check with
  `CowVoice.speaker_gain` or `tools/audio/cow_levels.py` against the night bed (-29 LUFS).
- Measure a body's speed over 0.1 s, not from frame to frame: between two physics steps it does not move.
- Invisible walls (map bounds, barriers) block rays: a sight check must skip them (`CowSight.is_clear`).

## Language setting and goals for every player (2026-12-20, branch `claude/ui-language-goals-a3eabe`)

- **Why friends saw no goals**: `Main` added its directors (`Notebook`, `DialogueDirector`, `CheckpointService`, `MonsterDirector`,
  `HintDirector`, `DeathDirector`, `ChapterDirector`) without names. Godot then makes up `@Node@382` from a counter that depends on
  everything built before, for example the "Endings found" line of the main menu. Two players with different profiles got different
  paths, so nothing these nodes sent arrived: goals, notebook, hint pages, barks, title cards, death fades, story flags, the seed.
  Two copies started by a test with one profile have equal counters, which is why tests never saw it.
- **Rule**: a node with `@rpc` methods that is added from code always gets a name first (`Main._add_system`).
  `tests/test_goals_two_peers.gd` fails when one in `Main` has none; the levels of all four chapters were checked by hand.
- A joiner takes the host's notebook whole; leaving a session empties it. Joining after Start stays refused (`MSG_ALREADY_STARTED`).
- **Language**: `Settings.language` ("" = never chosen: the system's, else English), `Settings.choose_language("ru")`, first row of the
  settings menu, so in the main menu and in the pause menu. It is each player's own.
- **Keys, not words**: over the network, in signals and in controls. `DialogueDirector.line_played`, `Hud.show_message`,
  `MainMenu.show_status` and `ChapterCard` take translation keys. A text with numbers in it is written again on
  `NOTIFICATION_TRANSLATION_CHANGED`. `tests/test_language.gd` also checks that every CSV row has both languages and equal blanks.
- The rows of the settings menu scroll, so that its title and buttons stay on screen at 1280x720.
- QA bot: `run=net_goals` (two copies; give them different `APPDATA` folders) and `run=language` (pictures). Use `port=<number>` with
  plain `host` / `join`: without it a copy joins whatever else hosts on 24680 on this computer.
- `run=net_caught` (two copies): the client dies and watches, the host plays on, a checkpoint raises the client, both die, the team goes back
  sides. The joining copy builds 37 extra nodes first, so made-up names differ even with equal profiles.
- **Screen** (`core/screen_mode.gd`, `ui/menus/screen_choice.gd`, second row of the settings): full screen or a window that fits on the
  player's screen, 960x540 to 4K; F11 and Alt+Enter switch. Full screen always uses the size of the desktop: the world is drawn
  at about 640x360 whatever the screen, so a lower size there would only blur the interface.
- Why a friend's maximised window kept black borders: the project scales in whole steps (`stretch/scale_mode="integer"`): 2560x1440 is
  exactly 2 x 1280x720, 1920x1080 is 1.5 x and stayed at 1280x720. `ScreenMode` sets fractional scaling when the game starts.
- The choice is applied only when `main.tscn` is the running scene, so tools, tests and the QA bot keep their own windows. In the game
  panel of the Godot editor the editor sets the size and the row says so (the game must run in its own window).

## The old pickup (2026-12-20, branch `feat/pickup`)

- `docs/PICKUP_TRUCK.md` is the authority: the owner's model, repair, eight seats (four in the cab, four in the bed), getting in and out by the
  doors and the tail gate, driving, the Blender scripts of the clips.
- It is the first vehicle whose riders are placed by it (`Vehicle.places_riders`) and who need time to get in and out: after a request to get
  out `occupants` is free at once, `Vehicle.carries` and `Player.vehicle` only when the feet are on the ground. In a test wait for
  `PickupTruck.moves.is_empty()`.

## Monsters: the farmer that never stands, the herd that breaks (2026-12-21, branch `claude/monsters-ai-bddcde`)

- **The farmer** (`docs/chapters/ch2_farmstead.md`, "In a chase he never stands"): the lunge is a burst on the run, out of
  sight he follows for 1.5 s and then looks round at once, stepping up only lifts him (it also pushed him ahead on every bump:
  up to 14.6 m/s). Check with `tools/qa/farmer_chase.tscn` (headless): stalls, stuck seconds, overlaps, overspeed.
- **Team size**: `DifficultyTable.pace_for` / `sight_for` (solo x0.75 speed, x0.65 sight; four = the old numbers). The farmer
  counts the living players on the host and takes a new count only between hunts.
- **Clients** show every monster 0.1 s late, blended between two poses every frame (`Zorka._follow_host_poses`).
- **The chase from the bikes** (2026-12-22, `docs/chapters/ch1_bike_chase.md`, `SteppeChase`, `HerdScatter`): she runs
  after the bikes (lamps burst), bursts out of the far end of the herd as stage 3.5 (`Zorka.set_leg_length`, 5 m legs),
  throws the cows with rigid-body physics, "turn right", and chases through the corn; whoever stops is caught. Farm:
  `FarmGapRule`, whoever is outside the fence 60 s after arriving is hunted down. QA bot `run=bike_chase`.
  Before it, on map v15: fog, thorns and the repair, Arman's camera files, the cow under her lamp (same document).

## Map set v15 and the script of 2026-12-22 (branch `feat/v15`)

- **The story as it is now: `docs/story/STORY_BIBLE.md` (Russian). It overrides every older document; every change to the story goes there first.**
- The script in force is `docs/story/SCRIPT_2026-12-22.md`; the owner's changes to it: (no tentacle since 2026-12-23) one shared
  purse of 500 and 200 more per further player (2026-12-25) with the tape required, the finale of the farm is played live, English by default, the death rule above.
- Station, shop, bridge: `docs/story/STATION_V15.md`. Steppe: `docs/chapters/ch1_bike_chase.md`. Farm, tunnels, capture and dreams:
  `docs/chapters/ch2_farmstead.md`. The team arrives in the corn and crawls into the farm through a gap under the fence.
- Every worktree used for bots has an untracked `override.cfg` (silent audio, its own user folder), so a bot never touches the owner's save.

## Main menu and lobby under the bridge (2027-01-01, `feat/alive-7`)

- No level is loaded for the menu: `ui/stage/menu_stage.gd` shows pictures taken once in the real levels (`assets/menu`, made by
  `tools/menu/make_menu_pictures.tscn` and then `tools/menu/cut_menu_pictures.py`) through `psx_post`, so the brightness setting is right.
  `MenuPlace.of_the_save()` picks the place. Change a level or a hero's look and the pictures have to be taken again.
- The buttons are real Controls on the camcorder's glass (`CameraPanel`, `CameraRow`). Tests and bots still find them by their keys.
- While the world is covered (menu, lobby) `FramePace` turns on `OS.low_processor_usage_mode`: about 7 pictures a second are drawn instead
  of 60. Anything that redraws or sets a shader global every frame breaks that; check with `Engine.get_frames_drawn()`.
- Lobby: `ui/lobby/lobby.gd`, the friends as sprites (`lobby_riders.gd`), voice without bodies (`lobby_voice.gd`, same limits as `VoiceChat`).
- To look at all states: `tools/menu/shoot_menu.tscn`; two copies by the real buttons: `tools/qa/pair_menu.tscn`.
