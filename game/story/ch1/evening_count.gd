class_name EveningCount
extends RefCounted
## How many evenings this player has already come to the end of his tape by the tree: the second evening is not quite the first
## (docs/CHAPTER1_ALIVE.md 12, thing 11). The far light blinks before anybody has asked it, and "On Tuesday I-" gets a word
## longer each time. It is kept in a file of its own among the player's data, so a broken one costs nothing but the count; the
## count of the host is the evening of everybody. Counted with the checkpoint after the tape: whoever loads from there counts nothing
## twice.

const PATH: String = "user://evenings.cfg"
const TEST_PATH: String = "user://evenings_test.cfg"
const SECTION: String = "chapter_1"
const KEY: String = "seen_the_tape"
## From here on nothing gets any longer.
const MOST: int = 99
const SECOND: int = 2
const THIRD: int = 3


## Which evening this is (1: the first).
static func number(path: String = "") -> int:
	return _seen(_path(path)) + 1


## The tape at the tree has been watched to its end.
static func count_this_one(path: String = "") -> void:
	var at: String = _path(path)
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, KEY, mini(_seen(at) + 1, MOST))
	var error: Error = file.save(at)
	if error != OK:
		push_warning("EveningCount: %s is not written (%s)" % [at, error_string(error)])


## Which of three ways a thing that changes from evening to evening is told: 1, 2, or 3 from the third on.
static func telling(path: String = "") -> int:
	return mini(number(path), THIRD)


static func _path(path: String) -> String:
	if path != "":
		return path
	return TEST_PATH if SaveData.is_test_run(OS.get_cmdline_args()) else PATH


## A file that is not there, is broken or holds something else: none.
static func _seen(path: String) -> int:
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return 0
	var stored: Variant = file.get_value(SECTION, KEY, 0)
	return clampi(stored as int, 0, MOST) if stored is int else 0
