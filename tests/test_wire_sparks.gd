extends GutTest
## The torn wires of the farm (WireSparks): all the marks of the map, and what a touch does and does not do.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _sparks: WireSparks
var _player: Player


func before_each() -> void:
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	for place: Vector3 in [Vector3(0.0, 1.2, 0.0), Vector3(20.0, 3.4, 0.0)]:
		var mark: Marker3D = Marker3D.new()
		level.add_child(mark)
		mark.position = place
		mark.name = "fx_spark_%d" % level.get_child_count()
	_sparks = WireSparks.create(level, level)
	add_child_autofree(StressDirector.new())
	_player = add_child_autofree(PLAYER.instantiate()) as Player


func test_the_farm_has_all_its_marks() -> void:
	var farm: Node3D = autofree(FarmsteadKit.MODEL.instantiate()) as Node3D
	assert_eq(farm.find_children(WireSparks.PATTERN, "Node3D", true, false).size(), 17)


func test_a_live_end_is_touched_at_the_height_of_the_body_only() -> void:
	assert_eq(_sparks.ends.size(), 2)
	assert_eq(_sparks.end_at(Vector3(0.4, 0.0, 0.0)), 0)
	assert_eq(_sparks.end_at(Vector3(1.4, 0.0, 0.0)), -1, "beside it")
	assert_eq(_sparks.end_at(Vector3(20.0, 0.0, 0.0)), -1, "far over the head")


func test_it_startles_once_and_does_not_kill() -> void:
	_player.set_physics_process(false)
	_player.global_position = Vector3(0.3, 0.0, 0.0)
	await wait_seconds(0.4)
	assert_gt(_player.velocity.x, 1.0, "pushed away from it")
	assert_false(_player.is_dead)
	var told: float = _sparks._again[1]
	await wait_seconds(0.5)
	assert_eq(_sparks._again[1], told, "not again at once")
