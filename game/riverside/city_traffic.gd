class_name CityTraffic
extends Node3D
## Cars on the roads of the riverside maps and the traffic lights at the crossings (the artist's `traffic_lane_*`,
## `traffic_stop_*` and `tl_*` points, after his traffic.gd). Scenery: every peer drives its own cars. They keep their
## distance, stop at a red light, and brake for anybody on foot or on a bike: the way to the petrol station crosses the road.

enum Phase { GREEN, YELLOW, RED }

const MODELS: String = "res://assets/vehicles/models/veh_%s.glb"
const PAINT: String = "res://assets/vehicles/textures/tex_veh_%s_%s.png"
## Model -> how often it comes, and its colours.
const FLEET: Dictionary[String, Array] = {
	"sedan_classic": [6, "white", "beige", "red", "skyblue", "green"],
	"hatch": [6, "cherry", "white", "sand", "blue", "gray"],
	"sedan_90s": [5, "silver", "darkgreen", "black", "wine", "white"],
	"taxi": [2, "taxi"], "police": [1, "police"], "suv_boxy": [2, "khaki", "gray", "white"],
	"van": [3, "yellow", "white"], "bus": [1, "bus_cream", "bus_blue"], "truck": [1, "truck_orange", "truck_blue"],
	"tanker": [1, "tanker"],
}
const HEAVY: Array[String] = ["bus", "truck", "tanker"]
const SPEED: Vector2 = Vector2(9.0, 14.0)
const HEAVY_SHARE: float = 0.75
const PULL_AWAY: float = 2.5
const BRAKE: float = 6.0
## Harder than BRAKE, for somebody who steps out in front of a car.
const EMERGENCY: float = 14.0
## Left between two cars, before a stop line and before a person (metres).
const CAR_GAP: float = 3.0
const LINE_GAP: float = 1.0
const PERSON_GAP: float = 3.5
## A person this near the middle of the lane is in the way.
const LANE_HALF: float = 2.8
const LOOK_AHEAD: float = 45.0
const LOOK_EVERY: float = 0.1
## A car comes back to the start of its lane only when this much of it is free.
const ENTRY_GAP: float = 14.0
const GREEN_SECONDS: float = 14.0
const YELLOW_SECONDS: float = 2.5
const RED_SECONDS: float = 12.0
## Those on foot get their red this long before the cars get green.
const WALK_CLEAR: float = 2.0
const LAMP_COLOURS: Array[Color] = [Color("ff2a2a"), Color("ffb02a"), Color("3aff6a")]
## A layer of their own: solid for players and bikes, unseen by everything that asks for the ground.
const CAR_LAYER: int = 1 << 5
## A body this near the middle of the lane would be hit. The car stops dead this far from it (metres), however fast it
## came: it never pushes anybody, so nobody is pinned against a guardrail or thrown off the map.
const HIT_HALF: float = 1.9
const TOUCH_GAP: float = 0.7
const SIGHT: float = 260.0
const WHEEL_SIGHT: float = 70.0


class Lane:
	var curve: Curve3D
	var length: float
	## Stop lines: the metre of the lane -> the group of lights.
	var stops: Dictionary[float, String] = {}
	## Where people stand in the lane now (metres of it).
	var people: Array[float] = []
	## Those of them whom a car would hit.
	var in_front: Array[float] = []
	## Front to back.
	var cars: Array[Car] = []


class Car:
	var body: Node3D
	var at: float
	var speed: float
	var top_speed: float
	var half_length: float = 2.2
	var wheels: Dictionary[Node3D, float] = {}


class Lights:
	var clock: float
	var shown: int = -1
	var for_cars: Array[MeshInstance3D] = []
	var for_walkers: Array[MeshInstance3D] = []


var lanes: Dictionary[String, Lane] = {}
var lights: Dictionary[String, Lights] = {}

var _is_night: bool = false
var _is_ending: bool = false
var _look_clock: float = 0.0
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## Who sits in the cars: dice of their own, so that the cars themselves are what they were.
var _people: RandomNumberGenerator = RandomNumberGenerator.new()
var _paint: Dictionary[String, StandardMaterial3D] = {}
var _lamp_on: Array[StandardMaterial3D] = []
var _lamp_off: Array[StandardMaterial3D] = []
var _sound: TrafficSound


## The traffic of one placed model (`holder`): its points are read from it. At night the headlights are on. `own_lanes`
## (name -> points in the model's space) are for a map that has none.
static func create(holder: Node3D, is_night: bool, cars_per_lane: int, own_lanes: Dictionary[String, PackedVector3Array] = {}) -> CityTraffic:
	var traffic: CityTraffic = CityTraffic.new()
	traffic.name = "Traffic"
	traffic._is_night = is_night
	traffic._random.seed = 2006
	traffic._people.seed = 412
	holder.add_child(traffic)
	for lane_name: String in own_lanes:
		traffic._add_lane(lane_name, own_lanes[lane_name])
	traffic._read(holder)
	for lane: Lane in traffic.lanes.values():
		for number: int in cars_per_lane:
			traffic._add_car(lane, (cars_per_lane - 1 - number + traffic._random.randf_range(0.0, 0.5)) / cars_per_lane * lane.length)
	traffic._sound = TrafficSound.add_to(traffic)
	return traffic


func is_night() -> bool:
	return _is_night


func car_count() -> int:
	var count: int = 0
	for lane: Lane in lanes.values():
		count += lane.cars.size()
	return count


## No new cars: those on the road drive on to its end, and then there is nobody.
func run_dry() -> void:
	_is_ending = true


## Off and out of sight while its map is not the one being played.
func set_running(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func signal_of(group: String) -> Phase:
	var clock: float = lights[group].clock
	if clock < GREEN_SECONDS:
		return Phase.GREEN
	return Phase.YELLOW if clock < GREEN_SECONDS + YELLOW_SECONDS else Phase.RED


func _physics_process(delta: float) -> void:
	for group: String in lights:
		_turn_lights(group, delta)
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = LOOK_EVERY
		_look_for_people()
	for lane: Lane in lanes.values():
		_drive(lane, delta)


# ---- the points of the model --------------------------------------------------------------------------

func _read(holder: Node3D) -> void:
	var points: Dictionary[String, Dictionary] = {}
	var stops: Array[Node3D] = []
	for node: Node in holder.find_children("traffic_*", "Node3D", true, false):
		var item: String = String(node.name)
		if item.begins_with("traffic_lane_"):
			var lane_name: String = item.trim_prefix("traffic_lane_")
			var cut: int = lane_name.rfind("_")
			points.get_or_add(lane_name.left(cut), {})[lane_name.substr(cut + 1).to_int()] = _local(holder, node as Node3D)
		elif item.begins_with("traffic_stop_"):
			stops.append(node as Node3D)
	for lane_name: String in points:
		var order: Array = points[lane_name].keys()
		order.sort()
		var way: PackedVector3Array = []
		for index: int in order:
			way.append(points[lane_name][index])
		_add_lane(lane_name, way)
	for node: Node in holder.find_children("tl_*", "MeshInstance3D", true, false):
		var parts: PackedStringArray = String(node.name).split("_")
		if parts.size() < 4:
			continue
		if not lights.has(parts[1]):
			lights[parts[1]] = Lights.new()
			lights[parts[1]].clock = _random.randf_range(0.0, GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS)
		(lights[parts[1]].for_walkers if parts[2] == "P" else lights[parts[1]].for_cars).append(node as MeshInstance3D)
	for stop: Node3D in stops:
		var item: String = String(stop.name).trim_prefix("traffic_stop_")
		var cut: int = item.rfind("_")
		if lanes.has(item.left(cut)) and lights.has(item.substr(cut + 1)):
			var lane: Lane = lanes[item.left(cut)]
			lane.stops[lane.curve.get_closest_offset(_local(holder, stop))] = item.substr(cut + 1)


func _add_lane(lane_name: String, way: PackedVector3Array) -> void:
	var lane: Lane = Lane.new()
	lane.curve = Curve3D.new()
	lane.curve.bake_interval = 1.0
	for point: Vector3 in way:
		lane.curve.add_point(point)
	lane.length = lane.curve.get_baked_length()
	lanes[lane_name] = lane


static func _local(holder: Node3D, node: Node3D) -> Vector3:
	return holder.global_transform.affine_inverse() * node.global_position


# ---- the lights ---------------------------------------------------------------------------------------

func _turn_lights(group: String, delta: float) -> void:
	var one: Lights = lights[group]
	var whole: float = GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS
	one.clock = fmod(one.clock + delta, whole)
	var now: Phase = signal_of(group)
	var may_walk: bool = now == Phase.RED and one.clock < whole - WALK_CLEAR
	var shown: int = now * 2 + int(may_walk)
	if shown == one.shown:
		return
	one.shown = shown
	for post: MeshInstance3D in one.for_cars:
		_show_lamp(post, [0, 1, 2], 2 - now)
	for post: MeshInstance3D in one.for_walkers:
		_show_lamp(post, [0, 2], 1 if may_walk else 0)


## Surface 0 of a post is its case; the lamps follow, red first.
func _show_lamp(post: MeshInstance3D, colours: Array[int], lit: int) -> void:
	if _lamp_on.is_empty():
		for colour: Color in LAMP_COLOURS:
			_lamp_on.append(_lamp(colour, 2.0))
			_lamp_off.append(_lamp(colour * 0.2, 0.0))
	for index: int in mini(colours.size(), post.mesh.get_surface_count() - 1):
		post.set_surface_override_material(index + 1, (_lamp_on if index == lit else _lamp_off)[colours[index]])


static func _lamp(colour: Color, glow: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(colour, 1.0)
	material.emission_enabled = glow > 0.0
	material.emission = colour
	material.emission_energy_multiplier = glow
	return material


# ---- the cars -----------------------------------------------------------------------------------------

## Who stands or rides in a lane, as this peer sees them.
func _look_for_people() -> void:
	var places: PackedVector3Array = []
	for player: Player in Graybox.players(get_tree()):
		places.append(to_local(player.global_position))
	for group: StringName in [&"vehicles", RoadFriend.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			places.append(to_local((node as Node3D).global_position))
	for lane: Lane in lanes.values():
		lane.people.clear()
		lane.in_front.clear()
		for place: Vector3 in places:
			var at: float = lane.curve.get_closest_offset(place)
			var aside: float = lane.curve.sample_baked(at).distance_to(place)
			if aside < LANE_HALF:
				lane.people.append(at)
			if aside < HIT_HALF:
				lane.in_front.append(at)


func _drive(lane: Lane, delta: float) -> void:
	var ahead: Car = null
	for car: Car in lane.cars:
		var nose: float = car.at + car.half_length
		var room: float = INF
		var brake: float = BRAKE
		if ahead != null:
			room = ahead.at - ahead.half_length - nose - CAR_GAP
		for line: float in lane.stops:
			var to_line: float = line - nose
			if to_line < -0.5 or to_line > LOOK_AHEAD:
				continue
			var now: Phase = signal_of(lane.stops[line])
			# On yellow whoever can no longer stop drives through.
			if now == Phase.RED or now == Phase.YELLOW and to_line > _stopping(car.speed):
				room = minf(room, to_line - LINE_GAP)
		for person: float in lane.people:
			var to_person: float = person - nose
			if to_person > -car.half_length * 2.0 and to_person < LOOK_AHEAD:
				room = minf(room, to_person - PERSON_GAP)
				brake = EMERGENCY if to_person - PERSON_GAP < _stopping(car.speed) else brake
		var wanted: float = minf(car.top_speed, sqrt(2.0 * BRAKE * maxf(room, 0.0)))
		car.speed = move_toward(car.speed, wanted, (brake if wanted < car.speed else PULL_AWAY) * delta)
		var step: float = car.speed * delta
		for person: float in lane.in_front:
			if person > car.at - car.half_length:
				step = minf(step, maxf(person - nose - TOUCH_GAP, 0.0))
		if step < car.speed * delta:
			car.speed = 0.0
		if brake == EMERGENCY and not lane.in_front.is_empty() and _sound != null:
			_sound.hoot(car)
		car.at += step
		_place(lane, car, delta)
		ahead = car
	_send_round(lane)


static func _stopping(speed: float) -> float:
	return speed * speed / (2.0 * BRAKE)


## The first car at the end of its lane starts it again from the beginning, once there is room.
func _send_round(lane: Lane) -> void:
	if lane.cars.is_empty() or lane.cars[0].at < lane.length - 1.0:
		return
	var first: Car = lane.cars[0]
	if _is_ending:
		lane.cars.remove_at(0)
		first.body.queue_free()
		return
	var last: Car = lane.cars[lane.cars.size() - 1]
	if last != first and last.at < ENTRY_GAP or lane.people.any(func(person: float) -> bool: return person < ENTRY_GAP):
		first.at = lane.length - 1.0
		first.speed = 0.0
		return
	lane.cars.remove_at(0)
	lane.cars.append(first)
	first.at = 0.0
	_place(lane, first, 0.0)
	first.body.reset_physics_interpolation()


func _place(lane: Lane, car: Car, delta: float) -> void:
	var here: Vector3 = lane.curve.sample_baked(car.at)
	var way: Vector3 = (lane.curve.sample_baked(minf(car.at + 2.0, lane.length)) - lane.curve.sample_baked(maxf(car.at - 2.0, 0.0)))
	way.y = 0.0
	if way.length() < 0.01:
		return
	way = way.normalized()
	# The models look along +X.
	car.body.transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), here)
	for wheel: Node3D in car.wheels:
		wheel.rotate_object_local(Vector3.BACK, -car.speed * delta / car.wheels[wheel])


func _add_car(lane: Lane, at: float) -> void:
	var model_name: String = _pick()
	var colours: Array = FLEET[model_name].slice(1)
	var model: Node3D = (load(MODELS % model_name) as PackedScene).instantiate() as Node3D
	var car: Car = Car.new()
	car.body = model
	car.at = at
	car.top_speed = _random.randf_range(SPEED.x, SPEED.y) * (HEAVY_SHARE if model_name in HEAVY else 1.0)
	car.speed = car.top_speed
	var size: AABB = AABB(Vector3(-2.2, 0.0, -0.8), Vector3(4.4, 1.5, 1.6))
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.visibility_range_end = SIGHT
		if String(mesh.name).contains("_wheel_"):
			mesh.visibility_range_end = WHEEL_SIGHT
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.wheels[mesh] = maxf(mesh.get_aabb().size.y * 0.5, 0.1)
		elif String(mesh.name).ends_with("_body"):
			size = mesh.get_aabb()
			mesh.set_surface_override_material(0, _painted(mesh, model_name, colours[_random.randi_range(0, colours.size() - 1)]))
	car.half_length = size.size.x * 0.5
	CarPeople.add_to(model, model_name, _people)
	PsxMaterial.apply_to(model)
	_make_solid(model, size)
	if _is_night:
		_add_headlights(model, car.half_length)
	add_child(model)
	lane.cars.append(car)
	_place(lane, car, 0.0)


func _pick() -> String:
	var total: int = 0
	for model_name: String in FLEET:
		total += FLEET[model_name][0] as int
	var number: int = _random.randi_range(1, total)
	for model_name: String in FLEET:
		number -= FLEET[model_name][0] as int
		if number <= 0:
			return model_name
	return "hatch"


func _painted(mesh: MeshInstance3D, model_name: String, colour: String) -> StandardMaterial3D:
	var path: String = PAINT % [model_name, colour]
	if not _paint.has(path):
		_paint[path] = (mesh.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		_paint[path].albedo_texture = load(path) as Texture2D
	return _paint[path]


static func _make_solid(model: Node3D, size: AABB) -> void:
	var solid: AnimatableBody3D = AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_layer = CAR_LAYER
	solid.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size.size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = size.get_center()
	solid.add_child(shape)
	model.add_child(solid)


## One beam for both lamps: a spot for each would be two dozen lights.
static func _add_headlights(model: Node3D, half_length: float) -> void:
	var beam: SpotLight3D = SpotLight3D.new()
	beam.name = "Headlights"
	beam.light_color = Color("fff0c8")
	# The ground is lit at a very low angle: anything weaker is not seen on it.
	beam.light_energy = 9.0
	beam.light_volumetric_fog_energy = 0.5
	beam.spot_range = 34.0
	beam.spot_angle = 30.0
	beam.spot_attenuation = 0.8
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 90.0
	beam.distance_fade_length = 20.0
	beam.transform = Transform3D(Basis.looking_at(Vector3(1.0, -0.16, 0.0)), Vector3(half_length + 0.05, 0.9, 0.0))
	model.add_child(beam)
