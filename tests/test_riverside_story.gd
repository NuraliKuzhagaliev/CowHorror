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
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for named: Array in [["first", RiversideKit.ROUTE.slice(1), false], ["far", RiversideStory.ROUTE_FAR, true], ["toilet", RiversideStory.WAY_IN, true]]:
		var way: PackedVector3Array = _story.on_ground(named[1], named[2])
		var hits: PackedStringArray = []
		for index: int in way.size() - 1:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				way[index] + Vector3.UP * 0.9, way[index + 1] + Vector3.UP * 0.9, 1)
			query.exclude = [_player.get_rid(), (_story.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				hits.append("%s %s" % [hit["position"], (hit["collider"] as Node).name])
		assert_eq(hits.size(), 0, "%s way: %s" % [named[0], "; ".join(hits.slice(0, 4))])
	door.swing(false, RiversideKit.to_world(RiversideStory.WAY_IN[3]), 0.0)


func test_the_ride_the_station_and_the_scare() -> void:
	await wait_seconds(4.0)
	assert_eq(_story.phase, RiversideStory.Phase.GATHER, "nobody is on a bike yet: he waits")
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(_player)
	await _wait_for(RiversideStory.Phase.RIDE, 3.0)
	var from: Vector3 = _story.friend.global_position
	await wait_seconds(2.0)
	assert_gt(_story.friend.global_position.distance_to(from), 3.0, "he rides ahead")
	_level.cut_to_far()
	await wait_seconds(3.0)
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
	_player.global_position = RiversideKit.to_world(RiversideStory.COUNTER) + Vector3.UP * 0.2
	await _wait_for(RiversideStory.Phase.INSIDE, 25.0)
	assert_eq(_story.phase, RiversideStory.Phase.INSIDE)
	assert_true(RiversideStory.is_in_toilet(_story.friend.global_position), "he is in the toilet")
	assert_true(door.is_locked and not door.is_open, "the players cannot get in")
	await _wait_for(RiversideStory.Phase.COMING_OUT, 10.0)
	await wait_seconds(1.5)
	assert_eq(_story.friend.body.current_clip(), ArmanNpc.CLIP_PANIC, "he bursts out in a panic run")
	await _wait_for(RiversideStory.Phase.CHECK, 20.0)
	assert_false(RiversideStory.is_in_toilet(_story.friend.global_position), "he ran out")
	assert_true(door.is_open and not door.is_locked, "he leaves the door standing open")
	var bikes: Vector3 = RiversideKit.to_world(RiversideStory.PARKING)
	assert_lt(_story.friend.global_position.distance_to(bikes), 2.5, "he runs all the way back to the bikes")
	_player.global_position = RiversideKit.to_world(Vector3(1582.5, 9.4, -102.8))
	await _wait_for(RiversideStory.Phase.LEAVE, 6.0)
	assert_eq(_story.phase, RiversideStory.Phase.LEAVE)
	for key: String in ["FR_PARK", "FR_OUT_1", "FR_NOTHING", "FR_GO"]:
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
	friend.start(way, RiversideStory.FLEE_SPEED)
	var nearest: float = INF
	while friend.is_moving:
		await get_tree().process_frame
		var apart: Vector3 = _player.global_position - friend.body.global_position
		nearest = minf(nearest, Vector2(apart.x, apart.z).length())
	_player.set_physics_process(true)
	_story.set_physics_process(true)
	assert_gt(nearest, 0.65, "closest their middles came, metres")


## Every new way of his goes through open air: back to the bridge, over it, down the road and behind the tree.
func test_the_ways_to_the_tree_go_through_no_wall() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var skip: Array[RID] = [_player.get_rid(), (_story.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for node: Node in _level.find_children("Bike*", "", false, false):
		skip.append((node as CollisionObject3D).get_rid())
	for named: Array in [["back", RiversideStory.ROUTE_BACK], ["over", RiversideStory.ROUTE_OVER],
			["road", RiversideStory.ROUTE_ROAD], ["tree", RiversideStory.ROUTE_TREE]]:
		var way: PackedVector3Array = _story.on_ground(named[1])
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


func test_over_the_bridge_to_the_tree_and_the_recording() -> void:
	_player.set_physics_process(false)
	_story.silence_seconds = 1.0
	_story.friend.mount()
	_story.set("phase", RiversideStory.Phase.LEAVE)
	_story.set("phase_time", 100.0)
	var friend: RoadFriend = _story.friend
	var saw_walking: bool = false
	for tick: int in 60 * 60:
		if _story.phase == RiversideStory.Phase.SILENCE:
			break
		# The team keeps right behind him, and his rides are hurried along.
		_player.global_position = friend.global_position + Vector3(0.0, 0.2, 0.0) + friend.global_basis.z * 1.5
		if friend.is_riding and friend.is_moving:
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
			friend.distance += 0.2
		await wait_physics_frames(1)
	assert_true(saw_walking, "he walked his bike over the bridge")
	assert_eq(_story.phase, RiversideStory.Phase.SILENCE, "he went behind the tree")
	assert_false(friend.visible, "and is gone")
	await _wait_for(RiversideStory.Phase.FIND, 12.0)
	assert_true(_story.clues.shown, "what is left of him shows")
	var camera: Node3D = _story.clues.get_node(^"CameraZone") as Node3D
	_player.global_position = camera.global_position + Vector3(0.0, 0.0, 1.0)
	var scenes_on: bool = CutscenePlayer.enabled
	CutscenePlayer.enabled = true
	(camera.get_node(^"Interactable") as Interactable).interact(_player)
	await wait_physics_frames(5)
	assert_true(CutscenePlayer.is_any_running(), "the recording is on screen")
	assert_eq(_story.phase, RiversideStory.Phase.TAPE)
	await _wait_for(RiversideStory.Phase.TAKEN, RoadScenes.TAPE_SECONDS + 5.0)
	assert_eq(_story.phase, RiversideStory.Phase.TAKEN, "the recording played to its end")
	CutscenePlayer.enabled = scenes_on
	_player.set_physics_process(true)
	for key: String in ["FR_WALK", "FR_TREE", "FR_WHERE", "FR_CAMERA", "FR_TAKEN"]:
		assert_has(_story.narrator.heard, key)
