class_name CameraFiles
extends RefCounted
## What is on Arman's camcorder (assets/items/photos/camera_files.json, newest first): his photos, the recordings of the
## day (`ArmanReel` by their record_key) and a few damaged files. A photo that is not there, or a recording that was
## never made here, reads as damaged: nothing in the camera can break the game.

const FOLDER: String = "res://assets/items/photos/"
const LIST: String = FOLDER + "camera_files.json"
const MOST_PLAYERS: int = 4
## The recordings were taken about so many frames a second; they play back so that a clip is not over at once.
const FRAMES_PER_SECOND: float = 3.0
## Key of what he wrote under a file: this + its id (localization/tape.csv).
const NOTE_KEY: String = "CAM_NOTE_"


class Entry:
	extends RefCounted
	var id: String = ""
	var is_video: bool = false
	var record_key: StringName = &""
	var image: String = ""
	var date: String = ""
	var time: String = ""
	var is_broken: bool = false

	## Whether nothing of it can be shown as it was.
	func is_damaged() -> bool:
		return is_broken or (not ArmanReel.has(record_key) if is_video else not has_picture())

	func has_picture() -> bool:
		return image != "" and ResourceLoader.exists(FOLDER + image)

	## The photo (a damaged one too, what is left of it), or null.
	func picture() -> Texture2D:
		return load(FOLDER + image) as Texture2D if has_picture() else null

	func seconds() -> float:
		return ArmanReel.count(record_key) / FRAMES_PER_SECOND if is_video else 0.0

	func note_key() -> String:
		return NOTE_KEY + id


## The files for a team of so many players (the photo under the bridge shows as many bikes).
static func all(players: int) -> Array[Entry]:
	var found: Array[Entry] = []
	var json: JSON = load(LIST) as JSON
	var data: Dictionary = json.data as Dictionary if json != null and json.data is Dictionary else {}
	var rows: Array = data.get("files") as Array if data.get("files") is Array else []
	for row: Variant in rows:
		if row is Dictionary and str((row as Dictionary).get("id", "")) != "":
			found.append(_read(row as Dictionary, players))
	return found


static func _read(row: Dictionary, players: int) -> Entry:
	var file: Entry = Entry.new()
	file.id = str(row["id"])
	file.is_video = str(row.get("type")) == "video"
	file.record_key = StringName(str(row.get("record_key", "")))
	file.image = str(row.get("image", "")).replace("{players}", str(clampi(players, 1, MOST_PLAYERS)))
	file.date = str(row.get("date", ""))
	file.time = str(row.get("time", ""))
	file.is_broken = not bool(row.get("ok", false))
	return file
