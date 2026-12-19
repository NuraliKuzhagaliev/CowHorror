class_name RoadClues
extends Node
## What is left behind the lone tree: the clothes and the drag trail of the artist's model, and the camera, which a
## player can watch with E. Hidden until the host shows them; the same on every peer.

signal camera_taken(player: Player)

const PATTERN: String = "event_tree_*"
const PROMPT: String = "PROMPT_WATCH_TAPE"

var shown: bool = false
## Where the camera lies (world).
var camera_at: Vector3 = Vector3.ZERO

var _pieces: Array[Node3D] = []
var _camera: StaticBody3D
## The camcorder's own lamp, lit while its recording is on screen.
var _lamp: OmniLight3D
var _was_playing: bool = false
var _seen_before: Dictionary[int, bool] = {}


## `root` holds the model with the `event_tree_*` pieces; `camera_world` is where the camera lies.
static func create(level: Node3D, root: Node3D, camera_world: Vector3) -> RoadClues:
	var made: RoadClues = RoadClues.new()
	made.name = "Clues"
	made.camera_at = camera_world
	for node: Node in root.find_children(PATTERN, "", true, false):
		made._pieces.append(node as Node3D)
	level.add_child(made)
	return made


func _ready() -> void:
	_camera = StaticBody3D.new()
	_camera.name = "CameraZone"
	_camera.collision_layer = 0
	_camera.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.6, 0.5, 0.6)
	shape.shape = box
	_camera.add_child(shape)
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.prompt_key = PROMPT
	use.interacted.connect(func(player: Player) -> void:
		if multiplayer.is_server() and shown:
			camera_taken.emit(player))
	_camera.add_child(use)
	add_child(_camera)
	_camera.global_position = camera_at
	_lamp = OmniLight3D.new()
	_lamp.name = "CamcorderLamp"
	_lamp.omni_range = 16.0
	_lamp.light_color = Color(0.75, 0.82, 0.95)
	_lamp.light_energy = 1.6
	_lamp.visible = false
	add_child(_lamp)
	_lamp.global_position = camera_at + Vector3(0.0, 2.2, 1.5)


## The recording is from before: nothing of what was left is in it, and it has its own light.
func _process(_delta: float) -> void:
	var playing: bool = CutscenePlayer.is_any_running()
	if playing != _was_playing:
		_was_playing = playing
		_hide_players(playing)
	_lamp.visible = shown and playing
	for piece: Node3D in _pieces:
		piece.visible = shown and not playing


## Nobody of the team is in the recording.
func _hide_players(hide: bool) -> void:
	if hide and not shown:
		return
	# The dead too: whoever dies meanwhile must be seen again when they are back.
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		var id: int = player.get_instance_id()
		if hide:
			_seen_before[id] = player.visible
			player.visible = false
		elif _seen_before.has(id):
			player.visible = _seen_before[id]
	if not hide:
		_seen_before.clear()


## The level may go away in the middle of a recording; the players stay.
func _exit_tree() -> void:
	_hide_players(false)


## The camera is watched once: no prompt over it any more.
func put_away() -> void:
	_apply_put_away.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_put_away() -> void:
	_camera.collision_layer = 0


## A piece of the model that the story no longer uses (it is never shown).
func leave_out(piece_name: String) -> void:
	for piece: Node3D in _pieces.duplicate():
		if String(piece.name).begins_with(piece_name):
			piece.visible = false
			_pieces.erase(piece)


## Host.
func show_clues() -> void:
	_apply_shown.rpc()


func send_state(peer_id: int) -> void:
	if shown:
		_apply_shown.rpc_id(peer_id)


@rpc("authority", "call_local", "reliable")
func _apply_shown() -> void:
	shown = true
	for piece: Node3D in _pieces:
		piece.visible = true
	_camera.collision_layer = 1
