class_name SaveData
extends RefCounted
## The save file: one JSON file per host. Written safely, read with care
## (docs/TECH_ARCHITECTURE.md section 10).

const VERSION: int = 1
const PATH: String = "user://saves/save_1.json"
## What a test run uses in place of PATH, so running the tests never touches a developer's real save.
const TEST_PATH: String = "user://saves_test/save_1.json"

## The error message keys of a failed read.
const NO_SAVE: String = "MSG_NO_SAVE"
const DAMAGED: String = "MSG_SAVE_DAMAGED"


## PATH, except under the GUT test runner.
static func resolve(path: String) -> String:
	if path != PATH:
		return path
	for argument: String in OS.get_cmdline_args():
		if argument.contains("gut_cmdln"):
			return TEST_PATH
	return path


## Deletes the save file (the run is over).
static func remove(path: String = PATH) -> void:
	path = resolve(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(resolve(path))


## Writes to a .tmp file first and renames it, so a crash cannot leave half a save.
static func write(snapshot: Dictionary, path: String = PATH) -> bool:
	path = resolve(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot))
	file.close()
	return DirAccess.rename_absolute(temp, path) == OK


## {"ok": true, "save": Dictionary} or {"ok": false, "error": message key}. Never throws.
static func load_save(path: String = PATH, level_count: int = 1000) -> Dictionary:
	path = resolve(path)
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": NO_SAVE}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {"ok": false, "error": DAMAGED}
	var save: Dictionary = migrate(json.data as Dictionary)
	if not is_valid(save, level_count):
		return {"ok": false, "error": DAMAGED}
	return {"ok": true, "save": save}


## Brings an older save up to the current version. Version 1 is the first, so nothing to do yet.
static func migrate(save: Dictionary) -> Dictionary:
	return save


## Every field is checked for its type, because the file may have been edited or cut short.
static func is_valid(save: Dictionary, level_count: int = 1000) -> bool:
	if not _is_number(save.get("save_version")) or int(save["save_version"]) != VERSION:
		return false
	for key: String in ["chapter", "seed", "play_time_s", "level_index"]:
		if not _is_number(save.get(key)):
			return false
	if not save.get("checkpoint_id") is String:
		return false
	if int(save["level_index"]) < 0 or int(save["level_index"]) >= level_count:
		return false
	for key: String in ["world", "inventories", "flags", "notebook"]:
		if not save.get(key) is Dictionary:
			return false
	var spawn: Variant = save.get("spawn")
	if not spawn is Array or (spawn as Array).size() != 3:
		return false
	for part: Variant in spawn:
		if not _is_number(part) or not is_finite(float(part)) or absf(float(part)) > 10000.0:
			return false
	for carried: Variant in (save["inventories"] as Dictionary).values():
		if not carried is Dictionary:
			return false
	var pages: Variant = (save["notebook"] as Dictionary).get("entries", [])
	if not pages is Array:
		return false
	for page: Variant in pages:
		if not page is Dictionary or not (page as Dictionary).get("text") is String or not (page as Dictionary).get("title") is String:
			return false
	for state: Variant in (save["world"] as Dictionary).values():
		if not state is Dictionary:
			return false
	return true


static func _is_number(value: Variant) -> bool:
	return value is float or value is int
