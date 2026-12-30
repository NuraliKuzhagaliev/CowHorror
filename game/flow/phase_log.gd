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
	var sums: PackedFloat32Array = PhaseMeter.take()
	if _last != "":
		print(split_line(_last, sums))
	print(line(place, part, now - _since if _last != "" else 0.0, _last, players))
	_since = now
	_last = "%s.%s" % [place, part]


static func line(place: String, part: String, took: float, before: String, players: int) -> String:
	var after: String = "" if before == "" else ", %s took %d:%02d" % [before, int(took) / 60, int(took) % 60]
	return "STORY %s.%s (players: %d%s)" % [place, part, players, after]


## What the player at the host's machine did in the part that is over (`PhaseMeter`), in seconds of the game.
static func split_line(part: String, spent: PackedFloat32Array) -> String:
	var whole: float = 0.0
	for seconds: float in spent:
		whole += seconds
	return "STORY %s spent %.1f s: acts %.1f, pedals %.1f, rolls %.1f, stands %.1f" % [part, whole, spent[0], spent[1], spent[2], spent[3]]
