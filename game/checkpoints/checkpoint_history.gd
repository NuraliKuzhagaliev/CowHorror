class_name CheckpointHistory
extends RefCounted
## Every checkpoint of this run, so that the host can take the team back to any of them (the pause menu). Kept in a file
## of its own beside the save: the save file itself stays as it was, and an old save without this file still loads.

const PATH: String = "user://saves/save_1_history.json"
## More than all chapters have together.
const MOST: int = 40
## A checkpoint without a name of its own in the translations.
const OTHER: String = "CP_NAME_OTHER"

## Snapshots (CheckpointService.snapshot) in the order in which the team first reached them.
var saves: Array[Dictionary] = []
## The chapter in which the run began: its beginning is the first place in the list (0 when unknown).
var began: int = 0


## A new run. The file stays until this run's first checkpoint is saved, like the save itself: Continue still needs it.
func clear(first_chapter: int = 0) -> void:
	saves.clear()
	began = first_chapter


## A checkpoint reached again takes the place of its older snapshot.
func add(save: Dictionary) -> void:
	var kept: Dictionary = save.duplicate(true)
	for index: int in saves.size():
		if saves[index].get("checkpoint_id") == kept.get("checkpoint_id"):
			saves[index] = kept
			return
	saves.append(kept)
	if saves.size() > MOST:
		saves.pop_front()


func write() -> void:
	SaveData.write({"save_version": SaveData.VERSION, "began": began, "saves": saves}, PATH)


## Reads the file that belongs to the run of this save (the same seed); the save itself is always in the list.
func read_for(save: Dictionary, level_count: int = 1000) -> void:
	_read(int(save.get("seed", 0)), level_count)
	if chapter_of(save) <= Chapters.last() and not saves.any(func(one: Dictionary) -> bool: return one.get("checkpoint_id") == save.get("checkpoint_id")):
		add(save)


## The save itself is broken: what is still whole of the run that the file belongs to (that of its last checkpoint).
func read_alone(level_count: int = 1000) -> void:
	saves.clear()
	began = 0
	var written: Variant = SaveData.read_raw(PATH).get("saves")
	if not written is Array:
		return
	for index: int in range((written as Array).size() - 1, -1, -1):
		var raw: Variant = (written as Array)[index]
		if raw is Dictionary and SaveData.is_valid(SaveData.sanitize(raw as Dictionary), level_count):
			_read(int((raw as Dictionary)["seed"]), level_count)
			return


## The whole checkpoints of the run with this seed.
func _read(seed_value: int, level_count: int) -> void:
	saves.clear()
	began = 0
	var data: Dictionary = SaveData.read_raw(PATH)
	if data.get("saves") is Array:
		for raw: Variant in (data["saves"] as Array).slice(0, MOST):
			if not raw is Dictionary:
				continue
			var one: Dictionary = SaveData.sanitize(raw as Dictionary)
			if SaveData.is_valid(one, level_count) and int(one["seed"]) == seed_value and chapter_of(one) <= Chapters.last():
				add(one)
	if not saves.is_empty() and (data.get("began") is float or data.get("began") is int):
		began = clampi(int(data["began"]), 0, Chapters.count())


## The translation key of a checkpoint's name ("cp1_1_c": CP_NAME_1_1_C).
static func name_key(checkpoint_id: String) -> String:
	var key: String = "CP_NAME_" + checkpoint_id.trim_prefix("cp").to_upper()
	return key if TranslationServer.translate(key) != key else OTHER


static func chapter_of(save: Dictionary) -> int:
	return clampi(int(save.get("chapter", 1)), 1, Chapters.count())
