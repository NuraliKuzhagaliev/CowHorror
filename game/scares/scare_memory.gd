class_name ScareMemory
extends RefCounted
## What this player has been frightened with, kept in their profile: the scares of the deck that somebody of the team has seen
## come last. The oldest are forgotten.

const SECTION: String = "scares"
const KEY: String = "seen"
const MOST: int = 60
const TEST_PATH: String = "user://profile_test.cfg"

var _path: String
var _file: ConfigFile = ConfigFile.new()
## The newest at the end.
var _seen: PackedStringArray = []


func _init(path: String = "") -> void:
	_path = path if path != "" else (TEST_PATH if SaveData.is_test_run(OS.get_cmdline_args()) else Profile.PATH)
	_file.load(_path)
	var stored: Variant = _file.get_value(SECTION, KEY, PackedStringArray())
	if stored is PackedStringArray:
		_seen = clean(stored as PackedStringArray)


func seen() -> PackedStringArray:
	return _seen


## The newest are the last to come again: 0 never seen, else 1 for the oldest up to the number of all.
func age_of(id: String) -> int:
	return _seen.find(id) + 1


func record(id: String) -> void:
	if id == "":
		return
	var at: int = _seen.find(id)
	if at >= 0:
		_seen.remove_at(at)
	_seen.append(id)
	_seen = clean(_seen)
	# Read again first: other parts of the game write into the same file.
	_file.load(_path)
	_file.set_value(SECTION, KEY, _seen)
	_file.save(_path)


## A list out of a file or from another machine: known kind of words only, each once, no more than MOST, the newest kept.
static func clean(list: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for index: int in range(list.size() - 1, -1, -1):
		var id: String = list[index]
		if id != "" and id.length() <= 40 and id.is_valid_ascii_identifier() and not out.has(id):
			out.append(id)
		if out.size() >= MOST:
			break
	out.reverse()
	return out
