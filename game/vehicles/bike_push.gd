class_name BikePush
extends Node
## Walking a bicycle: a player takes it by the handlebar with both hands and it rolls beside them, on their left or
## right, whichever side it was taken from. No running, jumping or crouching meanwhile. The host decides who holds
## it; every peer then places the bike from that player's body, so nothing else is replicated. The holder's body
## gets a second collision box where the bike is, so a gap the two do not fit through stops them both.

const NODE_NAME: String = "Push"
## Where the bike stands from its holder (metres): to the side, and along (positive is behind). The bars are 0.31 ahead of
## the bike's middle, so they are held in front of the body and not beside the hips.
const SIDE: float = 0.31
const ALONG: float = -0.04
## The bars of a walked bike turn no further than this (radians): both hands are on them.
const STEER: float = 0.15
## The top of the bike leans this much towards the person holding it (radians).
const LEAN: float = deg_to_rad(5.0)
## Walking pace with a bike, as a share of the normal walk.
const PACE: float = 0.8
const TAKE_REACH: float = 2.2
## The holder's extra collision box for the wheels and frame; its bottom clears a kerb.
const BOX_SIZE: Vector3 = Vector3(0.2, 0.75, 1.55)
const BOX_HEIGHT: float = 0.8
## The walker's own view moves this far forward (less than the body's radius).
const EYE_FORWARD: float = 0.2
## And one for the handlebar, the widest part, so it does not go into walls (metres; z from the bike's middle).
const BAR_SIZE: Vector3 = Vector3(0.54, 0.14, 0.16)
const BAR_HEIGHT: float = 0.96
const BAR_ALONG: float = -0.47
const BAR_SHAPE_NAME: String = "PushedBikeBar"
const ACTION: StringName = &"push_bike"
const SHAPE_NAME: String = "PushedBike"

var bike: Vehicle
## Peer id of who walks it, 0 when nobody does.
var pusher: int = 0
## +1: the bike is on the holder's right; -1: on the left.
var side: int = 1

var _last_at: Vector3 = Vector3.ZERO


func _ready() -> void:
	bike = get_parent() as Vehicle
	process_physics_priority = 5
	multiplayer.peer_connected.connect(_send_state)
	multiplayer.peer_disconnected.connect(_on_peer_left)


## The bike this peer's player walks, or null.
static func of_peer(peer: int, tree: SceneTree) -> BikePush:
	for node: Node in tree.get_nodes_in_group(&"vehicles"):
		var push: BikePush = node.get_node_or_null(NODE_NAME) as BikePush
		if push != null and push.pusher == peer:
			return push
	return null


## A broken bike within reach of this player (it cannot be walked any more), or null.
static func nearest_broken(player: Player) -> Vehicle:
	for node: Node in player.get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike.kind == Vehicle.Kind.BIKE and bike.is_wrecked \
				and player.global_position.distance_to(bike.global_position) < TAKE_REACH:
			return bike
	return null


## The nearest bike nobody uses that this player can take, or null.
static func nearest_free(player: Player) -> BikePush:
	var best: BikePush = null
	var best_distance: float = TAKE_REACH
	for node: Node in player.get_tree().get_nodes_in_group(&"vehicles"):
		var push: BikePush = node.get_node_or_null(NODE_NAME) as BikePush
		if push == null or not push.is_free():
			continue
		var distance: float = player.global_position.distance_to(push.bike.global_position)
		if distance < best_distance:
			best = push
			best_distance = distance
	return best


func is_free() -> bool:
	return pusher == 0 and not bike.is_wrecked and bike.occupants.count(0) == bike.occupants.size()


func _unhandled_input(event: InputEvent) -> void:
	if pusher != 0 and pusher == multiplayer.get_unique_id() and event.is_action_pressed(ACTION):
		get_viewport().set_input_as_handled()
		_request_release.rpc_id(1)
	elif pusher != 0 and pusher == multiplayer.get_unique_id() and event.is_action_pressed(&"bike_bell"):
		var holder: Player = _player_of(pusher)
		if holder != null and not holder.flashlight.needs_shaking():
			bike.ring(holder)


## Host: `player` takes the bike, on the side they are not standing on.
func take(player: Player) -> bool:
	if not multiplayer.is_server() or not is_free() or bike.is_put_away or player.is_dead or player.vehicle != null:
		return false
	if player.global_position.distance_to(bike.global_position) > TAKE_REACH + 1.0:
		return false
	var peer: int = player.get_multiplayer_authority()
	if of_peer(peer, get_tree()) != null:
		return false
	var beside: int = 1 if bike.to_local(player.global_position).x < 0.0 else -1
	_apply.rpc(peer, beside, bike.global_transform)
	return true


## Host: the bike is let go where it is, standing upright.
func release() -> void:
	if not multiplayer.is_server() or pusher == 0:
		return
	var upright: Transform3D = Transform3D(Basis(Vector3.UP, bike.global_rotation.y), bike.global_position)
	_apply.rpc(0, side, upright)


@rpc("any_peer", "call_local", "reliable")
func _request_release() -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == pusher:
		release()


@rpc("any_peer", "call_local", "reliable")
func request_take() -> void:
	if not multiplayer.is_server():
		return
	var player: Player = _player_of(multiplayer.get_remote_sender_id())
	if player != null:
		take(player)


@rpc("authority", "call_local", "reliable")
func _apply(peer: int, beside: int, pose: Transform3D) -> void:
	var old: Player = _player_of(pusher)
	if old != null:
		_drop_box(old)
	pusher = peer
	side = beside
	bike.speed = 0.0
	bike.velocity = Vector3.ZERO
	if bike.limb != null:
		bike.limb.steer_limit = STEER if peer != 0 else LimbAnimator.MAX_STEER
	bike.collision_layer = 0 if peer != 0 else 1
	var holder: Player = _player_of(peer)
	if holder == null:
		bike.global_transform = pose
		bike.reset_physics_interpolation()
		return
	if holder.is_multiplayer_authority():
		_add_box(holder)
		holder.show_message("MSG_BIKE_TAKEN")
	place(holder)
	_last_at = bike.global_position
	bike.reset_physics_interpolation()


## Puts the bike beside its holder. Also called just before the holder's hands are posed, so they never lag.
func place(player: Player) -> void:
	var turn: Basis = Basis(Vector3.UP, player.global_rotation.y)
	var at: Vector3 = player.global_position + turn * Vector3(side * SIDE, 0.0, ALONG)
	bike.global_transform = Transform3D(turn * Basis(Vector3.BACK, side * LEAN), at)


func _physics_process(delta: float) -> void:
	if pusher == 0 or delta <= 0.0:
		return
	var player: Player = _player_of(pusher)
	if player == null or player.is_dead or player.vehicle != null:
		release()
		return
	place(player)
	# The speed drives the wheels and the rolling sound.
	var moved: Vector3 = bike.global_position - _last_at
	_last_at = bike.global_position
	bike.speed = minf(Vector2(moved.x, moved.z).length() / delta, bike.max_speed)


func _player_of(peer: int) -> Player:
	if peer == 0 or not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null


func _add_box(player: Player) -> void:
	_add_shape(player, SHAPE_NAME, BOX_SIZE, Vector3(side * SIDE, BOX_HEIGHT, ALONG))
	_add_shape(player, BAR_SHAPE_NAME, BAR_SIZE, Vector3(side * SIDE, BAR_HEIGHT, ALONG + BAR_ALONG))


func _add_shape(player: Player, shape_name: String, size: Vector3, at: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = shape_name
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	player.add_child(shape)


func _drop_box(player: Player) -> void:
	for shape_name: String in [SHAPE_NAME, BAR_SHAPE_NAME]:
		var shape: Node = player.get_node_or_null(shape_name)
		if shape != null:
			player.remove_child(shape)
			shape.queue_free()


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and pusher != 0:
		_apply.rpc_id(peer_id, pusher, side, bike.global_transform)


func _on_peer_left(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id == pusher:
		release()


func _exit_tree() -> void:
	var holder: Player = _player_of(pusher)
	if holder != null and is_instance_valid(holder):
		_drop_box(holder)
