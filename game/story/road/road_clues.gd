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
	_lamp.visible = shown and playing
	for piece: Node3D in _pieces:
		piece.visible = shown and not playing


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
