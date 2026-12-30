extends GutTest
## The one who is always behind the sleeper (DreamFollower), and the eyes of the black ones.


func _known_dream(theme: int) -> Dream:
	var dream: Dream = Dream.create(theme, 11, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	dream.friends.finish()
	dream.scares.is_quiet = true
	dream.way.is_over = true
	return dream


func test_he_comes_when_the_friends_are_gone_and_is_behind_however_one_turns() -> void:
	var dream: Dream = await _known_dream(3)
	assert_false(dream.follower.is_there())
	await wait_seconds(DreamFollower.COMES_AFTER + 1.5)
	assert_true(dream.follower.is_there())
	for turn: float in [0.0, 1.2, PI, -2.0, 0.4]:
		dream.walker.rotation.y = turn
		await wait_physics_frames(20)
		var to: Vector3 = DreamWay.flat(dream.follower.creature.position - dream.walker.position)
		assert_lt(to.normalized().dot(dream.walker.forward()), -0.9, "behind")
		assert_almost_eq(to.length(), DreamFollower.BEHIND, 0.1)


func test_nobody_sees_him_but_his_shadow_until_the_end() -> void:
	var dream: Dream = await _known_dream(0)
	watch_signals(dream)
	await wait_seconds(DreamFollower.COMES_AFTER + 0.5)
	var meshes: Array[Node] = dream.follower.creature.find_children("*", "MeshInstance3D", true, false)
	assert_gt(meshes.size(), 8)
	for mesh: Node in meshes:
		assert_eq((mesh as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		assert_eq((mesh as MeshInstance3D).layers, DreamBuilder.LAYER)
	dream.scale_of_it.value = DreamScale.DEAD
	await wait_until(func() -> bool: return dream.follower._end > DreamFollower.ROUND_IN + 0.3, DreamRules.DOOM_AFTER.y + 2.0)
	assert_true(dream.world.is_black, "all lamps are out")
	var to: Vector3 = DreamWay.flat(dream.follower.creature.face() - dream.walker.camera.global_position)
	assert_gt(to.normalized().dot(dream.walker.forward()), 0.9, "before their face now")
	assert_almost_eq(dream.follower.creature.face().y, dream.walker.camera.global_position.y, 0.15)
	assert_eq((meshes[0] as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "seen")
	await wait_until(func() -> bool: return dream.is_over, 3.0)
	assert_signal_emitted_with_parameters(dream, "died", [&"behind"])
	dream.go_on()
	assert_lt(dream.follower._end, 0.0, "not believed: behind them again")
	assert_false(dream.world.is_black)
	assert_true(dream.follower.creature.visible)


func test_he_does_not_stand_in_a_wall() -> void:
	var dream: Dream = await _known_dream(1)
	await wait_seconds(DreamFollower.COMES_AFTER + 1.5)
	dream.walker.place(Vector3(0.7, 0.1, 5.0))
	dream.walker.rotation.y = PI / 2.0
	await wait_physics_frames(20)
	assert_lt(dream.follower.creature.position.x, 1.13, "between them and the wall")


func test_a_black_one_is_as_tall_as_a_person_and_blind_until_all_has_rotted() -> void:
	var dream: Dream = await _known_dream(3)
	dream.scares.leap(dream.walker.position + Vector3(0.0, 0.0, -4.0))
	await wait_physics_frames(3)
	var figure: DreamFigure = dream.scares._ghosts[0].figure
	assert_eq(figure.scale, Vector3.ONE)
	assert_eq(dream.scares.open_eyes, 0.0)
	dream.scale_of_it.known_for = DreamScale.ROT_SECONDS - 5.0
	await wait_physics_frames(3)
	assert_gt(dream.scares.open_eyes, 0.8)
	dream.scares.leap(dream.walker.position + Vector3(0.0, 0.0, -4.0))
	await wait_physics_frames(3)
	assert_gt(float(dream.scares._ghosts[-1].figure._black.get_shader_parameter(&"open")), 0.8)
