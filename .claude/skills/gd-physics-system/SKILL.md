---
name: gd-physics-system
description: "Physics for a 3D co-op horror game in Godot 4.7 with Jolt - body types, collision layers and shapes, raycasts and shape queries for interaction, hitscan and line of sight, Area3D triggers, thrown RigidBody3D items, physics interpolation and common bugs. Use when working with colliders, queries, triggers or physical items."
---

# Physics (Godot 4.7, Jolt, 60 Hz, interpolation on)

Project settings: Jolt Physics (`physics/3d/physics_engine = "Jolt Physics"`), 60 ticks/s, physics interpolation ON. Related skills: gd-player-controller, gd-ai-navigation, gd-component-system, gd-multiplayer-basics, gd-particles-vfx.

## 1. Bodies
| Node | Moved by | Use |
|---|---|---|
| `StaticBody3D` | nothing | walls, floors, props |
| `AnimatableBody3D` | code/animation, pushes other bodies | doors, lifts, moving platforms (a moved plain StaticBody does not push characters reliably) |
| `CharacterBody3D` | your code (`move_and_slide`) | players, monsters, NPCs |
| `RigidBody3D` | physics | thrown items, bottles, crates, the ladder |
| `Area3D` | code | triggers, noise zones, gravity/damping zones; no collision response |
| `VehicleBody3D` | physics | only if the Stage 8 test needs it; the project ships arcade kinematic vehicles |
- Every body needs a `CollisionShape3D` (or polygon) as a **direct child**. Never `scale` a body or a shape node: set the shape's size (`radius`, `size`, `height`). Shapes are Resources and **shared** between instances; call `shape.duplicate()` (or `resource_local_to_scene`) before resizing one per instance (e.g. the crouch capsule).
- Primitive shapes (box, sphere, capsule) for anything dynamic. Convex hulls for props; `ConcavePolygonShape3D` (trimesh) for static level geometry only. Jolt handles `CylinderShape3D` correctly. Many small shapes on one body cost narrow-phase time.
- Level meshes built by script need colliders made explicitly: `mesh.create_trimesh_shape()` / `create_convex_shape()` or `StaticBody3D` + `BoxShape3D` per wall (the barn graybox).

## 2. Layers and masks
32 layers per dimension; **layer = what I am, mask = what I scan for**. A body collides with another when its mask includes the other's layer. Name them in Project Settings > Layer Names > 3D Physics and expose constants once:
```gdscript
class_name Layers
const WORLD := 1 << 0
const PLAYER := 1 << 1
const MONSTER := 1 << 2
const ITEM := 1 << 3
const INTERACTABLE := 1 << 4
const SIGHT_BLOCKER := 1 << 5     # things that block monster eyes (walls, closed doors; not glass or hay if they should not)
const TRIGGER := 1 << 6
```
(Suggested layout, check the project's actual names.) Set in code with `collision_layer = Layers.ITEM`, or `set_collision_mask_value(n, true)` (1-based index). A monster that cannot fit through narrow doors is solved with a navigation layer/agent radius or a physical blocker on a layer only monsters scan, not by trying to squeeze the capsule.

## 3. Raycasts and queries
Query the space in `_physics_process` (the space is locked during the step; from `_process` it works in practice but the result is one tick old and unsafe in threads).
```gdscript
func raycast(from: Vector3, to: Vector3, mask: int, exclude: Array[RID] = []) -> Dictionary:
    var space := get_world_3d().direct_space_state
    var query := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
    query.collide_with_areas = false
    query.hit_from_inside = false
    return space.intersect_ray(query)          # {} on miss, else position, normal, collider, collider_id, rid, shape, face_index
```
- **Interaction ray**: from the camera centre, 2.2 m, mask = `INTERACTABLE | WORLD` (WORLD so walls block). Re-use a `RayCast3D` child (`target_position = Vector3(0, 0, -2.2)`, `collision_mask`, `exclude_parent = true` default, call `force_raycast_update()` if you read it the same frame you moved it) or query manually.
- **Hitscan (flare pistol, 25 m)**: ray from camera forward, `exclude = [own body RID]`; call a hook on the first collider or its parent (`has_method(&"on_stunned")`). Validate on the **host**: the client sends origin/direction, the host re-casts from the player's replicated position and clamps.
- **Line of sight (monsters)**: ray from eye to target chest/head with mask `WORLD | SIGHT_BLOCKER` and `exclude = [self_rid]`; visible when the result is empty or the collider is the target. Check several points (head, torso) for partial cover. Stagger LOS checks across monsters/frames.
- **Sphere/area queries** (noise radius, "who is near"): `PhysicsShapeQueryParameters3D` with a `SphereShape3D` (create once and reuse), `transform`, `collision_mask`, then `space.intersect_shape(query, 32)`. Cheaper for noise: plain distance checks against a player list.
- `get_rest_info`, `cast_motion`, `collide_shape` exist for sweep/overlap tests (`test_move()` on a body for "would I collide moving by X?"); `ShapeCast3D` node for headroom/step probes.
- Filter by layer/mask rather than by walking `get_collider()` chains. Do not rely on node names.

## 4. Area3D triggers
```gdscript
@onready var _area: Area3D = $Trigger

func _ready() -> void:
    _area.collision_layer = 0                    # trigger does not need to be hit
    _area.collision_mask = Layers.PLAYER
    _area.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
    if not multiplayer.is_server():
        return                                    # decisions on the host
    if body is Player: ...
```
- `monitoring` (does it detect) vs `monitorable` (can others detect it). A mismatch of layer/mask is the usual reason `body_entered` never fires.
- Changing `monitoring`, shapes or collision layers inside a physics callback: use `set_deferred(&"monitoring", false)`.
- After `add_child`, overlaps are reported from the next physics tick; `get_overlapping_bodies()` right after is empty.
- Checkpoints, noise zones, hiding-spot triggers, reverb/audio zones (`Area3D.audio_bus_override` + `audio_bus_name`, see gd-audio-system; note 4.7 changed `AudioStreamPlayer.area_mask` default to 0 (disabled), so set the mask to layer 1 if you rely on audio-bus overrides from areas).
- In multiplayer each peer sees its own triggers fire for its own body; let the host decide for shared state (code the trigger to ask the host).

## 5. RigidBody3D (items, thrown objects)
- Move with forces/impulses (`apply_central_impulse`, `apply_impulse(impulse, offset)`), or set `linear_velocity` once at spawn (throws). To change transform/velocity continuously use `_integrate_forces(state: PhysicsDirectBodyState3D)`; do not set `position` each tick.
- Thrown items: `continuous_cd = true`, `contact_monitor = true` and `max_contacts_reported = 4` to get `body_entered` (impact noise/bottle shatter), `PhysicsMaterial` for friction/bounce, `can_sleep = true` (sleeping bodies cost nothing; `_integrate_forces` does not run while asleep).
- `freeze = true` with `freeze_mode = FREEZE_MODE_KINEMATIC` to hold an item in the hands/on a shelf and re-enable physics when dropped; hand over the velocity (`linear_velocity = player velocity + throw vector`) after unfreezing.
- Multiplayer: the **host owns item physics**; clients get transforms (synchronizer or unreliable snapshots) and the body is frozen/kinematic on clients to avoid fighting. Items held by a player are attached to the owning peer's hand visually, and simulated on the host from the replicated pose.
- Never `look_at` a RigidBody; steer via angular velocity/torque.
- Vehicle/body impacts: compute impact speed from relative velocity at `body_entered` (`get_contact_*` via `_integrate_forces` state), not from the collider's own velocity.

## 6. Interpolation (project setting ON)
- Move physics bodies only in `_physics_process`; the engine interpolates their visuals between ticks. Code in `_process` that sets `transform` of an interpolated node jitters.
- After teleporting/spawning/respawning: set the transform, then `reset_physics_interpolation()` (otherwise a streak across the map for one frame). For a node with a moving start (a bullet): set transform, reset, then set the first-tick transform.
- First-person camera: set the camera/head node's `physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF`, update it in `_process` from `body.get_global_transform_interpolated()` (call it once before any reset; use it only for cameras and a few special nodes, not for all objects).
- Tweens and AnimationPlayers that move physical things (doors) should run on the physics tick (`set_process_callback`/`Tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)`, `AnimationPlayer.callback_mode_process = ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS`).
- Debug visible collision shapes in 3D do not show the interpolated position; they appear slightly ahead. That is expected.
- Test your interpolation points by temporarily setting `Engine.physics_ticks_per_second = 10`.

## 7. Jolt notes
- Jolt is the engine for the project. Differences from GodotPhysics worth remembering: better stacking, `CylinderShape3D` works, collision margins are convex-radius based, `face_index` in ray results is -1 unless "Enable Ray Cast Face Index" is on, some joint parameters (bias, softness, relaxation) are unsupported, single-body joints treat the unassigned slot as the world.
- 4.7: `WorldBoundaryShape3D.plane.d` is interpreted with the opposite sign compared with 4.6 (Jolt now matches Godot Physics); `SoftBody3D` mass defaults to 1 kg per body; `Area3D` reports overlaps with `SoftBody3D`.
- Jolt-specific project settings live under `physics/jolt_physics_3d/*` (simulation steps, sleep thresholds, queries); change only for a measured problem.
- Many static colliders are cheap; many awake dynamic bodies are not. Keep prop counts down and let them sleep.

## 8. Pitfalls
| Symptom | Fix |
|---|---|
| Fast thrown item passes through | `continuous_cd = true`, thicker colliders, avoid thin trimeshes for walls |
| Items jitter on clients | Item is simulated on both sides; freeze on clients and apply host snapshots |
| `body_entered` never fires | Layer/mask mismatch, `monitoring` off, shape missing, body is not on the scanned layer |
| Player stuck in the door frame | Capsule wider than the opening; check the AnimatableBody door colliders and `safe_margin` |
| Raycast hits own body | Add `exclude` RIDs (`get_rid()`), or put the body on a layer not in the mask |
| Stacks wobble | Fewer, larger bodies; sleep; higher solver settings only as last resort |
| Query result flickers per frame | Results are per tick; cache and use at tick rate |
| Collision shapes from imported models are huge | Auto-generated trimesh/convex from high-poly source; use simplified collision meshes (`-col` suffix on import) |
