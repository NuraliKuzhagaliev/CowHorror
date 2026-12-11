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
var play_seconds: float = 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _process(delta: float) -> void:
	if multiplayer.is_server():
		play_seconds += delta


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
		"chapter": CHAPTER,
		"level_index": level_index,
		"checkpoint_id": checkpoint_id,
		"seed": SeedService.seed_value,
		"spawn": [spawn.x, spawn.y, spawn.z],
		"world": world,
		"inventories": inventories,
		"notebook": book.snapshot() if book != null else {},
		"flags": {},
		"play_time_s": int(play_seconds),
	}


## Host only: a player reached a checkpoint. Takes the snapshot and writes it to disk.
func reach(level: Node, checkpoint_id: String, spawn: Vector3, level_index: int) -> void:
	if not multiplayer.is_server() or last.get("checkpoint_id", "") == checkpoint_id:
		return
	last = snapshot(level, checkpoint_id, spawn, level_index)
	SaveData.write(last)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message("MSG_CHECKPOINT")
	reached.emit(checkpoint_id)


## Host only: puts the world and the players back as the snapshot had them.
func restore(level: Node, save: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_apply_seed.rpc(int(save["seed"]))
	play_seconds = float(save["play_time_s"])
	var world: Dictionary = save["world"]
	for path: String in world:
		var node: Node = _inside(level, path)
		if node != null and node.has_method(&"set_state"):
			node.call(&"set_state", world[path])
	if Notebook.current != null:
		Notebook.current.restore(save["notebook"])
	_place_players(level, save)
	last = save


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
		player.respawn.rpc_id(player.get_multiplayer_authority(), spawn + Vector3.RIGHT * SPAWN_SPACING * slot)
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
