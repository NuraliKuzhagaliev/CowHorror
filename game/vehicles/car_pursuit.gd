class_name CarPursuit
extends Node
## Optional hook (host only): a monster chases a vehicle from behind (GDD 9.2 "In the car chase").
## It keeps 10-25 m behind on the road the car actually drove, closes in when the car slows, falls back
## 40 m after a flare, and rams: every ram costs the vehicle 25 % (`Vehicle.take_ram`), four wreck it.
## The numbers are Ch5Rules.CHASE and the maths is Ch5ChaseModel with the car's odometer as the track
## length, so any level (not only chapter 5's fixed road) can use it. Chapter 5 keeps its own director
## (Ch5Chase); see docs/chapters/ch5_mechanics.md, "As-built: the optional pursuit hook".
##
## Use: add this node, call `begin(vehicle, pursuer)`. The pursuer is a Node3D that this node moves, so
## its own AI must be parked first (a real Zorka: process_mode DISABLED, or hold_at()). A flare that stuns a
## real Zorka is noticed by itself; for anything else call `flare_hit()`.

## The monster reached the car: `count` rams so far.
signal rammed(count: int)
## Four rams: the vehicle is wrecked (the caller decides what a crash means).
signal crashed
## On asphalt the gap grew to `give_up_gap`: she stops and turns back (docs/story/NEW_MECHANICS.md M10.10).
signal gave_up

## One crumb of the road behind the car every this many metres.
const CRUMB_STEP: float = 1.0
## How much of the trail is kept behind the car.
const TRAIL_KEEP: float = 90.0

var model: Ch5ChaseModel = Ch5ChaseModel.new()
var vehicle: Vehicle
var pursuer: Node3D
var running: bool = false
## While the vehicle's `surface` is "road" the pursuer tops out at this speed, and a gap of `give_up_gap` ends the
## chase (`gave_up`) (docs/story/NEW_MECHANICS.md M10.10).
var road_top_speed: float = float(Ch5Rules.CHASE["road_top_speed"])
var give_up_gap: float = float(Ch5Rules.CHASE["give_up_gap"])
## Metres the vehicle has driven since `begin`.
var odometer: float = 0.0

## Where the vehicle has been: Vector4(x, y, z, odometer at that point), oldest first.
var _trail: Array[Vector4] = []
var _last_position: Vector3 = Vector3.ZERO
var _was_stunned: bool = false


## Pure: the point on the trail `distance` (odometer value) and which way it was heading there.
## Before the oldest crumb the trail continues straight back along its first leg.
static func point_on_trail(trail: Array[Vector4], at: float) -> Transform3D:
	if trail.size() < 2:
		return Transform3D.IDENTITY
	var first: Vector4 = trail[0]
	var second: Vector4 = trail[1]
	if at <= first.w:
		var back: Vector3 = Vector3(second.x - first.x, second.y - first.y, second.z - first.z).normalized()
		var spot: Vector3 = Vector3(first.x, first.y, first.z) + back * (at - first.w)
		return _facing(spot, back)
	for index: int in range(1, trail.size()):
		var next: Vector4 = trail[index]
		if at <= next.w:
			var previous: Vector4 = trail[index - 1]
			var span: float = maxf(next.w - previous.w, 0.0001)
			var along: Vector3 = Vector3(next.x - previous.x, next.y - previous.y, next.z - previous.z)
			var spot: Vector3 = Vector3(previous.x, previous.y, previous.z) + along * ((at - previous.w) / span)
			return _facing(spot, along.normalized())
	var last: Vector4 = trail[trail.size() - 1]
	var before: Vector4 = trail[trail.size() - 2]
	var heading: Vector3 = Vector3(last.x - before.x, last.y - before.y, last.z - before.z).normalized()
	return _facing(Vector3(last.x, last.y, last.z), heading)


static func _facing(spot: Vector3, heading: Vector3) -> Transform3D:
	var flat: Vector3 = Vector3(heading.x, 0.0, heading.z)
	if flat.length() < 0.001:
		return Transform3D(Basis.IDENTITY, spot)
	return Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), spot)


## Host only: the pursuer starts 30 m behind the vehicle (Ch5Rules.CHASE["start_gap"]). With `keep_position` the
## trail starts from the monster's real place: the gap is the distance she really has, and she is not moved (at least
## the ram gap + 1 m, so she does not ram at once). While the pursuit runs the tank keeps 0.05 L (the stall happens at
## the village sign, not on the road).
func begin(ride: Vehicle, monster: Node3D, keep_position: bool = false) -> void:
	if not multiplayer.is_server() or ride == null or monster == null:
		return
	vehicle = ride
	pursuer = monster
	model = Ch5ChaseModel.new()
	odometer = 0.0
	_trail.clear()
	_was_stunned = false
	_last_position = ride.global_position
	if keep_position:
		_seed_trail_from(ride.global_position, monster.global_position)
	else:
		_seed_trail_behind(ride)
	model.s_cow = odometer - _start_gap
	model.set_surface(VehicleRules.is_road(ride.surface), road_top_speed)
	if not keep_position:
		pursuer.global_transform = point_on_trail(_trail, model.s_cow)
	if ride.fuel != null:
		ride.fuel.floor_litres = maxf(ride.fuel.floor_litres, float(Ch5Rules.CHASE["chase_fuel_floor"]))
	add_to_group(&"car_pursuits")
	running = true


var _start_gap: float = 30.0


func _seed_trail_behind(ride: Vehicle) -> void:
	var behind: Vector3 = ride.global_basis.z
	behind.y = 0.0
	behind = behind.normalized()
	# The road behind the car is taken as straight: the monster starts on it.
	_start_gap = float(Ch5Rules.CHASE["start_gap"])
	var start_back: float = _start_gap + 10.0
	var steps: int = int(start_back / CRUMB_STEP)
	for index: int in range(steps, -1, -1):
		var spot: Vector3 = ride.global_position + behind * (float(index) * CRUMB_STEP)
		_trail.append(Vector4(spot.x, spot.y, spot.z, start_back - float(index) * CRUMB_STEP))
	odometer = start_back


## The trail runs in a straight line from the monster to the car (the road between is unknown).
func _seed_trail_from(car_at: Vector3, monster_at: Vector3) -> void:
	var line: Vector3 = monster_at - car_at
	line.y = 0.0
	var distance: float = maxf(line.length(), float(Ch5Rules.CHASE["ram_gap"]) + 1.0)
	var away: Vector3 = line.normalized() if line.length() > 0.01 else vehicle.global_basis.z
	_start_gap = distance
	var total: float = distance + 10.0
	var steps: int = int(total / CRUMB_STEP)
	for index: int in range(steps, -1, -1):
		var spot: Vector3 = car_at + away * (float(index) * CRUMB_STEP)
		if index * CRUMB_STEP <= distance:
			spot.y = lerpf(car_at.y, monster_at.y, float(index) * CRUMB_STEP / distance)
		_trail.append(Vector4(spot.x, spot.y, spot.z, total - float(index) * CRUMB_STEP))
	odometer = total


func stop() -> void:
	running = false
	remove_from_group(&"car_pursuits")
	_release_fuel_floor()


func _release_fuel_floor() -> void:
	if is_instance_valid(vehicle) and vehicle.fuel != null:
		vehicle.fuel.floor_litres = 0.0


## A shotgun shot hit the pursuer: she falls back 15 m and shrugs the next shot off for 4 s. True when it counted.
func shot_hit() -> bool:
	return running and model.shot_hit()


## A flare hit the pursuer: it falls back 40 m (not again while it is flare-immune). True when it counted.
func flare_hit() -> bool:
	return running and model.flare_hit()


func _physics_process(delta: float) -> void:
	step(delta)


## One tick (public so tests can drive it). Host only.
func step(delta: float) -> void:
	if not running or not multiplayer.is_server() or not is_instance_valid(vehicle) or not is_instance_valid(pursuer):
		return
	if vehicle.is_wrecked:
		stop()
		return
	_drop_crumb()
	var on_road: bool = VehicleRules.is_road(vehicle.surface)
	model.set_surface(on_road, road_top_speed)
	_notice_flare()
	for event: StringName in model.step(delta, odometer, absf(vehicle.speed)):
		if event == &"ram":
			_on_ram()
	if not running:
		return
	if on_road and model.gap(odometer) >= give_up_gap:
		stop()
		gave_up.emit()
		return
	var spot: Transform3D = point_on_trail(_trail, model.s_cow)
	pursuer.global_transform = pursuer.global_transform.interpolate_with(spot, clampf(delta * 14.0, 0.0, 1.0))


func _drop_crumb() -> void:
	var here: Vector3 = vehicle.global_position
	var moved: float = here.distance_to(_last_position)
	if moved < 0.001 or moved > 50.0:
		_last_position = here
		return
	if moved < CRUMB_STEP:
		return
	odometer += moved
	_last_position = here
	_trail.append(Vector4(here.x, here.y, here.z, odometer))
	while _trail.size() > 2 and odometer - _trail[1].w > TRAIL_KEEP:
		_trail.remove_at(0)


## A real Zorka that a flare stunned falls back like the scripted one does.
func _notice_flare() -> void:
	var cow: Zorka = pursuer as Zorka
	if cow == null:
		return
	var stunned: bool = cow.state == Zorka.State.STUNNED
	if stunned and not _was_stunned:
		model.flare_hit()
	_was_stunned = stunned


## THE ram rule, used by every chase (this hook and chapter 5's own Ch5Chase): a ram is allowed only where
## the Director says so (chapter 5; with no Director, anywhere), costs the vehicle 25 % through
## `Vehicle.take_ram` (four rams wreck it, an immune monster costs nothing), and shakes it:
## `Ch5Rules.CHASE["ram_slow"]` of the speed is kept. Host only. Returns true when the ram counted.
## The numbers agree with the difficulty table (`DifficultyTable.rams_to_crash`, `Ch5Rules.ram_damage`), see the tests.
static func ram(ride: Vehicle, rammer: Node) -> bool:
	if ride == null or not ride.multiplayer.is_server() or not ram_allowed():
		return false
	if not ride.take_ram(rammer):
		return false
	ride.shed_speed(float(Ch5Rules.CHASE["ram_slow"]))
	return true


## Whether monsters may ram a vehicle now: chapter 5 only. Without a Director or without a story
## director (a bare level, a dev scene) there is no chapter to say no, so rams are allowed.
static func ram_allowed() -> bool:
	return MonsterDirector.current == null or ChapterDirector.current == null or MonsterDirector.rams_allowed()


func _on_ram() -> void:
	if not ram(vehicle, pursuer):
		return
	rammed.emit(vehicle.rams)
	if vehicle.is_wrecked:
		stop()
		crashed.emit()
