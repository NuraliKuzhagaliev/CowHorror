extends GutTest
## Arman's body in the open calf pen of the cowshed (ArmanRemains): one body, no sackcloth, lying, the left arm gone and our gore on his bones,
## a prompt to look at him, and looking is finding the body.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()


func test_he_lies_in_the_calf_pen_and_the_cloth_is_gone() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	assert_not_null(arman)
	var farm: Node3D = _level.get(&"farm") as Node3D
	assert_null(farm.find_child("prop_friend_sacking_empty", true, false), "no second body under a cloth")
	var marker: Vector3 = SteppeKit.marker(farm, "cage_calf_pen")
	var chest: Vector3 = arman.body.bone_position(&"chest")
	assert_lt(Vector2(chest.x, chest.z).distance_to(Vector2(marker.x, marker.z)), 2.0, "in the pen")
	assert_lt(absf(chest.y - marker.y), 0.5, "lying, not standing")


func test_the_cage_of_the_calf_pen_is_gone_and_the_players_cages_stay() -> void:
	var farm: Node3D = _level.get(&"farm") as Node3D
	for piece: String in FarmsteadKit.REMOVED:
		assert_null(farm.find_child(piece, true, false), piece)
	assert_eq(FarmsteadKit.REMOVED.filter(func(piece: String) -> bool: return FarmsteadKit.DOORS.has(piece)), [], "no door of the game among them")
	for cage: String in ["BarnCage1", "BarnCage2", "BarnCage3", "BasementCage1", "BasementCage2", "BasementCage3", "BasementCage4"]:
		assert_not_null(farm.get_node_or_null(NodePath(cage)), cage)


## From the aisle, over the trough: a post of the pen may hide his face, his chest or his knees, never two of them.
func test_he_is_seen_and_can_be_looked_at_from_the_aisle() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for z: float in [-9.0, -8.0, -7.0, -6.0, -5.0, -4.5]:
		var eyes: Vector3 = Vector3(37.8, 1.62, z)
		var seen: int = 0
		for bone: StringName in [&"head", &"chest", &"shin.r"]:
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, arman.body.bone_position(bone) + Vector3.UP * 0.1, 1)
			seen += int(space.intersect_ray(ray).is_empty())
		assert_gte(seen, 2, "from z %.1f" % z)


## The use ray (2.2 m, world and items) of somebody who stands in the aisle at the trough finds his prompt.
func test_he_can_be_looked_at_over_the_trough() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var look: Node = arman.get_node(^"Look")
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var eyes: Vector3 = Vector3(37.2, 1.62, -6.75)
	var to: Vector3 = arman.body.bone_position(&"head") + Vector3.UP * 0.1 - eyes
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, eyes + to.normalized() * 2.2, 5))
	assert_false(hit.is_empty())
	assert_true(not hit.is_empty() and (hit["collider"] == look or look.is_ancestor_of(hit["collider"] as Node)), str(hit.get("collider")))


func test_the_arm_is_gone_and_the_gore_hangs_on_his_bones() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	assert_false(arman.body.has_part(KillPose.ARM_LEFT), "the arm the tentacle took")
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
