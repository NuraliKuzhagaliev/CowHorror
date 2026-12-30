extends GutTest
## Chapter 1 on the new maps: the friend rides ahead, leaves his bike at the station, locks himself in the toilet,
## runs out frightened, and the players who look in find nothing.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(6)


func after_all() -> void:
	_player.free()
	_level.free()


func _wait_for(phase: RiversideStory.Phase, seconds: float) -> void:
	for tick: int in int(seconds * 60.0):
		if _story.phase == phase:
			return
		await wait_physics_frames(1)


## The ways he takes on foot and on the bike go through open air, not through walls.
func test_his_ways_go_through_no_wall() -> void:
	var door: Door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	door.swing(true, RiversideKit.to_world(RiversideStory.WAY_IN[3]), 0.0)
	_level.get_node(^"RiversideFar/ShopDoor").set_physics_process(false)
	var glass: Door = _story.shop_door
	glass.swing(true, RiversideKit.to_world(RiversideStory.PARKING), 0.0)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for named: Array in [["first", RiversideStory.first_ride().slice(1), false], ["far", RiversideStory.ROUTE_FAR, true], ["toilet", RiversideStory.WAY_IN, true],
			["wait", RiversideStory.WAY_TO_WAIT, true], ["cashier", CashierScare.WALK, true]]:
		var way: PackedVector3Array = _story.on_ground(named[1], named[2])
		var hits: PackedStringArray = []
		for index: int in way.size() - 1:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				way[index] + Vector3.UP * 0.9, way[index + 1] + Vector3.UP * 0.9, 1)
			# The gate behind the counter opens before the cashier only.
			query.exclude = [_player.get_rid(), (_story.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()] + _staff_gate()
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				hits.append("%s %s" % [hit["position"], (hit["collider"] as Node).name])
		assert_eq(hits.size(), 0, "%s way: %s" % [named[0], "; ".join(hits.slice(0, 4))])
	door.swing(false, RiversideKit.to_world(RiversideStory.WAY_IN[3]), 0.0)
	glass.swing(false, RiversideKit.to_world(RiversideStory.PARKING), 0.0)
	_level.get_node(^"RiversideFar/ShopDoor").set_physics_process(true)


func test_the_ride_the_station_and_the_scare() -> void:
	await wait_seconds(4.0)
	assert_eq(_story.phase, RiversideStory.Phase.GATHER, "nobody is on a bike yet: he waits")
	assert_false(_story.friend.is_riding, "on his feet beside his bike")
	assert_true(_story.friend.films, "with the camera up")
	await wait_seconds(BridgeIntro.LIST_AT + 2.5)
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(_player)
	await _wait_for(RiversideStory.Phase.RIDE, 3.0)
	assert_eq(_story.phase, RiversideStory.Phase.RIDE, "somebody sits in the saddle: he does not hold them up")
	assert_true(_story.friend.is_riding)
	assert_has(_story.narrator.heard, "S1_YES")
	var from: Vector3 = _story.friend.global_position
	await wait_seconds(3.0)
	assert_gt(_story.friend.global_position.distance_to(from), 3.0, "he moves off first")
	await wait_seconds(6.0)
	assert_has(_story.narrator.heard, "S1_PLAN_3", "the plan is told on the way")
	_level.cut_to_far()
	await wait_seconds(7.5)
	assert_has(_story.narrator.heard, "S2_CUT", "his sentence is cut off")
	assert_eq(_story.phase, RiversideStory.Phase.FAR_RIDE)
	var ridden: Vehicle = Vehicle.of_peer(1, get_tree())
	assert_not_null(ridden, "the team arrives in the saddle")
	ridden.request_exit()
	await wait_physics_frames(6)
	# The long ride itself is skipped; the last metres he does on his own (test_arman_arrives).
	_story.friend.distance = PathWalker.length(_story.on_ground(RiversideStory.ROUTE_FAR)) - 3.0
	_player.global_position = RiversideKit.to_world(RiversideStory.PARKING) + Vector3.UP * 0.3
	await _wait_for(RiversideStory.Phase.SHOPPING, 5.0)
	assert_false(_story.friend.is_riding, "he left the bike at the station")
	var door: Door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	_story.inside_seconds = 3.0
	assert_true(door.is_locked, "the toilet is locked")
	# The shop itself is in test_station_shop: here it is paid for.
	_story.friend.halt()
	_story.friend.place(RiversideKit.to_world(RiversideStory.WAY_TO_WAIT[2]), 0.0)
	_story.scare.skip()
	_player.global_position = RiversideKit.to_world(AzsShop.COUNTER_SPOT) + Vector3.UP * 0.2
	_story._enter(RiversideStory.Phase.PAID)
	_story.talk.stop()
	await _wait_for(RiversideStory.Phase.INSIDE, 25.0)
	assert_eq(_story.phase, RiversideStory.Phase.INSIDE)
	assert_true(RiversideStory.is_in_toilet(_story.friend.global_position), "he is in the toilet")
	assert_true(door.is_locked, "nobody can open it further")
	await wait_seconds(Door.OPEN_SECONDS + 0.1)
	assert_almost_eq(absf(angle_difference(door.rotation.y, door._closed_angle)), Door.OPEN_ANGLE * RiversideStory.WC_AJAR, 0.02, "ajar")
	assert_eq(_story.claws.state, ToiletScare.State.REACHING)
	await _wait_for(RiversideStory.Phase.CHECK, 20.0)
	var out: Vector3 = RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.AT_DOOR_INDEX])
	assert_lt(_story.friend.global_position.distance_to(out), 2.6, "he stops right outside the door")
	assert_false(RiversideStory.is_in_toilet(_story.friend.global_position), "he ran out")
	assert_eq(_story.claws.state, ToiletScare.State.AWAY, "nothing is left in the window")
	assert_true(door.is_open and not door.is_locked, "he leaves the door standing open")
	var bikes: Vector3 = RiversideKit.to_world(RiversideStory.PARKING)
	assert_gt(_story.friend.global_position.distance_to(bikes), 4.0, "he does not run to his bike")
	var told_at: Vector3 = _story.friend.global_position
	await wait_seconds(2.0)
	assert_eq(_story.phase, RiversideStory.Phase.CHECK)
	assert_lt(_story.friend.global_position.distance_to(told_at), 0.1, "he waits there for somebody to come")
	assert_does_not_have(_story.narrator.heard, "S5_THING_S_TIM", "and says nothing to an empty hall")
	_player.global_position = _story.friend.global_position + RiversideKit.to_world(Vector3(1.0, 0.0, 0.8)) - RiversideKit.to_world(Vector3.ZERO)
	await wait_seconds(0.5)
	assert_has(_story.narrator.heard, "S5_THING_S_TIM")
	_player.global_position = RiversideKit.to_world(Vector3(1572.0, 9.4, -106.0))
	await _wait_for(RiversideStory.Phase.LEAVE, 8.0)
	assert_eq(_story.phase, RiversideStory.Phase.LEAVE)
	assert_lt(_story.friend.global_position.distance_to(told_at), 0.1, "first they talk about it")
	assert_false(_story.friend.is_riding, "he walks to his bike")
	await _wait_for(RiversideStory.Phase.TO_BRIDGE, 45.0)
	assert_eq(_story.phase, RiversideStory.Phase.TO_BRIDGE)
	assert_true(_story.friend.is_riding)
	assert_lt(_story.friend.global_position.distance_to(bikes), 2.5, "it stood where he left it")
	for key: String in ["S3_BRIDGE", "S5_EMPTY_S", "S5_SERIOUS", "S5_WHATEVER"]:
		assert_has(_story.narrator.heard, key)


## He is never drawn inside a player, also one this peer does not simulate (a teammate over the network).
func test_he_goes_round_a_player_in_his_way() -> void:
	var friend: RoadFriend = _story.friend
	var yard: Vector3 = RiversideKit.to_world(Vector3(1568.0, 9.2, -92.0))
	var way: PackedVector3Array = _story.on_ground([yard, yard + Vector3(6.0, 0.0, 0.0)], false)
	_story.set_physics_process(false)
	friend.dismount(Transform3D(Basis.IDENTITY, way[0] + Vector3.FORWARD * 3.0))
	friend.place(way[0], 0.0)
	_player.set_physics_process(false)
	_player.global_position = way[way.size() / 2]
	_player.reset_physics_interpolation()
	await wait_physics_frames(10)
	# The game itself moves him aside, not only this test.
	var middle: Vector3 = _player.global_position
	_player.global_position = friend.global_position + friend.global_basis.x * 0.2
	await wait_process_frames(3)
	assert_gt(absf(friend.body.position.x), 0.3, "he steps aside")
	_player.global_position = middle
	friend.start(way, RiversideStory.FLEE_SPEED)
	var nearest: float = INF
	while friend.is_moving:
		await get_tree().process_frame
		# The signal comes before this frame's _process, which moves the body aside before it is drawn: on a slow machine
		# he has gone several physics steps since the last one.
		friend._step_around()
		var apart: Vector3 = _player.global_position - friend.body.global_position
		nearest = minf(nearest, Vector2(apart.x, apart.z).length())
	_player.set_physics_process(true)
	_story.set_physics_process(true)
	assert_gt(nearest, 0.65, "closest their middles came, metres")


func _staff_gate() -> Array[RID]:
	var bodies: Array[RID] = []
	for body: Node in _level.find_children("*", "CollisionObject3D", true, false):
		if String(_level.get_path_to(body)).contains("azs_gate_staff"):
			bodies.append((body as CollisionObject3D).get_rid())
	return bodies


## Nobody is brought into the air beside the narrow deck, wherever the one they are put beside looks (the review of
## 2026-12-23: they fell into the river).
func test_whoever_is_brought_over_the_bridge_stands_on_it() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var was: Transform3D = _player.global_transform
	_level.collapse._apply_state(BridgeCollapse.State.STANDING, 0.0)
	await wait_physics_frames(3)
	_player.set_physics_process(false)
	var over: PackedVector3Array = _story.on_ground(RiversideStory.ROUTE_OVER)
	for metres: float in range(4, int(PathWalker.length(over)) - 4, 6):
		var at: Vector3 = PathWalker.point_at(over, metres)
		for turn: int in 8:
			_player.global_position = at + Vector3.UP * 0.05
			_player.rotation.y = TAU * turn / 8.0
			for number: int in range(1, 4):
				var spot: Vector3 = TeamPatience._beside(_player, _player, TeamPatience.APART * number)
				var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(spot + Vector3.UP, spot + Vector3.DOWN * 2.0, 1)
				down.exclude = [_player.get_rid()]
				assert_false(space.intersect_ray(down).is_empty(), "ground under number %d, %d m along, turned %d" % [number, int(metres), turn * 45])
	_player.global_transform = was
	_player.set_physics_process(true)


## Every new way of his goes through open air: back to the bridge, over it and down the road to the time skip.
func test_the_ways_to_the_time_skip_go_through_no_wall() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var skip: Array[RID] = [_player.get_rid(), (_story.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for node: Node in _level.find_children("Bike*", "", false, false):
		skip.append((node as CollisionObject3D).get_rid())
	for named: Array in [["back", RiversideStory.ROUTE_BACK], ["over", RiversideStory.ROUTE_OVER],
			["road", RiversideStory.ROUTE_ROAD]]:
		var way: PackedVector3Array = _story.on_ground(named[1])
		if named[0] == "over":
			_level.gate.open_at_once()
			_level.collapse._apply_state(BridgeCollapse.State.FALLING, 60.0)
			await wait_physics_frames(3)
			way = _story.on_ground(named[1])
		var hits: PackedStringArray = []
		for index: int in way.size() - 1:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				way[index] + Vector3.UP * 0.8, way[index + 1] + Vector3.UP * 0.8, 1)
			query.exclude = skip
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				hits.append("%s %s" % [hit["position"], (hit["collider"] as Node).name])
			assert_lt(absf(way[index + 1].y - way[index].y), 0.9, "%s way: no jump in height at %s" % [named[0], way[index]])
		assert_eq(hits.size(), 0, "%s way: %s" % [named[0], "; ".join(hits.slice(0, 4))])


func test_over_the_bridge_and_down_the_road_to_the_time_skip() -> void:
	_player.set_physics_process(false)
	_story.friend.halt()
	_story.friend.mount()
	_level.collapse._apply_state(BridgeCollapse.State.STANDING, 0.0)
	_story.set("phase", RiversideStory.Phase.LEAVE)
	_story.set("phase_time", 100.0)
	var friend: RoadFriend = _story.friend
	var saw_walking: bool = false
	# On the bridge he is the last: they walk before him to the far part.
	var walked: float = 0.0
	var over: PackedVector3Array = _story.on_ground(RiversideStory.ROUTE_OVER)
	var stops: float = PathWalker.project(over, _level.collapse.edge_at(Vector3(2.0, -2.6, 47.0)).origin)
	for tick: int in 60 * 110:
		if _story.phase == RiversideStory.Phase.SKIP:
			break
		# The team keeps right behind him, and his rides are hurried along.
		_player.global_position = friend.global_position + Vector3(0.0, 0.2, 0.0) + friend.global_basis.z * 1.5
		if _story.phase == RiversideStory.Phase.CROSSING:
			walked = minf(walked + 3.0 / 60.0, stops)
			_player.global_position = PathWalker.point_at(over, walked) + Vector3.UP * 0.2
		if friend.is_riding and friend.is_moving and (_story.phase != RiversideStory.Phase.TO_SKIP or _story.talk.is_over()):
			# Down the hill they have the time to say what they say there.
			friend.distance += 1.5
		if friend.is_walking_bike:
			if not saw_walking:
				saw_walking = true
				await wait_seconds(1.0)
				var pose: InteractionPose = friend.body.find_children("InteractionPose", "", true, false)[0] as InteractionPose
				var skeleton: Skeleton3D = pose.get_skeleton()
				var bike: Node3D = friend.get_node(RoadFriend.WALKED_NODE) as Node3D
				var left: Vector3 = RideMarkers.find(bike, RideMarkers.GRIP_LEFT).global_position
				var right: Vector3 = RideMarkers.find(bike, RideMarkers.GRIP_RIGHT).global_position
				for side: int in 2:
					var palm: Vector3 = skeleton.global_transform * pose.rig.to_skeleton(pose.hand_position[side])
					assert_lt(palm.distance_to(Geometry3D.get_closest_point_to_segment(palm, left, right)), 0.07,
						"his hand %d is on the handlebar" % side)
		await wait_physics_frames(1)
	assert_true(saw_walking, "he walked his bike over the bridge")
	assert_eq(_story.phase, RiversideStory.Phase.SKIP, "they reached the place of the time skip")
	# His hurried ride took less time than the wait for a bike left on the other side.
	for tick: int in int((BridgeCollapse.BIKE_SECONDS + 2.0) * 60.0):
		if _level.collapse.is_way_back_gone():
			break
		await wait_physics_frames(1)
	_player.set_physics_process(true)
	assert_true(_level.collapse.is_way_back_gone(), "the bridge fell and went down behind them")
	for key: String in ["FR_WALK", "S6_DROP", "S6_MOVE_S", "S6_OKAY_S", "S6_GONE_S", "S6_FILM_S", "S6_GOT_IT", "S7_SIGN_S"]:
		assert_has(_story.narrator.heard, key)


## Somebody rode on far past the end of the road: he is not waited for, and the story goes on (the time skip). Somebody
## behind is: he never gets further in front of them than he waits from.
func test_he_waits_for_those_behind_and_not_for_one_far_ahead() -> void:
	_player.set_physics_process(false)
	var friend: RoadFriend = _story.friend
	friend.mount()
	_story._go(RiversideStory.ROUTE_ROAD, RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_SKIP)
	var road: PackedVector3Array = _story.on_ground(RiversideStory.ROUTE_ROAD)
	var end: Vector3 = road[road.size() - 1]
	var onward: Vector3 = (end - road[road.size() - 2]).normalized()
	_player.global_position = end + onward * 45.0 + Vector3.UP * 0.3
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child(late)
	late.global_position = road[0] + Vector3.UP * 0.3
	await wait_physics_frames(2)
	late.set_physics_process(false)
	var furthest: float = 0.0
	for tick: int in 60 * 6:
		furthest = maxf(furthest, friend.distance)
		await wait_physics_frames(1)
	var rear: float = PathWalker.project(road, late.global_position)
	assert_lt(furthest, rear + RideLead.REAR_REACH + 1.0, "he stays with the one behind (%.1f m, rear %.1f)" % [furthest, rear])
	assert_eq(_story.phase, RiversideStory.Phase.TO_SKIP)
	late.free()
	for tick: int in 60 * 40:
		if _story.phase == RiversideStory.Phase.SKIP:
			break
		if friend.is_moving:
			friend.distance += 0.5
		await wait_physics_frames(1)
	assert_eq(_story.phase, RiversideStory.Phase.SKIP, "with nobody behind, the one far ahead is not waited for")
	_player.set_physics_process(true)


## (Found by the QA review.) Somebody off to the side, a little behind him at the end of the way, is brought after
## the wait: the wait is not reset while he stands there.
func test_one_off_to_the_side_a_little_behind_is_brought_after_the_wait() -> void:
	_player.set_physics_process(false)
	var friend: RoadFriend = _story.friend
	friend.mount()
	_story._go(RiversideStory.ROUTE_ROAD, RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_SKIP)
	var road: PackedVector3Array = _story.on_ground(RiversideStory.ROUTE_ROAD)
	var total: float = PathWalker.length(road)
	var end: Vector3 = road[road.size() - 1]
	var onward: Vector3 = (end - road[road.size() - 2]).normalized()
	var side: Vector3 = onward.cross(Vector3.UP).normalized()
	var late: Player = PLAYER.instantiate() as Player
	late.name = "2"
	add_child(late)
	late.global_position = end - onward * 12.0 + side * 20.0 + Vector3.UP * 0.3
	await wait_physics_frames(2)
	late.set_physics_process(false)
	gut.p("total %.1f, late along %.1f" % [total, PathWalker.project(road, late.global_position)])
	var skipped: bool = false
	for tick: int in 60 * 60:
		if _story.phase == RiversideStory.Phase.SKIP:
			skipped = true
			break
		_player.global_position = friend.global_position + Vector3(0.0, 0.2, 0.0) + friend.global_basis.z * 1.5
		if friend.is_moving:
			friend.distance += 0.5
		await wait_physics_frames(1)
	gut.p("friend %.1f/%.1f moving %s holding %s waited %.2f late dist %.1f phase %d" % [friend.distance, total,
		friend.is_moving, _story._lead.is_waiting, _story.patience.waited,
		late.global_position.distance_to(friend.global_position), _story.phase])
	assert_true(skipped, "after the 45 s wait the one standing aside should be brought and the story go on")
	late.free()
	_player.set_physics_process(true)
