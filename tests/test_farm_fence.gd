extends GutTest
## The farm has two ways in (docs/MAP_EDGES.md): the gate and the gap under the fence, which a crouched body gets
## through and a standing one, or one walking a bike, does not. The host tells who is still outside.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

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


func _across(side: int, along: float, height: float) -> bool:
	var line: Vector2 = FarmFence.SIDES[side]
	var out: Vector3 = Vector3(0.0, 0.0, line.y) if side < 2 else Vector3(line.y, 0.0, 0.0)
	var on: Vector3 = Vector3(along, height, line.x) if side < 2 else Vector3(line.x, height, along)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(on - out * 3.0, on + out * 3.0)
	query.exclude = [_player.get_rid()]
	return not _level.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func test_every_old_hole_is_closed_and_only_the_gap_stays_open_below() -> void:
	for hole: Vector3 in FarmFence.HOLES:
		var step: float = hole.y
		while step <= hole.z:
			var off: float = absf(step - FarmFence.GAP_AT.x) if int(hole.x) == 0 else INF
			var is_gap: bool = off < FarmFence.GAP_WIDTH * 0.5
			if absf(off - FarmFence.GAP_WIDTH * 0.5) < 0.06:
				# Right on the edge of the gap a ray may go either way.
				step += 0.25
				continue
			for height: float in [0.4, 1.0, 1.6, 2.4, 3.2]:
				var open_here: bool = is_gap and height < FarmFence.GAP_HEIGHT
				assert_eq(_across(int(hole.x), step, height), not open_here, "side %d at %.2f, %.1f m up" % [int(hole.x), step, height])
			step += 0.25


func test_the_wait_began_with_the_team_at_the_gap() -> void:
	# before_all put the player at the spawn, and nobody has crawled in yet (tests run in this order).
	assert_true(_level.fence.is_waiting)


func test_outside_and_inside() -> void:
	assert_false(FarmFence.is_inside(_level.spawn_point), "the team waits outside")
	assert_true(FarmFence.is_inside(FarmFence.inside_spot()))
	assert_true(FarmFence.is_inside(SteppeKit.marker(_level.farm, "marker_house_main_door")))
	assert_eq(FarmsteadRules.corn_at(_level.spawn_point), FarmsteadRules.Corn.SAFE)
	assert_eq(FarmFence.current, _level.fence)
	assert_true(_level.is_outside_fence(_level.spawn_point))
	assert_false(_level.is_outside_fence(FarmFence.inside_spot()))
	assert_almost_eq(Vector2(_level.gap_point.x, _level.gap_point.z), FarmFence.GAP_AT, Vector2.ONE * 0.01)


## From the corn, standing up a body stops at the fence, crouched it is in the yard.
func test_one_crouches_through_the_gap_and_the_host_is_told() -> void:
	watch_signals(_level.fence)
	_player.respawn.rpc_id(1, _level.spawn_point)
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
	_player.respawn.rpc_id(1, _level.spawn_point)
	bike.return_to(_level.spawn_point + Vector3(0.4, 0.0, -0.4))
	await wait_physics_frames(4)
	assert_true((bike.get_node(BikePush.NODE_NAME) as BikePush).take(_player), "walks the bike")
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await wait_seconds(5.0)
	assert_false(FarmFence.is_inside(bike.global_position), "the bike stays outside, at %s" % bike.global_position)
	assert_false(FarmFence.is_inside(_player.global_position), "and so does whoever walks it")


func test_a_rider_gets_off_in_front_of_the_fence() -> void:
	var bike: Vehicle = _level.get_node(^"Bike1") as Vehicle
	_player.respawn.rpc_id(1, _level.spawn_point)
	bike.return_to(_level.spawn_point + Vector3(0.0, 0.1, 0.5))
	await wait_physics_frames(4)
	bike.seat(_player)
	await wait_physics_frames(2)
	Input.action_press(&"move_forward")
	await wait_seconds(5.0)
	assert_null(Vehicle.of_peer(1, get_tree()), "on foot")
	assert_false(FarmFence.is_inside(bike.global_position))


func test_the_team_waits_at_the_gap_with_the_bikes() -> void:
	for index: int in _level.BIKE_COUNT:
		var bike: Vehicle = _level.get_node("Bike%d" % index) as Vehicle
		assert_false(FarmFence.is_inside(bike.global_position), bike.name)
		assert_lt(bike.global_position.distance_to(_level.spawn_point), 9.0, bike.name)
	assert_lt(_level.spawn_point.distance_to(Vector3(FarmFence.GAP_AT.x, 0.0, FarmFence.GAP_AT.y)), FarmFence.WAIT_OUT + 0.5)
	var point: Checkpoint = _level.get_node(^"Checkpoint0") as Checkpoint
	assert_false(FarmFence.is_inside(point.global_position), "a restart puts the team back at the gap")
