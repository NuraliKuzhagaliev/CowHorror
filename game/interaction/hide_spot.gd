class_name HideSpot
extends StaticBody3D
## A locker, a bed to crawl under or a pile of hay. E goes in, E comes out.
## The node faces out of the spot: its -Z is the way the player looks.
## The look is the placeholder boxes made from `size`; real models come in Stage 10.

const MAX_DISTANCE: float = 3.5
const WALL: float = 0.05
const EXIT_DISTANCE: float = 0.9

## What the spot is, for the per-monster rules (`HidingRules`, docs/GDD.md section 9.7).
enum Kind { OTHER, LOCKER, UNDER_BED, DESK, HAY, TALL_GRASS }
## How whoever hides here holds still: on their feet, huddled with the knees to the chin, or flat on the ground.
enum Pose { STAND, HUDDLE, LIE }
const EYES: Dictionary[Pose, float] = {Pose.STAND: 1.55, Pose.HUDDLE: 0.74, Pose.LIE: 0.34}
## The eyes stay this far under the top of a place.
const EYES_UNDER: float = 0.14
## Lying, the head is where the eyes are and the body goes back into the place by this much.
const LIES_BACK: float = 0.72
## Lying across, the arms stretched out ahead stay inside with the body this far back.
const ACROSS_BACK: float = 0.42
## Under so little room somebody huddled bends down lower, all the way at the second height.
const BENDS_UNDER: Vector2 = Vector2(0.9, 0.7)

@export var kind: Kind = Kind.OTHER
## Inside size in metres (width, height, depth).
@export var size: Vector3 = Vector3(0.9, 1.9, 0.9)
@export var capacity: int = 1
## Height of the eyes inside: low for a bed.
@export var eye_height: float = 1.55
@export var pose: Pose = Pose.STAND
## Which way the body lies against the way it looks out (radians), and how far back from the middle of the place.
@export var body_turn: float = 0.0
@export var body_back: float = 0.0
## Where exactly one sits, from the middle of the place (its own space): nearer to what covers them. The way in and out stays.
@export var seat: Vector3 = Vector3.ZERO
## Where one stands who comes out (its own space, on the floor), for a place whose way out is not straight ahead. Whoever
## listens at the place comes here too. Zero: straight ahead.
@export var way_out: Vector3 = Vector3.ZERO
## The place is part of the map already: nothing is drawn for it.
@export var bare: bool = false
@export var colour: Color = Color(0.25, 0.2, 0.15)

## Host and everyone: peer ids in the spot, in the order they entered.
var occupants: Array[int] = []


## Everything that goes with one way of hiding here. `room` is the height there is.
func hide_as(how: Pose, turn: float = 0.0) -> void:
	pose = how
	eye_height = minf(EYES[how], size.y - EYES_UNDER)
	body_turn = turn
	body_back = 0.0 if how != Pose.LIE else (LIES_BACK if is_zero_approx(turn) else ACROSS_BACK)


## How far down somebody huddled has to bend here (0 to 1).
func bend() -> float:
	return clampf(inverse_lerp(BENDS_UNDER.x, BENDS_UNDER.y, size.y), 0.0, 1.0)


## The kind a spot gets when the level did not say: the names the graybox levels use.
static func kind_from_name(spot_name: String) -> Kind:
	var lowered: String = spot_name.to_lower()
	if lowered.contains("locker") or lowered.contains("wardrobe"):
		return Kind.LOCKER
	if lowered.contains("hay") or lowered.contains("straw"):
		return Kind.HAY if lowered.contains("hay") else Kind.UNDER_BED
	if lowered.contains("bed"):
		return Kind.UNDER_BED
	if lowered.contains("desk"):
		return Kind.DESK
	return Kind.OTHER


func _ready() -> void:
	if kind == Kind.OTHER:
		kind = kind_from_name(String(name))
	add_to_group(&"hide_spots")
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_build_look()
	collision_layer = 4
	_update_prompt()


## Where the n-th player stands.
func slot_position(slot: int) -> Vector3:
	var spread: float = size.x / 2.0 - 0.3 if capacity > 1 else 0.0
	var side: float = (slot - (capacity - 1) / 2.0) * spread * 2.0 / maxf(capacity - 1, 1)
	return global_transform * (Vector3(side, 0.05, 0.0) + seat)


func exit_position() -> Vector3:
	var feet: Vector3 = way_out if not way_out.is_zero_approx() else Vector3.FORWARD * (size.z / 2.0 + EXIT_DISTANCE)
	return global_transform * (feet + Vector3.UP * 0.05)


## The eyes of someone inside.
func view_position(slot: int) -> Vector3:
	return slot_position(slot) + Vector3.UP * (eye_height - 0.05)


func ask_leave() -> void:
	_request_leave.rpc_id(1)


func _on_interacted(player: Player) -> void:
	if player.hiding.is_in_spot():
		return
	if occupants.size() >= capacity:
		player.show_message("MSG_SPOT_FULL")
		return
	_apply_enter.rpc(player.get_multiplayer_authority())


@rpc("any_peer", "call_local", "reliable")
func _request_leave() -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var player: Player = _player_of(sender)
	if player != null and occupants.has(sender) and player.hiding.can_leave():
		_apply_leave.rpc(sender)


@rpc("authority", "call_local", "reliable")
func _apply_enter(peer_id: int) -> void:
	if occupants.has(peer_id):
		return
	occupants.append(peer_id)
	var player: Player = _player_of(peer_id)
	if player != null:
		player.hiding.begin(self, occupants.size() - 1)
	_update_prompt()


@rpc("authority", "call_local", "reliable")
func _apply_leave(peer_id: int) -> void:
	occupants.erase(peer_id)
	var player: Player = _player_of(peer_id)
	if player != null:
		player.hiding.finish()
	_update_prompt()


func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	for occupant: int in occupants:
		_apply_enter.rpc_id(peer_id, occupant)


func _update_prompt() -> void:
	(get_node(^"Interactable") as Interactable).prompt_key = "PROMPT_HIDE"


func _player_of(peer_id: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer_id:
			return node as Player
	return null


func _build_look() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	var parts: Array[Array] = [
		[Vector3(0.0, size.y / 2.0, size.z / 2.0 + WALL / 2.0), Vector3(size.x + 2.0 * WALL, size.y, WALL)],
		[Vector3(-size.x / 2.0 - WALL / 2.0, size.y / 2.0, 0.0), Vector3(WALL, size.y, size.z)],
		[Vector3(size.x / 2.0 + WALL / 2.0, size.y / 2.0, 0.0), Vector3(WALL, size.y, size.z)],
		[Vector3(0.0, size.y + WALL / 2.0, 0.0), Vector3(size.x + 2.0 * WALL, WALL, size.z + 2.0 * WALL)],
	]
	if bare:
		parts.clear()
	for part: Array in parts:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = part[1]
		mesh.material = paint
		var wall: MeshInstance3D = MeshInstance3D.new()
		wall.mesh = mesh
		wall.position = part[0]
		add_child(wall)
	# The E ray finds the whole inside, from the open front.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, size.y / 2.0, 0.0)
	add_child(collision)
