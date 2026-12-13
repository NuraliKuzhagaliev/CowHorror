---
name: gd-player-controller
description: "First-person CharacterBody3D controller for a co-op horror game in Godot 4.7 - movement loop, mouse look, crouch capsule, step-up, stamina, head bob and camera with physics interpolation, and network authority (own body per peer). Use when building or changing player movement, camera or stamina."
---

# First-person player controller (Godot 4.7, CharacterBody3D, Jolt)

Numbers come from `docs/MOVEMENT_CONTROLS.md` of CowHorror (starting values, tuned in playtests): capsule 1.75 m x 0.30 m radius, eye 1.62 m standing / 0.95 m crouched, crouch capsule 1.10 m, step-up 0.30 m, slopes to 45 deg, walk 3.74 m/s (back x0.75, strafe x0.9), sprint 5.2, crouch 1.4, heavy item x0.7, accel 12 / air 3, decel 14 m/s2, jump 0.9 m for 10 stamina, stamina 100 (sprint 14/s, regen 20/s after 1.2 s, exhausted until 35), FOV 75 (60-100), pitch +-85 deg. Related skills: gd-input-handling, gd-physics-system, gd-state-machine, gd-animation-system, gd-multiplayer-basics, gd-audio-system.

## 1. Body and loop
Use `CharacterBody3D` (kinematic, deterministic, you own the feel). `RigidBody3D` only for props and thrown items. Everything physical happens in `_physics_process`: read input, compute wish direction, accelerate/decelerate, gravity, `move_and_slide()`, post-move events (landing, noise).
```gdscript
class_name PlayerMotor extends CharacterBody3D

const WALK_SPEED: float = 3.74
const SPRINT_SPEED: float = 5.2
const CROUCH_SPEED: float = 1.4
const ACCEL: float = 12.0
const AIR_ACCEL: float = 3.0
const DECEL: float = 14.0
const JUMP_HEIGHT: float = 0.9

var _wish_dir: Vector3 = Vector3.ZERO        # set from input on the owner

func _physics_process(delta: float) -> void:
    if not is_multiplayer_authority():
        return                                # remote copies are driven by replicated state
    var gravity: Vector3 = get_gravity()      # 4.3+: honours Area3D gravity overrides
    if not is_on_floor():
        velocity += gravity * delta
    var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
    _wish_dir = (global_basis * Vector3(input.x, 0.0, input.y)).normalized()
    var target := _wish_dir * _target_speed(input)
    var accel := (ACCEL if _wish_dir != Vector3.ZERO else DECEL) if is_on_floor() else AIR_ACCEL
    var horizontal := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), accel * delta)
    velocity.x = horizontal.x
    velocity.z = horizontal.y
    if is_on_floor() and Input.is_action_just_pressed(&"jump") and _can_jump():
        velocity.y = sqrt(2.0 * gravity.length() * JUMP_HEIGHT)
        _spend_stamina(10.0)
    move_and_slide()
```
- Use `Input.get_vector` (deadzone and circular clamp handled), action names from the InputMap (see gd-input-handling), `StringName` literals.
- Jump speed for a height h: `v = sqrt(2 * g * h)`. Default project gravity is 9.8; the project's real values are in Project Settings > Physics > 3D (do not hard-code).
- Speed modifiers (crouch, heavy item, water, exhausted) are multipliers returned by `_target_speed()`, one place.
- CharacterBody3D properties worth knowing (defaults): `floor_max_angle` 0.785 rad (45 deg), `floor_snap_length` 0.1, `floor_stop_on_slope` true, `floor_block_on_wall` true, `floor_constant_speed` false, `max_slides` 6, `wall_min_slide_angle` 0.26 rad, `slide_on_ceiling` true, `platform_on_leave` add-velocity, `safe_margin` 0.001. Raise `floor_snap_length` (e.g. 0.3) if the body hops off stairs/slopes while walking down; set `floor_constant_speed = true` for consistent speed on slopes.
- `get_real_velocity()` is the actual speed after sliding (use for footsteps, noise and head bob, not `velocity`).

## 2. Mouse look (yaw on body, pitch on head)
```gdscript
func _unhandled_input(event: InputEvent) -> void:
    if not is_multiplayer_authority() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        return
    if event is InputEventMouseMotion:
        var motion := event as InputEventMouseMotion
        rotate_y(-motion.relative.x * sensitivity)
        _head.rotation.x = clampf(_head.rotation.x - motion.relative.y * sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
```
- `Input.mouse_mode = Input.MOUSE_MODE_CAPTURED` when playing, `VISIBLE` in menus/notebook/lobby (and always restore it when a menu closes; a common bug is a visible cursor after closing the pause menu).
- Sensitivity as radians per pixel (`setting * 0.0015`), plus invert-Y and FOV settings. Do not multiply mouse delta by `delta`.
- Gamepad look is an analog axis: apply `look * speed * delta` in `_process`/`_physics_process` (see the project's `look_*` actions).
- With physics interpolation on (the project default), a first-person camera that is rotated from input events (outside the physics tick) must not be interpolated: set the camera or head node's `physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF` and make its position follow the body's interpolated transform in `_process` (`global_position = body.get_global_transform_interpolated().origin + eye_offset`). Rotating an interpolated node outside the physics tick causes visible jitter. After a teleport/respawn/checkpoint reload call `reset_physics_interpolation()` on the body (and camera).

## 3. Crouch, capsule and step-up
- Crouch by changing the capsule shape (`CapsuleShape3D.height`) and moving the collision shape and the eye height smoothly (`lerp` with `1 - exp(-k*delta)`). Standing is blocked when there is no headroom: test with a `ShapeCast3D` above the head or `test_move(global_transform, Vector3.UP * (stand_h - crouch_h))`. Never resize a shape resource shared by other players' bodies: duplicate it per instance (`shape = shape.duplicate()`, or `resource_local_to_scene`).
- Step-up (0.30 m): CharacterBody3D has no built-in stairs support. Before `move_and_slide()`, if on floor and horizontal motion hits a low obstacle, lift and retry:
```gdscript
func _try_step_up(motion: Vector3) -> bool:
    var up := Vector3.UP * STEP_HEIGHT
    if test_move(global_transform, up):                     # ceiling in the way
        return false
    var raised := global_transform.translated(up)
    if test_move(raised, motion):                           # still blocked above the step
        return false
    global_position += up                                   # then move_and_slide() will push forward and gravity/snap lowers it
    return true
```
  Typically combined with `apply_floor_snap()` afterwards. Test on steps, ramps, thin ledges and crates; one-way mistakes make players pop on to walls.
- Small climbs (1.2 m ledges, boosts, ladders) are separate "context" states that take over the body for a fixed time (see gd-state-machine), with collision disabled or a kinematic tween; run them on the owning peer and sync the end position.

## 4. Stamina and breathing
Keep stamina in a small component: `drain(rate, delta)`, `spend(amount)`, regen after a delay, `exhausted` flag with a hysteresis (recover at 35), signals `exhausted_changed`. Feedback is diegetic (breathing audio volume, vignette, a little sway), no bar by default. Heavy breathing and gasps are noise events on the **host** (see gd-component-system NoiseEmitter).

## 5. Head bob, sway, shake (cosmetics)
- Do them in `_process` on the camera child (not the physics body) from `get_real_velocity().length()`, scaled by settings (head bob on/off, shake on/reduced/off). They must not change the aim ray or the collision.
- Use a single `CameraRig` that sums offsets (bob + shake + landing dip + lean) so settings can disable them centrally; clamp totals.
- FOV kick on sprint: tween `camera.fov`, but keep it subtle and optional (motion-sickness setting).

## 6. Multiplayer
- Each peer owns its own body: `set_multiplayer_authority(peer_id)` in `_enter_tree()` (before `_ready`), so synchronizers and RPC authority are correct from the first frame.
- The owner simulates and sends compact state (position, yaw, pitch, a state/enum, speed); others interpolate. Remote bodies: disable camera/audio listener/input (`camera.current = false`, skip `_unhandled_input`), keep collision (for blocking) or use a simplified kinematic mover.
- Anything gameplay-decisive that the player triggers (pick up, kill, door open) is a **request** to the host with validation (range, state); movement itself is client-authoritative in this project and checked loosely (teleport/speed sanity).
- Hidden, dead, spectating and vehicle-riding players are control states: they stop the normal motor and replace camera/collision rules.
- Spawn and respawn: set the transform, zero velocity, `reset_physics_interpolation()`.

## 7. Pitfalls
| Symptom | Fix |
|---|---|
| Jittery camera | Interpolation conflict (section 2); don't move interpolated nodes in `_process`, or turn interpolation off on the camera node |
| Falls through floor after spawn | Level collision not ready; spawn after the level handshake, hold the player until the first floor contact |
| Body sticks on walls while sprinting | Lower friction is not needed: it is `move_and_slide` sliding; check wall `wall_min_slide_angle`, capsule too wide or `safe_margin` |
| Floaty feel | Too low gravity / too high jump; use ground accel 12 and decel 14 as a baseline and tune |
| Cursor visible after menu | Restore `MOUSE_MODE_CAPTURED` on close; gate on "any UI open" counter |
| Crouch uncrouch pops inside ceiling | Headroom test before standing |
| Speed differs diagonally | Use `get_vector` and `normalized()`; multiply modifiers after |
| Remote player jerks | Interpolate snapshots (position + yaw) with a small buffer; do not teleport every packet |
