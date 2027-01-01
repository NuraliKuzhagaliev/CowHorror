extends GutTest
## Arman on the ground of the riverside maps: on every way of his he stands on what is there, also while the bridge comes
## down under him; the fence before the bridge; the end of the first location.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DELTA: float = 1.0 / 60.0

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	_story.intro.end()
	await wait_physics_frames(6)


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	_player.free()
	_level.free()


## The largest height of his origin over the ground, or under it, along a way he goes at `speed`.
func _largest_gap(way: PackedVector3Array, speed: float) -> Vector2:
	var friend: RoadFriend = _story.friend
	friend.start(way, speed)
	var worst: Vector2 = Vector2.ZERO
	while friend.is_moving:
		friend.advance(DELTA)
		var floor_y: float = RoadFriend.floor_height(_level.get_world_3d(), friend.global_position, 1.2, 6.0)
		if not is_nan(floor_y):
			worst.x = maxf(worst.x, friend.global_position.y - floor_y)
			worst.y = maxf(worst.y, floor_y - friend.global_position.y)
	return worst


func test_he_never_floats_on_any_way_of_his() -> void:
	_story.set_physics_process(false)
	_story.friend.set_physics_process(false)
	# What made him float: a bike of the players on his way when it was laid.
	(_level.get_node(^"Bike0") as Vehicle).return_to(RiversideKit.ROUTE[1])
	(_level.get_node(^"Bike1") as Vehicle).return_to(RiversideKit.to_world(RiversideStory.ROUTE_FAR[2]))
	(_level.get_node(^"Bike2") as Vehicle).return_to(RiversideKit.to_world(RiversideStory.ROUTE_BACK[3]))
	await wait_physics_frames(30)
	_story.friend.mount()
	for named: Array in [["first", RiversideStory.first_ride(), false], ["far", RiversideStory.ROUTE_FAR, true],
			["back", RiversideStory.ROUTE_BACK, true], ["road", RiversideStory.ROUTE_ROAD, true]]:
		var worst: Vector2 = _largest_gap(_story.on_ground(named[1], named[2]), 8.5)
		gut.p("%s: %.3f m above, %.3f m under" % [named[0], worst.x, worst.y])
		assert_lt(worst.x, 0.12, "%s: above the ground" % named[0])
		assert_lt(worst.y, 0.12, "%s: under the ground" % named[0])


## Riding round somebody on his line he moves over on a road, but not off the edge of the narrow bridge (two real game
## copies, 2026-12-23: he dropped into the river and went on along its bed).
func test_he_passes_nobody_over_the_edge_of_the_bridge() -> void:
	_story.set_physics_process(false)
	_player.set_physics_process(false)
	var friend: RoadFriend = _story.friend
	friend.set_physics_process(false)
	friend.mount()
	await wait_physics_frames(3)
	var most_aside: Dictionary[String, float] = {}
	var lowest: float = 0.0
	for named: String in ["road", "bridge"]:
		var is_road: bool = named == "road"
		var way: PackedVector3Array = _story.on_ground(
			RiversideStory.ROUTE_FAR.slice(0, 3) if is_road else RiversideStory.ROUTE_OVER.slice(0, 6))
		friend.start(way, 2.0)
		most_aside[named] = 0.0
		while friend.is_moving:
			_player.global_position = PathWalker.point_at(way, friend.distance + 2.5)
			friend.advance(DELTA)
			most_aside[named] = maxf(most_aside[named], absf(friend._aside))
			if not is_road:
				lowest = minf(lowest, friend.global_position.y - PathWalker.point_at(way, friend.distance).y)
	assert_gt(most_aside["road"], 0.9, "on the road he goes round them")
	assert_gt(lowest, -0.4, "on the bridge he stays on the deck")


## He crosses while the bridge is down, falls under him as he stands on its end, and goes on: never off it, never up.
func test_the_falling_bridge_takes_him_down_with_it() -> void:
	_story.set_physics_process(false)
	var friend: RoadFriend = _story.friend
	friend.set_physics_process(false)
	_player.global_position = RiversideKit.to_world(RiversideStory.IN_THE_YARD)
	friend.walk_bike(true)
	var way: PackedVector3Array = _story.on_ground(RiversideStory.ROUTE_OVER)
	var hold: float = PathWalker.project(way, _level.collapse.edge_at(Vector3(4.1, -1.0, RiversideStory.HIS_LAST_STOP)).origin)
	for walks_on: bool in [false, true]:
		_level.collapse._apply_state(BridgeCollapse.State.STANDING, 0.0)
		await wait_physics_frames(3)
		friend.start(way, 3.0)
		while friend.distance < hold:
			friend.advance(DELTA)
		_level.collapse._apply_state(BridgeCollapse.State.FALLING, 0.0)
		var highest: float = -INF
		var worst: float = 0.0
		var last: float = friend.global_position.y
		for tick: int in int(BridgeCollapse.fall_seconds() * 60.0) + 40:
			friend.speed = 0.5 if walks_on else 0.0
			friend.advance(DELTA)
			await wait_physics_frames(1)
			highest = maxf(highest, friend.global_position.y - last)
			last = friend.global_position.y
			worst = maxf(worst, _off_the_floor(friend))
		assert_lt(highest, 0.05, "he does not go up (walks on %s)" % walks_on)
		assert_lt(worst, 0.6, "he goes down with it (walks on %s)" % walks_on)
		assert_lt(_off_the_floor(friend), 0.05, "and stands on it")
		friend.speed = RiversideStory.FOLLOWS_AT
		worst = 0.0
		var in_the_air: float = 0.0
		while friend.is_moving:
			friend.advance(DELTA)
			var off: float = _off_the_floor(friend)
			if off >= 100.0:
				in_the_air += friend.speed * DELTA
			else:
				worst = maxf(worst, off)
		assert_lt(in_the_air, 0.2, "a crack between the deck and the far part, no more")
		assert_lt(worst, 0.6, "over the step onto the far part and down the hill (walks on %s)" % walks_on)
		assert_lt(friend.global_position.distance_to(way[way.size() - 1]), 0.5)


func _off_the_floor(friend: RoadFriend) -> float:
	var floor_y: float = RoadFriend.floor_height(_level.get_world_3d(), friend.global_position, 1.2, 12.0)
	return absf(friend.global_position.y - floor_y) if not is_nan(floor_y) else 100.0


## Running, jumping and riding at the fence from the road, everywhere along it: nobody gets onto the bridge.
func test_nobody_passes_the_fence_before_he_opens_it() -> void:
	_story.set_physics_process(false)
	_level.get_node(^"BridgeWalk").set_physics_process(false)
	for x: float in [1500.0, 1501.6, 1503.0, 1505.5, 1507.0, 1509.0, 1511.4]:
		var reached: float = await _run_at_the_bridge(x)
		assert_lt(reached, -56.6, "from x %.1f he got to z %.1f" % [x, reached])
	var walked: PackedVector3Array = []
	WalkFlood.leaks(_level.get_node(MapBounds.NODE_NAME) as MapBounds, [_level.far_spot(0)], -4.4, walked)
	assert_gt(walked.size(), 1000)
	var over: int = 0
	for at: Vector3 in walked:
		over += 1 if RiversideKit.to_model(at).z > -50.0 and RiversideKit.to_model(at).x > 1495.0 and RiversideKit.to_model(at).x < 1520.0 else 0
	assert_eq(over, 0, "and no way round it")
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.return_to(RiversideKit.to_world(Vector3(1505.6, 9.7, -68.0)))
	bike.rotation.y = PathWalker.yaw_of(RiversideKit.to_world(Vector3(1505.6, 0.0, -50.0)) - RiversideKit.to_world(Vector3(1505.6, 0.0, -60.0)))
	bike.seat(_player)
	Input.action_press(&"move_forward")
	await wait_seconds(5.0)
	Input.action_release(&"move_forward")
	assert_lt(RiversideKit.to_model(bike.global_position).z, -57.0, "riding")
	bike.request_exit()
	await wait_physics_frames(5)
	_level.gate.open_at_once()
	await wait_physics_frames(5)
	assert_gt(await _run_at_the_bridge(1505.6), -54.0, "open, the way is free")


## The furthest a player gets who runs and jumps straight at the bridge.
func _run_at_the_bridge(x: float) -> float:
	_player.velocity = Vector3.ZERO
	_player.global_position = RiversideKit.to_world(Vector3(x, 9.8, -62.0))
	var ahead: Vector3 = RiversideKit.to_world(Vector3(x, 0.0, 0.0)) - RiversideKit.to_world(Vector3(x, 0.0, -10.0))
	_player.rotation.y = PathWalker.yaw_of(ahead)
	_player.reset_physics_interpolation()
	await wait_physics_frames(10)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var furthest: float = -INF
	for tick: int in 150:
		if tick % 45 == 30 and _player.is_on_floor():
			_player.velocity.y = sqrt(2.0 * _player.get_gravity().length() * _player.jump_height)
		await wait_physics_frames(1)
		furthest = maxf(furthest, RiversideKit.to_model(_player.global_position).z)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return furthest


func test_he_drags_the_fence_aside_and_they_go_over() -> void:
	var friend: RoadFriend = _story.friend
	_story.scare.skip()
	friend.mount()
	_player.global_position = RiversideKit.to_world(Vector3(1510.0, 9.8, -60.0))
	_story._go(RiversideStory.ROUTE_BACK.slice(4), 0.0, RiversideStory.Phase.TO_BRIDGE)
	assert_false(_level.gate.is_open)
	# Nobody touches it: after a while he does it himself.
	await wait_until(func() -> bool: return _level.gate.is_open, BridgeGate.IDLE_LIMIT + 6.0)
	assert_true(_level.gate.is_open)
	assert_has(_story.narrator.heard, "FR_GATE")
	assert_false(friend.is_riding, "he got off for it")
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.CROSSING, 15.0)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)
	assert_true(friend.is_walking_bike)


func test_a_game_saved_at_the_bridge_finds_the_fence_open() -> void:
	_story.set_state({"phase": RiversideStory.Phase.CROSSING})
	assert_true(_level.gate.is_open)


func test_the_picture_changes_when_the_last_one_is_over_the_line() -> void:
	_story.set_physics_process(false)
	_player.set_physics_process(false)
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child_autofree(late)
	# Nobody is really connected as peer 2.
	late.set_multiplayer_authority(1)
	late.set_physics_process(false)
	late.global_position = Vector3(-24.0, 0.3, _level.CUT_Z + 20.0)
	_player.global_position = Vector3(-18.0, 0.3, _level.CUT_Z - 10.0)
	await wait_seconds(1.5)
	assert_almost_eq(_level._black.color.a, 0.0, 0.001, "one is still behind the line: nothing happens")
	late.global_position = Vector3(-20.0, 0.3, _level.CUT_Z - 1.0)
	await wait_seconds(0.6)
	assert_eq(_level._black.color.a, 1.0, "a hard cut")
	await wait_seconds(1.6)
	assert_almost_eq(_level._black.color.a, 0.0, 0.001, "and the picture is there again")
	assert_true(_level.is_night)


## Standing on the pedals one is far ahead of the others and of what is being said: the night comes all the same, long before
## the end of the path, and he is asked before he answers.
func test_nobody_outruns_the_night() -> void:
	_story.set_physics_process(false)
	_player.set_physics_process(false)
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child_autofree(late)
	# Nobody is really connected as peer 2.
	late.set_multiplayer_authority(1)
	late.set_physics_process(false)
	late.global_position = Vector3(-24.0, 0.3, _level.CUT_Z + 30.0)
	_story.phase = RiversideStory.Phase.RIDE
	_story._line = 1
	_level._quiet = 0.0
	_story.talk.play(ChapterOneTalks.RIDE_2, _player.global_position)
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.set_physics_process(false)
	bike.occupants[0] = 1
	_player.global_position = Vector3(-14.0, 0.3, _level.LAST_Z + 2.0)
	await wait_physics_frames(5)
	assert_false(_level._is_cutting, "not yet")
	_player.global_position.z = _level.LAST_Z - 0.5
	await wait_physics_frames(3)
	assert_true(_level._is_cutting, "here at the latest")
	assert_true(_story.narrator.heard.has("S2_FAR_ASK"), "somebody asks")
	assert_lt(_story.talk.until_the_next() + 3.5, (_level.LAST_Z - 10.0) / BikeDash.SPEED, "asked and answered before the path is over")
	assert_eq(_level.find_children("EndFence*", "", true, false).size() + _level.find_children("EndRail*", "", true, false).size(), 0)


func test_an_idle_one_does_not_hold_the_change_up_for_ever() -> void:
	_story.set_physics_process(false)
	_player.set_physics_process(false)
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child_autofree(late)
	# Nobody is really connected as peer 2.
	late.set_multiplayer_authority(1)
	late.set_physics_process(false)
	late.global_position = Vector3(-24.0, 0.3, _level.CUT_Z + 20.0)
	_player.global_position = Vector3(-18.0, 0.3, _level.CUT_Z - 10.0)
	await wait_seconds(1.2)
	assert_false(_level.is_night, "one is still behind the line")
	_level._patience.waited = TeamPatience.SECONDS - 0.1
	await wait_seconds(2.0)
	assert_true(_level.is_night)


func test_one_who_explores_is_not_brought_over_the_line() -> void:
	_story.set_physics_process(false)
	_player.set_physics_process(false)
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child_autofree(late)
	# Nobody is really connected as peer 2.
	late.set_multiplayer_authority(1)
	late.set_physics_process(false)
	late.global_position = Vector3(-24.0, 0.3, _level.CUT_Z + 20.0)
	_player.global_position = Vector3(-18.0, 0.3, _level.CUT_Z - 10.0)
	await wait_seconds(1.2)
	assert_false(_level.is_night, "one is still behind the line")
	late.global_position += Vector3(2.0, 0.0, 0.0)
	_level._patience.waited = TeamPatience.SECONDS - 0.3
	await wait_physics_frames(3)
	late.global_position += Vector3(2.0, 0.0, 0.0)
	await wait_seconds(2.0)
	assert_false(_level.is_night, "still on their way round the map")
	_level._patience.waited = TeamPatience.ACTIVE_SECONDS
	await wait_seconds(2.0)
	assert_true(_level.is_night, "four minutes are enough")


func test_nothing_of_the_cow_is_heard_on_these_maps() -> void:
	assert_true(_story.dread_cow_unheard())
	_story._go(RiversideStory.ROUTE_ROAD, 0.0, RiversideStory.Phase.TO_SKIP)
	_story.tick(DELTA)
	assert_true(_story.dread_cow_unheard(), "she is first heard on the embankment")


func test_the_sign_is_ahead_where_they_get_on_and_the_embankment_is_walked() -> void:
	var board: Node3D = _level.find_child("sign_directions", true, false) as Node3D
	assert_not_null(board, "the artist's blue sign: VILLAGE, straight on")
	var foot: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_OVER[RiversideStory.ROUTE_OVER.size() - 1])
	assert_true(WalkBikeZone.covers(get_tree(), foot + Vector3.UP * 0.5))
	assert_true(_level.has_phone_signal(), "the phone works on this side of the river")
	_level.let_them_ride()
	assert_false(WalkBikeZone.covers(get_tree(), foot + Vector3.UP * 0.5))