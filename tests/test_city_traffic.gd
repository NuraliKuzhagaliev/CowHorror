extends GutTest
## The cars on the riverside roads: they keep apart, stop at a red light and for people, and drive away for good when told.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 1.0 / 30.0

var _level: Node3D
var _player: Player
var _near: CityTraffic
var _far: CityTraffic


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_level.story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	_player.set_physics_process(false)
	await wait_physics_frames(4)
	_near = _level.get_node(^"Riverside/Traffic") as CityTraffic
	_far = _level.get_node(^"RiversideFar/Traffic") as CityTraffic


func after_all() -> void:
	_player.free()
	_level.free()


func test_only_the_map_being_played_has_moving_cars() -> void:
	# The highway, the road across the river, and the bridge overhead (map set v23): two lanes each.
	assert_eq(_near.lanes.size(), 6)
	assert_eq(_near.lights.size(), 5)
	assert_eq(_near.car_count(), 6 * _level.EVENING_CARS)
	assert_eq(_far.car_count(), 2 * _level.NIGHT_CARS)
	assert_true(_near.can_process())
	assert_false(_far.can_process())
	assert_false(_far.visible)


func test_somebody_drives_every_car() -> void:
	for model_name: String in CityTraffic.FLEET:
		assert_true(CarPeople.WHEELS.has(model_name), model_name)
	for traffic: CityTraffic in [_near, _far] as Array[CityTraffic]:
		for lane: CityTraffic.Lane in traffic.lanes.values():
			for car: CityTraffic.Car in lane.cars:
				var driver: MeshInstance3D = car.body.get_node_or_null(^"Driver") as MeshInstance3D
				assert_not_null(driver, String(car.body.name))
				if driver == null:
					continue
				var body: MeshInstance3D = car.body.find_children("*_body", "MeshInstance3D", true, false)[0] as MeshInstance3D
				var top: float = driver.position.y + driver.mesh.get_aabb().end.y
				assert_lt(top, body.get_aabb().end.y - 0.02, "%s: the head is under the roof" % body.name)
				assert_lt(driver.position.z, 0.0, "on the left")


func test_cars_keep_apart_and_do_not_run_a_red_light() -> void:
	_near.set_physics_process(false)
	var ran: int = 0
	var touched: int = 0
	for tick: int in 1800:
		var before: Dictionary = {}
		for lane: CityTraffic.Lane in _near.lanes.values():
			for car: CityTraffic.Car in lane.cars:
				before[car] = car.at + car.half_length
		_near._physics_process(STEP)
		for lane: CityTraffic.Lane in _near.lanes.values():
			for index: int in lane.cars.size():
				var car: CityTraffic.Car = lane.cars[index]
				var nose: float = car.at + car.half_length
				for line: float in lane.stops:
					if before[car] < line and nose >= line and _near.signal_of(lane.stops[line]) == CityTraffic.Phase.RED:
						ran += 1
				if index > 0 and lane.cars[index - 1].at - lane.cars[index - 1].half_length < nose:
					touched += 1
	_near.set_physics_process(true)
	assert_eq(ran, 0, "cars over the line on red in a minute")
	# Where a lane was filled two may start close together, they never drive into each other.
	assert_eq(touched, 0, "cars inside each other")


func test_a_car_stops_for_somebody_on_the_road() -> void:
	_far.set_physics_process(false)
	var lane: CityTraffic.Lane = _far.lanes["hw_e"]
	var front: CityTraffic.Car = lane.cars[0]
	var stand: float = front.at + front.half_length + 30.0
	if stand > lane.length - 5.0:
		front = lane.cars[1]
		stand = front.at + front.half_length + 30.0
	_player.global_position = _far.to_global(lane.curve.sample_baked(stand))
	for tick: int in 300:
		_far._physics_process(STEP)
	assert_almost_eq(front.speed, 0.0, 0.2, "it stands")
	assert_lt(front.at + front.half_length, stand - 1.5, "in front of them")
	_player.global_position = _level.spawn_point
	for tick: int in 90:
		_far._physics_process(STEP)
	assert_gt(front.speed, 2.0, "it drives on when the road is free")


## It used to drive through people: its layer was in nobody's mask.
func test_a_car_is_solid_for_players_and_bikes_and_never_pushes_anybody() -> void:
	_far.set_running(true)
	_far.set_physics_process(false)
	var lane: CityTraffic.Lane = _far.lanes["hw_e"]
	var car: CityTraffic.Car = lane.cars[0]
	var way: Vector3 = car.body.global_basis.x
	var across: Vector3 = car.body.global_basis.z
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	await wait_physics_frames(2)
	for walker: CharacterBody3D in [_player, bike] as Array[CharacterBody3D]:
		var beside: Transform3D = Transform3D(walker.global_basis, car.body.global_position + across * 4.0 + Vector3.UP * 0.6)
		var hit: KinematicCollision3D = KinematicCollision3D.new()
		assert_true(walker.test_move(beside, across * -8.0, hit), "%s walks into it" % walker.name)
		assert_eq((hit.get_collider() as Node).name if hit.get_collider() != null else &"", &"Solid", "and it is the car")
	# Somebody steps out right in front of it at full speed.
	car.speed = car.top_speed
	_player.global_position = car.body.global_position + way * (car.half_length + 1.5)
	_far._look_clock = 0.0
	for tick: int in 60:
		_far._physics_process(STEP)
	var left: float = (_player.global_position - car.body.global_position).dot(way) - car.half_length
	assert_between(left, 0.4, 1.6, "it stopped short of them")
	_player.global_position = _level.spawn_point
	_far.set_running(false)


## The lanes are ours (the map has none): every metre of them has to lie on the map's road.
func test_the_lanes_by_the_station_lie_on_the_road() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for lane_name: String in RiversideKit.FAR_LANES:
		var lane: CityTraffic.Lane = _far.lanes[lane_name]
		var off: int = 0
		var at: float = 0.0
		while at < lane.length:
			var point: Vector3 = lane.curve.sample_baked(at)
			at += 4.0
			# West of the seam the road is only scenery, without a floor of its own.
			if point.x < 1361.0:
				continue
			var from: Vector3 = _far.to_global(point)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP, from + Vector3.DOWN, 1))
			if hit.is_empty() or absf((hit["position"] as Vector3).y - from.y) > 0.15:
				off += 1
		assert_eq(off, 0, "%s: points beside the road" % lane_name)


func test_after_the_bridge_the_road_empties() -> void:
	_level.collapse.way_back_gone.emit()
	_far.set_physics_process(false)
	for tick: int in 30 * 240:
		if _far.car_count() == 0:
			break
		_far._physics_process(STEP)
	assert_eq(_far.car_count(), 0)


func test_the_river_flows() -> void:
	for holder: String in ["Riverside", "RiversideFar"]:
		var flowing: int = 0
		for node: Node in _level.get_node(holder).find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			for surface: int in mesh.mesh.get_surface_count():
				var water: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
				flowing += int(water != null and water.shader == RiverWater.SHADER)
		assert_gt(flowing, 0, holder)
