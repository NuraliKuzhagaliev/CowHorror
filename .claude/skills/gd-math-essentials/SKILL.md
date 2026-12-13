---
name: gd-math-essentials
description: "3D game math for Godot 4.7 GDScript - vectors, view-cone and hearing checks, transforms and basis, frame-rate-independent smoothing, angles, seeded randomness for co-op, curves and paths, PS1 grid snapping. Use when writing movement, AI perception, camera or seeded-generation math."
---

# Game math (Godot 4.7, 3D, GDScript)

## 1. Vectors

| Call | Notes |
|---|---|
| `length()`, `length_squared()` | Compare with squared values when only ordering/thresholds matter |
| `distance_to(b)`, `distance_squared_to(b)` | `d2 < r * r` for range checks (hearing radius, interaction range) |
| `direction_to(b)` | Normalised `b - a`; zero vector if equal |
| `normalized()` | Returns zero vector for zero input (no NaN), check `is_zero_approx(length())` if you need to know |
| `dot(b)`, `cross(b)` | Dot of unit vectors = cos(angle); cross gives a perpendicular |
| `angle_to(b)`, `signed_angle_to(b, axis)` | Radians; signed version tells left/right about `axis` |
| `move_toward(to, delta)` | Step of at most `delta`, arrives exactly |
| `slide(n)`, `bounce(n)`, `reflect(n)` | Normal `n` must be normalised |
| `project(b)`, `limit_length(max)`, `clamp(min, max)`, `snapped(step)` | |

Horizontal-only math (ignore height): `var flat := Vector3(v.x, 0.0, v.z)`. Floats: compare with `is_equal_approx(a, b)` / `is_zero_approx(x)`, never `==`.

## 2. Perception and gameplay checks

Forward in Godot is `-basis.z`; right `+basis.x`; up `+basis.y`.

```gdscript
## True if `target_pos` is inside a vision cone (cheap pre-check; confirm with a ray for walls).
static func in_view_cone(eye: Vector3, forward: Vector3, target_pos: Vector3,
		half_angle_deg: float, max_dist: float) -> bool:
	var to_target: Vector3 = target_pos - eye
	var d2: float = to_target.length_squared()
	if d2 > max_dist * max_dist or d2 < 0.0001:
		return d2 < 0.0001
	return forward.dot(to_target / sqrt(d2)) >= cos(deg_to_rad(half_angle_deg))

## Hearing: loudness falls with distance; noise radius is the gameplay number (design), not physics.
static func hears(listener: Vector3, source: Vector3, radius: float, multiplier: float = 1.0) -> bool:
	var r: float = radius * multiplier
	return listener.distance_squared_to(source) <= r * r
```

- Cone half-angle 50 degrees = `cos` 0.64; dot threshold = `cos(half_angle)`, precompute it.
- Light-dependent sight range: `range = lerpf(dark_range, lit_range, light_level)`.
- Line of sight: `PhysicsRayQueryParameters3D.create(eye, target, mask, [self_rid])` in `_physics_process` via `get_world_3d().direct_space_state.intersect_ray(q)`; empty dictionary = clear (no hit).
- Look-at test for a player aiming at something: `camera.global_basis.z` is backward; use `-camera.global_basis.z.dot(to_target.normalized())`.
- Facing a target on the horizontal plane: `var yaw: float = atan2(-dir.x, -dir.z)` (forward is -Z); turn smoothly with `rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-turn_speed * delta))`, or cap the rate: `rotation.y += clampf(angle_difference(rotation.y, yaw), -max_turn * delta, max_turn * delta)`.
- `Node3D.look_at(target, Vector3.UP)` requires the node to be in the tree and target not collinear with `up`; for characters use yaw-only to stay upright.

## 3. Transforms and basis

- `global_transform`, `transform` (relative to parent). `to_local(p)` / `to_global(p)` convert points; `global_basis * v` rotates a direction.
- Build: `Basis.looking_at(direction, Vector3.UP)`, `Transform3D(basis, origin)`, `Basis(Vector3.UP, angle)`, `Quaternion(axis, angle)`.
- Rotation compose in quaternions; do not interpolate Euler angles. `Quaternion.slerp(to, t)`, `Basis.slerp(to, t)`, `Transform3D.interpolate_with(xform, t)`.
- Drift after many incremental rotations: `basis = basis.orthonormalized()`; check `basis.is_equal_approx(basis.orthonormalized())` if unsure.
- Non-uniform scale on physics bodies causes trouble; keep scale at 1 and scale the mesh/shape child instead.
- Teleporting an interpolated body: set the transform, then `reset_physics_interpolation()`.
- Surface normal to slope angle: `rad_to_deg(acos(normal.dot(Vector3.UP)))`; walkable if below `floor_max_angle`.
- Reparent keeping the world transform: `node.reparent(new_parent, true)`.

## 4. Interpolation and smoothing

| Need | Use |
|---|---|
| Constant speed, exact arrival | `move_toward(a, b, speed * delta)` |
| Smooth follow independent of frame rate | `lerp(a, b, 1.0 - exp(-rate * delta))` |
| Angles | `lerp_angle(a, b, t)`, `angle_difference(a, b)` (shortest signed difference) |
| Rotations | `Quaternion.slerp` |
| S-curve threshold (fog, volume, tension) | `smoothstep(edge0, edge1, x)` |
| Remap a range | `remap(v, in_lo, in_hi, out_lo, out_hi)`, `inverse_lerp(a, b, v)` |
| Easing curve | `ease(t, curve)`, `Tween` trans/ease constants, or a `Curve` resource |

`lerp(a, b, speed * delta)` is frame-rate dependent (it behaves differently at 30 and 144 fps) and never arrives; the `exp` form fixes the dependence.

Audio levels: `linear_to_db(x)` / `db_to_linear(db)`; never set a bus volume from a 0..1 slider linearly. Tension value (0..1) from distance: `1.0 - smoothstep(near, far, dist)`.

Wrap and modulo: `wrapf(x, lo, hi)`, `posmod(i, n)` for array index wrap-around (negative-safe), `fposmod`.

## 5. Random numbers and determinism (co-op)

```gdscript
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
rng.seed = hash("%d:%s" % [run_seed, "barn_ear_tags"])   # derive per-purpose streams from one run seed
var digit: int = rng.randi_range(0, 9)
var pick: int = rng.rand_weighted(PackedFloat32Array([60.0, 30.0, 10.0]))   # index, -1 on bad input
```

- Global `randf()`/`randi()` and `Array.shuffle()` / `pick_random()` use the global generator, which is randomised at startup and shared: not reproducible. For anything that must match across peers or runs use your own `RandomNumberGenerator`.
- **Safest co-op design: the host rolls and sends results** (or the seed plus the order of draws). The docs say PCG32 is an implementation detail "not to be depended upon": the same seed is reproducible within one engine version, not guaranteed across versions or platforms. All peers run the same build in this project, but do not persist generated results as seed-only data across game updates; save the results.
- Separate streams per system (puzzles, loot, scares) from the run seed (`hash` of seed + name) so adding a draw in one system does not shift the others.
- Seed the RNG with `seed` for arbitrary input; `state` is only for saving/restoring a generator (set it to values obtained from `state`). Hash externally sourced seeds, there is no avalanche effect.
- Shuffle reproducibly with Fisher-Yates using your rng: `for i in range(a.size() - 1, 0, -1): var j := rng.randi_range(0, i); var t := a[i]; a[i] = a[j]; a[j] = t` (type the temp).
- Gameplay randomness in tests: set `seed(1)` or inject a seeded rng (see gd-testing).
- Noise: `FastNoiseLite` (`noise_type`, `frequency` default small, `seed`), `get_noise_2d/3d`, values in about -1..1; use for flicker (`get_noise_1d(Time.get_ticks_msec() * 0.001 * speed)`), wander, sway.

## 6. Curves and paths

- `Curve` resource (editable in the inspector): `curve.sample(x)` or `sample_baked(x)` for damage falloff, spawn rate over time, noise falloff vs distance. Use as `@export var falloff: Curve`.
- `Path3D` + `PathFollow3D` (`progress` in metres or `progress_ratio` 0..1; `loop`, `rotation_mode`): rails for cutscene cameras, scripted monster walks. Advance in `_physics_process` for physics bodies.
- `Curve3D.sample_baked(offset)` / `get_closest_offset(point)` for position along a path.

## 7. PS1 look math

- Vertex snapping: positions are rounded in clip/screen space to the low-res grid: `snapped = floor(ndc * res * 0.5 + 0.5) / (res * 0.5)` (shader side); in script, world-space `snappedf(x, 1.0 / 32.0)` imitates it for fake things like decals.
- Integer pixel scaling: scale = `floori(minf(window.x / 640.0, window.y / 360.0))`, at least 1.
- Affine texture warping is a shader effect (no perspective division on UVs); keep long thin triangles subdivided to limit swim.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Object faces away | Forward is -Z | Use `-basis.z`, `Basis.looking_at` |
| NaN positions | `normalized()` of zero then divided, `acos` outside -1..1 | Guard length, `clampf` before `acos` |
| Rotation spins the long way | `lerp` on angles | `lerp_angle` / `angle_difference` |
| Smoothing speed changes with FPS | `lerp(a, b, k)` with constant k | `1 - exp(-rate * delta)` |
| Same seed, different results on peers | Global RNG or extra draws on one side | Own rng per system; host sends results |
| Integer division | `5 / 2 == 2` | Use floats or `floori(a / float(b))` |
| Slope movement jitters | Normal not normalised | `normalized()` the normal before `slide` |
