---
name: gd-scene-organization
description: "Scene and node structure for a 3D co-op horror game in Godot 4.7 - one responsibility per scene, composition, player/monster/level tree layouts, fixed Main scene with swapped levels, node communication (signals up, calls down, event bus sideways), groups, unique names, and multiplayer-safe naming. Use when designing or refactoring scene trees."
---

# Scene organization (Godot 4.7, 3D, networked)

Related skills: gd-component-system, gd-event-bus, gd-resource-pattern, gd-state-machine, gd-multiplayer-basics.

## 1. Principles
- One scene = one concept (Player, Door, Zorka, Lantern, Hud). If it cannot be named in two words it is probably doing too much. A scene must be usable and previewable alone (F6) and must not assume its parent.
- Composition first: shared behaviour is a child node (`HealthComponent`, `NoiseEmitter`, `Interactable`), not a deep inheritance chain. Inheritance (scene inheritance or `extends`) only for "same node layout, different data" (Zorka -> Farmer, Item -> Key).
- Split a scene when it is reused, exceeds ~15 nodes with several concerns, or lets a teammate/agent work without conflicts. Do not split tightly coupled nodes if the split needs signal wiring only to say "I was hit".
- **Signals go up, calls go down, the event bus goes sideways.** A child announces (`signal opened`), a parent configures children via typed references or methods, unrelated systems use the bus (`Events`) or groups. No `get_parent().get_parent()` and no `../../Node` paths.
- Containers that hold 3D things must be `Node3D`: a plain `Node` parent breaks transform inheritance of its children. `CollisionShape3D` must be a **direct** child of its body/area.

## 2. Project tree (CowHorror)
```
/root
  autoloads: Events, Settings, SteamService, Net, Game, SaveService, AudioService
  Main (main.tscn, never replaced)
    PSXScreen (SubViewportContainer, integer scaling, dither material)
      SubViewport (640x360, audio_listener_enable_3d = true)
        World (Node3D)
          LevelSpawner (MultiplayerSpawner -> World/Level, spawn_limit 1)
          Level            <- current level scene is swapped here
          PlayerSpawner -> Players
          DynamicSpawner -> Dynamic
    VoiceChat
    UI (CanvasLayer, native resolution: HUD, Notebook, Menus, Loading, DebugOverlay)
```
- Never call `change_scene_to_file()` during a session: it destroys the replicated tree. Swap levels under `World/Level` through the `LevelSpawner`, with the ready handshake, and show the loading screen from `UI`.
- HUD and menus live outside the low-res SubViewport.
- Autoloads: few, one job each, no gameplay state that belongs to a level. Anything that must be saved implements `get_state()` / `set_state()` and joins the `stateful` group.

## 3. Typical layouts
Player (authority = owning peer):
```
Player (CharacterBody3D, player.gd)
  CollisionShape3D
  Body (Node3D)            <- mesh/skeleton (hidden head for owner), CharacterAnimator
  Head (Node3D)            <- pitch pivot
    Camera3D
    Flashlight (SpotLight3D)
    InteractRay (RayCast3D)
  Components (Node)        <- Stamina, Inventory, HideController, FootstepEmitter
  Sync (MultiplayerSynchronizer)
  VoiceSpeaker (AudioStreamPlayer3D)
```
Monster:
```
Zorka (CharacterBody3D)
  CollisionShape3D, Model (instanced glb), NavigationAgent3D
  Senses (Node3D): HearingSensor, SightSensor (RayCast3D / Area3D)
  StateMachine (Node) -> one child node per state, or an enum + match in zorka.gd
  AudioPlayers (Node3D): Bell, Breath
```
Level:
```
BarnEast (Node3D)
  Geometry (Node3D)    StaticBody3D children + meshes (and OccluderInstance3D)
  Lighting (Node3D)    lamps, FogVolumes, WorldEnvironment (only one per tree)
  NavigationRegion3D
  Interactables (Node3D)  doors, locks, switches
  Items (Node3D)
  PatrolPoints / BackstagePoints (Node3D)  markers in groups
  Checkpoints, HideSpots, Triggers (Area3D)
```
Use plain `Marker3D` children for spawn points, patrol points and attachment points; read them via groups (`get_tree().get_nodes_in_group(&"patrol_points")`), not hard-coded paths.

## 4. Referencing nodes
- `@onready var _cam: Camera3D = %Camera3D` with "Access as Unique Name" for nodes inside the same scene; `@export var door: Door` for a reference to another node in the same scene (typed, survives moves).
- `get_node_or_null()` when a node is optional. `NodePath` exports for cross-scene targets that are resolved at runtime.
- Groups (`add_to_group(&"doors")`, `call_group`, `get_nodes_in_group`) for "all of these" without references; keep group names in constants.
- Scenes built by script (the barn is): always give every added child a unique `name` before `add_child(node, true)` (second argument = readable unique names); duplicate names under one parent are renamed on `add_child`, which breaks fixed NodePaths and **multiplayer replication paths** (the RPC/sync paths must be identical on all peers).
- Set `owner` only if you pack the subtree into a scene from the editor/tool code.

## 5. Instancing and loading
```gdscript
const DOOR_SCENE: PackedScene = preload("res://game/interaction/door.tscn")

func spawn_door(at: Transform3D) -> Door:
    var door: Door = DOOR_SCENE.instantiate()
    door.transform = at           # set before add_child if _ready reads it
    $Interactables.add_child(door, true)
    return door
```
- Configure before `add_child` what `_ready` needs (exports, transform); things that need the tree (`global_transform`, `look_at`) after.
- Big scenes: `ResourceLoader.load_threaded_request(path)` -> poll `load_threaded_get_status` -> `load_threaded_get(path)`; use it behind the loading screen.
- `queue_free()` to remove; free bodies' children are freed with them. Remove nodes from groups if they must stop being found this frame.
- Do not let a level depend on `Main` internals; levels receive what they need through signals, groups or the autoloads.

## 6. Multiplayer-aware structure
- Everything that exists on all peers is created by a `MultiplayerSpawner` (or exists in the scene from load) with identical names/paths. Dynamic nodes (thrown items, flares) go under `Dynamic`.
- Authority: players own their body (`set_multiplayer_authority(peer_id)` in `_enter_tree`, before `_ready`); host owns monsters, items, doors, puzzles. Guard simulation with `is_multiplayer_authority()`; cosmetics run on everyone.
- Keep authoritative logic (host) and visuals (everyone) in separate nodes/scripts where possible so a client can run the visual half without the simulation.

## 7. Checklist
- [ ] One responsibility per scene, reusable parts are their own `.tscn`
- [ ] No `get_parent()` chains or `../..` paths; communication via signals, exports, groups, bus
- [ ] 3D containers are `Node3D`, collision shapes are direct children
- [ ] Spawned children have unique names; paths identical on all peers
- [ ] Level scenes hold layout, not global game logic
- [ ] `stateful` nodes implement `get_state()`/`set_state()`
