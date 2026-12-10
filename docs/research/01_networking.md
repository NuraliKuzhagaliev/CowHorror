# 01 — Networking, Steam, voice chat and vehicles

Research date: 2026-12-10. Engine target: Godot 4.7.2 stable, Standard build, GDScript, Windows.
Every key claim has a link. "Unconfirmed" means I looked and could not verify it.

---

## 1. Godot 4.7.2 and relevant changes in 4.5 / 4.6 / 4.7

- **4.7.2 exists.** Released **18 Aug 2026**: 57 fixes, and "no known incompatibilities" with 4.7.1. One multiplayer fix: "Fix peers stopping replication on deleting node they spawned with MultiplayerSpawner" (GH-109864). — [Maintenance release 4.7.2](https://godotengine.org/article/maintenance-release-godot-4-7-2/), [PR #109864](https://github.com/godotengine/godot/pull/109864)
- **Dates:** 4.6 stable 26 Jan 2026. 4.7 stable 18 Jun 2026. 4.7.1 14 Jul 2026. 4.7.2 18 Aug 2026. There is no 4.7.3. **Godot 4.8 is at RC3 (8 Dec 2026)**, so 4.8 stable is probably only weeks away. — [Download archive](https://godotengine.org/download/archive/)
- **Jolt is the default 3D physics engine for new projects since 4.6.** "The default 3D physics engine for newly created projects is now Jolt Physics." Existing projects keep their setting (`physics/3d/physics_engine`). — [Upgrading to 4.6](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.6.html), [Using Jolt Physics (4.7)](https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html)
- **Other 4.6 defaults:** new Windows projects use **Direct3D 12** (setting `rendering/rendering_device/driver.windows`). Scene files now store unique node IDs, so re-save scenes after an upgrade. — [Upgrading to 4.6](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.6.html)
- **4.5 breaking changes that matter here:** `Node.get_rpc_config` was renamed to `get_node_rpc_config`. With Jolt, Area3D overlaps with static bodies are always reported, so filter them with collision layers. — [Upgrading to 4.5](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.5.html)
- **4.7 breaking changes that matter here:** — [Upgrading to 4.7](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.7.html)
  - Jolt: the sign of `WorldBoundaryShape3D` plane distance is flipped, and SoftBody3D mass and stiffness changed.
  - Audio: the default `area_mask` for audio stream players changed from 1 to 0. This affects Area3D reverb and bus overrides, so set it back to 1 if you use reverb zones.
  - Input: the mouse and keyboard device ID changed from `0` to `InputEvent.DEVICE_ID_MOUSE`.
  - The guide lists **no multiplayer or networking breaking changes**.
- **3D physics interpolation** is available. Turn it on at *Project Settings > Physics > Common > Physics Interpolation*. Call `reset_physics_interpolation()` after a teleport, such as a checkpoint respawn. The docs warn that moving objects outside the physics tick causes jitter that "may not be visible on your machine, but it will occur for some players". The page says nothing about networking. — [Using physics interpolation (4.7)](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/using_physics_interpolation.html)
- The 4.7 release page doesn't mention physics, multiplayer or audio at all. Its highlights are about rendering, Android and XR. — [Godot 4.7 release page](https://godotengine.org/releases/4.7/)

## 2. High-level multiplayer in Godot 4.7

### Building blocks (official docs)
- **`@rpc`** defaults to `@rpc("authority", "call_remote", "reliable", 0)`. The modes are `any_peer`/`authority`, `call_local`/`call_remote`, and `reliable`/`unreliable`/`unreliable_ordered`, plus a channel number. The channel must be the **last** argument. Use separate channels so that, for example, voice packets don't block game events. — [High-level multiplayer (4.7)](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html)
- **Same node path on every peer.** The sender and receiver must have the same NodePath. Use `add_child(node, true)` to get readable names. RPCs are matched by a checksum over *all* `@rpc` functions in a script, so both peers must run identical scripts. A mismatch can produce errors that seem to be about some other RPC. — [same page](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html)
- **Authority:** the server (peer ID 1) is the authority by default. `set_multiplayer_authority()` is per node, and `multiplayer.get_remote_sender_id()` tells you who sent an RPC. — [same page](https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html)
- **ENet:** the signatures are `create_server(port, max_clients=32, ...)` and `create_client(address, port, ...)`. For our lobby, use `max_clients = 1`. The high-level API is UDP-only. — [ENetMultiplayerPeer (4.7)](https://docs.godotengine.org/en/4.7/classes/class_enetmultiplayerpeer.html)
- **Timeouts:** `ENetPacketPeer.set_timeout(timeout, timeout_min, timeout_max)` takes values in milliseconds. A long `timeout_max` keeps a friend on a laggy connection from being dropped too early. — [ENetPacketPeer (4.7)](https://docs.godotengine.org/en/4.7/classes/class_enetpacketpeer.html)
- **MultiplayerSynchronizer:** sends the listed properties from the node's authority to the other peers.
  - Options: `replication_interval` / `delta_interval` (0 means every network frame), `public_visibility`, `set_visibility_for(peer, bool)` and visibility filters.
  - It **cannot sync Object/Resource properties**.
  - If the node was spawned by a MultiplayerSpawner, its visibility also controls spawn and despawn on each peer. — [MultiplayerSynchronizer (4.7)](https://docs.godotengine.org/en/4.7/classes/class_multiplayersynchronizer.html)
- **Replication modes** (from the SceneReplicationConfig docs): — [SceneReplicationConfig (4.7)](https://docs.godotengine.org/en/4.7/classes/class_scenereplicationconfig.html)
  - **Always** sends every frame, *unreliable*. Use it for positions.
  - **On change** sends *reliable* updates only when the value changes. Use it for a door's open state or a health value.
  - `property_set_sync` / `property_set_watch` are deprecated.
- **MultiplayerSpawner:** scenes in its list that are added under `spawn_path` replicate "from the authority" to the other peers. `spawn_function` + `spawn(data)` handle custom spawns. `spawn_limit` caps the count. The `spawned`/`despawned` signals fire on remote peers only. — [MultiplayerSpawner (4.7)](https://docs.godotengine.org/en/4.7/classes/class_multiplayerspawner.html)

### Recommended architecture for CowHorror
This is the pattern from the official replication article (Feb 2023; still the reference design), adapted to our game. — [Multiplayer in Godot 4.0: Scene Replication](https://godotengine.org/article/multiplayer-in-godot-4-0-scene-replication/)
- **Host (peer 1) owns the world.** That means monsters, doors, items, puzzles, checkpoints and level state. They use server-authority synchronizers, and changes to them are host-only RPCs (`@rpc("authority", "call_local", "reliable")`).
- **Each player owns their own body.** The host spawns the player scenes through a MultiplayerSpawner and names each one `str(peer_id)`. In `_enter_tree()` (not `_ready()`), the player sets `set_multiplayer_authority(name.to_int())`. The owner simulates movement locally and syncs position/rotation as "Always". This is not cheat-proof, which is fine for a friends-only co-op game. Forum threads repeatedly report that setting authority in `_ready()` breaks the synchronizer ("unable to process the pending spawn"). — [forum thread](https://forum.godotengine.org/t/multiplayersynchronizer-is-unable-to-process-the-pending-spawn/69548)
- **Clients ask, the host decides.** For example, "open door" is `@rpc("any_peer")` on the host. The host checks `get_remote_sender_id()` and distance, then applies the change.
- **Level changes:** the host swaps levels through a dedicated *level* MultiplayerSpawner with `spawn_limit = 1`. Do **not** use `change_scene_to_file()` during a session. — [replication article](https://godotengine.org/article/multiplayer-in-godot-4-0-scene-replication/)
- **Add a "loaded" handshake (my recommendation).** The client RPCs "level ready" to the host. Only then does the host start the monsters and the timers.

### Common pitfalls
- **"Node not found"** comes from mismatched names/paths, a spawn order where the parent spawner hasn't replicated yet, or nested spawners. — [forum: layered spawners](https://forum.godotengine.org/t/layered-mutliplayer-spawners-cause-get-node-node-not-found-error/51634), [GitHub #76894](https://github.com/godotengine/godot/issues/76894)
- **Authority must agree on every peer.** `set_multiplayer_authority` is *not* replicated, so run the change through an RPC (`call_local`) on all peers. If you don't, both peers think they own the node. — [forum: bidirectional sync](https://forum.godotengine.org/t/multiplayer-bidirectional-syncronization/96830)
- **Empty synchronizer:** nothing syncs until you add properties to the replication config. — [forum, 4.7.1](https://forum.godotengine.org/t/multiplayersynchronizer-not-syncing-properties-no-errors/141965)
- **Despawn:** only the authority should free a spawned node. Clients that `queue_free` it themselves get errors. A related desync bug was fixed in 4.7.2 (see section 1). — [forum: freeing synced entities](https://forum.godotengine.org/t/freeing-removing-synchronized-entities/70258)
- **RPC right after a spawn:** the node may not exist on the client yet (my inference from the "Node not found" reports). Wait for the `spawned` signal or the handshake before you send RPCs.
- **Physics bodies on clients:** if both peers simulate the same RigidBody3D, they "fight". Freeze it on the peers that are not its authority, and only apply the received state there. — [forum: jittery RigidBody](https://forum.godotengine.org/t/jittery-rigidbody-movement-on-client-side/38377)
- **Jitter:** raw synced positions arrive irregularly. In a 4.2 thread, packets arrived 2–4 frames apart. On the receiving side, interpolate between the last two snapshots with a ~50–100 ms buffer; don't snap to each packet. — [forum: P2P physics](https://forum.godotengine.org/t/p2p-networked-physics-inaccuracy-seeking-help/45340)

### Testing
- **Two windows on one PC:** use *Debug > Customize Run Instances…*. Turn on "Enable Multiple Instances", set the count to 2, and give each instance its own launch arguments (e.g. `--host` / `--join`). — [Debugging tools overview (4.7)](https://docs.godotengine.org/en/4.7/tutorials/scripting/debug/overview_of_debugging_tools.html)
- **Friends over the internet without port forwarding** (prices checked 2026-12-10):
  - **Tailscale Personal:** free, up to 6 users, "non-commercial use" only. — [tailscale.com/pricing](https://tailscale.com/pricing)
  - **ZeroTier Personal:** free, 10 devices, 1 network, "Personal, non-commercial use". — [zerotier.com/pricing](https://www.zerotier.com/pricing/)
  - **Radmin VPN:** "completely free… without ads or any paid features", Windows only; the page states no user limit. — [radmin-vpn.com](https://www.radmin-vpn.com/)
  - The Tailscale and ZeroTier free tiers are "non-commercial". Testing a game you plan to sell is a grey area that I could not resolve.
  - **Best long-term option: Steam networking with test app ID 480.** It goes through Valve's relay, which hides IPs and needs no port forwarding. — [Steam Networking docs](https://partner.steamgames.com/doc/features/multiplayer/networking). See section 3.

## 3. GodotSteam

- **Hosting moved to Codeberg.** The GitHub repo is now archived and read-only. — [GitHub releases](https://github.com/GodotSteam/GodotSteam/releases), [Codeberg](https://codeberg.org/godotsteam/godotsteam)
- **Latest is v4.24 (8 Nov 2026), Steamworks SDK 1.65.** — [Codeberg releases](https://codeberg.org/godotsteam/godotsteam/releases)
  - **Pre-compiled editor + export templates** are built "in Godot 4.7.2 and 4.5.2 variants" (templates tagged `g472`).
  - The **GDExtension** plugin (`v4.24-gde`) is for "Godot 4.4+".
- **Docs:** godotsteam.com blocked automated fetching; I used its mirror [godotsteam.pages.dev](https://godotsteam.pages.dev/). Changelog: 4.23 fixed builds for "Godot version prior to 4.7", which confirms the project tracks 4.7. — [changelog](https://godotsteam.pages.dev/changelog/godot4/)
- **License:** MIT. — [Codeberg README](https://codeberg.org/godotsteam/godotsteam)
- **SteamMultiplayerPeer is now built into GodotSteam.** The standalone repo is retired: "merged into the main GodotSteam 4.x branch". — [Codeberg multiplayerpeer](https://codeberg.org/godotsteam/multiplayerpeer)
  - Dec 2025 blog: it is "also been wrapped into the main GDExtension". — [blog](https://godotsteam.pages.dev/blog/category/multiplayerpeer)
  - Server builds don't include it. — [MultiplayerPeer tutorial, 2 Jun 2026](https://godotsteam.pages.dev/tutorials/multiplayer_peer/)
  - **v4.24 is a security fix for MultiplayerPeer** ("checks the claimed ID… closes the connection if it's bad"). Use ≥ 4.24. — [blog](https://godotsteam.pages.dev/blog/)
  - API: `create_host(0)`, `create_client(steam_id, 0)`, `connect_to_lobby(lobby_id)`, `host_with_lobby(lobby_id)`. — [class docs](https://godotsteam.pages.dev/classes/multiplayer_peer/)
  - Do **not** combine it with the older ExpressoBits "Steam Multiplayer Peer" plugin. Its classes conflict, and its development is paused. — [blog](https://godotsteam.pages.dev/blog/category/multiplayerpeer), [expressobits repo](https://github.com/expressobits/steam-multiplayer-peer)
- **Initialization:** `steamInitEx()` returns `{status, verbal}`. You can set the app ID in Project Settings > Steam > Initialization. Call `Steam.run_callbacks()` every frame from an autoload that always processes. **Use app ID 480 (Spacewar) during development.** — [Initializing (14 May 2026)](https://godotsteam.pages.dev/tutorials/initializing/)
- **Lobbies:** `Steam.createLobby(type, max_members)` → `lobby_created(result, lobby_id)` → `lobby_joined(...)`. Use `setLobbyData` for key/value data and `Steam.activateGameOverlayInviteDialog(lobby_id)` to open the invite dialog. — [Lobbies tutorial (24 Jun 2026)](https://godotsteam.pages.dev/tutorials/lobbies/)
  - **Joining from an invite:**
    - If the game is already running, the `join_requested(lobby_id, friend_id)` signal fires.
    - If the game is not running, Steam launches it with `+connect_lobby <id>`; read it with `OS.get_cmdline_args()`.
    - The tutorial's sample code for this has variable-name bugs; don't copy it blindly.
  - The tutorial warns that the overlay "can be unreliable with Vulkan". While testing, it may only work when the game is launched from the Steam client.
  - Since 4.6, new Windows projects render with D3D12. I could not confirm overlay behaviour with Godot + D3D12; test it early.
- **App 480 caveat:** many developers share Spacewar, so a public lobby search returns strangers' lobbies. Tag your lobbies with a unique key and filter on it before *every* request, or just use friends-only lobbies plus invites. — [Steamworks ISteamMatchmaking](https://partner.steamgames.com/doc/api/ISteamMatchmaking), [forum](https://forum.godotengine.org/t/godotsteam-lobbies-not-visible/127733)
- **Rich presence:** `Steam.setRichPresence("steam_display", "#token")` needs a localization `.vdf` uploaded to *your own* app in Steamworks, so it can't really be tested on 480. — [Rich presence (27 Jan 2026)](https://godotsteam.pages.dev/tutorials/rich_presence/)
- **Shipping on Windows:** — [Exporting and shipping (22 Sep 2025)](https://godotsteam.pages.dev/tutorials/exporting_shipping/)
  - Ship `steam_api64.dll`.
  - With the GDExtension, also ship the `godotsteam` DLL and use the **regular** Godot export templates. With the pre-compiled editor, use the **GodotSteam** templates; mixing them causes a crash.
  - **Don't ship** `steam_appid.txt`; it's for development only.

## 4. Proximity voice chat

### (a) Steam Voice through GodotSteam
- **API:**
  - `Steam.startVoiceRecording()` / `stopVoiceRecording()`.
  - `getAvailableVoice()` → `{result, size}`. It was removed in GodotSteam 4.16–4.18.1 and restored in 4.19.
  - `getVoice()` → `{result, written, buffer}`. Call it once per frame.
  - `decompressVoice(buffer, sample_rate)` returns "raw single-channel 16-bit PCM", at any rate from 11025 to 48000.
  - `getVoiceOptimalSampleRate()` gives the decoder's native rate, which uses the least CPU. — [User class docs](https://godotsteam.pages.dev/classes/user/)
- **You send the data yourself.** "The Steam Voice API does not provide the means of doing so directly." Valve recommends push-to-talk, and `SetInGameVoiceSpeaking` mutes Steam's own friend voice chat. — [Steamworks Voice](https://partner.steamgames.com/doc/features/voice)
- **Works over ENet:** the official GodotSteam voice tutorial (updated 23 Jun 2026) sends the buffer with an ordinary Godot RPC (`unreliable`). Playback goes into an `AudioStreamGenerator` at 48000 Hz. So Steam Voice also works in direct-IP dev mode, **as long as Steam is running on both PCs**. — [Voice tutorial](https://godotsteam.pages.dev/tutorials/voice/)
- **Known issue:** the tutorial authors traced choppy audio to Steam's echo cancellation and fixed it by turning that off in the Steam client settings. — [same](https://godotsteam.pages.dev/tutorials/voice/)
- **Codec and bandwidth:** Valve doesn't publish them. Unconfirmed.

### (b) Godot-native mic + Opus addon
- **Microphone capture:** `AudioStreamMicrophone` needs `audio/driver/enable_input = true` (default `false`). Microphone samples arrive through `AudioEffectCapture` as stereo float PCM, with a ring buffer of 0.1 s by default. — [AudioStreamMicrophone](https://docs.godotengine.org/en/4.7/classes/class_audiostreammicrophone.html), [AudioEffectCapture](https://docs.godotengine.org/en/4.7/classes/class_audioeffectcapture.html)
- **New experimental mic API:** 4.6/4.7 also include `AudioServer.set_input_device_active()`, `get_input_frames()` and `get_input_frames_available()`, all marked "Experimental… may be changed or removed". — [AudioServer (4.7)](https://docs.godotengine.org/en/4.7/classes/class_audioserver.html)
- **TwoVoip** (goatchurchprime, **MIT**). — [GitHub](https://github.com/goatchurchprime/two-voip-godot-4), [releases](https://github.com/goatchurchprime/two-voip-godot-4/releases), [Asset Library](https://godotengine.org/asset-library/asset/3169)
  - It is a GDExtension with Opus (~1 kB/s), RNNoise denoise, SpeexDSP, a voice gate, a jitter buffer and lag management.
  - Latest release: 7.0.2, "WebRTC audio conditioning" (28 Nov 2026).
  - Releases are tested on **Godot 4.6**; 4.7 isn't named. A 4.8 fix arrived in 6.6.2.
  - It changes quickly (versions 6.1 → 7.0.2 in about 3 months).
  - GDExtensions built for an older minor version are *meant* to load in newer ones, but that isn't guaranteed. — [What is GDExtension](https://docs.godotengine.org/en/4.4/tutorials/scripting/gdextension/what_is_gdextension.html)
- **Godot-Opus** is listed for Godot 4.1, and its own page says it is "not truly streaming". The old `godot-voip` addon doesn't support Godot 4. — [search summary of Asset Library entries](https://www.godotengine.org/asset-library/asset/edit/24172)
- **Real bug report:** in a proximity-chat game (two_voip, Godot 4.5), players heard themselves. The cause was a stray `AudioStreamMicrophone` in the settings menu. Keep exactly one mic stream. — [forum, Dec 2025](https://forum.godotengine.org/t/player-can-hear-themselves-in-online-proximity-chat-game-after-4-4-to-4-5-move/129933)

### Playback, latency, loudness
- **AudioStreamGenerator:** `buffer_length` defaults to 0.5 s; lower values mean less latency but more risk of crackling. The docs say it is "best used from C#… or GDExtension". From GDScript, use 11025–24000 Hz. It **does not resample**, so set `mix_rate` to the decode rate. — [AudioStreamGenerator (4.7)](https://docs.godotengine.org/en/4.7/classes/class_audiostreamgenerator.html)
- **Proximity:** put the generator on an `AudioStreamPlayer3D` attached to the partner's head. Its `max_distance`/attenuation settings give the "only nearby" effect. Avoiding underruns is up to us (pre-buffer ~100 ms, and insert silence when packets are late). I found no measured latency figures for either option. Unconfirmed.
- **Loudness for monsters:**
  - Compute the RMS of the PCM frames you already have; for Steam Voice, that's after `decompressVoice`.
  - Or read `AudioServer.get_bus_peak_volume_left_db(bus, 0)` on the bus where the voice plays. — [AudioServer (4.7)](https://docs.godotengine.org/en/4.7/classes/class_audioserver.html)
  - The host receives and decodes the partner's voice anyway, so it can measure the partner's loudness itself. For its own mic, it decodes its own packets locally.
- **Windows mic permission:** *Settings > Privacy & security > Microphone > "Let desktop apps access your microphone"* must be on. — [Microsoft Support](https://support.microsoft.com/en-us/windows/turn-on-app-permissions-for-your-microphone-94991183-f69d-b4cf-4679-c98ca45f577a)

## 5. Networked drivable vehicles

- **VehicleBody3D:** a raycast vehicle that the docs say "has known issues and isn't designed to provide realistic 3D vehicle physics". For advanced vehicles the docs suggest writing your own on RigidBody3D. The node's origin is its centre of gravity, and there is no gearbox. — [VehicleBody3D (4.7)](https://docs.godotengine.org/en/4.7/classes/class_vehiclebody3d.html)
- **It runs on Jolt.** The node is implemented in `scene/` code using generic raycasts and `apply_impulse` (`_ray_cast`, `_update_suspension`, `_update_friction`), not Jolt's native vehicle constraint. So it works on Jolt, but it doesn't get Jolt's vehicle features. — [vehicle_body_3d.cpp @ 4.7-stable](https://github.com/godotengine/godot/blob/4.7-stable/scene/3d/physics/vehicle_body_3d.cpp)
- **Reported problems, all from forum users:**
  - Wheels not getting traction (4.6.3). — [forum](https://forum.godotengine.org/t/vehiclebody3d-wheels-not-colliding-with-ground/140102)
  - Wheels sinking into the ground (4.6.2). — [forum](https://forum.godotengine.org/t/vehicle-wheels-sinking-into-the-floor/136330)
  - Joints on a vehicle going "springy" with Jolt (4.7.1). — [forum](https://forum.godotengine.org/t/jolt-physics-causing-floaty-springy-joints/142182)
  - I found no official Jolt + VehicleBody3D bug list.
- **Bicycles:** a two-wheeled VehicleBody3D falls over. Common fixes:
  - (1) Put 2 hidden side "outrigger" wheels, or a wide invisible collider, on the bike.
  - (2) Apply an upright torque every physics step (a PD/PID controller), and fake the lean in the visuals.
  - (3) Write a custom raycast controller on a RigidBody3D with locked roll. There is an MIT "Godot Simple Motorcycle Physics" addon (v1.0.0, Godot 4.5) to study. — [Asset Library edit](https://godotengine.org/asset-library/asset/edit/20285), [repo](https://github.com/rishabhsinghio/Godot-Simple-Motorcycle-Physics)
  - These ideas come from community threads in other engines, not from Godot docs. — [Roblox devforum](https://devforum.roblox.com/t/balancing-a-two-wheeled-vehicle/3884033), [Babylon forum](https://forum.babylonjs.com/t/how-to-prevent-motorcycle-from-falling-over/58124)
- **Driver owns the car.** The driver's PC simulates it and syncs transform + velocity. On other PCs the body is frozen and only interpolated.
  - A real 4.6 report shows the trap: the driver sees smooth movement, but the **passenger sees heavy stutter**, and below 30 FPS the car drifts out of sync. No fix was posted. — [forum, Feb 2026](https://forum.godotengine.org/t/multiplayer-synchronization-of-passenger/132332)
  - Lesson: attach the passenger to the seat in *local* space (reparent the camera, or compute its position from the interpolated car each frame). Don't sync the passenger's world position separately.
- **Authority transfer when the driver changes:**
  - The host decides who sits where.
  - Then a `call_local` RPC sets the new authority on **all** peers, unfreezes the body on the new owner, and freezes it on the old one.
  - It has to be done through an RPC because authority isn't replicated. — [forum](https://forum.godotengine.org/t/how-to-change-multiplayer-authority-for-interactable-objects/132685)
  - Expect a small "pop" at the moment of handover.
- **Rollback libraries:** netfox (MIT; v1.49.12, 23 Nov, year not shown) supports physics rollback, but through a Rapier driver. Too complex for us. — [netfox releases](https://github.com/foxssake/netfox/releases)
- **Honest risk: HIGH.** Physics vehicles are the riskiest feature in this plan. That is true even for experienced teams, and here no tested community template exists for Godot 4.7. For a beginner with AI-written code, budget 3–6 weeks of tuning.
  - **Fallback:** "arcade" vehicles. Use a CharacterBody3D or kinematic body that the driver moves with simple acceleration/turn formulas, with fake lean, tilt and suspension done in the visuals. The car stays physics-free: the driver syncs its transform, and the passenger is parented to it. This is far more predictable over the network.

---

## Recommendations for CowHorror

1. **Engine:** stay on **4.7.2**. Don't jump to 4.8 mid-project until GodotSteam ships 4.8 builds. New project = Jolt + D3D12 by default; keep both, but test the Steam overlay early.
2. **GodotSteam:** use the **GDExtension v4.24+** (from the Asset Library or Codeberg) with the regular 4.7.2 export templates. It's simpler for a beginner than the custom editor, and it includes SteamMultiplayerPeer. Use the pre-compiled 4.7.2 editor only if the GDExtension misbehaves.
3. **Network layer:** write the game against `multiplayer` only, and put the peer type behind one `NetworkManager` autoload: `ENetMultiplayerPeer` (dev/LAN/VPN) or `SteamMultiplayerPeer` (release). Everything else stays identical.
   - Use solo = `create_server` with no client (or `OfflineMultiplayerPeer`). Either way, the host code path is the same.
   - Cap the lobby with `max_clients = 1` (ENet) and `createLobby(..., 2)` (Steam).
4. **Authority:** host owns the world; each player owns their body (authority set in `_enter_tree`); clients send requests through `any_peer` RPCs, and the host validates them. Changes to levels and checkpoints go through a level spawner plus the "loaded" handshake.
5. **Internet tests:** move to **Steam + app 480 + friends-only lobbies** as early as possible (free relay, no port forwarding). Until then, use **Radmin VPN**, which has no "non-commercial" clause on its site, or Tailscale.
6. **Voice:** **Steam Voice via GodotSteam.**
   - Transport: Godot RPCs (`unreliable_ordered`, its own channel), so it works on ENet *and* Steam.
   - Playback: an `AudioStreamGenerator` on an `AudioStreamPlayer3D` at 24000 Hz.
   - The host computes RMS loudness for the monster AI.
   - Why: no extra native dependency, and Steam handles the mic and codec.
   - Fallback: TwoVoip, if choppiness or GDScript decoding cost is a problem.
   - Do a 1–2 day "voice spike" before you build the AI on top of it.
7. **Vehicles:** prototype the **arcade fallback first** (1 week). Try VehicleBody3D for the car only if the arcade version feels bad. For bikes, use a custom controller rather than a two-wheel VehicleBody3D.

## Confidence / open questions

- **High:** release dates; that Jolt is the default; the @rpc, Synchronizer and Spawner APIs; GodotSteam v4.24 builds for 4.7.2; the GDExtension being "4.4+"; the Steam Voice API names; VPN free tiers (checked today).
- **Medium:**
  - SteamMultiplayerPeer being included in the GDExtension. Two blog/docs statements say so, but I couldn't open the 4.24 GDExtension zip to check.
  - TwoVoip working on 4.7: tested on 4.6; forward compatibility is likely but not promised.
  - The pitfalls from forum threads: real user reports, not official docs.
- **Low / unconfirmed:**
  - Steam Voice bandwidth, codec, and whether it gates silence.
  - Steam overlay with Godot + D3D12.
  - Real-world voice latency figures.
  - Whether Tailscale or ZeroTier "non-commercial" terms allow testing a commercial game.
- **Check next:**
  1. Install GodotSteam GDExtension 4.24 in a 4.7.2 project and confirm `SteamMultiplayerPeer` exists and the overlay opens (D3D12 *and* Vulkan).
  2. Run a two-instance ENet test with Customize Run Instances.
  3. Run the Steam Voice spike across the internet with one friend.
  4. Build a one-week arcade-car prototype with driver/passenger sync.
