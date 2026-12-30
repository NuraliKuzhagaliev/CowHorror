class_name ScareLog
extends RefCounted
## Development builds only: a plain list of every scare that has come, in the folder of the player's own profile, so that after a
## playtest the fifth can be compared with the second. A time, an id, a number of a seat; no names, and nothing is ever sent.

const PATH: String = "user://scares_log.csv"
const HEAD: String = "evening,seconds,kind,id,victim_slot"

static var _evening: String = ""


static func is_kept() -> bool:
	return OS.is_debug_build() and not SaveData.is_test_run(OS.get_cmdline_args())


static func start_anew() -> void:
	_evening = ""


## `slot`: 1 the first of the team by the number of their machine, 0 nobody's.
static func note(seconds: float, kind: ScareRhythm.Kind, id: String, slot: int, path: String = "") -> void:
	if path == "" and not is_kept():
		return
	var to: String = PATH if path == "" else path
	if _evening == "":
		_evening = Time.get_datetime_string_from_system().replace(":", "-")
	var is_new_file: bool = not FileAccess.file_exists(to)
	var file: FileAccess = FileAccess.open(to, FileAccess.WRITE if is_new_file else FileAccess.READ_WRITE)
	if file == null:
		return
	if is_new_file:
		file.store_line(HEAD)
	file.seek_end()
	file.store_line("%s,%.1f,%s,%s,%d" % [_evening, seconds, ScareRhythm.Kind.find_key(kind), id, slot])


static func slot_of(peer: int, team: Array[Player]) -> int:
	var peers: Array = team.map(func(player: Player) -> int: return player.get_multiplayer_authority())
	peers.sort()
	return peers.find(peer) + 1
