class_name LevelLoader
extends Node
## Swaps the level on every peer at the same time (docs/TECH_ARCHITECTURE.md section 5.5).
## Each step waits until every player has reported back.

signal loading_changed(is_loading: bool)
## Host only: every peer has the new level, so players can be spawned.
signal level_ready
## Host only: a peer took too long and should be removed.
signal peer_timed_out(peer_id: int)
## Every peer, only a seamless change: the old level is about to go (false), the new one stands (true).
signal swapping(is_in_place: bool)
## Every peer, only a seamless change: the new level is late, so the picture is to go black now.
signal closing
## Every peer: a level asked for by `preload_level` is read (its path); it is not going to be shown after all ("").
signal read_ahead(path: String)

## A peer that is still not ready after this long is given up on.
const TIMEOUT_SECONDS: float = 60.0
## The last one gets no more than this once all the others are ready (a slow laptop needs its time).
const LAST_ONE_SECONDS: float = 30.0
const COVERED_FRAMES: int = 4
## A seamless change waits so long for the reading before the picture goes black.
const LATE_SECONDS: float = 1.5
const LEVEL_FOLDER: String = "res://levels/"

@export var container: Node

## Host only: (peer id) -> whether this peer plays along; nobody waits for one that does not. Not set: everyone does.
var is_player: Callable

var is_loading: bool = false
## Counts the levels put in place on this peer: a newcomer's level is compared with it (JoinHandshake).
var serial: int = 0

var _path: String = ""
## Host only: peers that have not finished the current step.
var _waiting: Array[int] = []
var _is_swapping: bool = false
var _time_left: float = 0.0
var _is_preloading: bool = false
## Until the picture goes black (a seamless change that is late).
var _closes_in: float = 0.0
## Nobody is to notice this change: no loading screen, the old level is played on until every peer has read the new one.
var _is_seamless: bool = false
## This peer has begun to put the new level in place.
var _is_swapping_here: bool = false
## A level read long before it is needed, and the level itself once it is there (kept, so that it is not read again).
var _ahead_path: String = ""
var _ahead: PackedScene


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_stop_waiting_for)


## Host only (solo counts as host). Does nothing while a load is already running.
func change_level(path: String, seamless: bool = false) -> void:
	if not multiplayer.is_server() or is_loading:
		return
	_is_swapping = false
	_wait_for_everyone()
	_apply_prepare.rpc(path, seamless)


## Host only: every peer begins to read this level now, in the background; it will be asked for soon.
func preload_level(path: String) -> void:
	if multiplayer.is_server() and _ahead_path != path:
		_apply_ahead.rpc(path)


@rpc("authority", "call_local", "reliable")
func _apply_ahead(path: String) -> void:
	if not is_level(path):
		push_warning("Not a level of the game, not loaded: %s" % path.left(200))
		return
	_ahead = null
	_ahead_path = path if ResourceLoader.load_threaded_request(path) == OK else ""


## The host only names a level that is part of the game: a scene from anywhere else (a disk, a network share) can carry a
## script of its own, and that would run on every guest's computer.
static func is_level(path: String) -> bool:
	return path.begins_with(LEVEL_FOLDER) and path.ends_with(".tscn") and not path.contains("..") \
		and not path.contains("\\") and path.simplify_path() == path and not path.trim_prefix(LEVEL_FOLDER).contains(":")


## Puts a level in place on this peer only.
func show_level(scene: PackedScene) -> void:
	var old: Node = container.get_node_or_null(^"Level")
	if old != null:
		container.remove_child(old)
		old.queue_free()
	serial += 1
	HeroLook.enter(scene.resource_path, get_tree())
	var level: Node = scene.instantiate()
	level.name = "Level"
	container.add_child(level)
	container.move_child(level, 0)
	PsxMaterial.apply_to(level)
	LightWarmUp.show_once(container)
	_forget_ahead()


## Drops any load in progress, for example when the connection closes.
func cancel() -> void:
	_waiting.clear()
	_is_preloading = false
	_forget_ahead()
	_finish()


func _forget_ahead() -> void:
	if _ahead_path != "":
		read_ahead.emit("")
	_ahead_path = ""
	_ahead = null


func _process(delta: float) -> void:
	if _ahead_path != "" and _ahead == null:
		match ResourceLoader.load_threaded_get_status(_ahead_path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_ahead = ResourceLoader.load_threaded_get(_ahead_path) as PackedScene
				read_ahead.emit(_ahead_path)
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_forget_ahead()
	if is_loading and _is_seamless and not _is_swapping_here and _closes_in > 0.0:
		_closes_in -= delta
		if _closes_in <= 0.0:
			closing.emit()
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
	_waiting = [1]
	for peer_id: int in multiplayer.get_peers():
		if not is_player.is_valid() or bool(is_player.call(peer_id)):
			_waiting.append(peer_id)
	_time_left = TIMEOUT_SECONDS


@rpc("authority", "call_local", "reliable")
func _apply_prepare(path: String, seamless: bool) -> void:
	if not is_level(path):
		push_warning("Not a level of the game, not loaded: %s" % path.left(200))
		return
	_path = path
	is_loading = true
	_is_seamless = seamless
	_is_swapping_here = false
	_closes_in = LATE_SECONDS if seamless else 0.0
	if not seamless:
		loading_changed.emit(true)
	ResourceLoader.load_threaded_request(path)
	_is_preloading = true


@rpc("any_peer", "call_local", "reliable")
func _request_preloaded() -> void:
	if multiplayer.is_server() and not _is_swapping:
		_stop_waiting_for(_sender())


@rpc("authority", "call_local", "reliable")
func _apply_swap() -> void:
	# This may come in the middle of reading the network. What a guest sent to something in the old level just after it would
	# still find that thing, out of the tree and without `multiplayer`: the exported game does not survive that.
	await get_tree().process_frame
	if not is_loading:
		return
	_is_swapping_here = true
	if _is_seamless:
		swapping.emit(false)
	show_level(ResourceLoader.load_threaded_get(_path) as PackedScene)
	if _is_seamless:
		swapping.emit(true)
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
		if _waiting.size() == 1:
			_time_left = minf(_time_left, LAST_ONE_SECONDS)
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
