class_name RoadClues
extends Node
## What is left behind the lone tree: his backpack and the blood of the artist's model, and his camcorder, which a
## player can watch with E. When the tape has been watched the camcorder is a real item, for good with whoever takes it
## (`ITEM_NODE`, the key item `camcorder`). Hidden until the host shows them; the same on every peer.

signal camera_taken(player: Player)

const PATTERN: String = "event_tree_*"
const PROMPT: String = "PROMPT_WATCH_TAPE"
const TAKEN_HINT: String = "ROAD_CAMERA_TAKEN"
## The camcorder lies in the grass when it is so near to where it was to lie; farther off it is still in his hand.
const LIES_WITHIN: float = 8.0
const ITEM_NODE: String = "ArmanCamcorderItem"

var shown: bool = false
## Where the camera lies (world).
var camera_at: Vector3 = Vector3.ZERO
## The tape is watched: the camcorder is an item in the world (or in somebody's bag).
var camera_free: bool = false
## The camcorder as an item: shut away (dormant) until the tape is watched.
var item: WorldItem

var _told: bool = false

var _pieces: Array[Node3D] = []
var _camera: StaticBody3D
## What lies in the grass until then.
var _prop: Node3D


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


## Every peer, while the level is built: the camcorder lies at `at`, shown by `prop` until
## the tape is watched; then the item takes its place.
func place_camera(at: Vector3, prop: Node3D) -> void:
	camera_at = at
	_prop = prop
	_camera.global_position = at
	item = Graybox.item(get_parent(), ITEM_NODE, N1Story.camcorder_data(), at + Vector3.UP * 0.1)
	item.set_dormant(true)


## Every peer, while it can be looked at: one uses the camcorder where one sees it lie. Where it would lie was asked from
## the ground while the level was still being built, which on a busy machine may answer wrongly.
func _physics_process(_delta: float) -> void:
	if _camera.collision_layer != 0 and _lies_there():
		camera_at = _prop.global_position
		_camera.global_position = camera_at


func _lies_there() -> bool:
	return is_instance_valid(_prop) and _prop.global_position.distance_to(camera_at) < LIES_WITHIN


## The camera is watched once: no prompt over it any more.
func put_away() -> void:
	_apply_put_away.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_put_away() -> void:
	_camera.collision_layer = 0


## Host.
func show_clues() -> void:
	_apply_shown.rpc()


func send_state(peer_id: int) -> void:
	if shown:
		_apply_shown.rpc_id(peer_id)
	if camera_free:
		_apply_camera_free.rpc_id(peer_id)


## Host: the tape is watched; the camcorder can be taken along now.
func free_camera() -> void:
	_apply_camera_free.rpc()


## Host, now and then after `free_camera`: whoever has taken it hears once where it is and what it shows.
func tell_the_taker() -> void:
	if _told or not camera_free or not is_instance_valid(item):
		return
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == item.holder_id:
			_told = true
			player.show_message(TAKEN_HINT)


@rpc("authority", "call_local", "reliable")
func _apply_camera_free() -> void:
	if camera_free:
		return
	camera_free = true
	var footage: ArmanFootage = ArmanFootage.of(get_parent())
	if footage != null:
		footage.keep_on_reel()
	_camera.collision_layer = 0
	if _prop != null and is_instance_valid(_prop):
		_prop.visible = false
	if item != null and is_instance_valid(item):
		if _lies_there():
			item.global_position = _prop.global_position + Vector3.UP * 0.1
			item.home = item.global_position
		item.set_dormant(false)


@rpc("authority", "call_local", "reliable")
func _apply_shown() -> void:
	shown = true
	for piece: Node3D in _pieces:
		piece.visible = true
	_camera.collision_layer = 1
