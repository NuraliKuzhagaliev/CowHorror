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
	var from: Vector3 = _story.friend.global_position
	await wait_seconds(2.0)
	assert_gt(_story.friend.global_position.distance_to(from), 3.0, "he rides ahead")
	_level.cut_to_far()
	await wait_seconds(3.0)
	assert_eq(_story.phase, RiversideStory.Phase.FAR_RIDE)
	_story.friend.distance = 10000.0
	await _wait_for(RiversideStory.Phase.SHOPPING, 3.0)
	assert_false(_story.friend.is_riding, "he left the bike at the station")
	var door: Door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	_story.inside_seconds = 3.0
	_player.global_position = RiversideKit.to_world(RiversideStory.COUNTER) + Vector3.UP * 0.2
	await _wait_for(RiversideStory.Phase.INSIDE, 25.0)
	assert_eq(_story.phase, RiversideStory.Phase.INSIDE)
	assert_true(RiversideStory.is_in_toilet(_story.friend.global_position), "he is in the toilet")
	assert_true(door.is_locked and not door.is_open, "the players cannot get in")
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
