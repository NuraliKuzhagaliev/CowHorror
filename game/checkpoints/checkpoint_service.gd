class_name CheckpointService
extends Node
## Takes a snapshot of the world at a checkpoint, saves it, and puts the world back
## from a snapshot (docs/TECH_ARCHITECTURE.md section 10). Host only.
## Everything that can change in play is in the group "stateful" and has
## get_state() -> Dictionary and set_state(state: Dictionary), which tells every peer.

signal reached(checkpoint_id: String)

const STATEFUL: StringName = &"stateful"
const SPAWN_SPACING: float = 1.0
const CHAPTER: int = 1

static var current: CheckpointService

## The latest snapshot: what a reload goes back to.
var last: Dictionary = {}
## Host: all of this run.
var history: CheckpointHistory = CheckpointHistory.new()
var play_seconds: float = 0.0
## While a reload is putting the world back, the start-of-level checkpoint must not overwrite the save.
var _quiet_until_msec: int = 0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _process(delta: float) -> void:
	if multiplayer.is_server():
		play_seconds += delta


## The chapter being played; 1 when there is no story director (tests of single levels).
func chapter_now() -> int:
	return ChapterDirector.current.chapter if ChapterDirector.current != null else CHAPTER


## A snapshot of this level now.
func snapshot(level: Node, checkpoint_id: String, spawn: Vector3, level_index: int) -> Dictionary:
	var world: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(STATEFUL):
		if level.is_ancestor_of(node):
			world[str(level.get_path_to(node))] = node.call(&"get_state")
	var inventories: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		inventories[PlayerRegistry.CHARACTERS[player.character]] = player.inventory.snapshot(level)
	var book: Notebook = Notebook.current
	return {
		"save_version": SaveData.VERSION,
		"chapter": chapter_now(),
		"level_index": level_index,
		"checkpoint_id": checkpoint_id,
		"seed": SeedService.seed_value,
		"spawn": [spawn.x, spawn.y, spawn.z],
		"world": world,
		# MA-22: the Director lives in Main, not in the level, so it is saved by hand.
		"director": MonsterDirector.current.get_state() if MonsterDirector.current != null else {},
		"inventories": inventories,
		"notebook": book.snapshot() if book != null else {},
		"flags": ChapterDirector.current.snapshot() if ChapterDirector.current != null else {},
		"play_time_s": int(play_seconds),
	}


## Host only: a player died for good (permanent death): the list goes into the last checkpoint and into the save file
## right away (written through a temp file, like every save). The world part of the save stays the checkpoint's.
func record_dead_chars(dead: Array) -> void:
	if not multiplayer.is_server():
		return
	if last.get("flags") is Dictionary:
		var flags: Dictionary = last["flags"] as Dictionary
		var story: Dictionary = (flags.get("story", {}) as Dictionary) if flags.get("story") is Dictionary else {}
		story["dead_chars"] = dead.duplicate()
		flags["story"] = story
	var loaded: Dictionary = SaveData.load_save(SaveData.PATH)
	if not loaded["ok"]:
		return
	var save: Dictionary = loaded["save"] as Dictionary
	var flags_on_disk: Dictionary = save["flags"] as Dictionary
	var story_on_disk: Dictionary = (flags_on_disk.get("story", {}) as Dictionary) if flags_on_disk.get("story") is Dictionary else {}
	story_on_disk["dead_chars"] = dead.duplicate()
	flags_on_disk["story"] = story_on_disk
	SaveData.write(save)


## Host only: what comes once and not again when the team gets up at the last checkpoint: `value` goes into what this
## node of the level had saved there. The older points of the run (`history`) stay as they were.
func keep(level: Node, node: Node, key: String, value: Variant) -> void:
	if not multiplayer.is_server() or not last.get("world") is Dictionary:
		return
	var saved: Variant = (last["world"] as Dictionary).get(str(level.get_path_to(node)))
	if saved is Dictionary:
		(saved as Dictionary)[key] = value
		SaveData.write(last)


## Host only: for the next few seconds no checkpoint counts (a level is loading and restoring).
func quiet_for(seconds: float) -> void:
	_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func is_quiet() -> bool:
	return Time.get_ticks_msec() < _quiet_until_msec


## Host only: a player reached a checkpoint. Takes the snapshot and writes it to disk.
func reach(level: Node, checkpoint_id: String, spawn: Vector3, level_index: int) -> void:
	if not multiplayer.is_server() or is_quiet() or last.get("checkpoint_id", "") == checkpoint_id:
		return
	if DeathDirector.current != null and DeathDirector.current.is_going_back():
		return
	if is_step_back(str(last.get("checkpoint_id", "")), checkpoint_id):
		return
	last = snapshot(level, checkpoint_id, spawn, level_index)
	SaveData.write(last)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message("MSG_CHECKPOINT")
	reached.emit(checkpoint_id)
	# Listeners (a new objective line) have run: keep what they changed in the save too.
	var book: Notebook = Notebook.current
	if book != null:
		last["notebook"] = book.snapshot()
		SaveData.write(last)
	history.add(last)
	history.write()


## Chapters whose checkpoints lie in one order (chapter 2, the repair, is a hub, so only its start is checked).
const LINEAR_CHAPTERS: Array[int] = [1, 3, 4]


## True when `next` is an earlier point of the same chapter than `current` ("cp3_2" then "cp3_1"):
## a late visit must not send the team back. The first point of a chapter (_0) never replaces a later one.
static func is_step_back(current: String, next: String) -> bool:
	var a: PackedStringArray = current.trim_prefix("cp").split("_")
	var b: PackedStringArray = next.trim_prefix("cp").split("_")
	if a.size() != 2 or b.size() != 2 or not a[0].is_valid_int() or a[0] != b[0]:
		return false
	if not (a[1].is_valid_int() and b[1].is_valid_int()):
		return false
	if int(b[1]) >= int(a[1]):
		return false
	return int(b[1]) == 0 or LINEAR_CHAPTERS.has(int(a[0]))


## Where a save puts the team (the origin if the file has no usable spawn).
static func spawn_of(save: Dictionary) -> Vector3:
	var spawn: Variant = save.get("spawn")
	if spawn is Array and (spawn as Array).size() == 3:
		var parts: Array = spawn as Array
		return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	return Vector3.ZERO


## The puzzle seed a save carries (the current one if the file has none that fits).
static func saved_seed(save: Dictionary) -> int:
	var value: Variant = save.get("seed", SeedService.seed_value)
	return int(value) if value is int or value is float else SeedService.seed_value


## Host only: puts the world and the players back as the snapshot had them. `with_story` is false when the
## caller already restored the chapter flags before the level was built (Main does), so they go out once.
func restore(level: Node, save: Dictionary, with_story: bool = true) -> void:
	if not multiplayer.is_server():
		return
	_apply_seed.rpc(int(save["seed"]))
	play_seconds = float(save["play_time_s"])
	var world: Dictionary = save["world"]
	for path: String in world:
		var node: Node = _inside(level, path)
		if node != null and node.has_method(&"set_state"):
			node.call(&"set_state", world[path])
	if MonsterDirector.current != null and save.get("director") is Dictionary:
		MonsterDirector.current.set_state(save["director"] as Dictionary)
	if Notebook.current != null:
		Notebook.current.restore(save["notebook"])
	if with_story and ChapterDirector.current != null:
		ChapterDirector.current.restore(save["flags"] as Dictionary, int(save["seed"]))
	_place_players(level, save)
	if StressDirector.current != null:
		StressDirector.current.calm_everybody()
	last = save
	if DeathDirector.current != null:
		DeathDirector.current.apply_saved_dead()


func _place_players(level: Node, save: Dictionary) -> void:
	var spawn_array: Array = save["spawn"]
	var spawn: Vector3 = Vector3(spawn_array[0], spawn_array[1], spawn_array[2])
	var players: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		players.append(node as Player)
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	var inventories: Dictionary = save["inventories"]
	for slot: int in players.size():
		var player: Player = players[slot]
		Arrivals.send(player, spawn + Vector3.RIGHT * SPAWN_SPACING * slot)
		var carried: Variant = inventories.get(PlayerRegistry.CHARACTERS[player.character])
		if carried is Dictionary:
			player.inventory.restore_from(level, carried as Dictionary)
	# What a missing character carried is put down at the spawn point.
	var present: Array = players.map(func(p: Player) -> String: return PlayerRegistry.CHARACTERS[p.character])
	for character: String in inventories:
		if not present.has(character):
			_put_down(level, inventories[character] as Dictionary, spawn)


func _put_down(level: Node, carried: Dictionary, spawn: Vector3) -> void:
	var paths: Array = CheckpointService.item_paths(carried)
	for path: Variant in paths:
		var item: WorldItem = _inside(level, str(path)) as WorldItem
		if item != null:
			item.release(spawn + Vector3.UP * 0.5, Vector3.ZERO)


## The item paths a saved inventory lists; anything of the wrong type is ignored.
static func item_paths(carried: Dictionary) -> Array:
	var paths: Array = []
	var slots: Variant = carried.get("slots", [])
	if slots is Array:
		paths.append_array(slots as Array)
	paths.append(carried.get("heavy", ""))
	return paths


## A node of this level by a path from a save file; paths that climb out of it are refused.
static func _inside(level: Node, path: String) -> Node:
	if path == "" or path.begins_with("/") or ".." in path:
		return null
	return level.get_node_or_null(NodePath(path))


@rpc("authority", "call_local", "reliable")
func _apply_seed(seed_value: int) -> void:
	SeedService.seed_value = seed_value
