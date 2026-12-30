class_name SaveData
extends RefCounted
## The save file: one JSON file per host. Written safely, read with care
## (docs/TECH_ARCHITECTURE.md section 10).

## 2: the four-chapter story (clips in `flags.story.tape`, `dead_chars`). A save of version 1 is the old story's.
const VERSION: int = 2
const PATH: String = "user://saves/save_1.json"
## What a test run uses in place of PATH, so running the tests never touches a developer's real save.
const TEST_PATH: String = "user://saves_test/save_1.json"

## The error message keys of a failed read.
const NO_SAVE: String = "MSG_NO_SAVE"
const DAMAGED: String = "MSG_SAVE_DAMAGED"
## A save written by an older version of the game (the retired five-chapter story): it cannot be continued.
const OLD_VERSION: String = "MSG_SAVE_OLD"

## The stills of the clips live here, named `<uid>_<slot>.png` (docs/story/NEW_MECHANICS.md M4.3).
const STILLS_DIR: String = "user://saves/tape/"
const STILL_SLOTS: int = 4
const MAX_CLIPS: int = 24
const DEVICES: Array[String] = ["cam", "phone"]


## The player's files, except in a test: the GUT runner, the bots of `tools/qa` and the bench of the scares never touch the player's save.
static func resolve(path: String) -> String:
	if path in [PATH, CheckpointHistory.PATH] and is_test_run(OS.get_cmdline_args()):
		return TEST_PATH.get_base_dir().path_join(path.get_file())
	return path


static func is_test_run(arguments: PackedStringArray) -> bool:
	for argument: String in arguments:
		if argument.contains("gut_cmdln") or argument.contains("tools/qa/") or argument.contains("tools/scare_lab/"):
			return true
	return false


## Deletes the save file (the run is over).
static func remove(path: String = PATH) -> void:
	path = resolve(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(resolve(path))


## True when the file is a readable save of an older version (the menu hides Continue and says so).
static func is_old_version(path: String = PATH) -> bool:
	return bool(_read(resolve(path)).get("old", false))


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
	var read: Dictionary = _read(path)
	if read.get("old", false):
		return {"ok": false, "error": OLD_VERSION}
	if not read.has("save"):
		return {"ok": false, "error": DAMAGED}
	var save: Dictionary = sanitize(migrate(read["save"] as Dictionary))
	if not is_valid(save, level_count):
		return {"ok": false, "error": DAMAGED}
	return {"ok": true, "save": save}


## The parsed file as it is, nothing checked but its version; {} when there is none that can be read.
static func read_raw(path: String) -> Dictionary:
	return _read(resolve(path)).get("save", {}) as Dictionary


## {"save": Dictionary} for a parsed file, {"old": true} for a lower version, {} when unreadable.
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data as Dictionary
	if _is_number(data.get("save_version")) and int(data["save_version"]) < VERSION:
		return {"old": true}
	return {"save": data}


## Drops what cannot be trusted from the story flags (damaged clips, unknown characters) instead of refusing the save.
static func sanitize(save: Dictionary) -> Dictionary:
	var flags: Variant = save.get("flags")
	if flags is Dictionary and (flags as Dictionary).get("story") is Dictionary:
		(flags as Dictionary)["story"] = clean_story((flags as Dictionary)["story"] as Dictionary)
	return save


## The story flags with `tape` and `dead_chars` checked: bad entries are dropped, a wrong type removes the key.
static func clean_story(story: Dictionary) -> Dictionary:
	var clean: Dictionary = story.duplicate()
	if clean.has("tape"):
		if clean["tape"] is Array:
			var kept: Array = []
			var seen: Array[String] = []
			for raw: Variant in clean["tape"] as Array:
				var clip: Dictionary = clean_clip(raw)
				if not clip.is_empty() and not seen.has(clip["uid"]) and kept.size() < MAX_CLIPS:
					seen.append(clip["uid"])
					kept.append(clip)
			clean["tape"] = kept
		else:
			clean.erase("tape")
	if clean.has("dead_chars"):
		if clean["dead_chars"] is Array:
			var dead: Array = []
			for raw: Variant in clean["dead_chars"] as Array:
				if raw is String and PlayerRegistry.CHARACTERS.has(raw) and not dead.has(raw):
					dead.append(raw)
			clean["dead_chars"] = dead
		else:
			clean.erase("dead_chars")
	return clean


## A clip dictionary (docs/story/NEW_MECHANICS.md M4.1) with every field checked and clamped, or {} when it cannot be
## trusted: wrong types, a uid that is not 8 hex digits, no score of a known category.
static func clean_clip(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var clip: Dictionary = raw as Dictionary
	var uid: Variant = clip.get("uid")
	if not uid is String or not _uid_pattern().search(uid as String):
		return {}
	var scores: Dictionary = {}
	if clip.get("scores") is Dictionary:
		for key: Variant in clip["scores"] as Dictionary:
			var value: Variant = (clip["scores"] as Dictionary)[key]
			if key is String and Filmable.category_from_name(key as String) >= 0 and _is_number(value) and is_finite(float(value)):
				scores[key] = clampi(int(value), 0, 100)
	if scores.is_empty():
		return {}
	var best: String = str(clip.get("best", ""))
	if not scores.has(best):
		best = str(scores.keys()[0])
		for key: String in scores:
			if int(scores[key]) > int(scores[best]):
				best = key
	var by: Variant = clip.get("by", "")
	var device: Variant = clip.get("device", "cam")
	var duration: float = float(clip["duration"]) if _is_number(clip.get("duration")) and is_finite(float(clip["duration"])) else 0.0
	return {
		"uid": uid,
		"chapter": clampi(int(clip["chapter"]) if _is_number(clip.get("chapter")) else 1, 1, Chapters.count()),
		"by": (by as String).left(32) if by is String else "",
		"device": device if device is String and DEVICES.has(device) else "cam",
		"at": clampi(int(clip["at"]) if _is_number(clip.get("at")) else 0, 0, 10000000),
		"duration": clampf(duration, 0.0, 3600.0),
		"scores": scores,
		"best": best,
		"quality": int(scores[best]),
		"stills": clampi(int(clip["stills"]) if _is_number(clip.get("stills")) else 0, 0, STILL_SLOTS),
	}


## The file of a still, or "" for a uid or slot that is not valid.
static func still_path(uid: String, slot: int) -> String:
	if not _uid_pattern().search(uid) or slot < 0 or slot >= STILL_SLOTS:
		return ""
	return "%s%s_%d.png" % [STILLS_DIR, uid, slot]


## True only for `user://saves/tape/<8 hex>_<0-3>.png`: nothing that climbs out of the folder is ever opened.
static func is_safe_still_path(path: String) -> bool:
	return path.begins_with(STILLS_DIR) and not ".." in path and _still_pattern().search(path.trim_prefix(STILLS_DIR)) != null


static func _uid_pattern() -> RegEx:
	var pattern: RegEx = RegEx.new()
	pattern.compile("^[0-9a-f]{8}$")
	return pattern


static func _still_pattern() -> RegEx:
	var pattern: RegEx = RegEx.new()
	pattern.compile("^[0-9a-f]{8}_[0-3]\\.png$")
	return pattern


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
