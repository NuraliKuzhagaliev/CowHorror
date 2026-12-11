class_name CodeLock
extends StaticBody3D
## A lock with a 3-4 digit code that comes from the seed. The code never leaves the host:
## players type a guess and the host answers yes or no. A solved lock opens its door.

signal solved_changed(is_solved: bool)

const MAX_DISTANCE: float = 3.5
const MAX_WRONG: int = 5
const LOCKOUT_SECONDS: float = 10.0
const UI_SCENE: PackedScene = preload("res://game/puzzles/code_lock_ui.tscn")

@export var puzzle_id: StringName = &"lock"
@export_range(3, 4) var digits: int = 4
@export var door: Door
## Three notebook texts, from a nudge to the plain answer (HintDirector).
@export var hint_keys: PackedStringArray = []

var is_solved: bool = false

var _wrong: int = 0
var _door_was_locked: bool = false
var _locked_until: float = 0.0
var _ui: CodeLockUi


func _ready() -> void:
	add_to_group(&"puzzles")
	add_to_group(&"stateful")
	_door_was_locked = door != null and door.is_locked
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


## Host only.
func expected_code() -> String:
	return SeedService.code_for(puzzle_id, digits)


func _on_interacted(player: Player) -> void:
	if is_solved:
		return
	if player.is_multiplayer_authority():
		_open_ui(player)
	else:
		_open_for.rpc_id(player.get_multiplayer_authority())


@rpc("authority", "call_remote", "reliable")
func _open_for() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			_open_ui(node as Player)


func _open_ui(player: Player) -> void:
	if _ui != null:
		return
	_ui = UI_SCENE.instantiate() as CodeLockUi
	_ui.setup(self, player)
	get_tree().root.add_child(_ui)
	_ui.tree_exited.connect(func() -> void: _ui = null)


## The typed guess goes to the host, which alone knows the code.
func submit(code: String) -> void:
	_check.rpc_id(1, code)


@rpc("any_peer", "call_local", "reliable")
func _check(code: String) -> void:
	if not multiplayer.is_server() or is_solved:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var player: Player = _player_of(sender)
	if player == null or player.global_position.distance_to(global_position) > MAX_DISTANCE:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _locked_until:
		_answer.rpc_id(sender, &"locked")
		return
	if code == expected_code():
		_apply_solved.rpc()
		return
	_wrong += 1
	if _wrong >= MAX_WRONG:
		_wrong = 0
		_locked_until = now + LOCKOUT_SECONDS
	_answer.rpc_id(sender, &"wrong")


@rpc("authority", "call_local", "reliable")
func _answer(result: StringName) -> void:
	if _ui != null:
		_ui.show_result(result)


@rpc("authority", "call_local", "reliable")
func _apply_solved() -> void:
	is_solved = true
	if door != null:
		door.is_locked = false
	_update_prompt()
	solved_changed.emit(true)
	if _ui != null:
		_ui.show_result(&"solved")


func get_state() -> Dictionary:
	return {"solved": is_solved}


func set_state(state: Dictionary) -> void:
	_wrong = 0
	if str(state.get("solved", false)) == "true":
		_apply_solved.rpc()
	else:
		_apply_unsolved.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_unsolved() -> void:
	is_solved = false
	if door != null:
		door.is_locked = _door_was_locked
	_update_prompt()
	solved_changed.emit(false)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and is_solved:
		_apply_solved.rpc_id(peer_id)


func _update_prompt() -> void:
	(get_node(^"Interactable") as Interactable).prompt_key = "" if is_solved else "PROMPT_ENTER_CODE"


func _player_of(peer_id: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer_id:
			return node as Player
	return null
