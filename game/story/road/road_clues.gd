class_name RoadClues
extends Node
## What is left behind the lone tree: his backpack and the blood of the artist's model, and his camcorder, which a
## player lifts out of the grass with E: from then on it is a real item (`ITEM_NODE`, the key item `camcorder`) with whoever
## took it, and they all watch its last tape. Hidden until the host shows them; the same on every peer.

signal camera_taken(player: Player)

const PATTERN: String = "event_tree_*"
const PROMPT: String = "ROAD_PROMPT_LIFT_CAMERA"
const TAKEN_HINT: String = "ROAD_CAMERA_TAKEN"
## What lies in the grass is believed to lie there (metres).
const NEAR_ITS_PLACE: float = 1.0
const ITEM_NODE: String = "ArmanCamcorderItem"

var shown: bool = false
## Where the camera lies (world).
var camera_at: Vector3 = Vector3.ZERO
## Somebody has lifted it: what lay in the grass is the item now.
var is_lifted: bool = false
## The tape is watched: what the camera has seen is on its reel.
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


## What lies there besides the camera: his backpack and the blood.
func pieces() -> Array[Node3D]:
	return _pieces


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
	use.hand = &"take"
	use.interacted.connect(func(player: Player) -> void:
		if multiplayer.is_server() and shown:
			camera_taken.emit(player))
	_camera.add_child(use)
	add_child(_camera)
	_camera.global_position = camera_at


## Every peer, while the level is built: the camcorder lies at `at`, shown by `prop` until
## somebody lifts it; then the item takes its place.
func place_camera(at: Vector3, prop: Node3D) -> void:
	camera_at = at
	_prop = prop
	_camera.global_position = at
	item = Graybox.item(get_parent(), ITEM_NODE, N1Story.camcorder_data(), at + Vector3.UP * 0.1)
	item.set_dormant(true)


## The camera is watched once: no prompt over it any more.
func put_away() -> void:
	_apply_put_away.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_put_away() -> void:
	_camera.collision_layer = 0


## Host: it comes out of the grass into this player's hand. With no hand free for it it lies there as an item.
func lift(player: Player) -> void:
	_apply_lifted.rpc()
	if is_instance_valid(item):
		player.inventory.pick_up(item)


@rpc("authority", "call_local", "reliable")
func _apply_lifted() -> void:
	if is_lifted:
		return
	is_lifted = true
	_camera.collision_layer = 0
	if not is_instance_valid(item):
		return
	if is_instance_valid(_prop):
		if shown and not camera_free:
			WorldSfx.play_at(self, "grass_pick", camera_at)
		if _prop.global_position.distance_to(camera_at) < NEAR_ITS_PLACE:
			item.global_transform = _prop.global_transform.orthonormalized()
		var filming: ArmanCamcorder = _prop as ArmanCamcorder
		if filming != null and filming.light_on and not camera_free:
			filming.leave_the_light()
		else:
			_prop.visible = false
	item.set_dormant(false)


## It is still filming when it is lifted: its light goes with whoever has it until the tape begins.
func _process(_delta: float) -> void:
	if not is_lifted or not is_instance_valid(_prop) or not _prop.visible:
		return
	if (_prop as ArmanCamcorder).light_on and is_instance_valid(item) and not camera_free:
		_prop.global_transform = item.global_transform.orthonormalized()
	else:
		_prop.visible = false


## Host.
func show_clues() -> void:
	_apply_shown.rpc()


func send_state(peer_id: int) -> void:
	if shown:
		_apply_shown.rpc_id(peer_id)
	if is_lifted:
		_apply_lifted.rpc_id(peer_id)
	if camera_free:
		_apply_camera_free.rpc_id(peer_id)


## Host: the tape is watched.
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
	_apply_lifted()


@rpc("authority", "call_local", "reliable")
func _apply_shown() -> void:
	shown = true
	for piece: Node3D in _pieces:
		piece.visible = true
	_camera.collision_layer = 1
