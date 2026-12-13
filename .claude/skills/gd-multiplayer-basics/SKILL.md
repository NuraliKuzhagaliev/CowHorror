---
name: gd-multiplayer-basics
description: "Godot 4.7 high-level multiplayer for a 1-4 player host-authoritative co-op game - peers and transports (Offline, ENet, SteamMultiplayerPeer), @rpc rules and validation, authority, MultiplayerSpawner, join/ready handshake, disconnects. Use when adding or debugging networked gameplay."
---

# Multiplayer basics (Godot 4.7, GDScript, listen-server co-op)

Design in this project: one peer is the **host** (peer id 1) and also a player (listen server). Solo = the host alone with the same code (offline peer, no special cases). Players own their own bodies (authority); the host owns monsters, items, doors and puzzles and decides every rule. Transports behind one `Net` autoload: `OfflineMultiplayerPeer` (solo), `ENetMultiplayerPeer` (development, direct IP), `SteamMultiplayerPeer` (GodotSteam). Game code never knows which.

## 1. Facts

- Server/host id is always `1`; clients get random positive ids, never sequential, and they change every session.
- `multiplayer.get_unique_id()`, `multiplayer.is_server()`, `multiplayer.get_peers()`, `multiplayer.get_remote_sender_id()` (inside an RPC).
- Signals on `multiplayer`: `peer_connected(id)` and `peer_disconnected(id)` (on all existing peers; a new peer gets one `peer_connected` per existing peer), and client-only `connected_to_server`, `connection_failed`, `server_disconnected`.
- Shutting down: assign a fresh `OfflineMultiplayerPeer.new()` (or close the peer) and handle the state reset in one place.
- The default peer before you assign one is `OfflineMultiplayerPeer`: the local peer is server, id 1. RPCs with `"call_local"` run locally only.
- The API uses UDP (ENet); forward UDP ports for direct hosting. Optional auth: `multiplayer.auth_callback`, `auth_timeout`, `send_auth`, `complete_auth`.

## 2. Creating the peer

```gdscript
func host_enet(port: int, max_clients: int = 3) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, max_clients)       # check it: port in use = ERR_CANT_CREATE
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	return OK

func join_enet(address: String, port: int) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	return OK
```

- Connect the five signals once in the `Net` autoload (`_ready`), not per game session.
- `max_clients = 3` for 4 players total (the host is not a client).
- Timeouts: `ENetMultiplayerPeer.get_peer(id)` returns an `ENetPacketPeer`; its `set_timeout(timeout, timeout_min, timeout_max)` (milliseconds) shortens the default so a dead peer is detected in seconds.
- Steam: create or join the Steam lobby first, then attach `SteamMultiplayerPeer` (host: `create_host(...)`, client: `create_client(host_steam_id, ...)`) and assign it to `multiplayer.multiplayer_peer`. Check the exact method names and lobby signals against the class reference of your GodotSteam version (community reports show the peer's own lobby helpers and `Steam.lobby_created`/`lobby_joined` behave differently across versions). Test direct-IP ENet separately to separate transport bugs from game bugs.

## 3. RPCs

`@rpc(mode, sync, transfer_mode, channel)`; default `@rpc("authority", "call_remote", "reliable", 0)`. The first three strings may be in any order; the channel integer must come last.

| Part | Values |
|---|---|
| mode | `"authority"` (only the node's authority may call it remotely), `"any_peer"` (any peer may call) |
| sync | `"call_remote"` (default), `"call_local"` (also runs on the caller, needed when the host is also a player) |
| transfer | `"reliable"` (events, state changes), `"unreliable"` (disposable), `"unreliable_ordered"` (streams like poses) |
| channel | Independent ordering streams, e.g. 1 for poses, 2 for voice, so a voice burst cannot block a door event |

Rules:
- Declare every RPC on every peer's script on the node at the **same path**; a checksum over all RPCs in the script (annotation, function name, return type, node path; not the argument list) is compared and mismatches produce confusing errors. When adding RPC nodes at runtime use `add_child(node, true)` (readable names) so paths match.
- RPC methods must be on `Node`-derived classes. Arguments cannot be `Object` or `Callable`; keep them small typed values (ints, strings ids, vectors, packed arrays).
- Call: `fn.rpc(args)` (all peers), `fn.rpc_id(peer_id, args)` (one peer; `1` = host).
- **Never trust an `any_peer` RPC.** The docs: keep the host authoritative for gameplay-critical state, validate arguments, rate-limit, and let clients send *intent*, not results. Inside an `any_peer` function check `multiplayer.get_remote_sender_id()` (never an id argument), that the sender exists and is alive, range, cooldown, valid indexes, finite numbers, allow-listed ids.

```gdscript
# Client asks, host decides, host tells everyone
@rpc("any_peer", "call_local", "reliable")
func request_interact(door_path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:                                  # 0 = called locally on the host
		sender = multiplayer.get_unique_id()
	var player: Player = PlayerRegistry.get_player(sender)
	var door: Door = get_node_or_null(door_path) as Door
	if player == null or door == null or not player.alive:
		return
	if player.global_position.distance_to(door.global_position) > INTERACT_RANGE + 0.5:
		return
	_apply_door.rpc(door_path, not door.is_open)

@rpc("authority", "call_local", "reliable")
func _apply_door(door_path: NodePath, open: bool) -> void:
	var door: Door = get_node_or_null(door_path) as Door
	if door != null:
		door.set_open(open)
```

(`_apply_door` is `"authority"`: only the node's authority, normally the host, can call it, so a client cannot fake it.)

Godot 3 keywords are gone; translate on sight: `remote`/`master`/`puppet` -> `@rpc("any_peer")` / `@rpc("authority")`; `remotesync` -> plus `"call_local"`; `rpc("f", x)` -> `f.rpc(x)`; `rset`/`puppet var` -> `MultiplayerSynchronizer` or RPC; `is_network_master()` -> `is_multiplayer_authority()`; `get_tree().get_network_unique_id()` -> `multiplayer.get_unique_id()`; `NetworkedMultiplayerENet` -> `ENetMultiplayerPeer`; `get_tree().network_peer` -> `multiplayer.multiplayer_peer`.

## 4. Authority

- Every node has one authority peer (default: host). `set_multiplayer_authority(peer_id, recursive := true)` is **local**: call it on every peer (in the spawn function or `_enter_tree`), before the node needs it.
- Player body: authority = owning peer; input, movement and camera run only under `if is_multiplayer_authority()`. Other peers show an interpolated copy (see gd-multiplayer-sync). Rules and consequences (damage, pickups, deaths, door state) are decided by the host.
- Camera, audio listener, HUD, mouse capture only for `multiplayer.get_unique_id() == owner id`.
- A body that moves on one peer only usually has the authority set too late (after `_ready`), or a `MultiplayerSynchronizer` whose `root_path`/properties are wrong.

## 5. Spawning

`MultiplayerSpawner`: `spawn_path` (parent node), scenes registered via `add_spawnable_scene(path)` or the inspector's Auto Spawn List, `spawn_limit`. When the authority (host) adds a registered scene as a direct child of `spawn_path`, it appears on all peers. `spawned(node)` / `despawned(node)` signals fire on remote peers only.

For data-driven spawns use `spawn_function`:

```gdscript
@onready var _spawner: MultiplayerSpawner = $MultiplayerSpawner

func _ready() -> void:
	_spawner.spawn_function = _spawn_player          # set on EVERY peer

func _spawn_player(data: Variant) -> Node:           # runs on all peers; return a node NOT in the tree
	var info: Dictionary = data
	var p: Player = PLAYER_SCENE.instantiate()
	p.name = "Player_%d" % int(info["peer"])         # unique, deterministic name
	p.position = info["pos"]
	p.set_multiplayer_authority(int(info["peer"]))   # authority on every peer
	return p

func host_spawn_player(peer: int, pos: Vector3) -> void:    # host only
	_spawner.spawn({"peer": peer, "pos": pos})
```

- The spawner adds the returned node itself; do not call `add_child`. `spawn(data)` returns the local node.
- Names must be unique among siblings and identical on all peers; sibling name clashes rename nodes and break RPC paths.
- Spawn data must be Variant-serialisable and small.
- Clients cannot spawn: they send a request RPC; the host validates (allow-list of scene ids, never a path from the client) and spawns.
- Spawners replicate to peers connected at that time; late joiners get the existing spawns. This project refuses joins after Start, which avoids late-join state problems.

Levels: swap level scenes inside a fixed `Main` scene through a level spawner with a **ready handshake**: host announces "load level N"; each peer loads (threaded, with the loading screen), then sends `level_ready` to the host; when all peers are ready the host spawns players/monsters and unpauses the world.

## 6. Join, lobby, start

1. Client connects (`connected_to_server`); host gets `peer_connected(id)`.
2. Host allocates a character slot (4 slots), refuses with a reason when full, in progress, or incompatible (send the game version string first and compare). A refused joiner is told why before disconnect.
3. Lobby state (names, characters, ready flags) lives on the host and is replicated by RPC to everyone (reliable).
4. Host Start: lock the lobby (no more joins), choose the seed, send "load level" to all.
5. Everyone reports ready; host spawns bodies, starts monsters.

Version check: put `application/config/version` in the first RPC/auth message; mismatching builds produce RPC checksum errors that look unrelated.

## 7. Disconnects

- Host on `peer_disconnected(id)`: free that player's body, release carried items and held objects (drop where they stood), free vehicle seats and hiding spots, recompute team-dependent rules (the doom threshold), update lobby/HUD, send a "left" message.
- Client on `server_disconnected`: stop gameplay, show a message, free the level, return to the menu; reset `multiplayer.multiplayer_peer` to a new `OfflineMultiplayerPeer`.
- On `connection_failed` show the error and re-enable the Join button. Always handle the case "peer id no longer exists" in RPC handlers (`get_node_or_null`, registry lookups).
- Several peers quitting in the same instant may log one harmless ENet "unable to send" line.
- Host leaves = session over (no host migration). Save at checkpoints so a restart can resume.

## 8. Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| RPC never arrives | Different node path / script checksum, node not yet spawned on the receiver | Same names/paths, use the ready handshake, `add_child(n, true)` |
| `Trying to call an RPC via a multiplayer peer which is not connected` | RPC before the connection exists | Wait for `connected_to_server` |
| Everyone controls every player | Missing `is_multiplayer_authority()` guard | Guard input and movement |
| Host's own action does nothing | RPC lacks `"call_local"` | Add it, or call the function directly on the host |
| Client-side cheating possible | `any_peer` RPC trusts arguments | Validate everything on the host |
| Unreliable state lost | Event sent unreliably | Events reliable, poses unreliable_ordered |
| Voice/pose stalls events | All on channel 0 | Separate channels |
| Stale references after disconnect | Cached player nodes | `is_instance_valid`, registry cleared in `peer_disconnected` |
| Works over ENet, not Steam | Transport differences, lobby timing | Test both; log peer ids and states |

## Checklist

- [ ] `create_server/client` return values checked; signals wired once in `Net`.
- [ ] Authority set on every peer before use; input behind authority guard.
- [ ] Each `any_peer` RPC validates sender, state, range, arguments.
- [ ] Events reliable; poses unreliable_ordered on their own channel.
- [ ] Level change uses a ready handshake; joins refused after Start with a clear reason.
- [ ] Disconnect cleanup covers body, items, seats, rules, UI.
- [ ] Tested with two and four instances (gd-debugging section on multiplayer).
