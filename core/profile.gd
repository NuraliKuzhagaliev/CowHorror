class_name Profile
extends RefCounted
## What this player has finished, kept in user://profile.cfg: which levels were escaped and the
## best time. The chapter list in the main menu reads it, and the Steam achievements follow it.

const PATH: String = "user://profile.cfg"
const SECTION: String = "escaped"

var _path: String
var _file: ConfigFile = ConfigFile.new()


func _init(path: String = PATH) -> void:
	_path = path
	_file.load(path)


## Records an escape; a better time replaces the old one. Returns whether it was the first.
func record_win(level: String, seconds: int) -> bool:
	var first: bool = not has_won(level)
	var best: int = best_seconds(level)
	if first or seconds < best:
		_file.set_value(SECTION, level, maxi(seconds, 0))
		_file.save(_path)
	return first


func has_won(level: String) -> bool:
	return _file.has_section_key(SECTION, level)


## The best time in seconds, or -1 when the level was never escaped.
func best_seconds(level: String) -> int:
	return int(_file.get_value(SECTION, level, -1))


func levels_won() -> int:
	return _file.get_section_keys(SECTION).size() if _file.has_section(SECTION) else 0
