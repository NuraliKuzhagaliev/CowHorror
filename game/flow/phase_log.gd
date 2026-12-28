class_name PhaseLog
extends RefCounted
## How long each part of the story really takes: the host's game log gets a line when one begins (the log is
## user://logs/godot.log). Read them all with: grep "^STORY" godot.log. Nothing about the players but how many there are.

static var _since: float = 0.0
static var _last: String = ""


## The story of this place comes to `part` now.
static func note(place: String, part: String, tree: SceneTree) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var players: int = tree.get_nodes_in_group(&"players").size() if tree != null else 0
	print(line(place, part, now - _since if _last != "" else 0.0, _last, players))
	_since = now
	_last = "%s.%s" % [place, part]


static func line(place: String, part: String, took: float, before: String, players: int) -> String:
	var after: String = "" if before == "" else ", %s took %d:%02d" % [before, int(took) / 60, int(took) % 60]
	return "STORY %s.%s (players: %d%s)" % [place, part, players, after]
