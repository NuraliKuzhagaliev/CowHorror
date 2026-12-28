extends GutTest
## The three characters of the shared rig_human (P2, P3, P4): the files, the clips, the bones, the first-person head,
## the PS1 look, the collision and the multiplayer seat.

const SLOTS: Array[int] = [1, 2, 3]
const NAMES: Array[String] = ["p2", "p3", "p4"]
const BONES: Array[StringName] = [&"camera", &"hand_item.R", &"hand_item.L", &"bike_seat", &"head", &"root", &"hips"]


func _skeleton(model: Node) -> Skeleton3D:
	return model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func test_every_model_has_the_shared_rig_and_all_24_clips() -> void:
	for slot: int in SLOTS:
		var model: Node = add_child_autofree((Player.BODY_MODELS[slot] as PackedScene).instantiate())
		var skeleton: Skeleton3D = _skeleton(model)
		assert_true(HumanRig.is_human(skeleton), "slot %d is not rig_human" % slot)
		for bone: StringName in BONES:
			assert_gt(skeleton.find_bone(bone), -1, "slot %d lacks %s" % [slot, bone])
		var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		assert_eq(HumanRig.CLIPS.size(), 24)
		for clip: StringName in HumanRig.CLIPS:
			assert_true(clips.has_animation(clip), "slot %d lacks %s" % [slot, clip])


func test_the_third_girl_keeps_her_two_hair_bones() -> void:
	var skeleton: Skeleton3D = _skeleton(add_child_autofree((Player.BODY_MODELS[3] as PackedScene).instantiate()))
	assert_eq(skeleton.get_bone_count(), 64)
	assert_gt(skeleton.find_bone(&"hair_01"), -1)
	assert_gt(skeleton.find_bone(&"hair_02"), -1)
	assert_eq(_skeleton(add_child_autofree((Player.BODY_MODELS[1] as PackedScene).instantiate())).get_bone_count(), 62)


func test_the_head_is_its_own_mesh_and_the_camera_bone_is_at_the_eyes() -> void:
	for i: int in 3:
		var model: Node = add_child_autofree((Player.BODY_MODELS[SLOTS[i]] as PackedScene).instantiate())
		assert_not_null(model.find_child("%s_head" % NAMES[i], true, false))
		assert_not_null(model.find_child("%s_body" % NAMES[i], true, false))
		var skeleton: Skeleton3D = _skeleton(model)
		assert_almost_eq(skeleton.get_bone_global_rest(skeleton.find_bone(&"camera")).origin.y, Stance.STAND_EYE, 0.01)


func _make_player(slot: int, own: bool) -> Player:
	var player: Player = preload("res://game/player/player.tscn").instantiate() as Player
	player.character = slot
	add_child_autofree(player)
	return player


func test_the_owner_loses_only_the_head_and_the_others_see_everything() -> void:
	var player: Player = _make_player(1, true)
	await wait_physics_frames(2)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	var model: Node = player.get_node(^"%Body")
	var head: MeshInstance3D = model.find_child("p2_head", true, false) as MeshInstance3D
	var body: MeshInstance3D = model.find_child("p2_body", true, false) as MeshInstance3D
	assert_not_null(head)
	animator.show_head(true)
	assert_true(head.visible)
	assert_true(body.visible)
	animator.show_head(false)
	assert_false(head.visible)
	assert_true(body.visible, "the body stays")


func test_ps1_look_nearest_filter_and_one_atlas() -> void:
	var player: Player = _make_player(2, false)
	await wait_physics_frames(2)
	var meshes: Array[Node] = player.get_node(^"%Body").find_children("*", "MeshInstance3D", true, false)
	assert_eq(meshes.size(), 2)
	for node: Node in meshes:
		var mesh: MeshInstance3D = node as MeshInstance3D
		var material: Material = mesh.get_surface_override_material(0)
		assert_true(material is ShaderMaterial, "%s is not on the PS1 shader" % mesh.name)
		var texture: Texture2D = (material as ShaderMaterial).get_shader_parameter(&"albedo_tex") as Texture2D
		assert_not_null(texture)
		assert_eq(texture.get_size(), Vector2(256, 256))


func test_the_model_faces_where_the_player_looks() -> void:
	var player: Player = _make_player(1, false)
	await wait_physics_frames(2)
	var skeleton: Skeleton3D = _skeleton(player.get_node(^"%Body"))
	var toe: Vector3 = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(&"toe.L")).origin
	var hips: Vector3 = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(&"hips")).origin
	# the toe is in front of the hips: toward -Z, the way a player looks
	assert_lt(toe.z - hips.z, -0.05)


func test_walk_run_crouch_jump_and_idle_are_picked_by_speed() -> void:
	assert_eq(HumanRig.pick(0.0, false, false), &"idle")
	assert_eq(HumanRig.pick(1.4, false, false), &"walk")
	assert_eq(HumanRig.pick(3.74, false, false), &"run")
	assert_eq(HumanRig.pick(0.0, true, false), &"crouch_idle")
	assert_eq(HumanRig.pick(1.4, true, false), &"crouch_walk")
	assert_eq(HumanRig.pick(2.0, false, true), &"jump")
	assert_almost_eq(HumanRig.pace(&"run", 3.74), 3.74 / 4.5, 0.001)
	assert_almost_eq(HumanRig.pace(&"crouch_walk", 1.4), 1.4 / 0.8, 0.001)


func test_the_loops_follow_the_art_notes() -> void:
	var model: Node = add_child_autofree((Player.BODY_MODELS[1] as PackedScene).instantiate())
	var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	HumanRig.set_loops(clips)
	for clip: StringName in HumanRig.CLIPS:
		var loops: bool = bool(HumanRig.CLIPS[clip]["loop"])
		assert_eq(clips.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, loops, str(clip))


func test_the_flashlight_is_a_torch_in_the_left_palm_and_one_arm_holds_it() -> void:
	var player: Player = _make_player(2, true)
	await wait_physics_frames(2)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	await wait_physics_frames(30)
	await wait_process_frames(2)
	assert_true(animator.torch_in_hand(), "the torch came up into the hand")
	var skeleton: Skeleton3D = _skeleton(player.get_node(^"%Body"))
	var torch: Node3D = animator.get_node(^"HandTorch") as Node3D
	var grip: ItemGrip = ItemGrip.torch(ItemGrip.bounds_of(torch))
	# The posed bones are only readable while the skeleton reports its final pose.
	var seen: Array[float] = []
	var measure: Callable = func() -> void:
		var palm: Vector3 = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(skeleton.find_bone(&"hand_item.L")).origin
		# The palm lies on the torch's skin (not inside it) and at its grip, not its far end.
		var local: Vector3 = torch.global_transform.affine_inverse() * palm
		seen.append(grip.surface_distance(local))
		seen.append(local.distance_to(grip.palm))
	skeleton.skeleton_updated.connect(measure)
	await wait_process_frames(3)
	skeleton.skeleton_updated.disconnect(measure)
	assert_gt(seen.size(), 1)
	if seen.size() > 1:
		var thickness: float = minf(grip.bounds.size.x, minf(grip.bounds.size.y, grip.bounds.size.z))
		assert_lt(absf(seen[-2]), 0.015, "the torch's skin touches the model's own left palm, not buried in it")
		assert_lt(seen[-1], thickness / 2.0 + 0.03, "the palm is at the torch's grip")
	assert_null(player.get_node_or_null(^"ViewmodelArm"), "no second, floating arm")
	(player.get_node(^"%Flashlight") as Flashlight).set_on(false)
	await wait_physics_frames(30)
	await wait_process_frames(2)
	assert_true(torch.visible, "switched off it stays in the hand")
	(player.get_node(^"%Flashlight") as Flashlight).stow()
	await wait_physics_frames(30)
	await wait_process_frames(2)
	assert_false(torch.visible, "put away")


func test_a_rider_is_seated_with_the_hips_on_the_saddle() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	bike.global_position = Vector3(0, 0, -5)
	var player: Player = _make_player(3, false)
	await wait_physics_frames(2)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	animator.ride = bike
	animator.ride_seat = 0
	animator.seated = true
	for i: int in 40:
		animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.02)
	assert_eq(animator._player.assigned_animation, &"bike_idle")
	assert_almost_eq(animator.ride_weight(), 1.0, 0.01)
	var skeleton: Skeleton3D = _skeleton(player.get_node(^"%Body"))
	var seat: Vector3 = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(&"bike_seat")).origin
	var saddle: Node3D = RideMarkers.find(bike, RideMarkers.SADDLE)
	assert_not_null(saddle, "the bike has a saddle marker")
	assert_lt(seat.distance_to(saddle.global_position - Vector3.UP * HumanRig.SADDLE_SINK), 0.05)


## A turned hand of the human rig: the palm faces where it is asked and the thumb lies on the asked side.
func test_a_hand_turns_its_palm_and_thumb_where_asked() -> void:
	var model: Node = (load("res://assets/models/characters/p2/char_p2.glb") as PackedScene).instantiate()
	var rig: RigMeasure = RigMeasure.from_skeleton(_skeleton(model))
	assert_true(rig.has_hands())
	for side: int in 2:
		assert_eq(absf(rig.handed[side]), 1.0)
		var normal: Vector3 = Vector3(0.3, -1.0, 0.2).normalized()
		var thumb: Vector3 = Vector3(1.0, 0.3, 0.0).normalized()
		var hand: Basis = rig.hand_basis(side, normal, thumb)
		assert_almost_eq(hand.determinant(), 1.0, 0.001, "a rotation")
		assert_gt((hand * rig.palm_normal[side]).dot(normal), 0.999, "side %d: the palm faces the way asked" % side)
		var across: Vector3 = (thumb - normal * thumb.dot(normal)).normalized()
		assert_gt((hand * rig.thumb_side[side]).dot(across), 0.999, "side %d: the thumb on the asked side" % side)
	assert_ne(rig.handed[RigMeasure.LEFT], rig.handed[RigMeasure.RIGHT], "the two hands are mirror images")
	model.free()
