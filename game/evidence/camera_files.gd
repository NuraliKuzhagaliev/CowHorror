class_name CameraFiles
extends RefCounted
## What is on Arman's camcorder (assets/items/photos/camera_files.json, newest first): his photos, the recordings of the
## day (`ArmanReel` by their record_key) and a few damaged files, in the folders of
## assets/items/camcorder/files.json. A recording that was never made here (somebody joined later) plays the artist's
## clip instead; without that too it reads as damaged: nothing in the camera can break the game.

const FOLDER: String = "res://assets/items/photos/"
const LIST: String = FOLDER + "camera_files.json"
const CLIPS: String = "res://assets/items/camcorder/"
const FOLDERS: String = CLIPS + "files.json"
## The artist's clips are sheets of frames of this size, played with their own sound (assets/audio/sfx/items).
const SHEET_FRAME: Vector2 = Vector2(160.0, 120.0)
const SHEET_COLUMNS: int = 10
const CLIP_SOUND: String = "clip_%s"
const MOST_PLAYERS: int = 4
## The recordings were taken about so many frames a second; they play back so that a clip is not over at once.
const FRAMES_PER_SECOND: float = 3.0
## Which frame stands for a recording in the list (a share of it): he has found whom he films by then.
const PREVIEW_AT: float = 0.45
## Key of what he wrote under a file: this + its id (localization/tape.csv).
const NOTE_KEY: String = "CAM_NOTE_"
## What he wrote under the photo of the whole team is another line when only one of them came: the note's key + this.
const TEAM_PHOTO: String = "IMG_0028"
const FOR_ONE: String = "_ONE"
## The lights he photographed on the Tuesday before, when he was here alone, and his last recording (TapeCircle shows the one and
## goes to the other).
const LIGHTS: String = "IMG_0025"
const LAST_TAPE: String = "VID_04_TREE"
## Key of a day of the week: this + 0 for Sunday to 6 for Saturday.
const WEEKDAY_KEY: String = "CAM_DAY_%d"


class Entry:
	extends RefCounted
	var id: String = ""
	var is_video: bool = false
	var record_key: StringName = &""
	var image: String = ""
	var date: String = ""
	var time: String = ""
	var is_broken: bool = false
	## The artist's clip: how many frames, how many a second.
	var sheet_frames: int = 0
	var sheet_rate: float = 1.0
	## Only one player is there.
	var is_for_one: bool = false

	## Whether nothing of it can be shown as it was.
	func is_damaged() -> bool:
		return is_broken or (not (is_filmed() or has_sheet()) if is_video else not has_picture())

	## Really recorded in this game, on this machine.
	func is_filmed() -> bool:
		return is_video and ArmanReel.has(record_key)

	func has_sheet() -> bool:
		return sheet_frames > 0 and ResourceLoader.exists(_sheet_path())

	func sheet() -> Texture2D:
		return load(_sheet_path()) as Texture2D if has_sheet() else null

	func frames() -> int:
		return ArmanReel.count(record_key) if is_filmed() else sheet_frames

	func rate() -> float:
		if not is_filmed():
			return sheet_rate
		return 1.0 / ArmanFootage.EVERY[ArmanFootage.Part.TREE] if record_key == ArmanReel.BEHIND_THE_TREE else FRAMES_PER_SECOND

	## The frame that stands for it in the list.
	func preview_frame() -> int:
		return int(frames() * PREVIEW_AT)

	func _sheet_path() -> String:
		return CLIPS + id + ".jpg"

	func has_picture() -> bool:
		return image != "" and ResourceLoader.exists(FOLDER + image)

	## The photo (a damaged one too, what is left of it), or null.
	func picture() -> Texture2D:
		return load(FOLDER + image) as Texture2D if has_picture() else null

	func seconds() -> float:
		return frames() / rate() if is_video else 0.0

	func note_key() -> String:
		return NOTE_KEY + id + (FOR_ONE if is_for_one and id == TEAM_PHOTO else "")


class Folder:
	extends RefCounted
	var name: String = ""
	var date: String = ""
	## Key of what the camera says instead of opening it, or empty.
	var locked_key: String = ""
	var files: Array[Entry] = []

	## The file whose picture stands for it: the newest, but not his last recording before they have seen it (there is nothing to
	## make out on it yet). Null: it is empty.
	func face() -> Entry:
		for file: Entry in files:
			if file.id != LAST_TAPE or file.is_filmed():
				return file
		return files[0] if not files.is_empty() else null


## The folders as they stand on the camera, the last day first.
static func folders(players: int) -> Array[Folder]:
	var found: Array[Folder] = []
	var data: Dictionary = _json(FOLDERS)
	var by_id: Dictionary[String, Entry] = {}
	for file: Entry in all(players):
		by_id[file.id] = file
	var details: Dictionary = data.get("files", {}) as Dictionary
	for row: Dictionary in data.get("folders", []):
		var folder: Folder = Folder.new()
		folder.name = str(row.get("name", ""))
		folder.date = str(row.get("date", ""))
		folder.locked_key = {"LOCKED": "CAM_LOCKED", "CANNOT OPEN": "CAM_CANNOT_OPEN"}.get(row.get("locked", ""), "")
		for id: String in row.get("files", []):
			if by_id.has(id):
				_read_sheet(by_id[id], details.get(id, {}) as Dictionary)
				folder.files.append(by_id[id])
		found.append(folder)
	return found


static func _read_sheet(file: Entry, row: Dictionary) -> void:
	if file.is_video and not file.is_broken:
		file.sheet_frames = int(row.get("frames", 0))
		file.sheet_rate = maxf(float(row.get("fps", 1.0)), 1.0)


## "TUE 15.08.2006" for "15.08.2006"; a date the camera has lost stays as it is.
static func with_weekday(date: String) -> String:
	var parts: PackedStringArray = date.split(".")
	if parts.size() != 3 or not (parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int()):
		return date
	var day: Dictionary = {"year": parts[2].to_int(), "month": parts[1].to_int(), "day": parts[0].to_int(), "hour": 12, "minute": 0, "second": 0}
	var weekday: int = int(Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict(day))["weekday"])
	return "%s %s" % [TranslationServer.translate(WEEKDAY_KEY % weekday), date]


static func _json(path: String) -> Dictionary:
	var json: JSON = load(path) as JSON
	return json.data as Dictionary if json != null and json.data is Dictionary else {}


## The files for a team of so many players (the photo under the bridge shows as many bikes).
static func all(players: int) -> Array[Entry]:
	var found: Array[Entry] = []
	var data: Dictionary = _json(LIST)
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
	file.is_for_one = players <= 1
	file.date = str(row.get("date", ""))
	file.time = str(row.get("time", ""))
	file.is_broken = not bool(row.get("ok", false))
	return file
