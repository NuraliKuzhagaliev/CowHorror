class_name Ch5Chase
extends Node3D
## The car chase (docs/chapters/ch5_mechanics.md section 6). The host runs Ch5ChaseModel against the
## car's place on the track and sends Zorka's pose; rams hurt the car, four rams wreck it and the
## team is caught (reload at CP5.2). Obstacles and the solo look-back also live here.

signal bridge_reached
signal team_caught

const OBSTACLES: Array[Dictionary] = [
	{"s": 260.0, "kind": Ch5Obstacle.Kind.COW, "lat": -1.4},
	{"s": 520.0, "kind": Ch5Obstacle.Kind.DITCH, "lat": -0.8},
	{"s": 800.0, "kind": Ch5Obstacle.Kind.LINE, "lat": 1.2},
	{"s": 1080.0, "kind": Ch5Obstacle.Kind.COW, "lat": 1.4},
	{"s": 1350.0, "kind": Ch5Obstacle.Kind.DITCH, "lat": 0.8},
	{"s": 1620.0, "kind": Ch5Obstacle.Kind.COW, "lat": -1.4},
	{"s": 1900.0, "kind": Ch5Obstacle.Kind.LINE, "lat": -1.2},
	{"s": 2150.0, "kind": Ch5Obstacle.Kind.DITCH, "lat": -0.8},
	{"s": 2400.0, "kind": Ch5Obstacle.Kind.COW, "lat": 1.4},
	{"s": 2650.0, "kind": Ch5Obstacle.Kind.LINE, "lat": 1.2},
]
const POSE_EVERY: float = 0.05

var model: Ch5ChaseModel = Ch5ChaseModel.new()
var cow: Ch5ChaseCow
var vehicle: Vehicle
## The car component: every peer finds the vehicle through it (the host also gets it from begin()).
var car: Ch5Car
var running: bool = false
var elapsed: float = 0.0
var trigger_s: float = 0.0
var s_car: float = 0.0
var lateral: float = 0.0

var _hint: int = -1
var _cow_lateral: float = 0.0
var _pose_clock: float = 0.0
var _riders: Array[int] = []
var _appear_in: float = -1.0
var _barked: bool = false
var _looking_back: bool = false


func _ready() -> void:
	trigger_s = Ch5Track.s_at_final_z(float(Ch5Rules.FINALE["trigger_z"]))
	for entry: Dictionary in OBSTACLES:
		var obstacle: Ch5Obstacle = Ch5Obstacle.create(float(entry["s"]), entry["kind"] as Ch5Obstacle.Kind, float(entry["lat"]), 1.6)
		add_child(obstacle)
		obstacle.hit.connect(_on_obstacle_hit)
	if multiplayer.is_server() and NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


func _process(_delta: float) -> void:
	_update_look_back()


## Host: the chase starts now with this car; Zorka shows up after a moment.
func begin(car: Vehicle) -> void:
	if not multiplayer.is_server():
		return
	vehicle = car
	model = Ch5ChaseModel.new()
	elapsed = 0.0
	_hint = -1
	_locate()
	model.start(s_car)
	_appear_in = float(Ch5Rules.CHASE["appear_after"])
	running = true
	_barked = false


func stop() -> void:
	running = false
	_appear_in = -1.0
	_remove_cow.rpc()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not running or vehicle == null:
		return
	elapsed += delta
	_locate()
	if not vehicle.is_wrecked:
		_riders = vehicle.occupants.duplicate()
	if vehicle.is_wrecked:
		_caught()
		return
	if s_car >= trigger_s:
		running = false
		_remove_cow.rpc()
		bridge_reached.emit()
		return
	if _appear_in > 0.0:
		_appear_in -= delta
		if _appear_in <= 0.0:
			_spawn_cow.rpc(_cow_transform())
			_bark("BARK_CAR_CHASE")
		return
	if cow == null:
		return
	for event: StringName in model.step(delta, s_car, absf(vehicle.speed)):
		_on_event(event)
	_pose_clock -= delta
	if _pose_clock <= 0.0:
		_pose_clock = POSE_EVERY
		_pose.rpc(_cow_transform())


func _locate() -> void:
	var found: Vector3 = Ch5Track.locate(vehicle.global_position, _hint)
	if _hint >= 0 and absf(found.y) > 12.0:
		found = Ch5Track.locate(vehicle.global_position)
	s_car = found.x
	lateral = found.y
	_hint = int(found.z)


func _cow_transform() -> Transform3D:
	_cow_lateral = move_toward(_cow_lateral, clampf(lateral, -2.0, 2.0), 0.15)
	var along: Vector3 = Ch5Track.tangent(model.s_cow)
	var right: Vector3 = along.cross(Vector3.UP).normalized()
	var at: Vector3 = Ch5Track.at(model.s_cow) + right * _cow_lateral
	return Transform3D(Basis.looking_at(along, Vector3.UP), at)


func _on_event(event: StringName) -> void:
	match event:
		&"lunge_warn":
			_bellow.rpc()
		&"ram":
			vehicle.hurt(Ch5Rules.ram_damage(vehicle.max_health, Ch5World.team_size(get_tree())))
			_ram_fx.rpc()
			if not _barked or model.rams == 2:
				_barked = true
				_bark("BARK_CAR_CHASE")


func _caught() -> void:
	running = false
	_remove_cow.rpc()
	if DeathDirector.current != null:
		for peer: int in _riders:
			if peer != 0:
				DeathDirector.current.kill(peer)
	team_caught.emit()


## Host: the driver's peer reported an obstacle (or this is the driver).
func _on_obstacle_hit(hit_vehicle: Vehicle, kind: Ch5Obstacle.Kind) -> void:
	if kind == Ch5Obstacle.Kind.DITCH:
		return
	if multiplayer.is_server():
		_apply_obstacle_damage(hit_vehicle, multiplayer.get_unique_id())
	else:
		_report_obstacle.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _report_obstacle() -> void:
	if multiplayer.is_server() and vehicle != null:
		_apply_obstacle_damage(vehicle, multiplayer.get_remote_sender_id())


func _apply_obstacle_damage(hit_vehicle: Vehicle, sender: int) -> void:
	if running and sender == hit_vehicle.driver():
		hit_vehicle.hurt(float(Ch5Rules.CHASE["obstacle_damage"]))


## Bangs and smashes she can hear (the thrown firecracker, the bottle).
func _on_noise(at: Vector3, radius: float, kind: int, source_peer: int) -> void:
	if not running or cow == null or kind != NoiseSystem.Kind.ITEM or source_peer != 0:
		return
	if model.startled_by(radius, at.distance_to(cow.global_position)):
		_startle_fx.rpc()


func _on_flared() -> void:
	if multiplayer.is_server() and running and model.flare_hit():
		_bellow.rpc()


func _bark(base: String) -> void:
	var near: Player = vehicle_driver()
	if near != null and DialogueDirector.current != null:
		DialogueDirector.current.bark(base, near)


func vehicle_driver() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if vehicle != null and node.get_multiplayer_authority() == vehicle.driver():
			return node as Player
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		return node as Player
	return null


@rpc("authority", "call_local", "reliable")
func _spawn_cow(where: Transform3D) -> void:
	if cow != null:
		return
	cow = Ch5ChaseCow.new()
	cow.name = "ChaseCow"
	add_child(cow)
	cow.global_transform = where
	cow.set_target(where, true)
	cow.flared.connect(_on_flared)
	cow.bellow()


@rpc("authority", "call_local", "reliable")
func _remove_cow() -> void:
	if cow != null:
		cow.queue_free()
		cow = null


@rpc("authority", "call_local", "unreliable_ordered")
func _pose(where: Transform3D) -> void:
	if cow != null:
		cow.set_target(where)


@rpc("authority", "call_local", "reliable")
func _bellow() -> void:
	if cow != null:
		cow.bellow()


@rpc("authority", "call_local", "reliable")
func _startle_fx() -> void:
	if cow != null:
		Vfx.burst(self, cow.global_position + Vector3.UP * 1.5, Color(1.0, 0.8, 0.4), 12, 3.0, 0.08)


@rpc("authority", "call_local", "reliable")
func _ram_fx() -> void:
	var ride: Vehicle = car.vehicle if car != null else vehicle
	if ride == null:
		return
	Sfx.play_at(self, "slam_metal", ride.global_position, 4.0, 0.8, 50.0)
	Vfx.burst(self, ride.global_position + Vector3.UP * 0.8, Color(1.0, 0.7, 0.3), 24, 5.0, 0.08)
	if ride.is_multiplayer_authority():
		ride.speed *= float(Ch5Rules.CHASE["ram_slow"])


## Solo driver (and everybody): hold look_back to look through the rear window.
func _update_look_back() -> void:
	if not InputMap.has_action(&"look_back"):
		return
	var held: bool = Input.is_action_pressed(&"look_back")
	if held == _looking_back:
		return
	_looking_back = held
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.vehicle != null:
			player.set(&"_ride_look", PI if held else 0.0)
