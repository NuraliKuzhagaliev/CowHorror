class_name Vehicle
extends CharacterBody3D
## An arcade bike or car (docs/ROADMAP.md Stage 8): no wheel physics, just speed, steering and
## gravity, so it behaves the same everywhere. The driver's peer is the authority and sends the
## pose; everyone else smooths it. Passengers are carried by their own peer, seat by seat.
## E on it sits you in the first free seat; E again, or Interact while riding, gets you off.

enum Kind { BIKE, CAR }

const BIKE_MODEL: PackedScene = preload("res://assets/models/vehicles/bicycle.glb")
const CAR_MODEL: PackedScene = preload("res://assets/models/vehicles/car.glb")

const GRAVITY: float = 20.0
const SEND_EVERY_TICKS: int = 2
const SMOOTHING: float = 12.0
const EXIT_DISTANCE: float = 1.7
const NOISE_EVERY: float = 0.5
## Below this speed a head-on hit is only a bump.
const CRASH_SPEED: float = 9.0
## Running a monster down: above this speed a hit stuns it and dents the vehicle.
const RAM_SPEED: float = 6.0
const RAM_REACH: float = 2.3
const RAM_STUN_SECONDS: float = 3.0
const RAM_DAMAGE: float = 15.0
const RAM_COOLDOWN: float = 3.0
## Crash damage per m/s of speed lost against a wall.
const CRASH_DAMAGE_PER_SPEED: float = 4.0

@export var kind: Kind = Kind.BIKE
@export var max_speed: float = 14.0
@export var reverse_speed: float = 4.0
@export var acceleration: float = 8.0
@export var braking: float = 16.0
@export var drag: float = 3.0
## Radians per second at full steering and speed.
@export var steer_rate: float = 1.9
@export var engine_noise_radius: float = 30.0
## Where each seat's feet go, in the vehicle's own space. Seat 0 is the driver.
@export var seat_offsets: Array[Vector3] = [Vector3(0.0, 0.1, 0.0)]

## Peer ids by seat; 0 is an empty seat. Same on every peer.
var occupants: Array[int] = []
var speed: float = 0.0
var crashes: int = 0
var max_health: float = 100.0
var health: float = 100.0
var is_wrecked: bool = false

var _engine: AudioStreamPlayer3D
var _exhaust: CPUParticles3D

var _ticks: int = 0
var _target_pose: Transform3D
var _noise_clock: float = 0.0
var _ram_clock: float = 0.0


## A ready bike (one seat) or car (four seats) with a placeholder body.
static func create(vehicle_kind: Kind) -> Vehicle:
	var vehicle: Vehicle = Vehicle.new()
	vehicle.kind = vehicle_kind
	vehicle.max_health = 70.0 if vehicle_kind == Kind.BIKE else 100.0
	vehicle.health = vehicle.max_health
	if vehicle_kind == Kind.CAR:
		vehicle.max_speed = 17.0
		vehicle.steer_rate = 1.4
		vehicle.engine_noise_radius = 38.0
		vehicle.seat_offsets = [Vector3(-0.4, 0.1, -0.2), Vector3(0.4, 0.1, -0.2), Vector3(-0.4, 0.1, 1.0), Vector3(0.4, 0.1, 1.0)]
	return vehicle


## Speed after one tick: throttle in -1..1 (negative reverses), brake in 0..1.
static func next_speed(current: float, throttle: float, brake: float, delta: float, accel: float, top: float, reverse_top: float, braking_force: float, drag_force: float) -> float:
	var result: float = current
	if throttle > 0.0:
		result += accel * throttle * delta if current >= 0.0 else braking_force * delta
	elif throttle < 0.0:
		result += accel * throttle * delta if current <= 0.0 else -braking_force * delta
	else:
		result = move_toward(result, 0.0, drag_force * delta)
	if brake > 0.0:
		result = move_toward(result, 0.0, braking_force * brake * delta)
	return clampf(result, -reverse_top, top)


## Yaw change this tick: steering is weaker when slow and reverses when backing up.
static func yaw_change(steer: float, current_speed: float, top: float, rate: float, delta: float) -> float:
	var factor: float = clampf(absf(current_speed) / (top * 0.35), 0.0, 1.0)
	return -steer * rate * factor * signf(current_speed) * delta


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	occupants.resize(seat_offsets.size())
	occupants.fill(0)
	_target_pose = global_transform
	add_to_group(&"vehicles")
	_build_body()
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_key = "PROMPT_RIDE"
	add_child(interactable)
	interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	multiplayer.peer_disconnected.connect(_on_peer_left)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _local_rider() != null:
		get_viewport().set_input_as_handled()
		if multiplayer.is_server():
			_free_seat_of(multiplayer.get_unique_id())
		else:
			_request_exit.rpc_id(1)


func _physics_process(delta: float) -> void:
	_ticks += 1
	if is_multiplayer_authority():
		_simulate(delta)
		if _ticks % SEND_EVERY_TICKS == 0:
			_apply_pose.rpc(global_transform, speed)
	else:
		global_transform = global_transform.interpolate_with(_target_pose, clampf(delta * SMOOTHING, 0.0, 1.0))
	_update_engine_sound()
	if multiplayer.is_server():
		_make_engine_noise(delta)
		_ram_monsters(delta)


## Where this seat's feet are in the world.
func seat_transform(seat: int) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, seat_offsets[seat])


## Where a rider who gets off lands: beside the vehicle.
func exit_point(seat: int) -> Vector3:
	var side: float = -1.0 if seat_offsets[seat].x <= 0.0 else 1.0
	return global_position + global_basis.x * side * EXIT_DISTANCE + Vector3.UP * 0.2


func driver() -> int:
	return occupants[0] if not occupants.is_empty() else 0


func seat_of(peer_id: int) -> int:
	return occupants.find(peer_id)


func _simulate(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	var brake: float = 0.0
	var rider: Player = _local_rider()
	if not is_wrecked and driver() != 0 and rider != null and seat_of(rider.get_multiplayer_authority()) == 0:
		throttle = Input.get_axis(&"move_back", &"move_forward")
		steer = Input.get_axis(&"move_left", &"move_right")
		brake = 1.0 if Input.is_action_pressed(&"jump") else 0.0
	var before: float = speed
	speed = next_speed(speed, throttle, brake, delta, acceleration, max_speed, reverse_speed, braking, drag)
	rotate_y(yaw_change(steer, speed, max_speed, steer_rate, delta))
	var forward: Vector3 = -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	if get_slide_collision_count() > 0:
		# Pushing against something: the speed is what actually got through.
		speed = lerpf(speed, get_real_velocity().dot(forward), 0.5)
	_react_to_hit(before)


## A hard head-on hit stops the vehicle; a bike also throws its rider off.
func _react_to_hit(speed_before: float) -> void:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		if absf(hit.get_normal().y) > 0.7:
			continue
		if absf(speed_before) >= CRASH_SPEED and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.7:
			speed = 0.0
			crashes += 1
			var damage: float = absf(speed_before) * CRASH_DAMAGE_PER_SPEED
			if multiplayer.is_server():
				hurt(damage)
			else:
				_report_crash.rpc_id(1, absf(speed_before))
			if kind == Kind.BIKE and driver() != 0:
				_throw_rider()
			return


func _throw_rider() -> void:
	if multiplayer.is_server():
		_free_seat(0, "MSG_CRASH")
	else:
		_request_throw.rpc_id(1)


## Host only: knocks health off; at zero the vehicle is wrecked and everybody is thrown out.
func hurt(amount: float) -> void:
	if not multiplayer.is_server() or is_wrecked or amount <= 0.0:
		return
	_apply_health.rpc(maxf(health - amount, 0.0))
	if health <= 0.0:
		_apply_wreck.rpc()
		var empty: Array[int] = []
		empty.resize(occupants.size())
		empty.fill(0)
		_apply_occupants.rpc(empty)


## Host only: a fast vehicle that touches a monster stuns it, at a price.
func _ram_monsters(delta: float) -> void:
	_ram_clock = maxf(_ram_clock - delta, 0.0)
	if is_wrecked or _ram_clock > 0.0 or absf(speed) < RAM_SPEED:
		return
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster == null or not monster.visible or not monster.has_method(&"on_stunned"):
			continue
		var offset: Vector3 = monster.global_position - global_position
		offset.y = 0.0
		if offset.length() <= RAM_REACH:
			monster.call(&"on_stunned", RAM_STUN_SECONDS)
			_ram_clock = RAM_COOLDOWN
			hurt(RAM_DAMAGE)
			return


## The vehicle a peer sits in, or null.
static func of_peer(peer_id: int, tree: SceneTree) -> Vehicle:
	for node: Node in tree.get_nodes_in_group(&"vehicles"):
		if (node as Vehicle).occupants.has(peer_id):
			return node as Vehicle
	return null


@rpc("any_peer", "call_remote", "reliable")
func _report_crash(speed_before: float) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == driver() and is_finite(speed_before):
		hurt(clampf(speed_before, 0.0, max_speed * 1.2) * CRASH_DAMAGE_PER_SPEED)


## The engine runs while somebody drives, and its pitch follows the speed.
func _update_engine_sound() -> void:
	if _engine == null:
		return
	var running: bool = driver() != 0 and not is_wrecked
	if running and not _engine.playing:
		_engine.play()
	elif not running and _engine.playing:
		_engine.stop()
	_engine.pitch_scale = lerpf(0.75, 1.9, clampf(absf(speed) / max_speed, 0.0, 1.0))
	# Exhaust while it is driven; a wreck smokes for good.
	_exhaust.emitting = is_wrecked or (running and kind == Kind.CAR)


@rpc("authority", "call_local", "reliable")
func _apply_health(value: float) -> void:
	if value < health:
		Sfx.play_at(self, "hit_metal", global_position, 3.0, 0.8, 45.0)
		Vfx.burst(self, global_position + Vector3.UP * 0.6, Color(1.0, 0.8, 0.4), 20, 5.0, 0.07)
	health = value


@rpc("authority", "call_local", "reliable")
func _apply_wreck() -> void:
	Sfx.play_at(self, "slam_metal", global_position, 3.0, 0.7, 50.0)
	is_wrecked = true
	if _exhaust != null:
		_exhaust.emitting = true
	speed = 0.0


func _local_rider() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.vehicle == self:
			return player
	return null


## Host only: a player used the vehicle.
func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or player.is_dead or is_wrecked:
		return
	var peer: int = player.get_multiplayer_authority()
	if occupants.has(peer):
		_free_seat(seat_of(peer))
		return
	var free: int = occupants.find(0)
	if free < 0:
		player.show_message("MSG_VEHICLE_FULL")
		return
	var next: Array[int] = occupants.duplicate()
	next[free] = peer
	_apply_occupants.rpc(next)


func _free_seat_of(peer: int) -> void:
	var seat: int = seat_of(peer)
	if seat >= 0:
		_free_seat(seat)


func _free_seat(seat: int, message: String = "") -> void:
	var peer: int = occupants[seat]
	var next: Array[int] = occupants.duplicate()
	next[seat] = 0
	_apply_occupants.rpc(next)
	if message != "" and peer != 0:
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			if node.get_multiplayer_authority() == peer:
				(node as Player).show_message(message)


func _on_peer_left(peer_id: int) -> void:
	if multiplayer.is_server():
		_free_seat_of(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_exit() -> void:
	if multiplayer.is_server():
		_free_seat_of(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _request_throw() -> void:
	if multiplayer.is_server() and kind == Kind.BIKE and driver() == multiplayer.get_remote_sender_id():
		_free_seat(0, "MSG_CRASH")


@rpc("authority", "call_local", "reliable")
func _apply_occupants(next: Array[int]) -> void:
	var before: Array[int] = occupants.duplicate()
	occupants = next
	# The driver simulates; with nobody driving the host looks after the empty vehicle.
	set_multiplayer_authority(driver() if driver() != 0 else 1)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_multiplayer_authority():
			continue
		var peer: int = player.get_multiplayer_authority()
		var was_in: int = before.find(peer)
		var now_in: int = occupants.find(peer)
		if now_in >= 0 and was_in < 0:
			player.board(self, now_in)
		elif now_in < 0 and was_in >= 0:
			player.leave_vehicle(exit_point(was_in))


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(where: Transform3D, new_speed: float) -> void:
	_target_pose = where
	speed = new_speed


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_occupants.rpc_id(peer_id, occupants)


func _make_engine_noise(delta: float) -> void:
	_noise_clock -= delta
	if _noise_clock > 0.0 or absf(speed) < 1.0:
		return
	_noise_clock = NOISE_EVERY
	NoiseSystem.report(global_position, engine_noise_radius * clampf(absf(speed) / max_speed, 0.2, 1.0), NoiseSystem.Kind.ENGINE, driver())


func _build_body() -> void:
	var size: Vector3 = Vector3(0.5, 1.0, 1.9) if kind == Kind.BIKE else Vector3(1.9, 1.1, 4.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)
	var model: Node3D = PsxMaterial.spawn(BIKE_MODEL if kind == Kind.BIKE else CAR_MODEL)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.BICYCLE if kind == Kind.BIKE else LimbAnimator.Kind.CAR)
	_exhaust = Vfx.smoke(self, Color(0.5, 0.5, 0.52, 0.6), 6, 0.3)
	_exhaust.position = Vector3(0.0, 0.5, 1.9 if kind == Kind.CAR else 0.8)
	_engine = Sfx.make_loop("engine_bike" if kind == Kind.BIKE else "engine_car", self, -6.0, 45.0)
