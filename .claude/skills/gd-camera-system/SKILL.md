---
name: gd-camera-system
description: "First-person Camera3D rig for Godot 4.7 co-op horror - mouse look with physics interpolation, trauma shake, head bob, FOV, spectator cameras, SubViewport pitfalls. Use when building or debugging the player camera."
---

# First-person camera (Godot 4.7, GDScript, co-op)

Verified against the Godot docs (stable/4.8 pages; the APIs below are unchanged from 4.4+).

## 1. Rig and physics interpolation

Project uses 60 Hz physics with physics interpolation on. Mouse look must react on the next rendered frame, not the next physics tick, so the yaw rig is excluded from interpolation while its parent body stays interpolated (the child still inherits the body's smoothed position - this is the pattern the Godot docs recommend):

```
Player (CharacterBody3D)                 physics_interpolation_mode = Inherit/On
└── YawRig (Node3D)                      physics_interpolation_mode = OFF, rotation.y = yaw
    └── Head (Node3D)                    rotation.x = pitch (position = eye height)
        └── ShakeAnchor (Node3D)         per-frame shake / bob offsets
            └── Camera3D
```

```gdscript
class_name FirstPersonLook
extends Node3D
## Attach to YawRig. Local player only.

@export var sensitivity: float = 0.0022      # radians per mouse pixel; expose in Settings
@export var invert_y: bool = false
@export var pitch_limit: float = deg_to_rad(88.0)

@onready var _head: Node3D = $Head

var _pitch: float = 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		rotation.y -= motion.relative.x * sensitivity
		var dy: float = motion.relative.y * sensitivity * (-1.0 if invert_y else 1.0)
		_pitch = clampf(_pitch - dy, -pitch_limit, pitch_limit)
		_head.rotation.x = _pitch
```

Rules:
- Body movement, `move_and_slide()`, game logic: `_physics_process`. Camera-only effects (look, shake, bob, FOV): `_process`.
- After teleporting a player (respawn, checkpoint reload, vehicle exit) set the transform first, then call `reset_physics_interpolation()`; the other order leaves a one-frame streak.
- Movement direction comes from the yaw: build it from `YawRig.global_basis` (a non-interpolated node, so `_physics_process` reads its latest yaw) or from a stored yaw variable.
- Cameras of remote players: `camera.current = is_multiplayer_authority()` (set in `_enter_tree`/`_ready` after authority is assigned). Two current cameras in one viewport silently fight; `make_current()` on one demotes the other.
- Lock yaw/pitch input while hiding, sitting in a vehicle (use a limited range, e.g. +-2.4 rad yaw relative to the seat), reading a note, or in menus (`Input.mouse_mode = MOUSE_MODE_VISIBLE`).
- Gamepad look: read the stick in `_process` and multiply by `delta` (rate in rad/s), never per event.

## 2. Trauma-based shake (3D)

Offset scales with `trauma^2`; trauma decays linearly. Apply to `ShakeAnchor`, not to `Head`, so it never fights pitch. Respect the "screen shake" accessibility setting (multiplier 0..1).

```gdscript
class_name CameraShake
extends Node3D
## Attach to ShakeAnchor.

@export var max_rotation: Vector3 = Vector3(deg_to_rad(2.5), deg_to_rad(2.0), deg_to_rad(3.0))
@export var max_offset: Vector3 = Vector3(0.03, 0.03, 0.0)
@export var decay: float = 1.2               # trauma lost per second
@export var frequency: float = 40.0

var strength: float = 1.0                    # from Settings (accessibility)
var _trauma: float = 0.0
var _t: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.seed = randi()

func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)

func _process(delta: float) -> void:
	if _trauma <= 0.0:
		rotation = Vector3.ZERO
		position = Vector3.ZERO
		return
	_trauma = maxf(_trauma - decay * delta, 0.0)
	_t += delta * frequency
	var s: float = _trauma * _trauma * strength
	rotation = Vector3(
		max_rotation.x * s * _noise.get_noise_2d(_t, 0.0),
		max_rotation.y * s * _noise.get_noise_2d(_t, 100.0),
		max_rotation.z * s * _noise.get_noise_2d(_t, 200.0))
	position = Vector3(
		max_offset.x * s * _noise.get_noise_2d(300.0, _t),
		max_offset.y * s * _noise.get_noise_2d(400.0, _t), 0.0)
```

Local-only effect: trigger it from a signal on the local peer (hit, monster roar within N metres, explosion, landing). Do not replicate shake over the network; replicate the event and let each peer compute its own shake from distance: `add_trauma(clampf(1.0 - dist / radius, 0.0, 1.0) * 0.6)`.

## 3. Head bob and footstep sync

Drive the bob by distance travelled, not time, so it stops when the player stops and follows sprint speed. Put it on a separate node (or sum with shake) so effects add up.

```gdscript
@export var bob_amplitude: float = 0.035
@export var bob_per_metre: float = 1.8       # cycles per metre -> stride length ~0.55 m
var _phase: float = 0.0

func update_bob(horizontal_speed: float, on_floor: bool, delta: float) -> void:
	if on_floor and horizontal_speed > 0.1:
		_phase += horizontal_speed * delta * bob_per_metre * TAU
		position.y = absf(sin(_phase)) * bob_amplitude
		position.x = cos(_phase * 0.5) * bob_amplitude * 0.5
	else:
		position = position.lerp(Vector3.ZERO, 10.0 * delta)
```

Emit a footstep when `sin(_phase)` crosses its minimum (phase wraps past a multiple of PI) so sound matches the visible step. Gate everything with the "head bob" setting.

## 4. FOV and zoom

- `Camera3D.fov` is the vertical FOV by default (`keep_aspect = KEEP_HEIGHT`, default fov 75). Players expect a horizontal slider: `vfov = rad_to_deg(2.0 * atan(tan(deg_to_rad(hfov) * 0.5) / aspect))`, aspect = viewport width / height (16/9 here).
- Sprint kick or scare zoom: `create_tween().tween_property(camera, "fov", target, 0.15)`; kill the previous tween first (`if _fov_tween: _fov_tween.kill()`).
- `near` is 0.05 by default; lowering it reduces wall clipping but hurts depth precision. Held items cutting into walls is better solved with a separate viewmodel camera/SubViewport with its own `cull_mask` (`Camera3D.set_cull_mask_value(layer, enabled)`), or by pulling the item back when a short ray in front of the camera hits geometry.
- `Camera3D.is_position_behind(point)` / `is_position_in_frustum(point)` give cheap "is this thing on screen" tests (monster-in-view scare logic, look-at puzzles). Combine with a physics ray for occlusion.

## 5. SubViewport (640x360 PS1 look) pitfalls

- The camera belongs to the SubViewport it lives in; `get_viewport().get_camera_3d()` returns that viewport's camera.
- A SubViewport does not hear: set `audio_listener_enable_3d = true` on the one that holds the gameplay camera, and only one listener should be active. Without it 3D audio (including 3D voice chat) is silent.
- Screen-to-world rays: the mouse position is in window pixels; when the viewport is scaled inside a `SubViewportContainer` (`stretch = true`), the container maps the input for you. For interaction use the screen centre: `camera.project_ray_origin(center)` and `project_ray_normal(center)` with `center = get_viewport().get_visible_rect().size * 0.5`, or simply `-camera.global_basis.z` from `camera.global_position`.
- Integer-scale output so pixels stay square; keep the SubViewport size independent of window size and change only the container scale.

## 6. Spectator (dead player watches a teammate)

- Keep a list of living peers' player nodes. On left/right click, step to the next/previous alive index (wrap around), skip entries that were freed, and call `target.camera.make_current()` (the remote body's camera exists only for this purpose; on the owner's own peer it is already current).
- Remote bodies show a head turn from replicated yaw/pitch; make sure the watched player's `Head` pitch is replicated and applied on the spectator's peer, otherwise the spectator sees a fixed gaze.
- When the target dies or leaves, switch immediately in the same frame (`player_left`/`died` signal) so no frame renders with no current camera. When no one is alive the doom/checkpoint flow takes over.
- Restore the owner's own camera with `make_current()` on revive, then `reset_physics_interpolation()` on the body.
- Hide the watched player's own-body meshes the same way the local view does (head hidden, shadow kept via `GeometryInstance3D.cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY`).

## 7. Cutscene / scripted camera cuts

For a fixed cutscene camera (opening scene, jump scare), hard-cut with `cutscene_cam.make_current()` and later `player_cam.make_current()`. To blend, tween a dedicated camera node's `global_transform` and `fov` from the player camera's values to the shot's, `await tween.finished`, then switch current. Run the tween on a node with interpolation off or inside `_process`. Freeze player input during the cut and call `reset_physics_interpolation()` when returning.

## Checklist

- [ ] Yaw rig has physics interpolation OFF; body stays interpolated.
- [ ] Only the local peer's camera is `current`; remote cameras off unless spectated.
- [ ] Shake, bob, FOV effects scale with their Settings toggles and can be fully disabled.
- [ ] `audio_listener_enable_3d` is on for the gameplay SubViewport.
- [ ] Teleport = set transform, then `reset_physics_interpolation()`.
- [ ] Pitch clamped below +-90 degrees (avoids gimbal flip); input ignored while mouse is visible.
