---
name: gd-save-load
description: "Checkpoint saves and settings persistence in Godot 4.7 GDScript - JSON snapshots of stateful nodes, safe write, strict validation of loaded data, versioning, ConfigFile settings. Use when adding or fixing saving, loading, checkpoints or migrations."
---

# Save / load (Godot 4.7, GDScript, host-authoritative co-op)

## 1. Choose the format

| Data | Format | Why |
|---|---|---|
| Settings, key bindings | `ConfigFile` (`user://settings.cfg`) | INI, hand-editable, typed Variants (Vector2, Color) round-trip |
| Game / checkpoint saves | JSON (`user://saves/save_N.json`) | Readable, diffable, versionable, cannot execute code |
| Never for saves | `load()` of `.tres` / `.res` from `user://` | A resource can embed a script; loading a user-writable file runs code |

`FileAccess.get_var(allow_objects)` / `store_var(value, full_objects)`: keep both `false` for anything a player could edit or share.

## 2. JSON gotchas

- JSON has one number type: the docs say parsed numbers go through `String.to_float()` and stringify turns every number into float. After parsing, treat every number as float and cast: `int(d["level"])`. Validate integer fields with `typeof(v) in [TYPE_INT, TYPE_FLOAT]` and `is_equal_approx(v, roundf(v))`.
- No `Vector3`, `Color`, `Quaternion`, `StringName`, `NodePath` in JSON. Encode by hand (`[v.x, v.y, v.z]`) and decode with validation. `var_to_str()` / `str_to_var()` work per value, but validate with `typeof()` and never allow objects.
- `JSON.stringify(data, "\t")` pretty-prints; `sort_keys` defaults to true, so output is stable and diffable. `NaN` / `INF` do not survive; reject non-finite floats on load (`is_finite()`): they poison positions and physics.
- Prefer `var json := JSON.new(); json.parse(text)` (returns `Error`; `get_error_message()`, `get_error_line()`) over `JSON.parse_string()` when you must tell the player "save damaged"; `parse_string` returns `null` with only a log line.

## 3. Snapshot pattern: `stateful` group

Every node that changes during play joins group `stateful` and implements two methods. A save service walks the group; there is no other per-node save code.

```gdscript
func get_state() -> Dictionary:        # plain JSON-safe values only
	return {"open": _open, "angle": rotation.y}

func set_state(d: Dictionary) -> void: # tolerate missing or wrong-typed keys
	_open = bool(d.get("open", false))
	rotation.y = SaveData.as_float(d.get("angle", 0.0), 0.0)
```

```gdscript
# save_service.gd (host only)
const SAVE_VERSION: int = 3

func snapshot(level_root: Node) -> Dictionary:
	var nodes: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group(&"stateful"):
		var id: String = str(level_root.get_path_to(n))    # or an exported stable save_id
		nodes[id] = n.call(&"get_state")
	return {"version": SAVE_VERSION, "saved_at": Time.get_unix_time_from_system(), "nodes": nodes}
```

Stable IDs: an exported `save_id: StringName`, or the node path relative to the level root. Never `get_instance_id()` or auto-generated names (`@Node@12`), which change between runs. Dynamically spawned nodes (dropped items) get their own list with `scene_path` (validate against an allow-list of known `res://` scenes; never instantiate an arbitrary string from the file) plus state; on load free the dynamic ones first, then respawn.

Co-op rules:
- Only the host writes and reads the save file. Clients never send state to be saved.
- Per-player data (inventory, character slot) is keyed by character (`"timur"`), not peer id (peer ids change every session). On load, map characters to whoever is in the lobby; items of absent characters go to the spawn point.
- After applying a snapshot on the host, replicate through the normal gameplay path (RPC / `MultiplayerSynchronizer`) so every peer matches. Teleported bodies need `reset_physics_interpolation()` after their transform is set.
- Save only at checkpoints and chapter changes, never mid-animation or mid-RPC.

## 4. Safe write and strict read

```gdscript
static func write_json(path: String, data: Dictionary) -> Error:
	var err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err != OK:
		return err
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()                                          # close() flushes to disk
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")   # keep the previous good save
	return DirAccess.rename_absolute(tmp, path)        # overwrites an existing target

static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_warning("Save damaged: %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data if json.data is Dictionary else {}
```

- Temp file first: a crash mid-write leaves the old save intact. Whether the replace is atomic depends on the filesystem, hence the `.bak`; on a failed load try `path + ".bak"` before giving up.
- Treat the file as untrusted (players edit and share saves): `version` an integer in a known range; every field type-checked before use; clamp ranges (level index, health, inventory size); reject non-finite floats; reject paths with `..` or absolute paths; allow-list scene and item ids; cap file size.
- Never crash on a bad save: show "Save damaged" and offer a new game. A `SaveData` validator class with small helpers (`as_int`, `as_float`, `as_string`, `as_dict`) used by every `set_state` keeps this uniform and unit-testable in GUT.
- `user://` on Windows is `%APPDATA%\Godot\app_userdata\<project name>\`; with `application/config/use_custom_user_dir` plus `custom_user_dir_name` it is `%APPDATA%\<custom name>\`. Renaming the project changes the default path, so set the custom dir early.

## 5. Versioning and migration

Store `"version": int`. On load run migrations in order until current; never edit old steps.

```gdscript
static func migrate(d: Dictionary) -> Dictionary:
	var v: int = int(d.get("version", 0))
	if v > SAVE_VERSION:
		return {}                                       # newer than this build: refuse, do not half-load
	if v < 2:
		d["seed"] = int(d.get("seed", 0))               # v1 -> v2: seed field added
		v = 2
	if v < 3:
		d["notebook"] = d.get("notes", [])              # v2 -> v3: key renamed
		d.erase("notes")
		v = 3
	d["version"] = v
	return d
```

Add one unit test per migration with a literal old-format dictionary.

## 6. Settings with ConfigFile

```gdscript
const PATH: String = "user://settings.cfg"
var _cfg: ConfigFile = ConfigFile.new()

func load_settings() -> void:
	if _cfg.load(PATH) != OK:      # missing or corrupt file: keep defaults
		_cfg.clear()
	master_volume = clampf(float(_cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)

func save_settings() -> void:
	_cfg.set_value("audio", "master", master_volume)
	var err: Error = _cfg.save(PATH)
	if err != OK:
		push_warning("Settings not saved: %s" % error_string(err))
```

- `get_value()` returns whatever Variant is in the file: validate and clamp (NaN must never reach audio buses or shader parameters).
- Save on change, not only on quit, so a crash or Alt+F4 does not lose settings.
- Key bindings: store `physical_keycode` ints (or whole `InputEvent`s); at startup `InputMap.action_erase_events()` then `action_add_event()`.
- `ConfigFile.save_encrypted_pass()` is obfuscation only (the key ships in the game); not an anti-cheat.

## 7. Steam

- Steam Cloud syncs files under the configured path; point it at the real `user://` location, keep saves small, exclude settings.
- The host's save is the whole co-op session: joiners have no file. The UI should say whose save "Continue" uses.

## Checklist

- [ ] Saves are JSON in `user://`; no `.tres` / `.res` from `user://`; no `allow_objects`.
- [ ] `version` field, one migration per version, newer-than-known refused.
- [ ] Temp-file write, `.bak` fallback, "Save damaged" message instead of a crash.
- [ ] Loaded values type-checked and clamped; ints cast from floats; non-finite floats rejected; scene/item ids allow-listed.
- [ ] Stable ids; data keyed per character not per peer; host-only I/O.
- [ ] Unit tests: round trip, each migration, truncated file, wrong types, NaN, `..` in a path.
