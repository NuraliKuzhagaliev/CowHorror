extends GutTest
## What climbs in at the window of the station's toilet: in at the window and on to him, never through a wall, gone in a
## moment, and the same for whoever joins in the middle of it.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _level: Node3D
var _claws: ToiletScare


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_claws = _level.story.claws
	_claws.set_physics_process(false)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()


func _tip(index: int) -> Vector3:
	var limb: FleshTentacle = _claws.limbs[index]
	return RiversideKit.to_model(limb.bone_at(limb.bone_count() - 1))


func _any_seen() -> bool:
	return _claws.limbs.any(func(limb: FleshTentacle) -> bool: return limb.visible)


func test_nothing_is_there_before_and_after() -> void:
	assert_false(_any_seen())
	assert_false((_level.find_child(ToiletScare.ARTISTS, true, false) as Node3D).visible)
	_claws.begin()
	assert_false(_any_seen(), "first only the bulb sags")
	assert_true(_claws._night.visible)
	_claws._apply_state(ToiletScare.State.REACHING, 4.0, 0.0)
	assert_true(_any_seen())
	_claws.pull_back()
	for tick: int in int(ToiletScare.PULL_SECONDS * 60.0) + 2:
		_claws._physics_process(1.0 / 60.0)
	assert_eq(_claws.state, ToiletScare.State.AWAY)
	assert_false(_any_seen())
	assert_false(_claws._night.visible)


func test_they_come_to_him_through_the_window_only() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for index: int in ToiletScare.WAYS.size():
		var way: PackedVector3Array = ToiletScare.WAYS[index]
		for at: Vector3 in way.slice(ToiletScare.WINDOW + 1):
			assert_true(RiversideStory.TOILET.has_point(Vector2(at.x, at.z)), "%s is in the room" % at)
		var him: Vector3 = RiversideStory.WAY_IN[RiversideStory.WAY_IN.size() - 1] + Vector3.UP * 1.4
		assert_lt(way[way.size() - 1].distance_to(him), 0.75, "limb %d ends by him" % index)
		for corner: int in range(ToiletScare.WINDOW + 1, way.size() - 1):
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				RiversideKit.to_world(way[corner]), RiversideKit.to_world(way[corner + 1]), 1)
			assert_true(space.intersect_ray(query).is_empty(), "limb %d, corner %d: through a wall" % [index, corner])


func test_they_only_come_nearer_and_a_late_one_sees_the_same() -> void:
	for index: int in ToiletScare.WAYS.size():
		var last: float = 0.0
		for step: int in 100:
			var share: float = ToiletScare.share_at(index, step * 0.05)
			assert_gte(share, last)
			last = share
		assert_almost_eq(ToiletScare.share_at(index, 60.0), 1.0, 0.0001)
	_claws._apply_state(ToiletScare.State.REACHING, 3.2, 0.0)
	var seen: Vector3 = _tip(0)
	_claws._apply_state(ToiletScare.State.AWAY, 0.0, 0.0)
	_claws._apply_state(ToiletScare.State.REACHING, 3.2, 0.0)
	assert_almost_eq(_tip(0), seen, Vector3.ONE * 0.001)
	_claws._apply_state(ToiletScare.State.AWAY, 0.0, 0.0)
