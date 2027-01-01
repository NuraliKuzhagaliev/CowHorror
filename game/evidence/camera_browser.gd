class_name CameraBrowser
extends RefCounted
## Where one is among the files of Arman's camcorder, and what each key beside its screen does there. Only the rules, so
## that the host reckons the same for everybody who looks (TapeCircle) as one player does alone (CameraMenu).

enum Press { UP, DOWN, LEFT, RIGHT, OK, BACK }
## What a key has done: nothing, another row or file, in, out, a folder that does not open, the row of the team's own tape,
## out of the camera, his last recording.
enum Did { NOTHING, MOVED, WENT_IN, WENT_BACK, REFUSED, TEAM_TAPE, LEFT_IT, LAST_TAPE }

## What the camera does by itself at the tree, once: his picture of the lights is on the screen and no key does anything; then his
## last recording is chosen and trembles until somebody presses a key.
enum ByItself { NO, SHOWS_THE_LIGHTS, TREMBLES }

const SIZE_OF_STATE: int = 6

var folders: Array[CameraFiles.Folder] = []
var folder_index: int = 0
## The files are on the screen, not the folders.
var in_folder: bool = false
var index: int = 0
## The chosen file fills the screen.
var is_viewing: bool = false
## After the folders stands the team's own tape.
var has_team_tape: bool = true
## The group picture is on the screen, and there is one more in it than there were (TapeCircle.show_one_more).
var has_one_more: bool = false
var by_itself: ByItself = ByItself.NO
## His last recording does not open like any other file: whoever asks decides (they all have to be there).
var guards_the_last: bool = false


static func of(players: int) -> CameraBrowser:
	var made: CameraBrowser = CameraBrowser.new()
	made.folders = CameraFiles.folders(players)
	return made


## The rows of the first list.
func rows() -> int:
	return folders.size() + (1 if has_team_tape else 0)


## The files of the chosen folder; none on the row of the team's tape.
func files() -> Array[CameraFiles.Entry]:
	return folders[folder_index].files if folder_index >= 0 and folder_index < folders.size() else ([] as Array[CameraFiles.Entry])


## The chosen file, or null among the folders.
func current() -> CameraFiles.Entry:
	return files()[index] if in_folder and index >= 0 and index < files().size() else null


func is_on_the_last() -> bool:
	return is_the_last(current())


static func is_the_last(file: CameraFiles.Entry) -> bool:
	return file != null and file.record_key == ArmanReel.BEHIND_THE_TREE


func press(key: Press) -> Did:
	if by_itself == ByItself.SHOWS_THE_LIGHTS:
		return Did.NOTHING
	by_itself = ByItself.NO
	match key:
		Press.UP, Press.LEFT: return step(-1)
		Press.DOWN, Press.RIGHT: return step(1)
		Press.OK: return go_in()
		Press.BACK: return go_back()
	return Did.NOTHING


## By itself to this file, open on the screen. False when it is not there.
func jump_to(id: String) -> bool:
	for folder: int in folders.size():
		for file: int in folders[folder].files.size():
			if folders[folder].files[file].id == id and folders[folder].locked_key == "":
				folder_index = folder
				in_folder = true
				index = file
				is_viewing = true
				return true
	return false


## By itself: his picture of the lights, for all to see. False when it is not there.
func show_the_lights() -> bool:
	if not jump_to(CameraFiles.LIGHTS):
		return false
	by_itself = ByItself.SHOWS_THE_LIGHTS
	return true


## Then back to the list, on his last recording, which trembles.
func go_to_the_last() -> void:
	by_itself = ByItself.TREMBLES if jump_to(CameraFiles.LAST_TAPE) else ByItself.NO
	is_viewing = false


## Up (-1) or down (+1), in a list or from one open file to the next.
func step(direction: int) -> Did:
	var before: int = index if in_folder else folder_index
	if in_folder:
		index = clampi(index + direction, 0, maxi(files().size() - 1, 0))
	else:
		folder_index = clampi(folder_index + direction, 0, maxi(rows() - 1, 0))
	if before == (index if in_folder else folder_index):
		return Did.NOTHING
	if guards_the_last and is_viewing and is_on_the_last():
		is_viewing = false
	return Did.MOVED


func go_in() -> Did:
	if is_viewing:
		return go_back()
	if in_folder:
		if current() == null:
			return Did.NOTHING
		if guards_the_last and is_on_the_last():
			return Did.LAST_TAPE
		is_viewing = true
		return Did.WENT_IN
	if folder_index >= folders.size():
		return Did.TEAM_TAPE
	if folders[folder_index].locked_key != "":
		return Did.REFUSED
	in_folder = true
	index = 0
	return Did.WENT_IN


func go_back() -> Did:
	if is_viewing:
		is_viewing = false
	elif in_folder:
		in_folder = false
	else:
		return Did.LEFT_IT
	return Did.WENT_BACK


func state() -> PackedInt32Array:
	return PackedInt32Array([folder_index, int(in_folder), index, int(is_viewing), int(has_one_more), by_itself])


## From the network: whatever it says, one is at a place that exists.
func restore(from: PackedInt32Array) -> void:
	if from.size() != SIZE_OF_STATE:
		return
	folder_index = clampi(from[0], 0, maxi(rows() - 1, 0))
	in_folder = from[1] != 0 and not files().is_empty()
	index = clampi(from[2], 0, maxi(files().size() - 1, 0))
	is_viewing = from[3] != 0 and in_folder and not (guards_the_last and is_on_the_last())
	has_one_more = from[4] != 0
	by_itself = clampi(from[5], 0, ByItself.size() - 1) as ByItself
