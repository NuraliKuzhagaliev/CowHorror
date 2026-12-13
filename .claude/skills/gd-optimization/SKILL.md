---
name: gd-optimization
description: "Measure-first performance work for a low-poly 3D Godot 4.7 game on Forward+ - profiler and monitors, lights/shadows, culling and LOD, physics (Jolt), GDScript hot paths, pooling, memory, stutter. Use when FPS, frame time, hitches or memory are a problem."
---

# Optimization (Godot 4.7, Forward+, low-poly 3D, up to 4 players)

Rule: measure first, change one thing, measure again. Test the "low" preset on weaker hardware than the dev PC, and in a 4-player session (4 flashlights, voice, replicated bodies), not only solo.

## 1. Measure

Frame budget: 60 fps = 16.6 ms, 120 fps = 8.3 ms. Report frame time in ms, not fps.

- **Debugger > Profiler**: Self = work inside the function; Total includes callees; Calls exposes many-cheap-calls problems.
- **Debugger > Visual Profiler**: CPU vs GPU time per render stage (shadows, opaque, transparent, post-process). Open it first when the CPU profiler looks idle.
- **Debugger > Monitors**: FPS, process/physics time, draw calls, objects, orphan nodes, video memory, active 3D bodies, navigation counts.
- **Viewport debug draw** (editor viewport "Perspective" menu > Display Advanced, or `get_viewport().debug_draw = Viewport.DEBUG_DRAW_OVERDRAW`): Overdraw, Wireframe, Unshaded, Shadow Atlas, cluster visualisations.
- In-game overlay (F3, debug builds) using `Performance.get_monitor()`:

```gdscript
var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0      # reported in seconds
var phys_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
var draws: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)    # debug builds only
var draw_compiles: float = Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)  # rising during play = shader stutter
```

- `Performance.add_custom_monitor(&"game/monsters", callable)` adds your own graph (active monsters, bytes sent per second).
- Micro-benchmark: `var t0: int = Time.get_ticks_usec()` around a loop of hundreds of runs, in an exported release build.
- Final numbers come from an exported release build; editor numbers are pessimistic. `MEMORY_STATIC` and orphan counts exist in debug builds only.

## 2. Rendering (usually the first bottleneck in a lit horror scene)

The game renders into a 640x360 SubViewport, so pixel fill is cheap. What remains: number of lights and shadow maps, draw calls, vertex cost of dense meshes, post-processing on the upscaled output.

**Lights and shadows (biggest lever in a dark game)**
- Every shadow-casting light re-renders the scene from its viewpoint (omni lights several times). Flashlights are `SpotLight3D`: one shadow map each; 4 players = 4 spot shadows plus world lamps.
- Rules: no shadows on ambient or small lamps; `shadow_enabled` only on lights that sell the horror (flashlights, a few key lamps); `distance_fade_enabled` with `distance_fade_begin` / `distance_fade_length` on lights and decals; smallest `omni_range` / `spot_range` the look allows.
- `light_bake_mode = Static` plus a baked `LightmapGI` removes realtime cost for static rooms. Keep flashlights and flares `Dynamic`. Static lights do not shadow dynamic objects against baked meshes, which can look flat.
- Project Settings > Rendering > Lights And Shadows: positional shadow atlas size/quality and soft shadow filter quality. The "low" preset should lower these and disable flashlight shadows.
- Volumetric fog is expensive: project settings `rendering/environment/volumetric_fog/volume_size` and `volume_depth` set its resolution; on low use plain depth fog.

**Culling and LOD**
- Frustum culling is automatic. For interiors add `OccluderInstance3D` (box/quad occluders for big walls and floors, or baked) so rooms behind walls are not drawn; verify with the overdraw/wireframe debug views.
- `GeometryInstance3D.visibility_range_begin` / `visibility_range_end` (+ `visibility_range_fade_mode`) hides far props. At PS1 triangle counts mesh LOD is rarely worth it; visibility ranges and occluders are.
- `VisibleOnScreenEnabler3D` / `VisibleOnScreenNotifier3D` pause or throttle off-screen animation and scripts (herd cows, particles).

**Draw calls**
- On Forward+, meshes sharing the same mesh and material are instanced automatically, but only opaque or alpha-scissor/alpha-hash materials. Alpha-blended materials never instance and draw back to front: keep transparency rare, and put a partly transparent part on its own surface.
- Few shared materials/atlases (the project's one `psx_lit` shader with a handful of textures). Per-object variation via `instance uniform` and `set_instance_shader_parameter()`, never a new material per node.
- Many identical props (hay, fence posts, dust motes): `MultiMeshInstance3D`.
- Shadow passes multiply draw calls; check the monitor with shadows on.

**Shader stutter**
- First-use hitches are pipeline compilations. Watch `PIPELINE_COMPILATIONS_DRAW` while playing; any rise mid-game is a hitch. Warm up by showing every material/effect/monster/held item once (off-screen or hidden) behind the loading screen between levels. See the docs page "Reducing stutter from shader (pipeline) compilations" for the current settings.

## 3. Physics (Jolt, 60 Hz, interpolation on)

- Name layers in Project Settings > Layer Names > 3D Physics; each body masks only what it needs. Layer N is bit `1 << (N - 1)`; prefer `set_collision_mask_value(layer, true)`.
- Moving bodies use capsule/box/sphere or convex shapes; `ConcavePolygonShape3D` only on static level geometry.
- Ray/sight checks for AI at 5-10 Hz with staggered timers, not every tick for every monster and player. Reuse one `PhysicsRayQueryParameters3D`; cache `RayCast3D` nodes.
- Let `RigidBody3D` items sleep (`can_sleep = true`); freeze thrown items that no longer move. Watch `PHYSICS_3D_ACTIVE_OBJECTS`.
- Do not change `physics_ticks_per_second` casually: movement tuning, interpolation and networking assume 60 Hz.
- Navigation: bake at load, not per frame; update `NavigationAgent3D.target_position` at 2-4 Hz; leave `avoidance_enabled` off unless needed.

## 4. GDScript hot paths

- `set_process(false)` / `set_physics_process(false)` on nodes that don't need them; signals, timers and `Area3D` beat polling.
- Allocation: `get_tree().get_nodes_in_group()` returns a new array each call: cache it and update on group changes. Rebuild HUD strings only when the value changes.
- Static typing (project enforces): typed locals/params and `Array[T]` give faster opcodes. `PackedVector3Array` / `PackedFloat32Array` for bulk numbers.
- `StringName` literals (`&"jump"`) for actions, groups, animation and method names.
- `preload()` constants for scenes used at runtime; `load()` for dynamic paths, never per frame (use threaded loading for big resources, see gd-multithreading).
- `distance_squared_to()` when only comparing distances; `is_equal_approx()` for floats.
- Reuse containers in tight loops (`clear()` instead of a new Array).

## 5. Spawning and pooling

`instantiate()` + `add_child()` + `queue_free()` for frequent short-lived things (impact dust, bottle shards, sparks) causes hitches. Pool them:

```gdscript
class_name NodePool
extends Node

@export var scene: PackedScene
@export var initial_size: int = 16
var _free: Array[Node3D] = []

func _ready() -> void:
	for i: int in initial_size:
		_free.append(_make())

func _make() -> Node3D:
	var n: Node3D = scene.instantiate()
	n.process_mode = Node.PROCESS_MODE_DISABLED
	n.visible = false
	add_child(n)
	return n

func acquire() -> Node3D:
	var n: Node3D = _free.pop_back() if not _free.is_empty() else _make()
	n.process_mode = Node.PROCESS_MODE_INHERIT
	n.visible = true
	return n

func release(n: Node3D) -> void:
	n.visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	_free.append(n)
```

Reset velocity/state on acquire; call `reset_physics_interpolation()` after repositioning. Do not pool nodes replicated by a `MultiplayerSpawner` unless the spawn path is designed for it. One-shot particles: `GPUParticles3D` with `one_shot = true` and `restart()`.

## 6. Memory

- Watch `OBJECT_COUNT`, `OBJECT_NODE_COUNT`, `OBJECT_ORPHAN_NODE_COUNT`, `RENDER_VIDEO_MEM_USED` across level switches. Growth after returning to a level means leaked nodes or held resources (autoload holding a reference, a tween that never ended, a signal to an object that should be gone).
- `queue_free()` for nodes. `free()` only for nodes outside the tree and not mid-signal.
- Resources are cached by path and shared: `duplicate()` before per-instance mutation. A cached resource is freed when its last reference goes.
- PS1 style helps: small textures (64-256 px) keep memory trivial; the docs advise Lossless (no VRAM compression) for low-res textures, see gd-assets-pipeline. Stream long audio (Ogg Vorbis), short SFX as WAV or Ogg; cap simultaneous voices with `AudioStreamPlayer3D.max_polyphony`.
- Free the previous level completely (and wait a frame) before loading the next.

## 7. Multiplayer cost

- Replicate poses at 10-20 Hz with interpolation, unreliable; reliable only for events (doors, items). See gd-multiplayer-sync.
- The host runs monster AI, noise events and physics for everyone: profile the host in a 4-player session, it is the worst case.

## Checklist

- [ ] Baseline measured in a release export with the profiler, visual profiler and monitors.
- [ ] Shadow-casting lights limited and distance-faded; low preset disables flashlight shadows and fog.
- [ ] Occluders and visibility ranges in big levels; transparency minimal; materials shared.
- [ ] No hot-path allocations; group queries cached; AI sight checks staggered.
- [ ] No concave shapes on moving bodies; rigid bodies sleep.
- [ ] `PIPELINE_COMPILATIONS_DRAW` stays flat after the loading-screen warm-up.
- [ ] Node/object/VRAM counts return to baseline after switching levels back and forth.
- [ ] 4-player run profiled on the host.
