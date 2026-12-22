extends GutTest
## The NPC model is present and animated like the players.


func test_arman_plays_the_shared_animations() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	for animation: StringName in [&"idle", &"walk", &"run", &"jump"]:
		assert_true(arman.play(animation), "has %s" % animation)
	assert_false(arman.play(&"dance"))


func test_arman_falls_when_killed() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	watch_signals(arman)
	arman.die()
	arman.die()
	assert_true(arman.is_dead)
	await wait_seconds(ArmanNpc.FALL_SECONDS + 0.3)
	assert_signal_emit_count(arman, "died", 1)
	assert_almost_eq(arman._model.rotation.x, -PI / 2.0, 0.05)


func test_arman_is_the_fifth_character_with_his_own_clips() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	for clip: StringName in [&"bike_ride", &"bike_ride_talk", &"talk", ArmanNpc.CLIP_WALK_AWAY, ArmanNpc.CLIP_AT_TREE, ArmanNpc.CLIP_DEAD]:
		assert_true(arman._player.has_animation(clip), "has %s" % clip)
	assert_eq(arman._skeleton.get_bone_count(), 62)
	var names: Array[String] = []
	for node: Node in arman._model.find_children("*", "MeshInstance3D", true, false):
		names.append(node.name)
		assert_true(node.visible)
	names.sort()
	assert_eq(names, ["p5_body", "p5_head"])


func test_walk_away_is_played_once_then_he_walks() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	assert_true(arman.walk_away())
	assert_eq(arman.current_clip(), ArmanNpc.CLIP_WALK_AWAY)
	assert_eq(arman._player.get_animation(ArmanNpc.CLIP_WALK_AWAY).loop_mode, Animation.LOOP_NONE)
	assert_almost_eq(arman._player.get_animation(ArmanNpc.CLIP_WALK_AWAY).length, ArmanNpc.WALK_AWAY_SECONDS, 0.05)
	arman._player.advance(ArmanNpc.WALK_AWAY_SECONDS + 0.5)
	await wait_frames(2)
	assert_eq(arman.current_clip(), &"walk")


func test_the_tree_loop_repeats() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	assert_true(arman.play(ArmanNpc.CLIP_AT_TREE))
	assert_eq(arman._player.get_animation(ArmanNpc.CLIP_AT_TREE).loop_mode, Animation.LOOP_LINEAR)


func test_the_dead_variant_puts_the_dead_atlas_on_both_meshes() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	var alive: Texture2D = arman._alive_texture
	assert_not_null(alive)
	arman.set_variant(ArmanNpc.VARIANT_DEAD)
	var seen: int = 0
	for node: Node in arman._model.find_children("*", "MeshInstance3D", true, false):
		var material: ShaderMaterial = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial
		assert_eq(material.get_shader_parameter(&"albedo_tex"), ArmanNpc.DEAD_TEXTURE, node.name)
		seen += 1
	assert_eq(seen, 2)
	assert_ne(ArmanNpc.DEAD_TEXTURE.get_image().get_data(), alive.get_image().get_data())
	arman.set_variant(ArmanNpc.VARIANT_ALIVE)
	assert_eq((arman._model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0).get_shader_parameter(&"albedo_tex"), alive)


func test_the_last_pose_stands_with_his_back_to_the_trunk() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	var trunk: Vector3 = Vector3(40.0, 0.0, -20.0)
	arman.pose_dead_at_trunk(trunk, Vector3(0.0, 0.0, 1.0))
	assert_eq(arman.current_clip(), ArmanNpc.CLIP_DEAD)
	assert_eq(arman.variant, ArmanNpc.VARIANT_DEAD)
	# He looks along +Z, away from the trunk: the trunk is behind him, 0.84 m back and 0.155 m to the side.
	var forward: Vector3 = -arman.global_basis.z
	assert_gt(forward.dot(Vector3(0.0, 0.0, 1.0)), 0.99)
	var to_trunk: Vector3 = trunk - arman.global_position
	assert_almost_eq(to_trunk.dot(-forward), ArmanNpc.TRUNK_OFFSET.z, 0.01)
	assert_almost_eq(absf(to_trunk.dot(arman.global_basis.x)), 0.155, 0.01)
	assert_false(arman.play(&"walk"), "the last pose is held")


func test_on_a_bike_he_sits_on_the_saddle_and_the_clip_follows_the_talk() -> void:
	var mover: Node3D = add_child_autofree(Node3D.new())
	var bike: Node3D = HeroBike.spawn(HeroBike.Colour.ARMAN)
	bike.name = "BikeModel"
	mover.add_child(bike)
	var arman: ArmanNpc = ArmanNpc.new()
	mover.add_child(arman)
	await wait_seconds(0.15)
	assert_true(arman.is_riding())
	assert_eq(arman.current_clip(), &"bike_idle")
	var saddle: Vector3 = RideMarkers.find(bike, RideMarkers.SADDLE).global_position
	var hips: Vector3 = arman._skeleton.to_global(arman._skeleton.get_bone_global_rest(arman._skeleton.find_bone(HumanRig.BIKE_SEAT_BONE)).origin)
	assert_almost_eq(hips.x, saddle.x, 0.02)
	assert_almost_eq(hips.y, saddle.y - HumanRig.SADDLE_SINK, 0.02)
	assert_almost_eq(hips.z, saddle.z, 0.02)
	arman.talk_for(2.0)
	await wait_seconds(0.15)
	assert_eq(arman.current_clip(), &"bike_ride_talk")
	bike.visible = false
	await wait_seconds(0.15)
	assert_false(arman.is_riding())
	assert_eq(arman._rig.position, Vector3.ZERO)
