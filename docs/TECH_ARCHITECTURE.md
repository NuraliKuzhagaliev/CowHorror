# CowHorror — Technical Architecture

Version 1.0 · 2026-12-10 · Research behind this file: `research/01_networking.md` and `research/02_ps1_visuals.md`. This file says **how the code is organised**. The *what* is in `GDD.md`.

For a beginner, the main idea fits in one sentence: **the host's PC runs the world (monsters, doors, items, puzzles), each player's PC runs only its own body, and Godot's multiplayer system copies the results between them.**

---

## 1. Versions and key settings

| Item | Version / setting | Notes |
|---|---|---|
| Godot | **4.7.2 stable**, Standard build (no .NET) | Locked for the whole project. 4.8 is in release candidate (Dec 2026); we don't upgrade mid-project unless GodotSteam supports it **and** a stage gate says so. |
| GodotSteam | **GDExtension v4.24 or newer** (from Codeberg or the Godot Asset Library) | Use the regular Godot 4.7.2 export templates with it. It includes `SteamMultiplayerPeer`; version 4.24 has a security fix for it, so don't use anything older. |
| Steamworks app ID | **480 (Spacewar, Valve's test app) during development**; our own ID after paying the fee | |
| Physics | Jolt (the default for new projects since 4.6), tick rate 60 Hz | **Physics interpolation ON** (Project Settings > Physics > Common) |
| Rendering | Forward+, Direct3D 12 (the Windows default) | Fall back to Vulkan if the Steam overlay misbehaves (tested in Stage 3) |
| Testing addon | GUT 9.7.1 (targets Godot 4.7.x) | Development only; excluded from exports |
| Formatter and linter | gdtoolkit 4.x (`gdformat`, `gdlint`) | Check in Stage 0 that it understands 4.7 syntax; if not, skip it |
| Typed GDScript | Project Settings > Debug > GDScript: `untyped_declaration` = **Error**; `unsafe_*` = Warning; `inferred_declaration` = Ignore (so `var x := 5` is allowed) | |

## 2. Folders on disk

Everything lives in `D:\CowHorror`. The Godot project root is this folder (`project.godot` sits here).

```
D:\CowHorror\
├─ project.godot
├─ README.md                    how to run, folders, architecture in 10 lines
├─ .gitignore, .gitattributes   Git rules (LFS for binaries)
├─ docs\                        plans (this file). Contains .gdignore → Godot skips it
│  ├─ research\                 research notes with sources
│  └─ licenses\                 saved license pages and PDFs (proof)
├─ art_source\                  .blend, .kra, raw downloads. .gdignore + NOT in Git (no separate backup)
├─ audio_source\                WAV masters, DAW projects, voice takes. .gdignore + NOT in Git
├─ builds\                      exported game builds. .gdignore + NOT in Git
├─ addons\                      godotsteam\, gut\ (dev only)
├─ assets\                      game-ready files only
│  ├─ models\        characters\ monsters\ props\ vehicles\ buildings\ nature\
│  ├─ textures\      env\ props\ ui\
│  ├─ audio\         sfx\ ambience\ music\ voice\en\ voice\ru\
│  ├─ fonts\
│  ├─ shaders\       psx_lit.gdshader, post_dither.gdshader, ...
│  └─ third_party\<source>\<pack>\   files + LICENSE.txt
├─ autoload\                    global singletons (see §4)
├─ core\                        shared helpers: state machine, interpolation, utils
├─ game\
│  ├─ player\                   player.tscn, player.gd, interactor.gd, flashlight.gd, fp_arms\
│  ├─ monsters\                 common\ cow\ farmer\ herd\ director\
│  ├─ items\                    item_data\ (*.tres), world_item.tscn, inventory.gd
│  ├─ interaction\              interactable.gd, door.tscn, hiding_spot.tscn
│  ├─ puzzles\                  code_lock\ fuse_box\ generator\ hoist\ gate\ ...
│  ├─ noise\                    noise_system.gd
│  ├─ vehicles\                 bike\ car\
│  ├─ voice\                    voice_chat.gd, voice_speaker.tscn
│  ├─ dialogue\                 dialogue_director.gd, dialogue_event.gd
│  └─ checkpoints\              checkpoint.gd, world_state.gd
├─ levels\                      main_menu\ sandbox\ slice_barn\ ch1_steppe\ ch2_police\
│                               ch3_hunt\ farm\ (chapters 4 and 5 share this level)
├─ ui\                          menus\ lobby\ hud\ notebook\ reader\ settings\ credits\ loading\ debug\
├─ localization\                strings.csv (keys, en, ru)
├─ tests\                       GUT unit tests
└─ tools\                       editor scripts (import helpers, license check)
```

**Why `art_source` and `audio_source` are not in Git:** GitHub's free plan gives 10 GiB of large-file storage and 10 GiB of download bandwidth per month. Source files (.blend, .kra, WAV masters) are big, so they stay in the project folder and are ignored by Git. Backup: no separate backup (developer's decision, 2026-12-10). If the disk fails, the editable originals are lost, but the game-ready exports survive on GitHub. Revisit when art work starts (Stage 6).

## 3. Scene tree while the game runs

```
/root
├─ (autoloads) Events, Settings, SteamService, Net, Game, SaveService, AudioService
└─ Main                                  main.tscn: the only "main scene", never changed
   ├─ PSXScreen  (SubViewportContainer: stretch, integer shrink, dither material)
   │  └─ SubViewport  (low-res 3D; audio_listener_enable_3d = true so 3D sound works; verify in Stage 1)
   │     └─ World (Node3D)
   │        ├─ LevelSpawner   (MultiplayerSpawner, spawn_limit 1 → World/Level)
   │        ├─ Level          ← the current level scene goes here (menu, slice or chapter)
   │        ├─ PlayerSpawner  (MultiplayerSpawner → World/Players)
   │        ├─ Players
   │        ├─ DynamicSpawner (MultiplayerSpawner → World/Dynamic: lit flares, effects)
   │        └─ Dynamic
   ├─ VoiceChat (Node)                   voice logic only; each VoiceSpeaker lives inside its Player scene
   └─ UI (CanvasLayer, full resolution)
      ├─ HUD (prompt, held item, subtitles, talk icons, name tags)
      ├─ Notebook, Reader
      ├─ Menus (main, lobby, pause, settings, credits)
      ├─ Loading
      └─ DebugOverlay (development builds only)
```

- **One fixed `Main` scene; levels are swapped inside it** by the `LevelSpawner`. We never call `change_scene_to_file()` during a session, because it breaks multiplayer replication (research 01).
- The main menu is also a "level" (the campfire scene), so everything uses one structure.

## 4. Autoloads (global singletons)

Keep them few and small. Each has one job.

| Autoload | Job |
|---|---|
| `Events` | A small global signal bus for things many systems care about: `settings_changed`, `objective_changed`, `checkpoint_reached`, `player_died`, `doom_started`. Not for everything. |
| `Settings` | Loads and saves `user://settings.cfg`, applies graphics, audio, input and accessibility settings, and sets the global PSX shader parameters. |
| `SteamService` | GodotSteam start-up (`steamInitEx`), `run_callbacks()` every frame, lobbies, invites, `join_requested`, the `+connect_lobby` launch argument, voice capture calls. Works without Steam in development (it reports "unavailable"). |
| `Net` | Creates and closes the connection (§5.2), keeps the **player registry** (peer id → name, character, ready, alive), handles connect/disconnect signals and lobby sync. |
| `Game` | The session flow on the host: Menu → Lobby → Loading → Playing → Ending. Chapter order, checkpoints, doom, endings. Clients follow its RPCs. |
| `SaveService` | The host save (checkpoint snapshot), the player profile (endings found, evidence), safe file writing. |
| `AudioService` | Music tension layers, bus helpers, one-shot UI sounds. |

## 5. Network design

### 5.1 Words used here

| Word | Meaning |
|---|---|
| **Peer** | One running copy of the game. The host is peer **1**; clients get other numbers. |
| **Authority** | The peer whose copy of a node is "the truth". Godot copies its values to the others. |
| **RPC** | Calling a function on other peers ("remote procedure call"). |
| **Synchronizer** | A `MultiplayerSynchronizer` node that copies listed properties from the authority to the other peers. |
| **Spawner** | A `MultiplayerSpawner` node that creates the same scene on every peer. |

### 5.2 Connection types (one interface, three implementations)

| Mode | Peer class | When |
|---|---|---|
| Solo | `OfflineMultiplayerPeer` (Godot's default: "I am peer 1 and the server") | Play Solo |
| Direct IP | `ENetMultiplayerPeer`: `create_server(port, 3)` / `create_client(ip, port)`. Default port 24680, configurable. | Development only: two windows on one PC, LAN, or Radmin VPN with friends |
| Steam | `SteamMultiplayerPeer` (GodotSteam): host = create a friends-only lobby with up to 4 members, then `host_with_lobby(lobby_id)`; client = `connect_to_lobby(lobby_id)` | Release, and internet tests from Stage 3 (app 480) |

- **The same code runs in all three modes.** Game code only talks to Godot's `multiplayer` API and checks `multiplayer.is_server()`.
- **Player cap:** the lobby is hard-capped at 4. In ENet, `max_clients = 3`. In Steam, the lobby is created with 4 members maximum, and the host also refuses any 5th peer in `peer_connected`.
- **App 480 caveat:** many developers share test app 480, so our lobbies carry `setLobbyData("game", "cowhorror")`. We join through friend invites only and never browse public lobbies.
- **Invite backup:** the Steam overlay can be unreliable, so the lobby screen also has its own "Invite friends" list built from the Steam friends API (the exact GodotSteam function names are checked in Stage 3).

### 5.3 Who owns what (authority)

| Thing | Authority | How it is replicated |
|---|---|---|
| Player body (position, rotation, head pitch, movement state, flashlight on, battery, held slot) | **The owning player's PC.** The player node is named after its peer id, and `set_multiplayer_authority(name.to_int())` runs in **`_enter_tree()`** (in `_ready()` it breaks synchronization). | Synchronizer, "Always" mode, about 30 times a second; remote copies are interpolated (§5.6) |
| Monsters, herd, Director | Host | Synchronizer: position, yaw, animation state, AI state (for sound cues), 20–30 times a second, interpolated on clients. AI scripts don't run on clients. |
| Doors, switches, puzzles, world items, hiding spots | Host | Synchronizer "On change" (reliable) for state values; RPC events for one-shot effects |
| Inventories | Host | On-change replication of each player's 4 slots |
| Vehicles while driven | **The driver's PC** (authority moved by host RPC on all peers) | Synchronizer "Always": transform and velocity. Passengers are parented to their seat locally. |
| Level, checkpoints, doom, endings | Host | `LevelSpawner` + RPC events |
| Voice | The speaker's PC | Voice packets by RPC (§9) |

### 5.4 RPC rules (how requests and events are written)

| Kind | Annotation | Name pattern | Example |
|---|---|---|---|
| Client asks the host | `@rpc("any_peer", "call_local", "reliable")` | `request_<verb>` | `request_interact(target_path)` |
| Host tells everyone | `@rpc("authority", "call_local", "reliable")` | `apply_<thing>` / `play_<thing>` | `play_line(line_id, character_id)` |
| Unimportant cosmetic events | `@rpc("authority", "call_local", "unreliable", 3)` | `fx_<thing>` | `fx_spark(position)` |
| Voice packets | `@rpc("any_peer", "call_remote", "unreliable_ordered", 2)` | `receive_voice` | |

**Channels:**

| Channel | Used for |
|---|---|
| 0 | Gameplay (reliable) |
| 2 | Voice |
| 3 | Cosmetic events |

**The host never trusts a request.** Every `request_*` function starts by checking:

1. **Who sent it.** `multiplayer.get_remote_sender_id()`, where 0 means the host called it locally, so treat 0 as 1.
2. **That the sender is alive and not hidden** (for most actions).
3. **The distance to the target:** at most the interaction range + 0.5 m of slack.
4. **That the target's current state allows the action.**

If any check fails, the request is ignored. In development builds the failure is logged.

### 5.5 Level loading (with a loading screen and a "ready" handshake)

1. **Host:** RPC `apply_prepare_level(scene_path)` to all peers. Every peer, the host included, shows the loading screen and starts `ResourceLoader.load_threaded_request(scene_path)`.
2. **Each peer:** when its loading finishes, it sends `request_level_preloaded()`. The host waits for every connected peer. After a 60 s timeout, a peer that still isn't ready is disconnected with a message.
3. **Host:** frees the old level and spawns the new one through `LevelSpawner`. This is fast now because every peer already has the scene cached.
4. **Each peer:** sends `request_level_ready()` from the level's `_ready()`.
5. **Host:**
   - applies the checkpoint snapshot, if loading one (§10);
   - spawns players through `PlayerSpawner` at the level's spawn points;
   - waits about 0.5 s;
   - **only then** starts the monsters, the Director and the timers;
   - hides the loading screen with RPC `apply_level_started()`.

> **As built (2026-12-11):** `core/level_loader.gd` does these steps. Instead of a `LevelSpawner`, step 3 is an RPC and every peer instantiates the preloaded level itself; joining happens only in the lobby, so nobody needs a level replayed to them.

### 5.6 Smooth movement (interpolation)

- Synced positions arrive irregularly; packets 2–4 frames apart are normal. Snapping to each packet looks jittery.
- **What to do instead:** remote players, monsters and vehicles show themselves about **100 ms in the past**, blending between the two latest snapshots. This is a small reusable `NetInterpolator` component in `core/`.
- After teleports (checkpoint reload, respawn), call `reset_physics_interpolation()` and clear the snapshot buffer.
- `NetInterpolator` updates in `_physics_process`, so it stays in step with physics interpolation.
- **The host's AI never uses the delayed view.** Sight, distance and attack checks use the **latest received** position of each remote player, and attacks on remote players get a 0.3 m grace distance. That way a client isn't caught when their own screen says they were clear.
- **Vehicles vs monsters:** the host decides rams and car damage from the car's latest synced position and sends `apply_car_damage` to everyone; the driver's PC only shows the effect.

### 5.7 World items (simple rule: items never get created or deleted during play)

- Every item is placed in the level scene and has a fixed, unique name, so its path matches on all peers.
- Picking up an item doesn't delete it. The host sets `holder_peer` and `state` (`IN_WORLD` / `HELD` / `CONSUMED`), and the world mesh hides. Teammates see the held item in the holder's hands.
- Dropping or throwing: the host makes the same item visible again and simulates its flight with physics (on the host only; frozen on clients, which just follow the synced transform).
- Only short-lived effects (a lit flare's fire, sparks) are spawned through `DynamicSpawner`.
- **Carrying items between chapters:** every level has a hidden `CarryOver` node holding one pre-placed copy of each item type that can travel between chapters (flare pistol, flares, walkie-talkies, evidence, car keys…). At the end of a chapter the host records each character's slots and the team's evidence. When the next level starts, the host hands the matching `CarryOver` items out as HELD. Items are still never created during play. Starting items for Chapter Select: `GDD.md` §13.5.
- **Chapters 4 and 5 are one level** (`levels/farm/`), so the farm's state simply continues. Chapter Select for Chapter 5 applies a prepared "Chapter 5 start" snapshot.

### 5.8 Disconnects

| Situation | What happens |
|---|---|
| A client leaves | Its player node is despawned by the host, and its items drop where it stood. Difficulty rescales at the next checkpoint. Everyone sees "<name> left". |
| The host leaves | Clients get `server_disconnected` → back to the main menu with a message. The last checkpoint is saved on the host's PC. |
| Joining in progress | Possible while a place is free (since 2026-12-23), see "Coming into a running game" below. |
| Lag | ENet timeouts are relaxed (`ENetPacketPeer.set_timeout`, values tuned in Stage 2) so a friend with a bad connection isn't dropped too early. |

**Coming into a running game** (`autoload/join_handshake.gd`, 2026-12-23). Every connection goes through Godot's
authentication phase (`SceneMultiplayer.auth_callback`), in which the newcomer is not yet a peer for anybody:

1. The newcomer says "hello" with its build stamp. The host refuses it when the game is full or the stamps differ
   (a copy without a stamp is let through). In the lobby it is let in at once.
2. In a running game the host sends what has to be built: the number of its level load (`LevelLoader.serial`), the level
   index and the story state. The newcomer builds that level behind the loading screen and reports the number.
3. When the number is still the host's, the peer is admitted. Only now `peer_connected` fires, so every node's "send your
   state to the newcomer" handler finds its node. If the host has gone to another level meanwhile, step 2 repeats.
4. The host gives the newcomer the character they left with, else one that nobody had, and only when there is no other
   that of a player who dropped out (what it carried goes with it). They get a body that is a spectator
   (`DeathDirector.look_on`); the next checkpoint raises it, as it does the dead. If only spectators remain, the last
   checkpoint loads for everybody.

Who somebody is (`Net._who_is`): the Steam account, which Steam vouches for; over a direct connection a random ticket the
host sends to that peer alone after letting it in, and which the peer shows when it comes back to the same address (it is
kept in memory: a restarted copy without Steam is a stranger). The host can remove a player (pause menu, Players): the
account, or without Steam the network address, is refused until this session ends.

Strangers are not trusted: before a hello the host waits 5 s, a message over 256 bytes is not decoded and ends the
connection, so do more than 32 messages, and after the welcome nothing more is listened to. Strangers on their way in do
not hold a place against a player who comes back. `LevelLoader` waits for registered players only: 60 s for each step, and
no more than 30 s for the last one once all the others are ready.

A node whose state can differ from what the level builds must send it in `peer_connected`. The Steam lobby stays open.

**Changes of place** (`game/flow/arrivals.gd`, 2026-12-23). Send a player anywhere with `Arrivals.send(player, at)`: the host
looks 0.8, 1.8 and 3.5 s later whether they are there and sends them again if not. `Player.respawn` and getting off a
vehicle pick the nearest free ground (`FreeSpot`), so a rough point is enough. Vehicle poses carry the revision of the
seat list, so a pose sent before the host moved the vehicle is dropped.

## 6. Player architecture

```
Player (CharacterBody3D, named "<peer_id>")
├─ CollisionShape3D (capsule)
├─ Head (Node3D, pitch) ── Camera3D (current only for the owner) ── FPArms ── Flashlight (SpotLight3D)
├─ Body (third-person model, hidden for the owner) + AnimationTree
├─ Interactor (owner: raycast + prompt; sends requests)
├─ Stamina, FootstepEmitter, HideController, SpectatorController
├─ VoiceMouth (Marker3D: where this player's voice plays from)
└─ MultiplayerSynchronizer (authority = owner)
```

- **The owner runs** input, movement, the camera and the flashlight.
- **Non-owners run** only interpolation and visuals: `set_physics_process(false)` for the movement code.
- **Input:** only named actions from the Input Map (`move_forward`, `sprint`, `interact`…; the full list is in `MOVEMENT_CONTROLS.md` §12).

## 7. Monsters and AI

```
Monster (CharacterBody3D)            base scene, shared by the cow and the farmer
├─ NavigationAgent3D                 path following
├─ Senses (Node)                     hearing (noise events) + sight (raycasts)
├─ Brain (Node)                      state machine: enum State + enter/exit/tick functions
├─ Model + AnimationTree
├─ Audio (bell / steps / breathing / hum players)
└─ MultiplayerSynchronizer           host → clients: position, yaw, anim state, ai state
```

- **Numbers live in data, not in code.** `MonsterStats` resources (`cow_stats.tres`, `farmer_stats.tres`) hold speeds, ranges and timings. A `DifficultyTable` resource holds the per-player-count multipliers (`GDD.md` §14).
- **Two navigation meshes per level.** Each is baked for a different body size and put on a different navigation layer:

| Navmesh | Agent radius | Agent height | Result |
|---|---|---|---|
| Cow | 0.7 m | 1.9 m | Doorways get excluded automatically |
| Farmer | 0.35 m | 1.8 m | Fits 1.0 m doors; ducks in "low door" zones |

  Each monster's `NavigationAgent3D` uses only its own layer.
- **Sight:** checked every 0.15 s. Raycasts go to 3 points on each candidate player (head, chest, feet), using only the world-collision layer.
  - "Lit" means the player's flashlight is on, or the player stands inside a `LitArea` marker volume (yard floodlights, lit rooms).
  - This is cheap and predictable. We don't sample real light values.
- **Hearing:** the `NoiseSystem` (§8) sends events. A monster hears an event if the distance ≤ radius × its hearing multiplier.
- **Director:** a host-only node in each level. It holds:
  - menace values;
  - the single **hunter token** (only the monster holding it may chase);
  - `AIZone` areas, each with patrol points and hidden backstage points;
  - the list of `ScareEvent` nodes;
  - the doom sequence.

  Rules: `GDD.md` §9.5.
- **The herd:** no navigation and no AI. A head look-at (a skeleton modifier, e.g. `LookAtModifier3D` — to be checked in 4.7) plus an alarm area that turns sprinting, light or a nearby impact into a 30 m noise event.
- **Debug view:** a label above each monster shows its state, target and hunter token. Noise spheres and sight rays can be switched on with debug keys.

## 8. Noise system

- `NoiseSystem` is host-only: `emit(position: Vector3, radius: float, kind: NoiseKind, source_peer: int)`.
- **Footsteps:** the host makes them from each player's **synced** movement state and the surface under their feet (a `surface` metadata value on floors and terrain), once per step interval. Clients never "send" their own footsteps, so a missing packet doesn't silence a player.
- **Other sources:** doors, items, puzzles, voice (§9), the herd and vehicles call `emit()` on the host.
- The radii table is in `MOVEMENT_CONTROLS.md` §6.

## 9. Voice chat

- **Recording:** `SteamService` uses Steam Voice through GodotSteam:
  - `Steam.startVoiceRecording()` when push-to-talk is held or the open-mic gate is open;
  - `Steam.getVoice()` every frame.
- **Sending:** compressed packets go out by RPC on channel 2 (`unreliable_ordered`), so voice works on **both** ENet and Steam connections. Steam must be running on every PC, even in direct-IP development.
- **Playing:**
  - Each remote player's scene has a `VoiceSpeaker`: an `AudioStreamPlayer3D` at its `VoiceMouth` (inside the 3D world), with an `AudioStreamGenerator` (mix rate 24,000 Hz, buffer about 0.25 s).
  - Received packets go through `Steam.decompressVoice(buffer, 24000)` and are pushed into the generator.
  - About 100 ms of audio is buffered before playback starts, and silence is inserted if packets are late.
- **Loudness for monsters:** the host decompresses every player's voice (its own too) and computes the **RMS loudness**. Above the gate level, it calls `NoiseSystem.emit(..., VOICE, ...)` with a radius from the loudness (up to 12 m), scaled by the mic-detection setting (`GDD.md` §9.8).
- **Who hears whom:**
  - Living players hear living players in 3D.
  - Dead players hear everyone.
  - Living players never hear dead players.
  - Walkie-talkie talk [SHOULD] also plays on a non-3D `RadioVoice` bus with a band-pass filter for everyone holding a radio.
- **Known issue:** choppy audio caused by Steam's echo cancellation. The fix is in the Steam client settings, explained in the settings help text.
- **Fallback:** if Steam Voice turns out bad in the Stage 3 test, use TwoVoip (MIT, Opus) instead. It plugs into the same `VoiceSpeaker` and loudness code.

## 10. Checkpoints and saving

- **Stateful nodes:** every node that can change during play (door, item, puzzle, generator, gate, Director flags) is in the group `stateful` and implements:
  - `get_state() -> Dictionary`;
  - `set_state(state: Dictionary) -> void`.
- **A snapshot is:**

```
{
  "save_version": 1,
  "chapter": 4,
  "checkpoint_id": "cp4_2",
  "seed": 918273,
  "world": { "<node path relative to Level>": { ...state... }, ... },
  "inventories": { "timur": ["fuse_a", "", "", ""], ... },   # by character, not peer
  "evidence": ["e1", "e3"],
  "flags": { "barn_burned": false, "diary_read": true },
  "play_time_s": 4211
}
```

- **When a checkpoint is reached** (the host's trigger): take the snapshot, keep it in memory, and **write it to `user://saves/save_1.json`**. Write a `.tmp` file first, then rename it, so a crash can't corrupt the save.
- **Restoring after a team death or Continue:** reload the level through §5.5, then `set_state()` on every stateful node, then respawn players at the checkpoint's spawn points.
- **Loading safely:** check `save_version`, and check every value's type. If the file is broken, show "Save damaged" and offer Chapter Select (never crash). A `migrate(save)` function handles old versions.
- **Earlier checkpoints of the run** are in `user://saves/save_1_history.json` (`CheckpointHistory`, tied to the save by its seed;
  optional, a save without it loads as before). The pause menu and the main menu list them; only the host picks.
- **Other files:**
  - `user://profile.json`: endings found, best evidence count, unlocked chapters.
  - `user://settings.cfg` (`ConfigFile`).
- **Seed:** the host picks it at New Game and stores it in the save. All randomized codes and item spots come from it through one `SeedService` helper, so the host and the save always agree.
- **Continue = last checkpoint** (approved by the developer on 2026-12-10).

## 11. Interaction system

- **`Interactable`** is a component script on any object. Its exported fields:
  - `prompt_key` (a translation key);
  - `kind` (`TAP` / `HOLD` / `COOP_HOLD`);
  - `hold_time`;
  - `required_item`;
  - `noise_radius`.
- **Client:** the `Interactor` raycasts locally (for an instant prompt), then sends `request_interact(path)` or `request_hold_start(path)` / `request_hold_cancel(path)`.
- **Host:** validates (§5.4), tracks hold progress (replicated for the progress ring), then calls `interactable.on_interact(peer_id)`. The object changes its state and the synchronizers spread it.
- **Hiding spots, doors, code locks, pickups and vehicle seats** are all Interactables.

## 12. Dialogue and subtitles

- **`DialogueDirector`** runs on the host. It decides:
  - which line plays: the solo or group variant, which character speaks, and the bark rate limits (`SCRIPT.md` §2);
  - then sends `play_line(line_id, character_id)` to everyone.
- **Each peer** plays `res://assets/audio/voice/<locale>/<line_id>.ogg` (falling back to English) from the speaker's position and shows `tr(line_id)` as a subtitle.
- **Barks are skipped** while that character's player is talking on voice chat.

## 13. Localization

- **Text:** `localization/strings.csv`, with columns `keys,en,ru`, imported by Godot as translations. Every visible string is a key:
  - `UI_PLAY`;
  - `PROMPT_OPEN`;
  - `DOC_D2_1_BODY`;
  - `CH1_ARM_001`.
- **Language:** `TranslationServer.set_locale()` from the settings. The default is the Steam or OS language if it is `ru`, otherwise `en`.
- **Voice files:** per locale, by line id (§12).
- **Signs with text:** the few textures that carry words get both versions, switched by locale.
- **Fonts** must contain Cyrillic (`ART_AUDIO.md` §6).
- **Test:** every key has both `en` and `ru` filled (§16).

## 14. Settings

The `Settings` autoload owns the file and applies everything. Categories:

| Category | Settings |
|---|---|
| Graphics | Resolution preset, window mode, VSync, FPS cap, fog quality, shadow quality, SSAO, glow, vertex jitter, affine, dither, grain, vignette, chromatic aberration, the "Clean" preset |
| Audio | Bus volumes |
| Voice | Mode, device, gate threshold, mic detection, per-player volume |
| Controls | Sensitivity, invert Y, crouch toggle/hold, rebinding [SHOULD] |
| Gameplay | Field of view, head bob, camera shake, subtitles (on/off and size), hints, name tags, stamina bar, language |

PSX parameters are applied with `RenderingServer.global_shader_parameter_set()`.

## 15. Debug tools (development builds only)

- **F3 overlay:** FPS, frame time, ping, peers, chapter and checkpoint, seed.
- **AI debug:** state labels, noise spheres, sight rays, navigation mesh.
- **Console (`` ` ``):** `noclip`, `god`, `give <item>`, `cp <id>`, `chapter <n>`, `ai freeze`, `kill`, `doom`, `seed <n>`.
- **Gating:** all of this is enabled only when `OS.is_debug_build()` or the export feature tag `dev` is present.

## 16. Testing

- **Unit tests (GUT, in `tests/`)** cover pure logic:
  - inventory rules;
  - the target-score formula and its stickiness;
  - Director menace maths and the peak rule;
  - difficulty table lookups;
  - seed → codes (the same seed gives the same codes);
  - save snapshot round trips and broken-save handling;
  - localization completeness (en + ru for every key).
- **Running tests:** from the GUT panel in the editor, or from the command line (the exact command is checked in Stage 0).
- **Network checklist** (manual, every stage from 2 on):
  - 2 windows on one PC (Debug > Customize Run Instances);
  - then LAN or Radmin VPN;
  - then Steam app 480 with friends.
  - Cases: join, leave, host quits, 4 players, lag.
  - Optional: lag simulation with the free Windows tool "clumsy".
- **Performance check** (Godot profiler and Monitors) at the end of every content stage, against the budget in §18.

## 17. Code rules and naming

**Style:** we follow the official GDScript style guide.

| Thing | Rule | Example |
|---|---|---|
| Files and folders | snake_case | `fuse_box.gd`, `fuse_box.tscn` |
| Classes (`class_name`) | PascalCase | `FuseBox` |
| Nodes in scenes | PascalCase | `Flashlight`, `VoiceMouth` |
| Functions, variables | snake_case | `get_state()`, `hold_time` |
| Private members | leading underscore | `_menace` |
| Constants, enum values | UPPER_SNAKE_CASE | `MAX_PLAYERS`, `State.CHASE` |
| Signals | past tense | `door_opened`, `player_died` |
| Booleans | `is_ / has_ / can_` | `is_hidden` |
| RPC requests / broadcasts | `request_*` / `apply_*`, `play_*`, `fx_*` | `request_interact` |
| Input actions | snake_case (like Godot's own `ui_*` actions) | `interact`, `push_to_talk` |
| Translation keys | UPPER_SNAKE_CASE with a prefix | `UI_`, `PROMPT_`, `DOC_`, `CH1_`, `BARK_` |
| Resources (data) | snake_case `.tres` | `cow_stats.tres`, `item_fuse_a.tres` |

**Rules**

1. **Static types everywhere:** variables, parameters, return types, typed arrays and dictionaries.
2. **One script = one job.** Aim for under about 300 lines per script and under about 40 lines per function.
3. **Node references** use `%UniqueName` or typed `@export` variables. No long `get_node("../../..")` paths.
4. **"Signals go up, calls go down":** a child doesn't reach into its parent, it emits a signal.
5. **No magic numbers.** Tunable values live in `Resource` files or named constants.
6. **Every change to the shared world goes through the host.** The host validates every request (§5.4).
7. **Comments and identifiers in English.** Public functions get a `##` doc comment.
8. **No dead code, no TODOs left in player-facing paths.** A deliberate placeholder is marked `# PLACEHOLDER:` and listed in the stage report.
9. **Order inside a script:** `class_name`, `extends`, doc comment, signals, enums, constants, `@export`, public vars, private vars, `@onready`, built-in functions (`_ready`…), public functions, private functions.

## 18. Performance budget

| Metric | Target |
|---|---|
| Frame rate | **60 fps at 1080p output on a GTX 1060-class GPU** at Medium. The developer's RTX 4060 should stay above 120 fps on High. |
| Host AI + Director | ≤ 1 ms per frame |
| Visible shadowed lights | ≤ 6 (4 flashlights + 2 scene lights). Remote flashlights cast shadows only within 20 m. |
| Draw calls | ≤ 1,500 visible |
| Network | ≤ 50 KB/s per client including voice |
| Memory | ≤ 3 GB RAM, ≤ 2 GB VRAM |
| Chapter load | ≤ 15 s on an SSD |
| Minimum spec (to be confirmed on real hardware in Stage 19) | Windows 10/11 64-bit, 4-core CPU, 8 GB RAM, GTX 1050 Ti 4 GB |

## 19. Git and builds

- **Repository:** a private GitHub repo. Branches: `main` (always works) + one branch per stage (`stage-02-network`). Merge when the stage's checks pass. Small commits in **Conventional Commits** style, for example `feat(player): add sprint and stamina`.
- **Git LFS** for game-ready binaries:
  - `*.png *.jpg *.glb *.gltf *.ogg *.wav *.ttf *.otf *.exr`;
  - `*.dll` (addon DLLs).
- **Ignored:** `.godot/`, `builds/`, `art_source/`, `audio_source/`, `*.tmp`.
- **Committed:** `*.import` and `*.uid` files (they keep import settings and resource IDs stable).
- **Secrets:** none in the repository. Steam partner logins are typed by hand into the Steam tools and never stored in files.
- **Export presets:**
  - "Windows Dev": debug build, feature tag `dev`, console and direct IP enabled.
  - "Windows Release": release build, Steam only.

  Both exclude `tests/*` and `addons/gut/*`. With the GodotSteam GDExtension, ship `steam_api64.dll` and the godotsteam DLL next to the exe; **never** ship `steam_appid.txt`.
- **Version number:** `0.<stage>.<build>` until release, then `1.0.0`. It is shown in the main menu corner.
- **Uploading to Steam:** SteamPipe (`steamcmd` + depot scripts), set up in Stage 20.
