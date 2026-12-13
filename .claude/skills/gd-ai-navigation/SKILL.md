---
name: gd-ai-navigation
description: "3D navigation and monster movement in Godot 4.7 - NavigationRegion3D baking (runtime and script-built levels), per-size navigation layers, NavigationAgent3D driving a CharacterBody3D, patrol/investigate/search targeting, hearing and sight senses with host-only AI, stuck handling, avoidance for the herd, and debugging. Use when implementing monsters or NPC movement."
---

# AI navigation (Godot 4.7, 3D, host-authoritative)

Project: the cow Zorka (hunts by ear, cannot fit through 1 m doors, agent radius 0.7 / height 1.9) and the farmer (2.5 m hulk, hunts by sight, opens doors); patrol points in group `patrol_points`, backstage points in `backstage_points`; the host thinks, clients get the pose by unreliable RPC every few ticks and interpolate. Related skills: gd-state-machine, gd-physics-system, gd-scene-organization, gd-multiplayer-basics, gd-component-system.

## 1. Navigation mesh
```
Level
  NavigationRegion3D        (navigation_mesh = NavigationMesh, navigation_layers = 1)
  Geometry (StaticBody3D / MeshInstance3D walls, floors)
```
- Bake in the editor for authored levels (NavigationRegion3D toolbar > Bake NavigationMesh) and commit the baked `NavigationMesh` resource. For levels built by script (the barn, the arena) bake at load:
```gdscript
func bake_nav(region: NavigationRegion3D) -> void:
    var nav_mesh := NavigationMesh.new()
    nav_mesh.agent_radius = 0.7
    nav_mesh.agent_height = 1.9
    nav_mesh.agent_max_climb = 0.3
    nav_mesh.agent_max_slope = 40.0
    nav_mesh.cell_size = 0.25            # keep equal to the navigation map's cell size (project default 0.25)
    nav_mesh.cell_height = 0.25          # ... and cell height, or Godot logs a mismatch warning
    nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
    nav_mesh.geometry_collision_mask = Layers.WORLD
    region.navigation_mesh = nav_mesh
    region.bake_finished.connect(_on_nav_baked, CONNECT_ONE_SHOT)
    region.bake_navigation_mesh(true)    # on_thread = true (default); wait for bake_finished
```
- `PARSED_GEOMETRY_MESH_INSTANCES` reads visible meshes, `STATIC_COLLIDERS` reads collision shapes, `BOTH` reads both. Restrict with `geometry_source_geometry_mode` (`ROOT_NODE_CHILDREN`, `GROUPS_WITH_CHILDREN`, `GROUPS_EXPLICIT` + `geometry_source_group_name`). Thin fake level props and decorations should not be parsed.
- Advanced: `NavigationServer3D.parse_source_geometry_data(nav_mesh, source_data, root_node)` (main thread) then `bake_from_source_geometry_data_async(nav_mesh, source_data, callback)` lets you merge several levels' geometry or bake without a region.
- **Only the host needs the navmesh.** Clients do not run AI; skip baking there (the project's arena currently bakes on clients too, which is wasted time).
- The agent size is baked into the mesh. `NavigationAgent3D.radius` only affects avoidance. To make a monster unable to pass a doorway, bake the mesh with a radius larger than half the doorway (door 1.0 m vs `agent_radius` 0.7 gives no path) and check it in a test (path query returns no points into the office).
- Different monster sizes = different meshes: a second `NavigationRegion3D` baked with the farmer's radius/height on navigation layer 2, and the farmer's agent `navigation_layers = 2` (layers separate regions, not sizes: a region only offers its own baked size). Overlapping regions on the same layer merge into one map and agents then use the smaller-radius polygons.
- Doors that open/close: a `NavigationLink3D` is for jumps; for doors use a region toggle (`NavigationRegion3D.enabled`) or `NavigationObstacle3D` with `affect_navigation_mesh`+`carve_navigation_mesh` and rebake only if truly needed; a physics blocker plus a short repath is simpler.
- Do not rebake the whole level every frame; rebake in one thread when levels change.

## 2. Driving a CharacterBody3D with NavigationAgent3D
```gdscript
@onready var _agent: NavigationAgent3D = $NavigationAgent3D
var speed: float = 3.0

func _ready() -> void:
    _agent.path_desired_distance = 0.5
    _agent.target_desired_distance = 1.0
    _agent.velocity_computed.connect(_on_velocity_computed)
    await get_tree().physics_frame          # the map syncs on the first physics frame

func go_to(world_point: Vector3) -> void:
    _agent.target_position = world_point

func _physics_process(delta: float) -> void:
    if not multiplayer.is_server():
        return
    if not is_on_floor():
        velocity += get_gravity() * delta
    if not _agent.is_navigation_finished():
        var next := _agent.get_next_path_position()
        var dir := global_position.direction_to(next)
        dir.y = 0.0
        var wanted := dir.normalized() * speed
        if _agent.avoidance_enabled:
            _agent.velocity = Vector3(wanted.x, velocity.y, wanted.z)
        else:
            _apply_horizontal(wanted, delta)
    else:
        _apply_horizontal(Vector3.ZERO, delta)
    move_and_slide()

func _apply_horizontal(wanted: Vector3, delta: float) -> void:
    velocity.x = move_toward(velocity.x, wanted.x, 20.0 * delta)
    velocity.z = move_toward(velocity.z, wanted.z, 20.0 * delta)
    if wanted.length_squared() > 0.01:       # turn smoothly towards movement
        rotation.y = lerp_angle(rotation.y, atan2(-wanted.x, -wanted.z), 1.0 - exp(-8.0 * delta))

func _on_velocity_computed(safe_velocity: Vector3) -> void:
    velocity.x = safe_velocity.x
    velocity.z = safe_velocity.z
```
Facts (4.7 docs): call `get_next_path_position()` once per physics frame after setting a target; do not call path methods from the `waypoint_reached` signal callback (recursion risk; defer if needed). Default properties: `path_desired_distance` 1.0, `target_desired_distance` 1.0, `path_max_distance` 5.0 (repaths when the agent is further from the path), `max_speed` 10, `avoidance_enabled` false, `time_horizon_agents` 1.0, `keep_y_velocity` true. Useful: `is_target_reachable()`, `is_target_reached()`, `distance_to_target()`, `get_final_position()` (nearest reachable point to the target), `get_current_navigation_path()`, signals `target_reached`, `navigation_finished`, `path_changed`, `velocity_computed`. After teleporting also call `set_velocity_forced(Vector3.ZERO)`.
- The cow charges "straight, wide turns": during CHARGE stop using the agent and drive along a fixed direction with a limited turn rate; resume the agent in RECOVER.
- Vertical: navigation is 3D (hayloft is a separate floor, ladders are not on the mesh; the ladder ramp appears after the bake so monsters cannot climb it).
- Snap targets: `NavigationServer3D.map_get_closest_point(map, point)` with `map = get_world_3d().navigation_map` makes player/noise positions that lie off the mesh reachable; compare distance to decide "unreachable".

## 3. Targets and behaviours
- **Patrol**: pick a point from group `patrol_points` (not the one just visited), `go_to`, wait N seconds on arrival (`is_navigation_finished` or `target_reached`), repeat. Random fallback `NavigationServer3D.map_get_random_point(map, layers, true)`.
- **Investigate noise**: target = noise position + random error (2-4 m), snapped to the mesh; give up after a timeout (15 s) or when stuck; then SEARCH nearby points in a ring.
- **Chase**: repath every 0.2-0.5 s, not every frame (`_agent.target_position = player.global_position` only when the player moved > 0.5 m or the timer fires); keep a sticky target (score weights + hysteresis) so she does not flip between two players.
- **Stuck detection**: sample position every second; if moved < 0.3 m while `is_navigation_finished()` is false for 2 s, repath, then pick another point, then give up. Also handle `is_target_reachable() == false` (choose another goal or stand and listen).
- **Give-up and backstage**: fade out of sight, teleport to a point no player can see (ray/LOS checks to every player), `reset_physics_interpolation()` and `set_velocity_forced`.
- **Doors** (farmer): when the path passes a door the monster opens/breaks it through the door's `monster_open()` hook, slowed for a moment.

## 4. Senses (host only)
- **Hearing**: the noise system emits (position, radius, kind); the monster multiplies the radius by its hearing factor; if `distance <= radius`, set investigate target. No physics needed; use distance squared.
- **Sight**: cone check (`dot(forward, dir) > cos(half_angle)`), distance by lit/dark (10 m / 20 m), then a ray to the player's eye/torso on the sight-blocker mask (see gd-physics-system). Fill a meter instead of instant detection. Hidden and dead players are skipped. Stagger sight checks (every 2-3 ticks, rotate through monsters).
- Keep the logic in senses/targeting nodes that only write facts (`last_heard_position`, `seen_players`) and let the state machine decide.

## 5. Avoidance (herd cows, crowds)
`avoidance_enabled = true`, `radius`, `max_speed`, `neighbor_distance`, `max_neighbors`, set `agent.velocity` and move in `velocity_computed`. `NavigationObstacle3D` for dynamic obstacles that should be avoided without rebaking. Avoidance does not use physics collisions and is 2D (XZ) unless `use_3d_avoidance`. Do not use it for the main hunters if it makes them stop in doorways.

## 6. Multiplayer
- Host runs all agents, writes pose (position, yaw, state, speed) to clients; clients interpolate (`position.lerp`, `lerp_angle`) and never run the navigation agent or senses.
- Solo = host alone, same path. Check the AI also when the host player is dead/spectating.
- `NavigationServer3D` settings (agent counts) matter little at 2 monsters + a herd of ~5; avoid hundreds of agents.

## 7. Debugging
- Debug > Visible Navigation shows the mesh; `NavigationAgent3D.debug_enabled = true` draws the path. `NavigationServer3D.set_debug_enabled(true)` at runtime.
- Warnings about cell size/height: set `NavigationMesh.cell_size/cell_height` to the map defaults (Project Settings > Navigation > 3D: `default_cell_size`, `default_cell_height`) or change the map's.
- No path? Check: baked (for script-built levels wait for `bake_finished`), same `navigation_layers` on region and agent, target on the mesh (`map_get_closest_point`), agent radius vs corridor width, first physics frame passed, region `enabled`.
- Write GUT tests for nav: bake a small box level, assert a path exists through the wide gap and none through the 1 m door (see the project's tests).

## 8. Pitfalls
| Symptom | Fix |
|---|---|
| Agent stands still | Not baked / layers mismatch / target off mesh / first frame |
| Agent cuts corners into walls | Increase `agent_radius` at bake time; smaller `path_desired_distance` |
| Jitter near target | Use `target_desired_distance` ~ 1 m, stop at `is_navigation_finished()` |
| Monster fits a door it should not | Rebake with larger radius, or add a monster-only physical blocker |
| Repath CPU spikes | Throttle target updates; stagger monsters |
| Slides down slopes | `agent_max_slope`, `floor_snap_length`, apply gravity separately |
| Float/sink | Keep gravity separate from nav direction (flatten Y) |
