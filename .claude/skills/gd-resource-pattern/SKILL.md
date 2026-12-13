---
name: gd-resource-pattern
description: "Custom Resource data containers in Godot 4.7 - ItemData and tuning tables as .tres, sharing vs duplicate_deep, runtime state kept out of resources, item registries that survive export, ResourceSaver and security limits, and sending IDs over the network instead of resources. Use when defining items, monster/difficulty tables, settings or any designer-editable data."
---

# Resource pattern (Godot 4.7)

Project examples: `ItemData` (`game/items/data/*.tres`), `DifficultyTable` (monster tuning per player count), `HideSpot`/`Interactable` settings. Related skills: gd-gdscript-patterns, gd-save-load (saves are JSON in this project), gd-component-system, gd-multiplayer-basics.

## 1. What a Resource is
A `RefCounted` data object stored as `.tres` (text, diffable) or `.res` (binary), editable in the Inspector, **cached by path**: every `load()` of the same path returns the same object until all references are released (`ResourceLoader.has_cached(path)`). Therefore resources are ideal for **read-only definitions** and dangerous for per-instance mutable state.

Use a Resource for: item definitions, monster tuning, difficulty tables, dialogue/bark definitions, surface footstep sets, puzzle configs, noise kinds. Use a Node for anything with per-frame behaviour or tree access. Use JSON/`ConfigFile` for player-owned data (saves, settings).

## 2. Define one
```gdscript
class_name ItemData extends Resource

enum Kind { TOOL, KEY, CONSUMABLE, EVIDENCE }

@export var id: StringName
@export var display_name: String = ""            # use localization keys (tr) for shipped text
@export var kind: Kind = Kind.TOOL
@export var heavy: bool = false                 # two-person carry
@export_range(0.0, 10.0, 0.1, "suffix:kg") var mass: float = 0.5
@export var model: PackedScene
@export var noise_on_drop: float = 6.0          # metres
@export_group("Tool")
@export var tool: Tool = Tool.NONE
enum Tool { NONE, FLARE_PISTOL, FLARE_AMMO, FIRECRACKER }
```
- Create in the editor: FileSystem > right-click > New Resource, or in code `ItemData.new()`.
- Give every definition a stable `id` (StringName) and look things up by id, never by file path in game logic or network messages.
- Keep `_init()` parameters optional (all defaults): `duplicate()` fails for custom resources whose `_init` has required parameters, and the editor instantiates scripts with no arguments.
- Validate in code instead of trusting the Inspector: `func validate() -> PackedStringArray` returning problems, called by a GUT test that loads every `.tres` in the data folder.
- `@export` of `Array[ItemData]` / `Dictionary[StringName, ItemData]` are fine (typed collections).
- Add `@tool` only if setters must run in the editor.
- Setters that change data should call `emit_changed()` (the `changed` signal is not emitted automatically for custom properties).

## 3. Sharing, local-to-scene and duplicates
```gdscript
var a: ItemData = load("res://game/items/data/flashlight.tres")
var b: ItemData = load("res://game/items/data/flashlight.tres")
assert(a == b)                                   # same object
```
- **Never write runtime state into a loaded resource** (battery charge, ammo, durability, cooldowns): it changes for every user and, in the editor, can end up saved. Keep runtime state in a node or an `ItemState` object that references the definition by id.
- If a per-instance copy is truly needed: `res.duplicate()` (shallow; shares nested arrays, dictionaries and resources), `res.duplicate(true)` (deep for arrays/dicts and for **local/embedded** sub-resources only), or `res.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)` (4.7: also duplicates sub-resources that have an external path; `DEEP_DUPLICATE_NONE`, `DEEP_DUPLICATE_INTERNAL` (default) are the other modes).
- `resource_local_to_scene = true` makes each scene instance get its own copy (materials with per-object parameters, local meshes); override `_setup_local_to_scene()` to randomise.
- The editor's "Make Unique" button embeds a private copy of a sub-resource in the scene.
- A `Resource` instance used as an `@export` default (`@export var cfg := Cfg.new()`) is shared by all instances of that script's scenes unless you duplicate it in `_ready()`.

## 4. Registries (find all items)
Direct `DirAccess` listing breaks in exported builds (imported files are renamed `.remap`/converted). Safer options:
```gdscript
class_name ItemRegistry extends RefCounted

const DIR := "res://game/items/data/"
static var _by_id: Dictionary[StringName, ItemData] = {}

static func load_all() -> void:
    _by_id.clear()
    for entry: String in ResourceLoader.list_directory(DIR):     # 4.4+, works in exports
        if entry.ends_with("/"):
            continue
        var item := load(DIR + entry) as ItemData
        if item != null:
            _by_id[item.id] = item
```
or an explicit `@export var items: Array[ItemData]` on one `ItemDatabase.tres` resource (most robust: refs are tracked by the exporter, no scanning). Preload tiny sets (`const A := preload(...)`); use `ResourceLoader.load_threaded_request` for large ones behind the loading screen. If the registry file names end with `.tres.remap` after export, strip it when listing manually; `list_directory` hides this.
Static vars survive scene/level reloads (see gd-gdscript-advanced); reset or rebuild deliberately and in tests.

## 5. Multiplayer: IDs, not resources
- Never send a Resource object over RPC (not supported by default and an untrusted-object risk). Send `StringName`/`int` ids and resolve through the registry on the receiver; validate the id exists.
- Definitions must be identical on every peer (same build). Treat a mismatch (`id` not found) as a version mismatch and disconnect politely.
- Tuning tables used by the host only (`DifficultyTable`, monster speeds) never need to cross the wire.

## 6. Saving
- The project saves JSON (`user://saves/save_1.json`, temp file then rename, versioned, every field type-checked). Store ids and plain values, not resources, so a damaged or hostile file cannot execute anything.
- `ResourceSaver.save(res, path)` returns an `Error`; check it. `.tres` is text, `.res` binary. Use it for editor tooling and generated content, not for player saves.
- **Security:** `.tres`/`.res` files can embed scripts and `load()` will run them. Never `load()` a path or file coming from the network, a save, a workshop/mod or a user; paths from untrusted data must be matched against an allowlist of `res://` paths or ids.

## 7. Anti-patterns
| Anti-pattern | Fix |
|---|---|
| Mutating `stats.health` on a shared `.tres` | Keep `current_health` in the node; resource holds `max_health` |
| Game logic in a Resource (`update(delta)`) | Logic in a node; resource is data |
| One giant `GameConfig` with 200 fields | Small focused resources composed by reference |
| Lookups by file path in logic/network | Lookup by stable `id` through a registry |
| Resource references in saves | Save ids |
| `load()` inside `_process` | `preload` or cache in a variable |

## 8. Checklist
- [ ] `class_name` + `@export` fields with hints (`@export_range`, groups)
- [ ] All `_init` parameters optional
- [ ] Stable `id` on every definition, registry built via `ResourceLoader.list_directory` or an explicit database resource
- [ ] Runtime state outside resources; copies made with `duplicate*()` only when unavoidable
- [ ] A test loads every definition and calls `validate()`
- [ ] No untrusted `load()`; no resources over RPC
