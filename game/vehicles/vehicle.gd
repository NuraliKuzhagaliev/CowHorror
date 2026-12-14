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
## Below this height a vehicle is out of the world and is put back where it last stood on a floor.
const VOID_Y: float = -50.0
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
## MC section 10.2: each Zorka ram costs a quarter of the car; four rams are a crash.
const RAM_DAMAGE: float = 25.0
const RAMS_TO_CRASH: int = 4
const RAM_COOLDOWN: float = 3.0
## MC section 10.2: a hard crash into an obstacle costs a tenth of the vehicle.
const CRASH_DAMAGE: float = 10.0
## A client's crash report is believed only above this speed and not twice within this many seconds.
const CRASH_REPORT_COOLDOWN: float = 1.0
## MC section 10.2: 70 km/h on the road, 40 km/h off it; leave only below 5 km/h.
const CAR_ROAD_SPEED: float = 70.0 / 3.6
const CAR_OFFROAD_SPEED: float = 40.0 / 3.6
const EXIT_MAX_SPEED: float = 5.0 / 3.6
## Surfaces (floor metadata "surface") a car slows down on.
const OFFROAD_SURFACES: Array[StringName] = [&"grass", &"hay"]
## How fast a car that rolls onto soft ground sheds the speed above the cap.
const OFFROAD_DECEL: float = 6.0
## MC section 6: noise radii of the car (engine, horn) and the bike bell.
const CAR_ENGINE_RADIUS: float = 20.0
const HORN_RADIUS: float = 60.0
const BELL_RADIUS: float = 25.0
const SIGNAL_COOLDOWN: float = 1.0
## How often the surface under the vehicle is looked up through `surface_probe`.
const PROBE_EVERY: float = 0.25

@export var kind: Kind = Kind.BIKE
@export var max_speed: float = 14.0
@export var reverse_speed: float = 4.0
@export var acceleration: float = 8.0
@export var braking: float = 16.0
@export var drag: float = 3.0
## Radians per second at full steering and speed.
@export var steer_rate: float = 1.9
## A bike has no engine (0): only its bell makes noise.
@export var engine_noise_radius: float = 0.0
## Where each seat's feet go, in the vehicle's own space. Seat 0 is the driver.
@export var seat_offsets: Array[Vector3] = [Vector3(0.0, 0.1, 0.0)]

## Peer ids by seat; 0 is an empty seat. Same on every peer.
var occupants: Array[int] = []
var speed: float = 0.0
var crashes: int = 0
var max_health: float = 100.0
var health: float = 100.0
var is_wrecked: bool = false
## Host only: how many times a monster rammed this vehicle. RAMS_TO_CRASH of them wreck it.
var rams: int = 0
## What the vehicle drives on now ("road" unless the floor says otherwise).
var surface: StringName = &"road"
## False: a checkpoint restore keeps the position but gives the vehicle its full health back (chapter 5's car:
## a reload at CP5.2 must not hand the team a dented car again and again).
var restore_health: bool = true
## Optional: Callable(world_position: Vector3) -> StringName for levels whose floor has no metadata.
var surface_probe: Callable = Callable()

## Host: a monster rammed the vehicle and it cost health (rams so far).
signal rammed(count: int)

## Moves the wheels and the front fork; its measured steering also drives the rider's lean.
var limb: LimbAnimator

var _engine: AudioStreamPlayer3D
var _exhaust: CPUParticles3D

var _ticks: int = 0
var _target_pose: Transform3D
var _noise_clock: float = 0.0
var _ram_clock: float = 0.0
var _crash_clock: float = 0.0
var _signal_clock: float = 0.0
var _probe_clock: float = 0.0
var _last_floor_pose: Transform3D = Transform3D.IDENTITY


## A ready bike (one seat) or car (four seats) with a placeholder body.
static func create(vehicle_kind: Kind) -> Vehicle:
	var vehicle: Vehicle = Vehicle.new()
	vehicle.kind = vehicle_kind
	vehicle.max_health = 70.0 if vehicle_kind == Kind.BIKE else 100.0
	vehicle.health = vehicle.max_health
	if vehicle_kind == Kind.CAR:
		vehicle.max_speed = CAR_ROAD_SPEED
		vehicle.steer_rate = 1.4
		vehicle.engine_noise_radius = CAR_ENGINE_RADIUS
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


## The top speed on a surface: a car is limited to 40 km/h on grass and hay, a bike keeps its own top speed.
static func surface_speed_cap(vehicle_kind: Kind, floor_surface: StringName, top: float) -> float:
	if vehicle_kind == Kind.CAR and OFFROAD_SURFACES.has(floor_surface):
		return minf(top, CAR_OFFROAD_SPEED)
	return top


## Speed above a cap fades towards it instead of snapping (rolling from the road onto the grass).
static func cap_speed(current: float, cap: float, delta: float) -> float:
	if absf(current) <= cap:
		return current
	return move_toward(current, signf(current) * cap, OFFROAD_DECEL * delta)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	occupants.resize(seat_offsets.size())
	occupants.fill(0)
	_target_pose = global_transform
	add_to_group(&"vehicles")
	# Only vehicles with a fixed name can be found again by a checkpoint restore.
	if not str(name).begins_with("@"):
		add_to_group(&"stateful")
	_build_body()
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_key = "PROMPT_RIDE"
	add_child(interactable)
	interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	multiplayer.peer_disconnected.connect(_on_peer_left)


func _unhandled_input(event: InputEvent) -> void:
	var rider: Player = _local_rider()
	if rider == null:
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if multiplayer.is_server():
			_try_exit(multiplayer.get_unique_id())
		else:
			_request_exit.rpc_id(1)
	elif event.is_action_pressed(&"horn" if kind == Kind.CAR else &"bike_bell") and seat_of(rider.get_multiplayer_authority()) == 0:
		if multiplayer.is_server():
			_sound_signal(multiplayer.get_unique_id())
		else:
			_request_signal.rpc_id(1)


func _physics_process(delta: float) -> void:
	_ticks += 1
	_crash_clock = maxf(_crash_clock - delta, 0.0)
	_signal_clock = maxf(_signal_clock - delta, 0.0)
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
	if not is_wrecked and driver() != 0 and rider != null and not rider.is_dead and seat_of(rider.get_multiplayer_authority()) == 0:
		throttle = Input.get_axis(&"move_back", &"move_forward")
		steer = Input.get_axis(&"move_left", &"move_right")
		brake = 1.0 if Input.is_action_pressed(&"jump") else 0.0
	var before: float = speed
	speed = next_speed(speed, throttle, brake, delta, acceleration, max_speed, reverse_speed, braking, drag)
	speed = cap_speed(speed, surface_speed_cap(kind, surface, max_speed), delta)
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
	_update_surface(delta)
	_recover_from_the_void()


## A vehicle that left the map (a gap in the level, the steppe's edge) comes back to where it last stood.
func _recover_from_the_void() -> void:
	if is_on_floor():
		_last_floor_pose = global_transform
	elif global_position.y < VOID_Y and _last_floor_pose != Transform3D.IDENTITY:
		global_transform = _last_floor_pose.translated(Vector3.UP * 0.3)
		velocity = Vector3.ZERO
		speed = 0.0
		reset_physics_interpolation()


## Looks at what the wheels are on: the probe if the level gave one, else the floor's "surface" metadata.
func _update_surface(delta: float) -> void:
	_probe_clock -= delta
	if _probe_clock > 0.0:
		return
	_probe_clock = PROBE_EVERY
	if surface_probe.is_valid():
		surface = surface_probe.call(global_position)
		return
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		var floor_body: Object = hit.get_collider()
		if hit.get_normal().y > 0.7 and floor_body is Node and (floor_body as Node).has_meta(&"surface"):
			surface = (floor_body as Node).get_meta(&"surface")
			return
	if surface_probe.is_null():
		surface = &"road"


## A hard head-on hit stops the vehicle; a bike also throws its rider off.
func _react_to_hit(speed_before: float) -> void:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		if absf(hit.get_normal().y) > 0.7:
			continue
		if absf(speed_before) >= CRASH_SPEED and (-global_basis.z * signf(speed_before)).dot(hit.get_normal()) < -0.7:
			speed = 0.0
			crashes += 1
			if multiplayer.is_server():
				_crash_damage()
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
		if monster == null or not monster.visible or not monster.has_method(&"on_stunned") or _is_stun_immune(monster):
			continue
		var offset: Vector3 = monster.global_position - global_position
		offset.y = 0.0
		if offset.length() <= RAM_REACH:
			monster.call(&"on_stunned", RAM_STUN_SECONDS)
			_ram_clock = RAM_COOLDOWN
			hurt(RAM_DAMAGE)
			return


## A monster that shrugs the hit off (stunned, fleeing, flare-immune) neither feels nor costs a ram.
## A monster class may answer with its own `is_stun_immune()`; Zorka (and the farmer) are read from her state.
static func _is_stun_immune(monster: Node) -> bool:
	if monster.has_method(&"is_stun_immune"):
		return bool(monster.call(&"is_stun_immune"))
	var cow: Zorka = monster as Zorka
	if cow == null:
		return false
	return cow.state in [Zorka.State.STUNNED, Zorka.State.FLEE] or float(cow.get(&"_clock")) < float(cow.get(&"_immune_until")) or bool(cow.call(&"_is_doom"))


## Host only: a monster rams the vehicle (the cow in the chase). Costs RAM_DAMAGE; the RAMS_TO_CRASH-th
## ram is a crash and wrecks it. An immune monster (`by`) costs nothing. Returns true when it counted.
func take_ram(by: Node = null) -> bool:
	if not multiplayer.is_server() or is_wrecked:
		return false
	if by != null and _is_stun_immune(by):
		return false
	rams += 1
	hurt(RAM_DAMAGE)
	if rams >= RAMS_TO_CRASH and not is_wrecked:
		hurt(health)
	rammed.emit(rams)
	return true


## Host only: the vehicle loses speed (a ram shakes it). The peer that simulates it applies the factor.
func shed_speed(factor: float) -> void:
	if multiplayer.is_server() and is_finite(factor):
		_apply_shed.rpc(clampf(factor, 0.0, 1.0))


@rpc("any_peer", "call_local", "reliable")
func _apply_shed(factor: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender == 0 or sender == 1) and is_finite(factor) and is_multiplayer_authority():
		speed *= clampf(factor, 0.0, 1.0)


## Host only: a hard crash costs CRASH_DAMAGE.
func _crash_damage() -> void:
	if _crash_clock > 0.0:
		return
	_crash_clock = CRASH_REPORT_COOLDOWN
	hurt(CRASH_DAMAGE)


## The vehicle a peer sits in, or null.
static func of_peer(peer_id: int, tree: SceneTree) -> Vehicle:
	for node: Node in tree.get_nodes_in_group(&"vehicles"):
		if (node as Vehicle).occupants.has(peer_id):
			return node as Vehicle
	return null


@rpc("any_peer", "call_remote", "reliable")
func _report_crash(speed_before: float) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == driver():
		if is_finite(speed_before) and speed_before >= CRASH_SPEED * 0.9:
			_crash_damage()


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
		_try_exit(peer, player)
		return
	var free: int = occupants.find(0)
	if free < 0:
		player.show_message("MSG_VEHICLE_FULL")
		return
	var next: Array[int] = occupants.duplicate()
	next[free] = peer
	_apply_occupants.rpc(next)


## Host only: this peer leaves the vehicle (dead, or gone).
func release_rider(peer: int) -> void:
	_free_seat_of(peer)


## Whether a rider may get off now: a car only below 5 km/h (MC section 10.2), a bike any time.
func can_exit() -> bool:
	return kind == Kind.BIKE or absf(speed) <= EXIT_MAX_SPEED


## Host only: a rider asked to get off. A moving car says no.
func _try_exit(peer: int, player: Player = null) -> void:
	if not can_exit():
		var rider: Player = player if player != null else _player_of(peer)
		if rider != null:
			rider.show_message("MSG_VEHICLE_MOVING")
		return
	_free_seat_of(peer)


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null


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
		_try_exit(multiplayer.get_remote_sender_id())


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


## A running car is heard 20 m around for as long as it is driven; a bike makes no engine noise.
func _make_engine_noise(delta: float) -> void:
	_noise_clock -= delta
	if _noise_clock > 0.0 or engine_noise_radius <= 0.0 or driver() == 0 or is_wrecked:
		return
	_noise_clock = NOISE_EVERY
	NoiseSystem.report(global_position, engine_noise_radius, NoiseSystem.Kind.ENGINE, driver())


## Host only: the driver honks (car, 60 m) or rings the bell (bike, 25 m).
func _sound_signal(peer: int) -> void:
	if not multiplayer.is_server() or _signal_clock > 0.0 or is_wrecked or peer != driver():
		return
	_signal_clock = SIGNAL_COOLDOWN
	var radius: float = HORN_RADIUS if kind == Kind.CAR else BELL_RADIUS
	NoiseSystem.report(global_position, radius, NoiseSystem.Kind.ENGINE, peer)
	_play_signal.rpc()


@rpc("any_peer", "call_remote", "reliable")
func _request_signal() -> void:
	if multiplayer.is_server():
		_sound_signal(multiplayer.get_remote_sender_id())


@rpc("authority", "call_local", "reliable")
func _play_signal() -> void:
	Sfx.play_at(self, "hit_metal", global_position, 2.0, 1.6 if kind == Kind.BIKE else 0.6, 70.0)


## Checkpoint save (TA section 10): where the vehicle stands and what is left of it. Nobody is aboard on a restore.
func get_state() -> Dictionary:
	return {
		"at": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y,
		"health": health, "wrecked": is_wrecked, "rams": rams,
	}


## Host only. A wreck stays a wreck: restoring never repairs or moves one that is already down.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved_at: Variant = state.get("at")
	var at: Vector3 = global_position
	if saved_at is Array and (saved_at as Array).size() == 3 and not is_wrecked:
		var parts: Array = saved_at as Array
		var valid: bool = true
		for part: Variant in parts:
			valid = valid and (part is float or part is int) and is_finite(float(part)) and absf(float(part)) < 100000.0
		if valid:
			at = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	var saved_health: Variant = state.get("health", health)
	var wanted: float = clampf(float(saved_health), 0.0, max_health) if (saved_health is float or saved_health is int) else health
	if not restore_health and not is_wrecked:
		wanted = max_health
	var saved_yaw: Variant = state.get("yaw", rotation.y)
	var yaw: float = float(saved_yaw) if (saved_yaw is float or saved_yaw is int) and is_finite(float(saved_yaw)) else rotation.y
	if restore_health:
		wanted = minf(wanted, health)
	var saved_wreck: Variant = state.get("wrecked", false)
	var wrecked: bool = restore_health and (is_wrecked or (saved_wreck is bool and saved_wreck))
	var ram_count: int = int(state.get("rams", 0)) if restore_health and (state.get("rams", 0) is int or state.get("rams", 0) is float) else 0
	_restore.rpc(at, yaw, wanted, wrecked, ram_count)


## The host's restore, sent to everybody. The driver may hold the authority, so any peer may receive it, from the host only.
@rpc("any_peer", "call_local", "reliable")
func _restore(at: Vector3, yaw: float, new_health: float, wrecked: bool, ram_count: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != 1:
		return
	if not is_wrecked:
		global_position = at
		rotation = Vector3(0.0, yaw, 0.0)
		reset_physics_interpolation()
	_target_pose = global_transform
	velocity = Vector3.ZERO
	speed = 0.0
	health = 0.0 if is_wrecked else new_health
	rams = ram_count
	var empty: Array[int] = []
	empty.resize(occupants.size())
	empty.fill(0)
	_apply_occupants(empty)
	if wrecked and not is_wrecked:
		_apply_wreck()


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
	limb = LimbAnimator.attach(model, self, LimbAnimator.Kind.BICYCLE if kind == Kind.BIKE else LimbAnimator.Kind.CAR)
	if kind == Kind.BIKE:
		RideMarkers.add_bike(model)
	else:
		RideMarkers.add_car(model)
	_exhaust = Vfx.smoke(self, Color(0.5, 0.5, 0.52, 0.6), 6, 0.3)
	_exhaust.position = Vector3(0.0, 0.5, 1.9 if kind == Kind.CAR else 0.8)
	_engine = Sfx.make_loop("engine_bike" if kind == Kind.BIKE else "engine_car", self, -6.0, 45.0)
