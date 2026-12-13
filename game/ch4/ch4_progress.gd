class_name Ch4Progress
extends Node
## What has happened in chapter 4 (docs/chapters/ch4_mechanics.md sections 1 and 7): a set of yes/no
## facts the host sets and every peer shows. Scenes, lights, monsters and the objective follow the
## facts, so a checkpoint only has to store them. In the group "stateful".

signal flag_changed(flag: StringName, value: bool)
## Host: a checkpoint was put back; scenes and monsters set themselves to the restored facts.
signal restored

const FLAGS: Array[StringName] = [
	&"fuse_a", &"fuse_b", &"hatch", &"inside", &"reveal", &"escaped", &"gen", &"power", &"keys", &"badge", &"done",
]

## True while a checkpoint is being put back (host): events must not play, only their results.
var is_restoring: bool = false
## Seconds of chapter 4 played (saved, so Zorka's "enters the barn after 3 minutes" survives a reload).
var elapsed: float = 0.0

var _flags: Dictionary[StringName, bool] = {}
## Items whose taking sets a flag: [item, flag].
var _watched: Array[Array] = []
var _last_objective: String = ""


func _ready() -> void:
	add_to_group(&"stateful")
	for flag: StringName in FLAGS:
		_flags[flag] = false
	multiplayer.peer_connected.connect(_send_state)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	elapsed += delta
	for pair: Array in _watched:
		var item: WorldItem = pair[0] as WorldItem
		if is_instance_valid(item) and item.state == WorldItem.State.HELD and not has(pair[1]):
			set_flag(pair[1])


func has(flag: StringName) -> bool:
	return _flags.get(flag, false)


## Host only: the flag is set when this item is first taken (or used).
func watch(item: WorldItem, flag: StringName) -> void:
	_watched.append([item, flag])


## Host only.
func set_flag(flag: StringName, value: bool = true) -> void:
	if not multiplayer.is_server() or not FLAGS.has(flag) or has(flag) == value:
		return
	_apply_flag.rpc(flag, value)
	_update_objective()


@rpc("authority", "call_local", "reliable")
func _apply_flag(flag: StringName, value: bool) -> void:
	_flags[flag] = value
	flag_changed.emit(flag, value)


## The objective for this set of facts: the first line that is not done yet.
static func objective_for(facts: Dictionary) -> String:
	if facts.get(&"keys", false) and facts.get(&"badge", false):
		return "C4_OBJ_YARD"
	if facts.get(&"power", false):
		return "C4_OBJ_KEYS"
	if facts.get(&"gen", false):
		return "C4_OBJ_FUSEBOX"
	if facts.get(&"escaped", false):
		return "C4_OBJ_GEN"
	if facts.get(&"reveal", false):
		return "C4_OBJ_ESCAPE"
	if facts.get(&"hatch", false):
		return "C4_OBJ_KEY" if facts.get(&"inside", false) else "C4_OBJ_HOUSE"
	if facts.get(&"fuse_a", false) and facts.get(&"fuse_b", false):
		return "C4_OBJ_HATCH"
	return "C4_OBJ_FUSES"


func _update_objective() -> void:
	var key: String = objective_for(_flags)
	if key != _last_objective and Notebook.current != null:
		_last_objective = key
		Notebook.current.set_objective(key)


func get_state() -> Dictionary:
	var saved: Dictionary = {}
	for flag: StringName in FLAGS:
		saved[String(flag)] = has(flag)
	return {"flags": saved, "elapsed": elapsed}


## Host only: every fact is set as the snapshot had it, also the ones that did not change.
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("flags", {})
	var clock: Variant = state.get("elapsed", 0.0)
	elapsed = float(clock) if clock is float or clock is int else 0.0
	is_restoring = true
	for flag: StringName in FLAGS:
		var on: bool = saved is Dictionary and str((saved as Dictionary).get(String(flag), false)) == "true"
		_apply_flag.rpc(flag, on)
	is_restoring = false
	_last_objective = ""
	_update_objective()
	restored.emit()


func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	for flag: StringName in FLAGS:
		if has(flag):
			_apply_flag.rpc_id(peer_id, flag, true)
