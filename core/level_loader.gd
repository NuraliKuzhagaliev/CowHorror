class_name LevelLoader
extends Node
## Swaps the level on every peer at the same time (docs/TECH_ARCHITECTURE.md section 5.5).
## Each step waits until every connected peer has reported back.

signal loading_changed(is_loading: bool)
## Host only: every peer has the new level, so players can be spawned.
signal level_ready
## Host only: a peer took too long and should be removed.
signal peer_timed_out(peer_id: int)

## A peer that is still not ready after this long is given up on.
const TIMEOUT_SECONDS: float = 60.0
const COVERED_FRAMES: int = 4

@export var container: Node

var is_loading: bool = false

var _path: String = ""
## Host only: peers that have not finished the current step.
var _waiting: Array[int] = []
var _is_swapping: bool = false
var _time_left: float = 0.0
var _is_preloading: bool = false


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_stop_waiting_for)


## Host only (solo counts as host). Does nothing while a load is already running.
func change_level(path: String) -> void:
	if not multiplayer.is_server() or is_loading:
		return
	_is_swapping = false
	_wait_for_everyone()
	_apply_prepare.rpc(path)


## Puts a level in place on this peer only.
func show_level(scene: PackedScene) -> void:
	var old: Node = container.get_node_or_null(^"Level")
	if old != null:
		container.remove_child(old)
		old.queue_free()
	var level: Node = scene.instantiate()
	level.name = "Level"
	container.add_child(level)
	container.move_child(level, 0)
	PsxMaterial.apply_to(level)


## Drops any load in progress, for example when the connection closes.
func cancel() -> void:
	_waiting.clear()
	_is_preloading = false
	_finish()


func _process(delta: float) -> void:
	if _is_preloading:
		if ResourceLoader.load_threaded_get_status(_path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_is_preloading = false
			_request_preloaded.rpc_id(1)
	if is_loading and multiplayer.is_server():
		_time_left -= delta
		if _time_left <= 0.0:
			for peer_id: int in _waiting.duplicate():
				if peer_id != 1:
					peer_timed_out.emit(peer_id)
					_stop_waiting_for(peer_id)


func _wait_for_everyone() -> void:
	_waiting.assign([1] + Array(multiplayer.get_peers()))
	_time_left = TIMEOUT_SECONDS


@rpc("authority", "call_local", "reliable")
func _apply_prepare(path: String) -> void:
	_path = path
	is_loading = true
	loading_changed.emit(true)
	ResourceLoader.load_threaded_request(path)
	_is_preloading = true


@rpc("any_peer", "call_local", "reliable")
func _request_preloaded() -> void:
	if multiplayer.is_server() and not _is_swapping:
		_stop_waiting_for(_sender())


@rpc("authority", "call_local", "reliable")
func _apply_swap() -> void:
	show_level(ResourceLoader.load_threaded_get(_path) as PackedScene)
	# Let the new level run its _ready() calls and physics once.
	await get_tree().physics_frame
	# And draw its first pictures, the slow ones, while the loading screen is still up.
	for frame: int in COVERED_FRAMES:
		await get_tree().process_frame
	if is_loading:
		_request_ready.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _request_ready() -> void:
	if multiplayer.is_server() and _is_swapping:
		_stop_waiting_for(_sender())


@rpc("authority", "call_local", "reliable")
func _apply_finished() -> void:
	_finish()


## Moves to the next step once nobody is left to wait for.
func _stop_waiting_for(peer_id: int) -> void:
	if not _waiting.has(peer_id):
		return
	_waiting.erase(peer_id)
	if not _waiting.is_empty():
		return
	_wait_for_everyone()
	if not _is_swapping:
		_is_swapping = true
		_apply_swap.rpc()
	else:
		_waiting.clear()
		level_ready.emit()
		_apply_finished.rpc()


func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return 1 if sender == 0 else sender


func _finish() -> void:
	if is_loading:
		is_loading = false
		loading_changed.emit(false)
