extends GutTest
## Arman's body in the barn (ArmanRemains): one body, no sackcloth, lying, the left arm gone and our gore on his bones,
## a prompt to look at him, and looking is finding the body.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()


func test_he_lies_where_the_sackcloth_was_and_the_cloth_is_gone() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	assert_not_null(arman)
	var farm: Node3D = _level.get(&"farm") as Node3D
	assert_null(farm.find_child("prop_friend_body_covered", true, false), "no second body under a cloth")
	var marker: Vector3 = SteppeKit.marker(farm, "marker_friend_body")
	var chest: Vector3 = arman.body.bone_position(&"chest")
	assert_lt(Vector2(chest.x, chest.z).distance_to(Vector2(marker.x, marker.z)), 1.5, "by the marker")
	assert_lt(absf(chest.y - marker.y), 0.5, "lying, not standing")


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
