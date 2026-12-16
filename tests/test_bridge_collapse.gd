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
