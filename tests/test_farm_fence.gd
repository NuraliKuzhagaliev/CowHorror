extends GutTest
## The farm has two ways in (docs/MAP_EDGES.md): the gate and the gap under the fence, which a crouched body gets
## through and a standing one, or one walking a bike, does not. The host tells who is still outside.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

## Where each side runs (z for south and north, x for west and east) and which way is out.
const SIDES: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(-110.0, -1.0), Vector2(0.0, -1.0), Vector2(140.0, 1.0)]

var _level: Node3D
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.hunters.process_mode = Node.PROCESS_MODE_DISABLED


func after_each() -> void:
	for action: StringName in [&"move_forward", &"crouch", &"sprint"]:
		Input.action_release(action)
	var push: BikePush = (_level.get_node(^"Bike0") as Vehicle).get_node_or_null(BikePush.NODE_NAME) as BikePush
	if push != null and push.pusher != 0:
		push.release()
	await wait_physics_frames(2)


func after_all() -> void:
	_player.free()
	_level.free()


## In front of the gap, on the ground.
func _at_the_gap(out: float = FarmFence.WAIT_OUT) -> Vector3:
	return Vector3(FarmFence.GAP_AT.x, 0.4, FarmFence.GAP_AT.y + out)


func _across(side: int, along: float, height: float) -> bool:
	var line: Vector2 = SIDES[side]
	var out: Vector3 = Vector3(0.0, 0.0, line.y) if side < 2 else Vector3(line.y, 0.0, 0.0)
	var on: Vector3 = Vector3(along, height, line.x) if side < 2 else Vector3(line.x, height, along)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(on - out * 3.0, on + out * 3.0)
	query.exclude = [_player.get_rid()]
	return not _level.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## All the way round, every quarter of a metre and at three heights (the lowest stretch is some 1.9 m high): only the gap is open, and only down low.
func test_the_fence_is_closed_all_round_and_only_the_gap_stays_open_below() -> void:
	var open_at: Array[String] = []
	# One ray may find a crack between two slabs; a body needs two of them side by side.
	var last_open: Dictionary[float, bool] = {}
	for side: int in SIDES.size():
		var along: float = 0.5
		while along < (140.0 if side < 2 else 110.0) - 0.4:
			var place: float = along if side < 2 else -along
			var off: float = absf(place - FarmFence.GAP_AT.x) if side == 0 else INF
			for height: float in [0.5, 1.0, 1.6]:
				var is_open: bool = not _across(side, place, height)
				if off < FarmFence.GAP_WIDTH * 0.5 - 0.06:
					assert_eq(is_open, height < FarmFence.GAP_HEIGHT, "the gap at %.2f, %.1f m up" % [place, height])
				elif is_open and last_open.get(height, false) and off > FarmFence.GAP_WIDTH * 0.5 + 0.3:
					open_at.append("side %d at %.2f, %.1f m up" % [side, place, height])
				last_open[height] = is_open
			along += 0.25
	assert_eq(open_at.size(), 0, ", ".join(open_at.slice(0, 12)))


func test_the_wait_began_with_the_team_at_the_gap() -> void:
	# before_all put the player at the spawn, and nobody has crawled in yet (tests run in this order).
	assert_true(_level.fence.is_waiting)


func test_outside_and_inside() -> void:
	assert_false(FarmFence.is_inside(_level.spawn_point), "the team waits outside")
	assert_true(FarmFence.is_inside(FarmFence.inside_spot()))
	assert_true(FarmFence.is_inside(SteppeKit.marker(_level.farm, "marker_house_main_door")))
	assert_eq(_level.hunters.corn_for(_player), FarmsteadRules.Corn.SAFE, "she lets them come")
	assert_eq(FarmFence.current, _level.fence)
	assert_true(_level.is_outside_fence(_level.spawn_point))
	assert_false(_level.is_outside_fence(FarmFence.inside_spot()))
	assert_almost_eq(Vector2(_level.gap_point.x, _level.gap_point.z), FarmFence.GAP_AT, Vector2.ONE * 1.3)


func test_the_team_comes_with_its_bikes_far_out_in_the_corn() -> void:
	assert_gt(_level.spawn_point.z, 80.0)
	for index: int in _level.BIKE_COUNT:
		var bike: Vehicle = _level.get_node("Bike%d" % index) as Vehicle
		assert_lt(bike.global_position.distance_to(_level.spawn_point), 9.0, bike.name)
	assert_false(_level.is_near_gap(_level.spawn_point), "the minute at the fence has not begun")
	assert_true(_level.is_near_gap(_level.gap_point))


## From the corn, standing up a body stops at the fence, crouched it is in the yard.
func test_one_crouches_through_the_gap_and_the_host_is_told() -> void:
	watch_signals(_level.fence)
	_player.respawn.rpc_id(1, _at_the_gap())
	await wait_physics_frames(3)
	assert_has(_level.fence.outside(), _player)
	Input.action_press(&"move_forward")
	await wait_seconds(4.0)
	assert_false(FarmFence.is_inside(_player.global_position), "standing: stopped at %s" % _player.global_position)
	Input.action_press(&"crouch")
	await wait_seconds(4.0)
	assert_true(FarmFence.is_inside(_player.global_position), "crouched: in the yard at %s" % _player.global_position)
	assert_signal_emitted_with_parameters(_level.fence, "crawled_in", [_player])
	assert_does_not_have(_level.fence.outside(), _player)
	assert_signal_emitted(_level.fence, "everyone_in")
	assert_false(_level.fence.is_waiting)


func test_a_bike_does_not_go_through() -> void:
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	_player.respawn.rpc_id(1, _at_the_gap())
	bike.return_to(_at_the_gap() + Vector3(0.4, 0.0, -0.4))
	await wait_physics_frames(4)
	assert_true((bike.get_node(BikePush.NODE_NAME) as BikePush).take(_player), "walks the bike")
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await wait_seconds(5.0)
	assert_false(FarmFence.is_inside(bike.global_position), "the bike stays outside, at %s" % bike.global_position)
	assert_false(FarmFence.is_inside(_player.global_position), "and so does whoever walks it")


func test_a_rider_gets_off_in_front_of_the_fence() -> void:
	var bike: Vehicle = _level.get_node(^"Bike1") as Vehicle
	_player.respawn.rpc_id(1, _at_the_gap())
	bike.return_to(_at_the_gap() + Vector3(0.0, 0.1, 0.5))
	await wait_physics_frames(4)
	bike.seat(_player)
	await wait_physics_frames(2)
	Input.action_press(&"move_forward")
	await wait_seconds(5.0)
	assert_null(Vehicle.of_peer(1, get_tree()), "on foot")
	assert_false(FarmFence.is_inside(bike.global_position))
