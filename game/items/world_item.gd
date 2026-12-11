class_name WorldItem
extends RigidBody3D
## An item that lies in the world, is carried, or is used up. The host decides and simulates;
## everyone else shows what the host says (docs/TECH_ARCHITECTURE.md section 8).

## Host only: it landed or smashed. NoiseSystem will use it (Stage 4, task 5).
signal made_noise(radius: float)

enum State { IN_WORLD, HELD, CONSUMED }

const GROUP: StringName = &"items"
## Items have their own physics layer, so players walk through them.
const LAYER: int = 1 << 2
const MASK: int = 1 | LAYER
## Landing faster than this is heard; faster than BREAK_SPEED breaks what can break.
## A bottle put down from the hands lands at about 5 m/s, a thrown one at 7 or more.
const HEARD_SPEED: float = 2.5
const BREAK_SPEED: float = 6.0
## How far an item that is only put down is heard.
const LANDING_RADIUS: float = 6.0
const SEND_EVERY_TICKS: int = 3
## Where a carried item sits, seen from the carrier's head.
const HAND_OFFSET: Vector3 = Vector3(0.24, -0.26, -0.5)
const HEAVY_OFFSET: Vector3 = Vector3(0.0, -0.55, -0.55)

@export var data: ItemData

var state: State = State.IN_WORLD
## The peer id of the carrier, or 0.
var holder_id: int = 0

var _speed_before_hit: float = 0.0
var _ticks: int = 0
var _was_moving: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = LAYER
	collision_mask = MASK
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	freeze = not multiplayer.is_server()
	_build_look()
	body_entered.connect(_on_body_entered)
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)


## The carrier's inventory must not keep an item that left with its level.
func _exit_tree() -> void:
	var carrier: Player = _holder()
	if carrier != null:
		carrier.inventory.forget(self)


func _process(_delta: float) -> void:
	if state != State.HELD:
		return
	var carrier: Player = _holder()
	if carrier == null:
		return
	visible = carrier.inventory.model.held() == String(get_path())
	var offset: Vector3 = HEAVY_OFFSET if data.is_heavy else HAND_OFFSET
	global_transform = (
		carrier.view_transform().translated_local(offset)
		* Transform3D(Basis(Vector3.UP, deg_to_rad(data.held_yaw_degrees)), Vector3.ZERO)
	)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or state != State.IN_WORLD:
		return
	_speed_before_hit = linear_velocity.length()
	_ticks += 1
	var moving: bool = not sleeping and linear_velocity.length_squared() > 0.0025
	if moving and _ticks % SEND_EVERY_TICKS == 0:
		_apply_motion.rpc(global_transform)
	elif _was_moving and not moving:
		_apply_rest.rpc(global_transform)
	_was_moving = moving


## Host only: into somebody's hands or pockets.
func take(player: Player) -> void:
	_apply_held.rpc(player.get_multiplayer_authority())


## Host only: back into the world, moving.
func release(at: Vector3, velocity: Vector3) -> void:
	_apply_released.rpc(at, velocity)


func _on_interacted(player: Player) -> void:
	if state == State.IN_WORLD:
		player.inventory.pick_up(self)


@rpc("authority", "call_local", "reliable")
func _apply_held(peer_id: int) -> void:
	state = State.HELD
	holder_id = peer_id
	freeze = true
	collision_layer = 0
	collision_mask = 0
	var carrier: Player = _holder()
	if carrier != null:
		carrier.inventory.remember(self)


@rpc("authority", "call_local", "reliable")
func _apply_released(at: Vector3, velocity: Vector3) -> void:
	var carrier: Player = _holder()
	if carrier != null:
		carrier.inventory.forget(self)
	state = State.IN_WORLD
	holder_id = 0
	visible = true
	collision_layer = LAYER
	collision_mask = MASK
	global_transform = Transform3D(Basis.IDENTITY, at)
	freeze = not multiplayer.is_server()
	linear_velocity = velocity
	angular_velocity = Vector3.ZERO
	sleeping = false
	_speed_before_hit = velocity.length()


@rpc("authority", "call_local", "reliable")
func _apply_consumed() -> void:
	var carrier: Player = _holder()
	if carrier != null:
		carrier.inventory.forget(self)
	state = State.CONSUMED
	holder_id = 0
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_motion(where: Transform3D) -> void:
	if state == State.IN_WORLD:
		global_transform = where


@rpc("authority", "call_remote", "reliable")
func _apply_rest(where: Transform3D) -> void:
	if state == State.IN_WORLD:
		global_transform = where


func _on_body_entered(_body: Node) -> void:
	if not multiplayer.is_server() or state != State.IN_WORLD or _speed_before_hit < HEARD_SPEED:
		return
	var is_hard: bool = _speed_before_hit >= BREAK_SPEED
	_speed_before_hit = 0.0
	made_noise.emit(data.noise_radius if is_hard else LANDING_RADIUS)
	if is_hard and data.breaks:
		# Not now: the physics step that reported the hit is still running.
		_apply_consumed.rpc.call_deferred()


## Brings a newly connected peer up to date.
func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	match state:
		State.IN_WORLD:
			_apply_rest.rpc_id(peer_id, global_transform)
		State.HELD:
			_apply_held.rpc_id(peer_id, holder_id)
		State.CONSUMED:
			_apply_consumed.rpc_id(peer_id)


func _holder() -> Player:
	if holder_id == 0 or not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == holder_id:
			return node as Player
	return null


func _build_look() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = data.size
	(get_node(^"Shape") as CollisionShape3D).shape = box
	var look: Node3D = data.model.instantiate() as Node3D
	# The model rests on the bottom of the box.
	look.position.y = (data.model_height - data.size.y) / 2.0
	add_child(look)
