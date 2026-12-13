---
name: gd-multiplayer-sync
description: "State synchronization for Godot 4.7 co-op - MultiplayerSynchronizer config and visibility, owner-driven player poses, snapshot interpolation of remote bodies, host-driven monsters/items/doors, bandwidth and channel choices. Use when replicating state or when remote players/monsters look jittery or desynced."
---

# Multiplayer synchronization (Godot 4.7, GDScript, host-authoritative co-op)

Model: each player **owns** their body (authority = owner, input runs locally, pose is sent out); the **host** owns monsters, items, doors, puzzles and rules. No client-side prediction or rollback is needed for 1-4 player co-op, because nobody simulates another player's body. Events are reliable; continuous state is unreliable and interpolated.

## 1. Pick the mechanism

| State | Mechanism |
|---|---|
| Player pose (position, yaw, pitch, crouch, animation id) | `MultiplayerSynchronizer` "Always" properties, or an unreliable-ordered RPC from the owner at 15-30 Hz |
| Monster pose | Host sends by unreliable RPC every few physics ticks (or a synchronizer); clients interpolate |
| Discrete events (door toggled, item picked up, death, checkpoint, puzzle solved) | Reliable RPC from the host (`"authority"`, `"call_local"`), applied through one function on every peer |
| Rare persistent state (code lock solved, power on) | "On Change" synchronizer property or reliable RPC **plus** full state when a peer (re)joins/loads a checkpoint |
| Large or frequent data (voice) | Own RPC on its own channel, unreliable, small packets |

Prefer sending *events with ids* over sending state every frame. Never sync Objects/Resources (not supported) or `RID`s/instance ids (peer-specific): send ids, names, NodePaths or plain values.

## 2. MultiplayerSynchronizer

Child node of the replicated scene root (`root_path` defaults to `".."`). Edit its **Replication** config in the inspector: add properties (`position`, `rotation`, custom vars) and per property choose **Spawn** (sent once at spawn) and **Replicate**: `Always` (sent every interval, unreliable), `On Change` (delta, reliable), or `Never`.

- Properties: `replication_interval` (Always mode; `0` = every network process frame), `delta_interval` (On Change), `public_visibility`, `visibility_update_mode` (`VISIBILITY_PROCESS_IDLE`, `_PHYSICS`, `_NONE`), `root_path`, `replication_config`.
- Methods: `add_visibility_filter(callable(peer_id) -> bool)`, `remove_visibility_filter`, `set_visibility_for(peer, visible)`, `get_visibility_for`, `update_visibility(for_peer := 0)`. Signals: `synchronized()`, `delta_synchronized()`, `visibility_changed(peer)`.
- Data flows from the **authority** only. A non-authority writing a synced property is overwritten on the next update. If a spawner spawned the root, the synchronizer's visibility also controls the node's existence on a peer.
- Set authority on **every** peer before the node is ready: `_enter_tree()` or the spawner's `spawn_function`; it is recursive by default so the child synchronizer follows. Late authority = errors or the host overwriting the owner.
- Set `replication_interval` on the scene so sender and receiver agree (the receiver needs the same value to size an interpolation window). Keep intervals in the scene, not set by code on one peer.
- Do not sync every transform of every prop: static objects need nothing; physics props that the host simulates sync only while awake (`sleeping` false), and settle on a final state event.
- Visibility filters reduce traffic (e.g. per-level or per-room relevance) but also hide the node's spawn: test them with two instances.

## 3. Interpolating remote bodies

Updates arrive at 15-30 Hz; the screen renders at 60+ Hz. Render remote entities a little in the past and blend between received snapshots. The simple version blends from the previous to the newest value over one interval; the robust version keeps a timestamped buffer and renders about 100 ms behind.

```gdscript
class_name NetInterpolator
extends Node
## Child of a remote (non-authority) body. The body's physics interpolation must be OFF.

@export var target: Node3D
@export var delay: float = 0.1                  # seconds behind the newest snapshot

var _snaps: Array[Dictionary] = []              # {t: float, pos: Vector3, yaw: float}

func _ready() -> void:
	target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # we move it in _process

func push(pos: Vector3, yaw: float) -> void:   # call when a pose arrives
	var now: float = Time.get_ticks_msec() * 0.001
	_snaps.append({"t": now, "pos": pos, "yaw": yaw})
	while _snaps.size() > 20:
		_snaps.pop_front()

func _process(_delta: float) -> void:
	if _snaps.size() < 2:
		if _snaps.size() == 1:
			target.global_position = _snaps[0]["pos"]
		return
	var render_t: float = Time.get_ticks_msec() * 0.001 - delay
	var i: int = 0
	while i < _snaps.size() - 2 and _snaps[i + 1]["t"] < render_t:
		i += 1
	var a: Dictionary = _snaps[i]
	var b: Dictionary = _snaps[i + 1]
	var span: float = maxf(float(b["t"]) - float(a["t"]), 0.0001)
	var f: float = clampf((render_t - float(a["t"])) / span, 0.0, 1.5)   # >1 = brief extrapolation
	target.global_position = (a["pos"] as Vector3).lerp(b["pos"], f)
	target.rotation.y = lerp_angle(float(a["yaw"]), float(b["yaw"]), minf(f, 1.0))
```

- Use receive time on the receiving peer; no clocks need to be shared. Jitter is absorbed by the `delay`.
- Interpolate in `_process`. Remote bodies are not driven by physics, so turn physics interpolation off on them; local owned bodies stay on physics interpolation.
- Angles with `lerp_angle`; discrete values (animation id, crouch) snap on arrival.
- Teleports (respawn, checkpoint, level change): clear `_snaps` and snap, or the body flies across the map. Large position differences (e.g. more than 5 m between snapshots) should snap.
- If the snapshot gap exceeds about 0.5 s, treat the player as lagging and show a connection indicator; do not extrapolate far.
- Head/body turn: send pitch and yaw separately; body follows head after a threshold (done locally from replicated yaw/pitch).

## 4. Host-driven entities

- Monsters: host runs AI and sends pose at 20 Hz (every 3 physics ticks at 60 Hz) + state enum when it changes (reliable). Clients show the state-driven animation, sounds and look from the replicated state; they do not run AI or navigation (`NavigationAgent` off on clients; do not bake navmesh per client if avoidable).
- Items: host owns; clients render. Pickup/drop/throw are requests (`any_peer` RPC validated by the host), results are broadcast. Thrown physics objects: host simulates, clients interpolate while the item moves; send the final transform on settle.
- Doors and levers: replicate the target state (`open`/`closed`/angle target) as an event; each peer animates locally (do not stream the angle).
- Shared notebook, puzzle state, hints: host owns, broadcast changed fields on change.
- Noise events for monsters: computed on the host (voice loudness measured by the host from replicated voice packets or the speaker's reported level, clamped).
- Vehicles: the driver's peer is authority for the vehicle pose; others smooth. Seat assignment by the host.

## 5. Late join and reload

- Joining is refused after Start in this project. Reloading a checkpoint is a *full resync*: host loads state, then sends each peer the world state (or all peers load the same save slice) before unpausing.
- A "full state" RPC for stateful nodes (`get_state()` -> Dictionary of plain values) is the same data used by saves (gd-save-load): reuse it.
- Anything sent as a reliable event only (door opened) must also be in the full state, or a resync drops it.

## 6. Bandwidth

| Lever | How |
|---|---|
| Rate | Pose 20 Hz is plenty; 10 Hz for far monsters; events only when they happen |
| Quantise | Positions as integer centimetres, yaw as 0-255 or 16-bit; Variants cost a type byte plus payload, so pack several values into one `PackedByteArray` for hot paths |
| Transfer mode | Poses `unreliable_ordered`, events `reliable`; reliable on hot paths builds queues under packet loss |
| Channels | Separate channels for poses, events, voice; a flood on one cannot head-of-line block another (channel 0 already has one stream per transfer mode) |
| Relevance | Visibility filters per room/level; skip sync for sleeping bodies |
| Delta | "On Change" properties only send changes |

Estimate: 4 players x 20 Hz x about 30 bytes + monsters is a few KB/s: bandwidth is rarely the limit; voice is the largest stream. Measure with the debugger's network tabs and your own byte counters per RPC kind (custom monitor via `Performance.add_custom_monitor`).

## 7. Testing and debugging sync

- Run two to four instances on one PC (Debug > Customize Run Instances) with `--host` / `--join`; it hides latency, so also add artificial latency/loss (a transport wrapper or an OS tool) before calling sync fixed.
- Log a periodic hash of important state on every peer and compare; mismatches show missing events.
- Symptoms: remote body jitters (no interpolation, interpolation in `_physics_process` while physics interpolation is also on, or interval mismatch); remote body slides after teleport (snapshots not cleared); value snaps back (non-authority writing a synced property); node missing on clients (not spawned through a spawner, path mismatch); host sees it, clients do not (host-only state change without broadcasting).

## Checklist

- [ ] Each node has one writer (its authority); other peers only read.
- [ ] Authority set on every peer in `_enter_tree` / `spawn_function`.
- [ ] Events reliable and also included in full-state resync; poses unreliable_ordered on their own channel.
- [ ] Remote bodies interpolated in `_process` with physics interpolation off on them; teleports clear the buffer.
- [ ] Synchronizer intervals set in the scene (same on all peers); no Object/RID properties.
- [ ] Tested with 2 and 4 instances plus artificial latency.
