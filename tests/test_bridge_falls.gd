extends GutTest
## Falls at the broken bridge (docs/MAP_EDGES.md): off any part of it one dies at once, the planned jump is safe, a game
## goes on in front of it, and nowhere on or under it one can get stuck.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## On and under the bridge, between the blocks and the far bank; the strip behind the fences is out of reach (world).
const BRIDGE: AABB = AABB(Vector3(-15.0, -14.0, -1110.0), Vector3(95.0, 30.0, 15.5))

var _level: Node3D
var _player: Player
var _deaths: DeathDirector


func before_all() -> void:
	_deaths = DeathDirector.new()
	add_child(_deaths)
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(6)
	_level.story.set_physics_process(false)


func before_each() -> void:
	_deaths.abandon()
	_deaths.reset()
	_player.velocity = Vector3.ZERO


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")


func after_all() -> void:
	_player.free()
	_level.free()
	_deaths.free()


func _stand(model: Vector3, towards: Vector3) -> void:
	_player.velocity = Vector3.ZERO
	_player.global_position = RiversideKit.to_world(model)
	var ahead: Vector3 = RiversideKit.to_world(towards) - _player.global_position
	_player.rotation.y = atan2(-ahead.x, -ahead.z)
	await wait_seconds(FallWatch.GRACE_SECONDS + 0.3)


## Runs ahead off the place it stands on; how many metres lower it ended or died.
func _run_off(seconds: float, hop: bool = false) -> float:
	var from: float = _player.global_position.y
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	for tick: int in int(seconds * 60.0):
		await wait_physics_frames(1)
		if hop and tick == 8:
			_player.velocity.y = sqrt(2.0 * _player.get_gravity().length() * _player.jump_height)
		if _player.is_dead:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return from - _player.global_position.y


func test_whoever_runs_off_the_bridge_dies() -> void:
	var places: Dictionary[String, Array] = {
		"near deck, left": [Vector3(1502.0, 10.6, -44.0), Vector3(1495.0, 10.6, -44.0)],
		"near deck, right": [Vector3(1508.5, 10.6, -44.0), Vector3(1516.0, 10.6, -44.0)],
		"narrow edge, right": [Vector3(1504.4, 11.0, -9.7), Vector3(1512.0, 11.0, -9.7)],
		"far span, left": [Vector3(1499.6, 8.0, 5.0), Vector3(1490.0, 8.0, 5.0)],
		"far span, back": [Vector3(1500.5, 8.0, 4.0), Vector3(1508.0, 8.0, -6.0)],
	}
	for place: String in places:
		_deaths.reset()
		await _stand(places[place][0], places[place][1])
		assert_false(_player.is_dead, "%s: alive on it" % place)
		# Low kerbs stand along the sides.
		await _run_off(4.0, true)
		assert_true(_player.is_dead, "%s: dead below it (at %s)" % [place, RiversideKit.to_model(_player.global_position)])
		_deaths.abandon()


func test_a_rider_dies_too_and_the_bike_comes_back() -> void:
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.return_to(RiversideKit.to_world(Vector3(1505.0, 10.5, -44.0)))
	await wait_seconds(1.5)
	bike.seat(_player)
	await wait_seconds(0.3)
	bike.global_position = RiversideKit.to_world(Vector3(1496.0, 10.0, -35.0))
	await wait_seconds(2.5)
	assert_true(_player.is_dead)
	assert_null(Vehicle.of_peer(1, get_tree()))
	assert_gt(RiversideKit.to_model(bike.global_position).y, 9.0, "the bike is on the bridge again")


func test_the_jump_to_the_far_span_is_safe() -> void:
	for hop: bool in [false, true]:
		await _stand(Vector3(1504.0, 11.0, -6.0), Vector3(1501.5, 8.0, 5.0))
		var metres: float = await _run_off(2.2, hop)
		await wait_seconds(0.5)
		assert_false(_player.is_dead, "hop %s, %.1f m" % [hop, metres])
		assert_between(metres, 1.5, 4.0)
		assert_gt(RiversideKit.to_model(_player.global_position).z, -1.0, "on the far span")


func test_one_fall_restarts_a_team_of_one_from_the_checkpoint() -> void:
	watch_signals(_deaths)
	watch_signals((_level.get_node(MapBounds.NODE_NAME) as MapBounds).falls)
	await _stand(Vector3(1495.0, 10.0, -30.0), Vector3(1490.0, 10.0, -30.0))
	await wait_seconds(1.0)
	assert_true(_player.is_dead)
	assert_signal_emit_count((_level.get_node(MapBounds.NODE_NAME) as MapBounds).falls, "fell", 1)
	await wait_seconds(DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS + 0.5)
	assert_signal_emitted(_deaths, "restart_requested")


func test_a_game_saved_at_the_bridge_goes_on_before_it() -> void:
	var story: RiversideStory = _level.story
	story.set_state({"phase": RiversideStory.Phase.CROSSING})
	await wait_seconds(1.5)
	assert_true(_level.get(&"is_night"))
	assert_eq(story.phase, RiversideStory.Phase.CROSSING)
	assert_false(_player.is_dead)
	assert_true(_player.is_on_floor())
	assert_lt(RiversideKit.to_model(_player.global_position).distance_to(RiversideStory.BEFORE_BRIDGE), 4.0)
	for index: int in _level.BIKE_COUNT:
		var bike: Vehicle = _level.get_node("Bike%d" % index) as Vehicle
		assert_lt(RiversideKit.to_model(bike.global_position).distance_to(RiversideStory.BEFORE_BRIDGE), 9.0, bike.name)


## Last: it takes the edge away.
func test_there_is_nowhere_to_get_stuck_on_or_under_the_bridge() -> void:
	var bounds: MapBounds = _level.get_node(MapBounds.NODE_NAME) as MapBounds
	var way: PackedVector3Array = _level.story.on_ground(RiversideStory.ROUTE_OVER)
	assert_eq(_spots(TrapFinder.traps(bounds, way, BRIDGE)), [], "the whole bridge")
	_level.collapse._apply_way_back_gone()
	await wait_physics_frames(4)
	way = _level.story.on_ground(RiversideStory.ROUTE_OVER.slice(8))
	assert_eq(_spots(TrapFinder.traps(bounds, way, BRIDGE)), [], "its edge gone")


func _spots(found: PackedVector3Array) -> Array[Vector3i]:
	var spots: Array[Vector3i] = []
	for at: Vector3 in found:
		var spot: Vector3i = Vector3i(RiversideKit.to_model(at).round())
		if not spots.has(spot):
			spots.append(spot)
	return spots
