extends GutTest
## The edge of the broken bridge: whole until someone walks onto it, then its pieces fall, once.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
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
	await wait_physics_frames(6)


func after_all() -> void:
	_player.free()
	_level.free()


func test_the_edge_breaks_under_the_first_one_along_it() -> void:
	var collapse: BridgeCollapse = _level.collapse
	assert_eq(collapse.chunks().size(), 6, "the artist's six pieces")
	# Under the bridge at the same place on the map is not on it.
	_player.global_position = RiversideKit.to_world(Vector3(1504.4, 1.0, -9.7))
	await wait_physics_frames(3)
	assert_false(collapse.has_fallen)
	var before: Array[float] = []
	for chunk: Node3D in collapse.chunks():
		before.append(chunk.global_position.y)
	_player.global_position = RiversideKit.to_world(Vector3(1504.4, 10.3, -9.7))
	await wait_physics_frames(3)
	assert_true(collapse.has_fallen)
	await wait_seconds(0.8)
	assert_lt(collapse.chunks()[0].global_position.y, before[0] - 1.0, "the first piece is on its way down")
	await wait_seconds(3.0)
	for chunk: Node3D in collapse.chunks():
		assert_false(chunk.visible, "%s is gone" % chunk.name)
	assert_has(_level.story.narrator.heard, "FR_BRIDGE")


## Runs after the test above (GUT keeps the order of the file).
func test_the_edge_falls_behind_the_team_once_all_have_jumped() -> void:
	var collapse: BridgeCollapse = _level.collapse
	var friend: RoadFriend = _level.story.friend
	_level.story.set_physics_process(false)
	assert_eq(collapse.pieces().size(), 11, "the artist's eleven pieces")
	var over: Vector3 = RiversideKit.to_world(Vector3(1500.0, 7.0, 5.0))
	_player.global_position = over
	friend.place(RiversideKit.to_world(Vector3(1504.4, 10.2, -9.7)), 0.0)
	for index: int in _level.BIKE_COUNT:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(over + Vector3(1.5 + index, 0.2, 3.0))
	# One more than they need, forgotten on the edge.
	var forgotten: Vehicle = _level.get_node(^"Bike3") as Vehicle
	forgotten.return_to(RiversideKit.to_world(Vector3(1504.6, 10.6, -10.0)))
	await wait_seconds(BridgeCollapse.LANDED_SECONDS + 0.6)
	assert_false(collapse.is_way_back_gone, "he is still on the edge")
	watch_signals(collapse)
	friend.place(RiversideKit.to_world(Vector3(1501.0, 7.0, 4.0)), 0.0)
	await wait_seconds(BridgeCollapse.LANDED_SECONDS + 0.4)
	assert_true(collapse.is_way_back_gone)
	assert_signal_emitted(collapse, "way_back_gone")
	assert_gt(RiversideKit.to_model(forgotten.global_position).z, 10.0, "the bike on the edge is not left in the air")
	await wait_seconds(BridgeCollapse.PIECE_STAGGER * 11.0 + BridgeCollapse.FALL_SECONDS + 0.5)
	for piece: Node3D in collapse.pieces():
		assert_false(piece.visible, "%s is gone" % piece.name)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var edge: Vector3 = RiversideKit.to_world(Vector3(1504.4, 10.8, -9.7))
	assert_true(space.intersect_ray(PhysicsRayQueryParameters3D.create(edge, edge + Vector3.DOWN * 3.0, 1)).is_empty(), "nothing to stand on")
	var down: Vector3 = RiversideKit.to_world(Vector3(1503.2, 8.0, 0.2))
	assert_false(space.intersect_ray(PhysicsRayQueryParameters3D.create(down, down + Vector3(-3.0, 0.0, 0.0), 1)).is_empty(),
		"nobody steps back off the far span")
