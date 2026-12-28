class_name PickupTruck
extends Vehicle
## The old pickup: a `Vehicle` (host's seats, ignition, petrol, the arcade drive) with a body of its own (`TruckBody`:
## springs, wheels, doors), eight places, and people who get in and out by the doors and the tail gate (`TruckMove`)
## instead of appearing in the seat. The host decides who sits where; each peer plays the getting in for itself.

## In the shape of the body: box centres and sizes. The wheels are balls, so it rolls over low ledges.
const BOXES: Array[AABB] = [
	# The engine and the bonnet, the cab, then the bed with its floor, walls and tail gate.
	AABB(Vector3(-0.9, 0.35, -2.75), Vector3(1.8, 0.7, 1.95)),
	AABB(Vector3(-0.94, 0.35, -0.85), Vector3(1.88, 1.68, 1.93)),
	AABB(Vector3(-0.9, 0.35, 1.08), Vector3(1.8, 0.38, 1.55)),
	AABB(Vector3(-0.9, 0.7, 1.08), Vector3(0.15, 0.46, 1.55)),
	AABB(Vector3(0.75, 0.7, 1.08), Vector3(0.15, 0.46, 1.55)),
	AABB(Vector3(-0.75, 0.7, 2.5), Vector3(1.5, 0.46, 0.15)),
]
const SIZE: Vector3 = Vector3(1.9, 1.2, 5.5)
## A heavy old thing: it takes its time.
const ACCELERATION: float = 5.0
const BRAKING: float = 13.0
const REVERSE: float = 4.5
## The front wheels go over this fast (radians a second) and less far the faster it drives.
const STEER_SPEED: float = 1.5
const STEER_HOME: float = 2.2
const FAST: float = 16.0
const FAST_SHARE: float = 0.28
const WHEEL_RADIUS_HELD: float = 0.168
## Low on the wheel, so that neither hand comes to its top, where the windscreen is near.
const HANDS_AT: float = deg_to_rad(4.0)
const PROMPT_DRIVE: String = "TRUCK_PROMPT_DRIVE"
const PROMPT_CAB: String = "TRUCK_PROMPT_CAB"
const PROMPT_BED: String = "TRUCK_PROMPT_BED"
const MSG_DOOR_BUSY: String = "TRUCK_MSG_DOOR_BUSY"
const FIT_RADIUS: float = 0.3
const ALREADY_IN: float = 0.4
## No place of a rider or beside a door is this far from the middle of the truck.
const ELSEWHERE: float = 8.0

var body: TruckBody
var moves: Dictionary[int, TruckMove] = {}

var _gate_pad: StaticBody3D
var _is_boardable: bool = true


static func make() -> PickupTruck:
	var truck: PickupTruck = PickupTruck.new()
	truck.configure(Kind.CAR, true)
	truck.seat_offsets = TruckLayout.SEATS.duplicate()
	truck.own_size = SIZE
	truck.acceleration = ACCELERATION
	truck.braking = BRAKING
	truck.reverse_speed = REVERSE
	# Before the players: whoever sits in it is drawn where it is now, not where it was.
	truck.process_physics_priority = -10
	return truck


func _ready() -> void:
	super()
	_exhaust.position = Vector3(-0.5, 0.4, 2.65)
	_gate_pad = VehicleParts.tap_pad(self, "GatePad", Vector3(1.5, 0.75, 0.3), Vector3(0.0, 0.85, 2.82), PROMPT_BED, _on_gate_pad)
	body.settle()


## Off while something else is to be done with it first (the tarp lies on it).
func set_boardable(on: bool) -> void:
	_is_boardable = on
	_gate_pad.collision_layer = VehicleParts.LAYER if on else 0


func _build_shapes() -> void:
	for box: AABB in BOXES:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var form: BoxShape3D = BoxShape3D.new()
		form.size = box.size
		shape.shape = form
		shape.position = box.get_center()
		add_child(shape)
	for hub: Vector3 in TruckBody.HUBS:
		var wheel: CollisionShape3D = CollisionShape3D.new()
		var ball: SphereShape3D = SphereShape3D.new()
		ball.radius = TruckBody.RADIUS
		wheel.shape = ball
		wheel.position = hub
		add_child(wheel)


func _build_look() -> Node3D:
	body = TruckBody.create()
	add_child(body)
	return body


func _build_lights() -> void:
	super()
	for lamp: SpotLight3D in _lights:
		lamp.position.z = -2.86
		if lamp.name != &"HeadlightGround":
			lamp.position.y = 0.88


func _process(delta: float) -> void:
	super(delta)
	var viewer: Player = _player_of(multiplayer.get_unique_id())
	if viewer == null or viewer.vehicle != null:
		return
	var at: Vector3 = _meant_by(viewer)
	var bed: bool = at.z > TruckLayout.BED_FROM
	var driver_door: bool = at.x <= 0.0 and at.z < TruckLayout.DOOR_SPLIT
	(get_node(^"Interactable") as Interactable).prompt_key = PROMPT_BED if bed else (PROMPT_DRIVE if driver_door else PROMPT_CAB)


func _physics_process(delta: float) -> void:
	super(delta)
	_run_moves(delta)
	body.steer = controls.x * TruckBody.MAX_STEER
	body.gas = controls.y
	body.brake = controls.z
	body.engine_on = engine == EngineState.RUNNING
	body.key_turned = engine == EngineState.CRANKING or engine == EngineState.RUNNING
	var left_out: Array[RID] = [get_rid()]
	body.tick(delta, speed, left_out)


func _has_usual_parts() -> bool:
	return false


# ---- driving -----------------------------------------------------------------------------------------

## Nobody drives off with a door open and somebody half way in.
func _may_drive() -> bool:
	return moves.is_empty()


## The front wheels turn over in their own time and the truck goes where they point (its rear axle follows), so it turns
## in a circle and not on the spot.
func _turn_step(steer: float, delta: float) -> float:
	var lock: float = lerpf(1.0, FAST_SHARE, clampf(absf(speed) / FAST, 0.0, 1.0))
	var wanted: float = -steer * lock
	var rate: float = STEER_HOME if absf(wanted) < absf(controls.x) else STEER_SPEED
	controls.x = move_toward(controls.x, wanted, rate * delta)
	return speed * tan(controls.x * TruckBody.MAX_STEER) / TruckBody.WHEELBASE * delta


func _turns_about() -> float:
	return TruckBody.HUBS[TruckBody.Corner.REAR_LEFT].z


func wheel_turn() -> float:
	return body.steer_share() if body != null else 0.0


func key_in_hand() -> Vector3:
	return body.key_place() if is_being_started() else Vector3.INF


func wheel_radius() -> float:
	return WHEEL_RADIUS_HELD


func hands_at() -> float:
	return HANDS_AT


# ---- getting in and out ------------------------------------------------------------------------------

func carries(peer_id: int) -> bool:
	return super(peer_id) or (moves.has(peer_id) and moves[peer_id].leaving)


func shown_seat(peer_id: int) -> int:
	return moves[peer_id].seat if moves.has(peer_id) else seat_of(peer_id)


func seat_yaw(seat: int) -> float:
	return TruckLayout.seat_yaw(seat)


func places_riders() -> bool:
	return true


func leans_out() -> bool:
	return false


## Where the rider's feet are: on the way in beside the truck, then under them in the seat.
func place_of(player: Player) -> Vector3:
	var peer: int = player.get_multiplayer_authority()
	var seat: int = shown_seat(peer)
	if seat < 0:
		return player.global_position
	if not moves.has(peer):
		return seat_transform(seat).origin
	var move: TruckMove = moves[peer]
	return to_global(move.stand().lerp(seat_offsets[seat], smoothstep(0.3, 0.9, move.seated())))


## The look swings round to the seat's own way while getting in; who is in the seat at once looks that way at once.
func first_look(player: Player, seat: int) -> float:
	if not moves.has(player.get_multiplayer_authority()):
		return 0.0
	return angle_difference(global_rotation.y + seat_yaw(seat), player.global_rotation.y)


func ease_look(player: Player, look: float, delta: float) -> float:
	var move: TruckMove = moves.get(player.get_multiplayer_authority())
	if move == null or move.leaving or move.phase() != TruckMove.Phase.CLIP:
		return look
	return lerpf(look, 0.0, clampf(delta * 2.5, 0.0, 1.0))


## True while somebody uses this door (or the tail gate): one at a time.
func is_door_busy(door: int) -> bool:
	for peer: int in moves:
		if moves[peer].door() == door:
			return true
	return false


func _on_gate_pad(player: Player) -> void:
	_take_seat(player, Vector3(to_local(player.global_position).x, 0.0, TruckLayout.TAIL))


func _on_interacted(player: Player) -> void:
	_take_seat(player, _meant_by(player))


func _meant_by(player: Player) -> Vector3:
	return TruckLayout.meant(to_local(player.global_position), global_basis.inverse() * -player.global_basis.z)


## Host: the seat this player stands at is theirs, if it is free and nobody is in its door.
func _take_seat(player: Player, at: Vector3) -> void:
	if not multiplayer.is_server() or player.is_dead or player.carrier != null or is_wrecked:
		return
	if not _is_boardable:
		player.show_message("TRUCK_MSG_COVERED")
		(player.get_node(^"%Interactor") as Interactor).refuse()
		return
	var peer: int = player.get_multiplayer_authority()
	if BikePush.of_peer(peer, get_tree()) != null:
		return
	if occupants.has(peer):
		_send_state(peer)
		return
	if carries(peer):
		return
	if not can_exit():
		player.show_message("MSG_VEHICLE_MOVING")
		return
	var seat: int = TruckLayout.seat_for(at, occupants)
	if seat < 0:
		player.show_message("MSG_VEHICLE_FULL")
		return
	if is_door_busy(TruckLayout.door_of(seat)):
		player.show_message(MSG_DOOR_BUSY)
		return
	var next: Array[int] = occupants.duplicate()
	next[seat] = peer
	_broadcast_seats(next)


func _try_exit(peer: int, player: Player = null) -> void:
	var seat: int = seat_of(peer)
	if seat >= 0 and moves.has(peer):
		return
	if seat >= 0 and is_door_busy(TruckLayout.door_of(seat)):
		var rider: Player = player if player != null else _player_of(peer)
		if rider != null:
			rider.show_message(MSG_DOOR_BUSY)
		return
	super(peer, player)


## Climbing from seat to seat would go through the people in between: here one gets out and in again.
func allows_cycle() -> bool:
	return false


## The petrol can and the glovebox belong to the cab.
func _seat_action(seat_index: int) -> VehicleRules.SeatAction:
	if seat_index < 0 or TruckLayout.is_bed(seat_index) or moves.has(occupants[seat_index]):
		return VehicleRules.SeatAction.NONE
	return super(seat_index)


func _seats_changed(before: Array[int]) -> void:
	if seats_at_once:
		# A checkpoint: who was half way out stands on the ground now, before they are put elsewhere.
		for peer: int in moves.keys():
			_drop(moves[peer], _player_of(peer))
	for seat: int in occupants.size():
		var was: int = before[seat] if seat < before.size() else 0
		if occupants[seat] != 0 and occupants[seat] != was:
			_begin_in(occupants[seat], seat)
		if was != 0 and not occupants.has(was):
			_begin_out(was, seat)


func _begin_in(peer: int, seat: int) -> void:
	var player: Player = _player_of(peer)
	moves.erase(peer)
	if player == null or player.is_dead or seats_at_once or not can_exit():
		return
	var from: Vector3 = to_local(player.global_position)
	if from.distance_to(seat_offsets[seat]) < ALREADY_IN:
		# Somebody who joined the session finds them in their seats.
		return
	var spot: Vector3 = TruckClips.spot(player.character, seat)
	if from.distance_to(spot) > TruckLayout.WALK_FAR or TruckLayout.is_on_it(from) or not _has_room(seat):
		return
	moves[peer] = TruckMove.entering(peer, seat, from, angle_difference(global_rotation.y, player.global_rotation.y), spot)


## Out by the door, when there is room beside it; otherwise (and for the dead, or out of a wreck) at once.
func _begin_out(peer: int, seat: int) -> void:
	var player: Player = _player_of(peer)
	var going_in: TruckMove = moves.get(peer)
	if going_in != null and going_in.leaving:
		return
	moves.erase(peer)
	if player == null or player.is_dead or player.carrier != null or is_wrecked or seats_at_once or going_in != null or not _has_room(seat):
		return
	if player.global_position.distance_to(to_global(seat_offsets[seat])) > TruckLayout.WALK_FAR:
		return
	moves[peer] = TruckMove.getting_out(peer, seat, TruckClips.spot(player.character, seat))


## The local rider gets up. The body stays the truck's until it is down; only then can the player walk.
func _stand_up(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	if moves.has(peer) and moves[peer].leaving:
		return
	_begin_out(peer, player.seat)
	if not moves.has(peer):
		super(player)


func _run_moves(delta: float) -> void:
	var doors: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	for peer: int in moves.keys():
		var move: TruckMove = moves[peer]
		var player: Player = _player_of(peer)
		if player == null or player.is_dead or player.carrier != null or is_wrecked or (player.is_multiplayer_authority() and player.vehicle != self):
			_drop(move, player)
			continue
		move.time += delta
		if move.phase() == TruckMove.Phase.DONE or (move.leaving and _is_elsewhere(player)):
			_drop(move, player)
			continue
		if move.wants_door():
			doors[move.door()] = 1.0
	body.door_wanted = doors


## Somebody else's body whose owner says it is nowhere near: sent to a spawn point half way out.
func _is_elsewhere(player: Player) -> bool:
	if player.is_multiplayer_authority():
		return false
	var told: Vector3 = (player.get_node(^"Sync") as PlayerSync).net_position
	return told.distance_to(global_position) > ELSEWHERE


## The move is over (or cut short): whoever was getting out stands on the ground.
func _drop(move: TruckMove, player: Player) -> void:
	moves.erase(move.peer)
	if not move.leaving or player == null or not player.is_multiplayer_authority() or player.vehicle != self:
		return
	player.view_yaw_offset = 0.0
	player.leave_vehicle(_on_the_ground(TruckLayout.clear_spot(move.seat)))


func _on_the_ground(at: Vector3) -> Vector3:
	var top: Vector3 = to_global(at + Vector3.UP * 0.9)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.0, 1)
	ray.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3) + Vector3.UP * 0.05 if not hit.is_empty() else to_global(at) + Vector3.UP * 0.1


## Beside the truck: by the own door, else by another side where somebody fits.
func exit_point(seat: int) -> Vector3:
	var order: Array[int] = [clampi(seat, 0, seat_offsets.size() - 1), 0, 1, TruckLayout.CAB_SEATS, 2, 3]
	for other: int in order:
		if _has_room(other):
			return _on_the_ground(TruckLayout.clear_spot(other))
	return super(order[0])


## Whether a person fits beside this seat's door, where the clip ends and where they stand after it.
func _has_room(seat: int) -> bool:
	var clear: Vector3 = TruckLayout.clear_spot(seat)
	var bounds: MapBounds = MapBounds.of(self) if is_inside_tree() else null
	if bounds != null and not bounds.contains(to_global(clear)):
		return false
	var form: CapsuleShape3D = CapsuleShape3D.new()
	form.radius = FIT_RADIUS
	form.height = 1.5
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = form
	query.collision_mask = 1
	query.exclude = [get_rid()]
	for at: Vector3 in [clear, clear + Vector3(0.0, 0.0, -0.25 if TruckLayout.is_bed(seat) else -0.9)]:
		query.transform = Transform3D(Basis.IDENTITY, to_global(at) + Vector3.UP * 1.15)
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true
