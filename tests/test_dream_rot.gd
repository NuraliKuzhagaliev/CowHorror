extends GutTest
## The place of a dream rots (DreamWorld), and its horizon leans in long corridors (DreamHorizon).


func _known_dream(theme: int) -> Dream:
	var dream: Dream = Dream.create(theme, 11, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	dream.friends.finish()
	dream.scares.is_quiet = true
	dream.set_physics_process(false)
	return dream


func _rots(dream: Dream, behind: bool) -> Array[float]:
	var found: Array[float] = []
	for one: DreamWorld.Rotting in dream.world._rotting:
		# The storeys of a stairwell rot by themselves, all alike.
		if not is_instance_valid(one.mesh) or one.mesh.is_in_group(DreamWorld.ROTS_ALIKE):
			continue
		var to: Vector3 = DreamWay.flat(one.middle - dream.walker.position)
		if to.length() > 12.0 and (dream.walker.forward().dot(to.normalized()) < -0.2) == behind and absf(dream.walker.forward().dot(to.normalized())) > 0.2:
			found.append(one.rot)
	return found


func test_behind_the_back_the_place_rots_at_once_and_before_the_eyes_slowly() -> void:
	for theme: int in DreamRules.THEMES.size():
		var dream: Dream = await _known_dream(theme)
		await wait_seconds(1.0)
		assert_eq(_rots(dream, true).max(), 0.0, "clean at first")
		dream.world.rot = 0.6
		await wait_physics_frames(30)
		var behind: Array[float] = _rots(dream, true)
		var ahead: Array[float] = _rots(dream, false)
		assert_eq(behind.min(), 0.6, dream.theme)
		assert_lt(ahead.min(), 0.1, dream.theme)
		dream.walker.rotation.y += PI
		await wait_physics_frames(30)
		assert_eq(_rots(dream, true).min(), 0.6, "%s: turned round, the other side is gone too" % dream.theme)
		dream.free()


func test_what_is_made_later_is_as_far_gone_as_the_rest() -> void:
	var dream: Dream = await _known_dream(0)
	dream.world.rot = 0.8
	dream.walker.place(Vector3(80.0, 0.1, -80.0))
	await wait_physics_frames(60)
	for one: DreamWorld.Rotting in dream.world._rotting:
		if is_instance_valid(one.mesh) and not one.mesh.is_in_group(DreamWorld.ROTS_ALIKE) and one.middle.distance_to(dream.walker.position) < 30.0:
			assert_eq(one.rot, 0.8)


func test_the_rot_follows_the_clock_of_the_dream() -> void:
	var dream: Dream = await _known_dream(3)
	dream.set_physics_process(true)
	dream.scale_of_it.known_for = 120.0
	await wait_physics_frames(3)
	assert_almost_eq(dream.world.rot, 0.5, 0.01)


func _widest(rot: float, shake: float, is_long: bool) -> float:
	var horizon: DreamHorizon = DreamHorizon.new()
	var widest: float = 0.0
	var last: float = 0.0
	for tick: int in 600:
		horizon.advance(0.1, is_long, rot, shake)
		assert_lt(absf(horizon.angle - last), deg_to_rad(0.3), "never a jerk")
		last = horizon.angle
		widest = maxf(widest, absf(horizon.angle))
	return rad_to_deg(widest)


func test_the_horizon_leans_two_to_six_degrees_and_not_without_the_camera_shake() -> void:
	assert_almost_eq(_widest(0.0, 1.0, true), 2.0, 0.1)
	assert_almost_eq(_widest(1.0, 1.0, true), 6.0, 0.1)
	assert_eq(_widest(1.0, 0.0, true), 0.0, "who gets sick has it off")
	assert_eq(_widest(1.0, 1.0, false), 0.0)


func test_corridors_and_paths_are_long_and_rooms_and_open_fields_are_not() -> void:
	var house: DreamScenery = DreamScenery.create(&"house", 3)
	assert_true(house.is_long(Vector3(0.0, 0.0, 0.0)))
	assert_true(house.is_long(Vector3(-40.0, 0.0, -32.0)))
	assert_false(house.is_long(Vector3(-40.0, 0.0, -36.0)))
	var field: DreamScenery = DreamScenery.create(&"field", 3)
	assert_true(field.is_long(Vector3(26.0, 0.0, 7.0)))
	assert_false(field.is_long(Vector3(20.0, 0.0, 20.0)))
	assert_true(DreamScenery.create(&"bridge", 3).is_long(Vector3.ZERO))
	assert_false(DreamScenery.create(&"tree", 3).is_long(Vector3.ZERO))
