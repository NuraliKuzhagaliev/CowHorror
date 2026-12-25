class_name FlashlightSpares
extends Node3D
## Flashlights die and nobody leaves batteries about, but in a likely place lies another flashlight (the script of
## 2026-12-22). A level gives the places; every peer builds the same flashlights there, shut away, and the host lets
## them out one by one, only where nobody can see it happen:
##   var spares: FlashlightSpares = FlashlightSpares.create(level, places)   # in _ready(), on every peer
##   spares.first()                # host: the first one, at once (nobody bought a flashlight)
##   spares.battery_dead(where)    # host: the nearest hidden one; Flashlight calls it by itself when one burns out
## A flashlight that was let out is an ordinary item: E takes it, the checkpoint keeps it.

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const NODE_NAME: String = "FlashlightSpares"
## Nobody may stand nearer than this to a flashlight that appears.
const UNSEEN_DISTANCE: float = 9.0
## One that already lies this near is enough: no second one appears.
const NEAR_ENOUGH: float = 40.0
const RETRY_EVERY: float = 1.0

static var current: FlashlightSpares

var items: Array[WorldItem] = []
## Every peer: which of them have been let out.
var shown: Dictionary[int, bool] = {}

## Host: where a flashlight died with no place free of eyes; tried again every second.
var _waiting: Array[Vector3] = []
var _retry_left: float = RETRY_EVERY


## The spares of a level at these places (in the level's own space; the first is the one of first()).
static func create(level: Node, places: Array[Vector3]) -> FlashlightSpares:
	var spares: FlashlightSpares = FlashlightSpares.new()
	spares.name = NODE_NAME
	for index: int in places.size():
		var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
		item.name = "Spare%d" % index
		item.data = ItemCatalog.data(ItemCatalog.FLASHLIGHTS[index % ItemCatalog.FLASHLIGHTS.size()])
		item.position = places[index]
		spares.items.append(item)
		spares.add_child(item)
	level.add_child(spares)
	return spares


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	add_to_group(&"stateful")
	_follow(shown)
	multiplayer.peer_connected.connect(_send_shown)


func _process(delta: float) -> void:
	if _waiting.is_empty() or not multiplayer.is_server():
		return
	_retry_left -= delta
	if _retry_left <= 0.0:
		_retry_left = RETRY_EVERY
		battery_dead(_waiting.pop_front())


## Host only: lets the first one out, whoever is looking. Null when there is none or it is out already.
func first() -> WorldItem:
	return _show(0) if not items.is_empty() and not shown.has(0) else null


## Host only: a flashlight died here. Returns the flashlight to find: one that lies near already, or the nearest hidden
## one no player is close to. Null when there are none left, or every place is watched now (it is tried again).
func battery_dead(from: Vector3) -> WorldItem:
	var best: int = -1
	var nearest: float = INF
	var watched: bool = false
	for index: int in items.size():
		if not is_instance_valid(items[index]):
			continue
		var distance: float = items[index].global_position.distance_to(from)
		if shown.has(index):
			if items[index].state == WorldItem.State.IN_WORLD and items[index].charge > 0.0 and distance < NEAR_ENOUGH:
				return items[index]
		elif _is_near_a_player(items[index].global_position):
			watched = true
		elif distance < nearest:
			nearest = distance
			best = index
	if best >= 0:
		return _show(best)
	if watched:
		_waiting.append(from)
	return null


func _is_near_a_player(place: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead and player.multiplayer == multiplayer and player.global_position.distance_to(place) < UNSEEN_DISTANCE:
			return true
	return false


func _show(index: int) -> WorldItem:
	if not multiplayer.is_server():
		return null
	var out: Array = shown.keys()
	out.append(index)
	_apply_shown.rpc(PackedInt32Array(out))
	return items[index]


@rpc("authority", "call_local", "reliable")
func _apply_shown(out: PackedInt32Array) -> void:
	var now: Dictionary[int, bool] = {}
	for index: int in out:
		if index >= 0 and index < items.size():
			now[index] = true
	_follow(now)


func _follow(now: Dictionary[int, bool]) -> void:
	shown = now
	for index: int in items.size():
		if is_instance_valid(items[index]):
			items[index].set_dormant(not shown.has(index))


func _send_shown(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_shown.rpc_id(peer_id, PackedInt32Array(shown.keys()))


func get_state() -> Dictionary:
	return {"shown": shown.keys(), "waiting": _waiting.map(func(at: Vector3) -> Array: return [at.x, at.y, at.z])}


## Host only (a checkpoint).
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_waiting.clear()
	var owed: Variant = state.get("waiting")
	for at: Variant in (owed as Array if owed is Array else []):
		if at is Array and (at as Array).size() == 3:
			_waiting.append(Vector3(float(at[0]), float(at[1]), float(at[2])))
	var out: PackedInt32Array = PackedInt32Array()
	var saved: Variant = state.get("shown")
	for index: Variant in (saved as Array if saved is Array else []):
		if index is int or index is float:
			out.append(int(index))
	_apply_shown.rpc(out)
