extends GutTest
## The locusts that break the fence on the way to the lone tree: nobody rides through them, everybody gets away, the night
## is silent afterwards, and a checkpoint behind them finds the fence broken.

var _level: Node3D
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	await wait_seconds(0.4)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.global_position = _level.get(&"spawn_point") as Vector3
	await wait_physics_frames(4)
	_story().set_physics_process(false)


func _story() -> SteppeStory:
	return _level.get(&"story") as SteppeStory


## The story and the swarm's own clock go on together.
func _tick(seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		_story().tick(0.05)
		_story().friend.advance(0.05)
		_story().swarm._process(0.05)


func _ride() -> LocustSwarm:
	_tick(SteppeStory.SEAT_DELAY + 0.2)
	assert_eq(_story().phase, SteppeStory.Phase.RIDE)
	return _story().swarm


func _come_before_it(swarm: LocustSwarm) -> void:
	_story()._is_moo_talked = true
	_story().talk.stop()
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	for step: int in 600:
		if swarm.state == LocustSwarm.State.BURST:
			return
		bike.global_position = PathWalker.point_at(_story()._route, maxf(_story().friend.distance - 5.0, 0.0)) + Vector3.UP * 0.3
		_player.global_position = bike.global_position
		_tick(0.1)


func test_it_stands_across_the_road_at_the_old_fence() -> void:
	var swarm: LocustSwarm = _story().swarm
	assert_almost_eq(swarm.spot.x, LocustSwarm.AT_X, 1.0)
	assert_gt(swarm.global_basis.x.x, 0.9, "its X is the way the team rides")
	assert_gt(swarm.fence._pieces.size(), 30, "posts of the map and boards")
	assert_false(swarm.fence.is_broken)
	assert_almost_eq(swarm.height_at(Vector3.ZERO), 0.0, 0.4, "the road is under it")


func test_he_stops_before_it_and_nobody_rides_through_until_it_is_over() -> void:
	var swarm: LocustSwarm = _ride()
	_come_before_it(swarm)
	assert_eq(swarm.state, LocustSwarm.State.BURST)
	_tick(FenceBreak.GROANS + 1.0)
	assert_true(swarm.is_blocking())
	assert_true(swarm.fence.is_broken)
	# He was telling them something, beside them: now he stands with them, a little ahead, and not alone farther on.
	var friend_x: float = swarm.to_local(_story().friend.global_position).x
	assert_between(friend_x, -LocustSwarm.BREAKS_FROM, -LocustSwarm.HALF_WIDE, "he stands before it")
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	assert_almost_eq(bike._held_to, 0.0, 0.01, "the bike is braked")
	assert_false(bike._held_tells, "and nobody is told that they are far ahead")
	_tick(4.0)
	assert_almost_eq(swarm.to_local(_story().friend.global_position).x, friend_x, 1.5, "he waits")
	_tick(LocustSwarm.OVER_AT)
	assert_true(swarm.is_over())
	assert_false(swarm.is_blocking())
	_tick(3.0)
	assert_true(_story().friend.is_moving, "and rides on")


func test_the_insects_swell_and_then_not_one_is_heard() -> void:
	var swarm: LocustSwarm = _ride()
	assert_almost_eq(float(_level.call(&"insect_share")), 1.0, 0.01)
	_come_before_it(swarm)
	assert_gt(swarm.insect_share(), 1.2, "louder than ever")
	_tick(FenceBreak.GROANS + 0.5)
	assert_eq(swarm.insect_share(), 0.0)
	_tick(LocustSwarm.OVER_AT + 5.0)
	assert_eq(float(_level.call(&"insect_share")), 0.0, "silence for the rest of the night")


func test_the_broken_fence_lies_flat_on_the_ground() -> void:
	var swarm: LocustSwarm = _story().swarm
	swarm.skip()
	assert_true(swarm.is_over())
	for piece: FenceBreak.Piece in swarm.fence._pieces:
		var floor_at: float = swarm.height_at(piece.at.origin)
		assert_between(piece.at.origin.y - floor_at, -0.3, 0.9, "nothing hangs in the air")
		var long: Vector3 = piece.at.basis.x if piece.size.x >= piece.size.y else piece.at.basis.y
		assert_lt(absf(long.normalized().y), 0.5, "nothing stands upright")
	assert_false(swarm._swarm.visible)
	assert_true(swarm._dead.visible)


func test_a_checkpoint_behind_it_knows_that_it_is_over() -> void:
	_story().set_state({"phase": int(SteppeStory.Phase.MENDED)})
	assert_true(_story().swarm.is_over())


func test_the_swarm_is_thick_in_the_middle_and_gone_at_the_end() -> void:
	assert_eq(LocustSwarm.thickness(-1.0), 0.0)
	assert_almost_eq(LocustSwarm.thickness(4.0), 1.0, 0.01)
	assert_eq(LocustSwarm.thickness(LocustSwarm.OVER_AT), 0.0)
