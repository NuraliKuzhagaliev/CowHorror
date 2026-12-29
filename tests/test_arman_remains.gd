extends GutTest
## Arman hung up in the basement opposite the cages (ArmanRemains): by the right wrist, dead still, the left arm gone and our
## gore on his bones, in sight of every cage; a prompt to look at him, and looking is finding the body.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_process_frames(12)


func after_all() -> void:
	_level.free()


func test_he_hangs_by_one_wrist_opposite_the_cages() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	assert_not_null(arman)
	var farm: Node3D = _level.get(&"farm") as Node3D
	assert_null(farm.find_child("prop_friend_body_covered", true, false), "no second body under a cloth")
	var middle: Vector3 = (SteppeKit.marker(farm, "cage_drop_02") + SteppeKit.marker(farm, "cage_drop_03")) / 2.0
	var wrist: Vector3 = arman.body.bone_position(&"hand.r")
	var mark: Vector3 = SteppeKit.marker(farm, "marker_arman_hang")
	assert_lt(wrist.distance_to(arman.iron), 0.05, "where the iron holds it")
	assert_lt(arman.iron.distance_to(mark if mark.is_finite() else middle + Vector3(0.0, 2.0, 5.07)), 0.61)
	var chest: Vector3 = arman.body.bone_position(&"chest")
	var foot: Vector3 = arman.body.bone_position(&"foot.r")
	assert_lt(chest.y, wrist.y - 0.3, "under it")
	assert_lt(foot.y, chest.y - 0.8, "upright")
	assert_between(foot.y - middle.y, 0.02, 0.6, "his feet barely reach the floor")
	assert_lt(Vector2(chest.x - wrist.x, chest.z - wrist.z).length(), 0.75, "his weight under the wrist")
	assert_gt((arman.global_basis.z).dot((middle - arman.global_position).normalized()), 0.9, "turned to them")
	var before: Vector3 = arman.body.bone_position(&"head")
	await wait_seconds(0.5)
	assert_almost_eq(arman.body.bone_position(&"head"), before, Vector3.ONE * 0.001, "he does not move")


func test_the_cage_of_the_calf_pen_is_gone_and_the_players_cages_stay() -> void:
	var farm: Node3D = _level.get(&"farm") as Node3D
	for piece: String in FarmsteadKit.REMOVED:
		assert_null(farm.find_child(piece, true, false), piece)
	assert_eq(FarmsteadKit.REMOVED.filter(func(piece: String) -> bool: return FarmsteadKit.DOORS.has(piece)), [], "no door of the game among them")
	for cage: String in ["BarnCage1", "BarnCage2", "BarnCage3", "BasementCage1", "BasementCage2", "BasementCage3", "BasementCage4"]:
		assert_not_null(farm.get_node_or_null(NodePath(cage)), cage)


## Between the bars of the first three cages. Before the fourth stands a pillar of the map, just between it and the artist's
## mark: whoever wakes there is not taken for somebody who sees him.
func test_he_is_seen_from_the_cages() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var farm: Node3D = _level.get(&"farm") as Node3D
	for cage: String in ["cage_drop_01", "cage_drop_02", "cage_drop_03", "cage_drop_04"]:
		var most: int = 0
		var places: Array[Vector3] = []
		for aside: float in [0.0, -0.6, 0.6, -0.3, 0.3]:
			for ahead: float in [0.0, 0.5, -0.4]:
				var from: Vector3 = SteppeKit.marker(farm, cage) + Vector3(aside, 1.62, ahead)
				assert_lt(from.distance_to(arman.global_position), ArmanRemains.SEEN_WITHIN)
				var seen: int = 0
				for bone: StringName in [&"head", &"chest", &"shin.r"]:
					seen += int(arman.is_clear(from, arman.body.bone_position(bone)))
				if seen >= 2:
					places.append(from)
				most = maxi(most, seen)
		gut.p("%s: seen from %d of 15 places" % [cage, places.size()])
		if cage != "cage_drop_04":
			assert_gte(most, 2, "from %s" % cage)


func test_he_can_be_looked_at_from_before_him() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var look: Node = arman.get_node(^"Look")
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var eyes: Vector3 = arman.global_position + Vector3(0.2, 1.62, -1.5)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, arman.body.bone_position(&"chest"), 5))
	assert_true(not hit.is_empty() and hit["collider"] == look, str(hit.get("collider")))


func test_the_arm_is_gone_and_the_gore_hangs_on_his_bones() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	assert_false(arman.body.has_part(KillPose.ARM_LEFT), "torn off at the shoulder")
	assert_true(arman.body.has_part(KillPose.ARM_RIGHT))
	for piece: String in ArmanRemains.PIECES:
		var attachment: BoneAttachment3D = arman.body.skeleton.get_node_or_null("Gore" + piece) as BoneAttachment3D
		assert_not_null(attachment, piece)
		if attachment != null:
			assert_eq(attachment.get_child_count(), 1, piece)
			var mesh: MeshInstance3D = attachment.get_child(0) as MeshInstance3D
			var material: ShaderMaterial = mesh.get_active_material(0) as ShaderMaterial
			assert_true(material != null and bool(material.get_shader_parameter(&"use_vertex_color")), "%s in its colours" % piece)


func test_looking_at_him_finds_the_body() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var look: Interactable = arman.get_node_or_null(^"Look/Interactable") as Interactable
	assert_not_null(look)
	if look != null:
		assert_eq(look.prompt_key, "F2_PROMPT_LOOK_ARMAN")
	var story: FarmsteadStory = _level.get(&"story") as FarmsteadStory
	assert_false(story.body_found)
	arman.looked_at.emit(null)
	assert_true(story.body_found)
