---
name: gd-particles-vfx
description: "GPUParticles3D and ParticleProcessMaterial recipes for low-poly horror VFX in Godot 4.7 - sparks, dust motes, smoke, blood and flare effects, one-shot pooling, collision, attractors, sub-emitters, performance and multiplayer-safe spawning. Use when creating or tuning particle effects."
---

# Particles / VFX (Godot 4.7, GPUParticles3D)

Project context: effects live in `game/rendering/vfx.gd` (sparks and flash for bangs and flares, glass shards, impact dust, vehicle crash sparks, exhaust/wreck/generator smoke, barn dust motes). PS1 look: low particle counts, nearest-filtered tiny textures, unshaded billboards. Related skills: gd-shader-basics (custom particle shaders), gd-3d-essentials (lights, fog), gd-rendering-pipeline (budgets), gd-audio-system, gd-event-bus.

## 1. Node setup
`GPUParticles3D` (GPU) + `process_material` (`ParticleProcessMaterial`) + `draw_pass_1` (a mesh). `CPUParticles3D` is only worth it for a few particles you must read back or need on a GPU without compute; neither node exposes individual particle positions to scripts, so objects that must appear where a particle lands (e.g. a spark that lights a hay bale) need your own raycast/timer.

Key properties (defaults from the 4.7 docs): `amount` 8, `lifetime` 1.0 s, `one_shot` false, `explosiveness` 0.0, `randomness` 0.0, `preprocess` 0.0, `speed_scale` 1.0, `fixed_fps` 30, `local_coords` false (world space), `interpolate` true, `amount_ratio` 1.0 (quality slider), `visibility_aabb` AABB(-4,-4,-4,8,8,8) (enlarge it if particles travel further or they vanish when the emitter leaves the screen), `draw_order`, `transform_align` (`TRANSFORM_ALIGN_Y_TO_VELOCITY` for sparks), `trail_enabled`, `sub_emitter`, `use_fixed_seed`/`seed`.

Draw-pass material for the PS1 look:
```gdscript
static func make_particle_material(tex: Texture2D) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    m.vertex_color_use_as_albedo = true            # needed for color_ramp / color to show
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    m.albedo_texture = tex
    return m
```
With sprite sheets, set `m.particles_anim_h_frames/v_frames/loop` and `ParticleProcessMaterial.anim_speed_min/max` (or `anim_offset_*` for random start frames).
`BILLBOARD_PARTICLES` is for particle meshes; the plain billboard modes ignore per-particle rotation.

## 2. ParticleProcessMaterial cheat sheet
- Emission: `emission_shape` = `EMISSION_SHAPE_POINT | SPHERE | SPHERE_SURFACE | BOX | POINTS | DIRECTED_POINTS | RING`; `emission_sphere_radius`, `emission_box_extents`, `emission_ring_*`, `emission_shape_offset`, `emission_shape_scale`.
- Motion: `direction` (Vector3), `spread` (degrees, 180 = all directions), `flatness`, `initial_velocity_min/max`, `gravity` (Vector3, default (0,-9.8,0)), `damping_min/max`, `linear_accel_*`, `radial_accel_*`, `tangential_accel_*`, `orbit_velocity_*`, `velocity_pivot`, `inherit_velocity_ratio` (take speed from a moving emitter).
- Look over life: `scale_min/max` + `scale_curve` (CurveTexture), `color` * `color_ramp` (GradientTexture1D, over life), `color_initial_ramp` (random start colour), `alpha_curve`, `hue_variation_min/max`, `angle_min/max`, `angular_velocity_min/max`, `lifetime_randomness`.
- 4.7 per-axis 3D: `use_scale_3d` + `scale_3d_min/max`, `use_rotation_3d` + `rotation_3d_min/max` (degrees), `use_rotation_velocity_3d` + `rotation_velocity_3d_min/max`, `particle_flag_inherit_emitter_scale`. Particle node: `TRANSFORM_ALIGN_LOCAL_BILLBOARD` with `transform_align_axis`.
- Turbulence: `turbulence_enabled`, `turbulence_noise_strength/scale/speed`, `turbulence_influence_min/max`. Costly 3D noise; use for smoke only.
- Base `color` multiplies the ramp. Keep it white when using `color_ramp`.

## 3. Recipes (3D)
Sparks (bang, flare, crash): short and bright.
```gdscript
static func make_sparks() -> GPUParticles3D:
    var p := GPUParticles3D.new()
    p.amount = 24
    p.lifetime = 0.6
    p.one_shot = true
    p.explosiveness = 1.0
    p.emitting = false
    p.fixed_fps = 60                       # fast motion looks steppy at 30
    p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
    var m := ParticleProcessMaterial.new()
    m.direction = Vector3.UP
    m.spread = 70.0
    m.initial_velocity_min = 3.0
    m.initial_velocity_max = 8.0
    m.gravity = Vector3(0.0, -12.0, 0.0)
    m.scale_min = 0.5
    m.scale_max = 1.0
    var g := Gradient.new()
    g.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
    g.set_color(1, Color(1.0, 0.3, 0.0, 0.0))
    var ramp := GradientTexture1D.new()
    ramp.gradient = g
    m.color_ramp = ramp
    p.process_material = m
    var quad := QuadMesh.new()
    quad.size = Vector2(0.04, 0.12)
    p.draw_pass_1 = quad
    return p
```
- Dust motes in a barn (continuous, ambient): `amount` 40-80, `lifetime` 8, `preprocess` = lifetime (so the room is already dusty), `emission_box_extents` the room size, tiny `initial_velocity` 0.05-0.2, `gravity` ~0, `turbulence_enabled` low strength, `visibility_aabb` as big as the room, `local_coords = false`, shadows off (`cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF`). They are lit by volumetric fog only if the lights have volumetric energy.
- Smoke (generator, wreck, exhaust): 10-20 big soft quads, `lifetime` 2-4 s, rising gravity (0, 0.5, 0), `scale_curve` growing, `color_ramp` alpha 0 -> 0.6 -> 0, `angular_velocity` random. Fewer, bigger particles beat many small ones for overdraw.
- Impact dust / debris: one-shot, `explosiveness` 0.9, `amount` 8-16, lifetime 0.4-0.8, gravity down, `collision_mode` on if needed.
- Blood / wet splatter: spray particles one-shot + a `Decal` (see gd-3d-essentials) at the hit point; particles give motion, the decal leaves the mark.
- Flare trail: an `OmniLight3D` child that follows the projectile + a sparks emitter with `local_coords = false` so the trail stays behind in world space.
- Breath mist (cold): one-shot, `amount` 6, tiny velocity forward, ramp alpha 0 -> 0.3 -> 0, `local_coords = false`; spawn per exhale from the animation.

## 4. One-shot spawning (pooled, multiplayer-safe)
Do not create and free a new node per bang in hot paths. Keep a small pool and re-fire with `restart()`:
```gdscript
class_name VfxPool extends Node

var _pool: Array[GPUParticles3D] = []
var _next: int = 0

func setup(factory: Callable, count: int) -> void:
    for i in count:
        var p: GPUParticles3D = factory.call()
        add_child(p)
        _pool.append(p)

func burst(at: Vector3) -> void:
    var p := _pool[_next]
    _next = (_next + 1) % _pool.size()
    p.global_position = at
    p.restart()          # clears old particles and starts again; emitting is true afterwards
```
- `restart(keep_seed: bool = false)` is the 4.7 signature (no burst argument). Setting `emitting = true` while a one-shot's particles are still alive does nothing.
- One-shot nodes spawned ad hoc: free on `finished` (`GPUParticles3D.finished` signal exists, emitted when a one-shot finishes), not with a guessed timer: `p.finished.connect(p.queue_free)`.
- Co-op: VFX are cosmetic. The host (or the acting peer) sends one RPC/event "bang at position X, kind K" and every peer spawns its own local particles; never replicate particle nodes or per-particle state. Particles must not decide gameplay (noise, stun, damage come from `NoiseSystem` etc.). Dedicated-looking effects on the local player's own body (flashlight dust, breath) can be skipped for remote players to save budget.
- Teleports/respawns: with `local_coords = true` an emitter that jumps drags its particles; with physics interpolation call `reset_physics_interpolation()` after teleporting a node that carries emitters.

## 5. Collision and attractors (3D)
- Collision needs `ParticleProcessMaterial.collision_mode` = `COLLISION_RIGID` (bounce, with `collision_bounce`, `collision_friction`), `COLLISION_HIDE_ON_CONTACT` or `COLLISION_DISABLED`, and a collider node: `GPUParticlesCollisionBox3D`, `...Sphere3D`, `...SDF3D` (baked from level geometry; bake in the editor), `...HeightField3D` (terrain, outdoor yard). Particles do **not** collide with physics bodies or arbitrary meshes. `GPUParticles3D.collision_base_size` is the particle radius used for collision.
- Cheap trick for floor-only effects: a single large `GPUParticlesCollisionBox3D` under the floor plane per room; Jolt colliders are irrelevant.
- Attractors: `GPUParticlesAttractorBox3D/Sphere3D/VectorField3D` with `strength` (negative repels), `attenuation`, `directionality`; the particle material needs `attractor_interaction_enabled` (true by default). A moving sphere attractor on a monster makes dust swirl around it.

## 6. Sub-emitters and trails
- Sub-emitters: parent's `process_material.sub_emitter_mode` = `SUB_EMITTER_CONSTANT | AT_END | AT_COLLISION | AT_START`, with `sub_emitter_frequency` / `sub_emitter_amount_at_*`, `sub_emitter_keep_velocity`, and the parent's `sub_emitter` NodePath pointing to another `GPUParticles3D` (set that child's `emitting = false`, one-shot-like, and give it enough `amount`). Example: sparks that leave a smoke puff at their end.
- Trails: `trail_enabled = true`, `trail_lifetime`, `draw_pass_1` = `RibbonTrailMesh` or `TubeTrailMesh`, and the draw material needs `use_particle_trails = true` (StandardMaterial3D flag). Use for thrown flares, not for ambient stuff.

## 7. Performance rules
- Budget the whole scene: dozens of small emitters is fine, overdraw from big transparent quads (smoke, fog sprites) is what hurts. Check with `Viewport.debug_draw = DEBUG_DRAW_OVERDRAW`.
- `fixed_fps` default 30 is fine for ambient, raise to 60 for fast things; 0 follows render FPS.
- Keep `amount` minimal; expose `amount_ratio` per graphics preset (0.5 on low): `get_tree().call_group(&"vfx", &"set_amount_ratio", ratio)` works only if the nodes expose that method, so loop over the group instead and assign the property.
- Do not leave `emitting = true` on emitters in rooms the player cannot see: toggle with the room (or `VisibleOnScreenNotifier3D`).
- Emitters that need seeking (cutscene scrubbing): `speed_scale = 0.0` then `request_particles_process(process_time, process_time_residual)` (4.7).
- Shadows: particle quads do not need to cast shadows.

## 8. Pitfalls
| Symptom | Cause / fix |
|---|---|
| Nothing visible | No `draw_pass_1` mesh or `process_material`; `emitting` false; material alpha 0 |
| Colours ignored | `vertex_color_use_as_albedo` off on the draw material, or dark base `color` |
| One-shot does not fire again | Use `restart()` |
| Particles clip/vanish at screen edge | `visibility_aabb` too small |
| Particles lag behind a fast emitter | `local_coords` true/false mismatch; for projectile trails use world space |
| Effect looks different per peer | Randomness differs; fine for cosmetics, set `use_fixed_seed` only if it must match |
| Sub-emitter does nothing | Child `amount` too low, or child still `emitting = true` as a standalone |
| Particle stutter at high speed | Raise `fixed_fps` |
