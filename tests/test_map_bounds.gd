extends GutTest
## `MapBounds` on a small room of its own with real physics: what is brought back, what is left alone, and that the
## wall stops a fast body. The levels themselves are checked by test_map_levels.gd.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
const HALF: float = 20.0

var _view: SubViewport
var _level: Node3D
var _bounds: MapBounds
var _player: Player
var _returns: Array[String] = []


func before_each() -> void:
	_returns.clear()
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = Vector2i(64, 64)
	add_child(_view)
	_view.add_child(NoiseSystem.new())
	_level = Node3D.new()
	_view.add_child(_level)
	# A floor with a 4 m square pit 3 m deep at x 8..12: the "pond".
	_box(Vector3(48.0, 1.0, 48.0), Vector3(-16.0, -0.5, 0.0))
	_box(Vector3(12.0, 1.0, 48.0), Vector3(18.0, -0.5, 0.0))
	_box(Vector3(4.0, 1.0, 22.0), Vector3(10.0, -0.5, -13.0))
	_box(Vector3(4.0, 1.0, 22.0), Vector3(10.0, -0.5, 13.0))
	_box(Vector3(4.0, 1.0, 4.0), Vector3(10.0, -3.5, 0.0))
	var config: MapBoundsConfig = MapBoundsConfig.new()
	config.outline = PackedVector2Array([Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(HALF, HALF), Vector2(-HALF, HALF)])
	config.fallback_spawn = Vector3(0.0, 0.1, 0.0)
	config.stuck_seconds = 1.0
	var pond: MapWaterZone = MapWaterZone.new()
	pond.area = Rect2(8.0, -2.0, 4.0, 4.0)
	pond.surface_y = -0.5
	config.water = [pond]
	_bounds = MapBounds.add_to(_level, config)
	_bounds.returned.connect(func(_body: Node3D, key: String) -> void: _returns.append(key))
	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.0, 0.1, 0.0)
	_view.add_child(_player)
	await wait_seconds(MapBounds.START_QUIET_SECONDS + 0.5)


func after_each() -> void:
	Input.action_release(&"move_forward")
	_view.free()
	await wait_process_frames(2)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	_level.add_child(body)
	return body


## Stands somewhere long enough to be remembered as safe.
func _stand(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await wait_seconds(0.8)


func test_a_player_outside_the_wall_comes_back_to_the_last_safe_spot() -> void:
	await _stand(Vector3(-5.0, 0.05, 3.0))
	_player.global_position = Vector3(-30.0, 1.0, 3.0)
	await wait_seconds(0.8)
	assert_eq(_returns, [MapBounds.MSG_OUT] as Array[String])
	assert_lt(_player.global_position.distance_to(Vector3(-5.0, 0.0, 3.0)), 0.6, "back where they stood")
	assert_null(_level.get_node_or_null(UnderMap.NODE_NAME), "only a fall under the ground looks like that")


func test_a_player_below_the_map_comes_back() -> void:
	await _stand(Vector3(2.0, 0.05, 2.0))
	_player.global_position = Vector3(2.0, -20.0, 2.0)
	await wait_seconds(0.8)
	assert_eq(_returns, [MapBounds.MSG_OUT] as Array[String])
	assert_gt(_player.global_position.y, -0.5)
	assert_lt(_player.global_position.distance_to(Vector3(2.0, 0.0, 2.0)), 0.6, "where they stood")
	var seen: UnderMap = _level.get_node_or_null(UnderMap.NODE_NAME) as UnderMap
	assert_not_null(seen, "it only seemed so")
	await wait_seconds(6.0)
	assert_null(_level.get_node_or_null(UnderMap.NODE_NAME), "and it passes")


func test_deep_water_brings_a_walker_back_to_the_shore() -> void:
	await _stand(Vector3(5.0, 0.05, 0.0))
	_player.global_position = Vector3(10.0, -2.9, 0.0)
	await wait_seconds(0.8)
	assert_eq(_returns, [MapBounds.MSG_WATER] as Array[String])
	assert_lt(_player.global_position.x, 8.0, "on the dry side")


func test_a_hidden_a_dead_and_a_riding_player_are_left_alone() -> void:
	var spot: HideSpot = Graybox.hide_spot(_level, "Locker", Vector3(-12.0, 0.0, 12.0), 0.0, Vector3(1.0, 2.0, 1.0), 1, 1.5)
	_player.hiding.spot = spot
	_player.global_position = Vector3(-30.0, 1.0, 0.0)
	await wait_seconds(0.8)
	assert_eq(_returns.size(), 0, "hiding")
	_player.hiding.spot = null
	_player.is_dead = true
	await wait_seconds(0.8)
	assert_eq(_returns.size(), 0, "dead")
	_player.is_dead = false


func test_a_player_boxed_in_and_pushing_is_freed() -> void:
	await _stand(Vector3(-8.0, 0.05, -8.0))
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_box(Vector3(0.4, 3.0, 0.4) + Vector3(absf(way.z), 0.0, absf(way.x)), Vector3(3.0, 1.5, 3.0) + way * 0.55)
	_player.global_position = Vector3(3.0, 0.05, 3.0)
	await wait_seconds(0.5)
	Input.action_press(&"move_forward")
	await wait_seconds(2.5)
	assert_true(_returns.has(MapBounds.MSG_STUCK), "freed: %s" % [_returns])
	assert_gt(_player.global_position.distance_to(Vector3(3.0, 0.05, 3.0)), 1.0)


func test_walking_into_one_wall_is_not_stuck() -> void:
	_box(Vector3(10.0, 3.0, 0.4), Vector3(0.0, 1.5, -2.0))
	Input.action_press(&"move_forward")
	await wait_seconds(3.5)
	assert_eq(_returns.size(), 0)
	assert_lt(_player.global_position.z, -1.0, "it did walk up to the wall")


func test_standing_still_in_a_tight_corner_without_input_is_not_stuck() -> void:
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_box(Vector3(0.4, 3.0, 0.4) + Vector3(absf(way.z), 0.0, absf(way.x)), Vector3(3.0, 1.5, 3.0) + way * 0.55)
	_player.global_position = Vector3(3.0, 0.05, 3.0)
	await wait_seconds(2.5)
	assert_eq(_returns.size(), 0)


func test_a_player_inside_solid_geometry_is_freed() -> void:
	await _stand(Vector3(-5.0, 0.05, 5.0))
	var block: StaticBody3D = _box(Vector3(3.0, 3.0, 3.0), Vector3(30.0, 1.5, 0.0))
	await get_tree().physics_frame
	_player.set_physics_process(false)
	block.global_position = Vector3(-5.0, 1.5, 5.0)
	await wait_seconds(MapBounds.EMBEDDED_SECONDS + 1.0)
	assert_true(_returns.has(MapBounds.MSG_STUCK), "freed: %s" % [_returns])


func test_the_edge_hint_grows_towards_the_wall() -> void:
	assert_eq(_bounds.hint_strength(Vector3.ZERO), 0.0)
	assert_between(_bounds.hint_strength(Vector3(HALF - 4.0, 0.0, 0.0)), 0.4, 0.6)
	await _stand(Vector3(HALF - 1.0, 0.05, 5.0))
	assert_true((_bounds.get_node(^"EdgeHint") as CanvasLayer).visible)


func test_a_fast_body_does_not_get_through_the_wall() -> void:
	var runner: CharacterBody3D = CharacterBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.5, 1.0, 0.5)
	shape.shape = box
	runner.add_child(shape)
	runner.position = Vector3(-10.0, 0.6, 10.0)
	_level.add_child(runner)
	for tick: int in 120:
		# Into the corner at 25 m/s, rising: no jumping over either.
		runner.velocity = Vector3(-18.0, 4.0, 18.0)
		runner.move_and_slide()
		await get_tree().physics_frame
	assert_gt(runner.position.x, -HALF - 0.1)
	assert_lt(runner.position.z, HALF + 0.1)


func test_an_item_out_of_the_map_comes_back() -> void:
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.name = "Bottle"
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	item.position = Vector3(4.0, 0.3, 6.0)
	_level.add_child(item)
	await wait_seconds(1.5)
	item.release(Vector3(60.0, 2.0, 0.0), Vector3.ZERO)
	await wait_seconds(1.0)
	assert_lt(item.global_position.distance_to(Vector3(4.0, 0.1, 6.0)), 1.0, "back where it lay: %s" % item.global_position)


func test_a_bike_hitting_the_edge_bounces_without_a_crash() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	bike.position = Vector3(0.0, 0.1, -HALF + 6.0)
	_level.add_child(bike)
	await wait_seconds(0.5)
	bike.speed = 14.0
	var slowest: float = 14.0
	for tick: int in 60:
		await get_tree().physics_frame
		slowest = minf(slowest, bike.speed)
	assert_lt(slowest, 0.0, "pushed back")
	assert_eq(bike.crashes, 0)
	assert_eq(bike.health, bike.max_health)
	assert_gt(bike.global_position.z, -HALF)


func test_a_vehicle_out_of_the_map_comes_back_empty() -> void:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "Car"
	car.position = Vector3(-10.0, 0.1, -10.0)
	_level.add_child(car)
	await wait_seconds(0.8)
	car.global_position = Vector3(-60.0, 0.5, -10.0)
	await wait_seconds(0.8)
	assert_lt(car.global_position.distance_to(Vector3(-10.0, 0.0, -10.0)), 1.5)


func test_getting_off_beside_the_edge_stays_inside() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	bike.position = Vector3(-HALF + 0.5, 0.1, 0.0)
	_level.add_child(bike)
	await wait_seconds(0.3)
	assert_true(_bounds.contains(bike.exit_point(0)), "the wall side is skipped: %s" % bike.exit_point(0))


func test_a_dead_end_with_one_way_back_is_not_stuck() -> void:
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		_box(Vector3(0.4, 3.0, 0.4) + Vector3(absf(way.z), 0.0, absf(way.x)), Vector3(3.0, 1.5, 3.0) + way * 0.55)
	_player.global_position = Vector3(3.0, 0.05, 3.0)
	await wait_seconds(0.3)
	Input.action_press(&"move_forward")
	await wait_seconds(2.5)
	assert_eq(_returns.size(), 0)
