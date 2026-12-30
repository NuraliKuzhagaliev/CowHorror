extends GutTest
## The models of the scares (tools/scares): bones, clips, shapes, triangles, no scale left in, and who is seen when.

const CASHIER_NOW: PackedScene = preload("res://assets/models/characters/cashier/char_cashier.glb")
const CASHIER: PackedScene = preload("res://assets/models/characters/cashier/char_cashier_scream.glb")
const ASEL: PackedScene = preload("res://assets/models/characters/asel/char_asel.glb")
const FARMER: PackedScene = preload("res://assets/models/farmer/char_farmer.glb")
const HOOK: PackedScene = preload("res://assets/models/farmer/coat_on_hook.glb")

## Seconds, and whether it goes round.
const CASHIER_CLIPS: Dictionary[StringName, Array] = {&"cashier_lunge": [0.6, false], &"cashier_at_glass": [4.0, true]}
const FARMER_CLIPS: Dictionary[StringName, Array] = {
	&"farmer_as_coat": [4.0, true], &"farmer_off_hook": [1.1, false], &"farmer_sit": [4.0, true], &"farmer_rise": [0.9, false],
}
const ASEL_CLIPS: Dictionary[StringName, Array] = {
	&"asel_idle": [4.0, true], &"asel_look": [0.9, false], &"asel_scream": [0.6, false], &"asel_rear": [0.6, false],
	&"asel_crawl": [1.4, true], &"asel_scuttle": [1.0, true], &"asel_coats": [3.0, true], &"asel_hush": [2.2, false],
	&"asel_reach": [0.7, false], &"asel_curled": [4.0, true], &"asel_peek_up": [1.6, false],
}
## Metres in one turn of the clip: whoever moves her must keep to it.
const CRAWL: float = 0.62
const SCUTTLE: float = 3.0
## The height of a wrist whose palm lies on the floor, and a little more.
const WRIST_ON_FLOOR: float = 0.042


func _made(scene: PackedScene) -> Node3D:
	return add_child_autofree(scene.instantiate() as Node3D)


func _meshes(model: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found


func _mesh(model: Node, title: String) -> MeshInstance3D:
	return model.find_child(title, true, false) as MeshInstance3D


func _skeleton(model: Node) -> Skeleton3D:
	return model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D


func _player(model: Node) -> AnimationPlayer:
	return model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer


func _triangles(meshes: Array[MeshInstance3D]) -> int:
	var count: int = 0
	for mesh: MeshInstance3D in meshes:
		for surface: int in mesh.mesh.get_surface_count():
			count += (mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


func _assert_clips(model: Node, clips: Dictionary[StringName, Array]) -> void:
	var player: AnimationPlayer = _player(model)
	for clip: StringName in clips:
		assert_true(player.has_animation(clip), String(clip))
		if player.has_animation(clip):
			assert_almost_eq(player.get_animation(clip).length, float(clips[clip][0]), 0.04, String(clip))


func _bone_at(model: Node3D, clip: StringName, time: float, bone: String) -> Vector3:
	var player: AnimationPlayer = _player(model)
	player.play(clip, 0.0)
	player.seek(time, true)
	var skeleton: Skeleton3D = _skeleton(model)
	skeleton.force_update_all_bone_transforms()
	return model.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin))


func test_the_cashier_at_rest_is_the_same_man_to_the_last_corner() -> void:
	var now: Node3D = _made(CASHIER_NOW)
	var him: Node3D = _made(CASHIER)
	ScareFace.of(him)
	for title: String in ["cashier_body", "cashier_head"]:
		var old: Array = _mesh(now, title).mesh.surface_get_arrays(0)
		var made: Array = _mesh(him, title).mesh.surface_get_arrays(0)
		assert_eq(_mesh(him, title).get_aabb().size.snappedf(0.001).x, _mesh(now, title).get_aabb().size.snappedf(0.001).x, title)
		assert_true((old[Mesh.ARRAY_INDEX] as PackedInt32Array).size() >= (made[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), title)
	var seen: Array[MeshInstance3D] = _meshes(him).filter(func(mesh: MeshInstance3D) -> bool: return mesh.visible)
	assert_eq(_triangles(seen), _triangles(_meshes(now)), "body, neck and head together are what they were")
	for clip: String in _player(now).get_animation_list():
		assert_true(_player(him).has_animation(clip), clip)


func test_the_cashier_has_one_head_at_a_time() -> void:
	var him: Node3D = _made(CASHIER)
	var face: ScareFace = ScareFace.of(him)
	assert_true(_mesh(him, "cashier_head").visible)
	assert_true(_mesh(him, "cashier_neck").visible)
	assert_false(_mesh(him, "cashier_scream_head").visible)
	assert_false(_mesh(him, "cashier_scream_eyes").visible)
	face.scream(1.0)
	assert_false(_mesh(him, "cashier_head").visible)
	assert_false(_mesh(him, "cashier_neck").visible)
	assert_true(_mesh(him, "cashier_scream_head").visible)
	assert_true(_mesh(him, "cashier_scream_eyes").visible)
	var head: MeshInstance3D = _mesh(him, "cashier_scream_head")
	assert_eq(head.get_blend_shape_value(head.find_blend_shape_by_name(ScareFace.MOUTH)), 1.0)
	face.rest()
	assert_true(_mesh(him, "cashier_head").visible)
	assert_eq(face.amount_of(ScareFace.MOUTH), 0.0)


func test_every_face_has_its_shapes() -> void:
	var screaming: MeshInstance3D = _mesh(_made(CASHIER), "cashier_scream_head")
	for shape: StringName in [ScareFace.MOUTH, ScareFace.WIDE, ScareFace.SHUT]:
		assert_gte(screaming.find_blend_shape_by_name(shape), 0, String(shape))
	var head: MeshInstance3D = _mesh(_made(ASEL), "asel_head")
	for shape: StringName in [ScareFace.MOUTH, ScareFace.WIDE, ScareFace.SHUT, ScareFace.HAIR]:
		assert_gte(head.find_blend_shape_by_name(shape), 0, String(shape))
	var farmer: Node3D = _made(FARMER)
	assert_gte(_mesh(farmer, "farmer_head").find_blend_shape_by_name(ScareFace.MOUTH), 0)
	assert_gte(_mesh(farmer, "farmer_eyes").find_blend_shape_by_name(ScareFace.LIT), 0)
	assert_gte(_mesh(_made(HOOK), "coat_and_hat").find_blend_shape_by_name(&"breathe"), 0)


func test_clips_have_their_lengths_and_the_loops_go_round() -> void:
	_assert_clips(_made(CASHIER), CASHIER_CLIPS)
	_assert_clips(_made(ASEL), ASEL_CLIPS)
	_assert_clips(_made(FARMER), FARMER_CLIPS)
	var asel: Node3D = _made(ASEL)
	for clip: StringName in ASEL_CLIPS:
		if not ASEL_CLIPS[clip][1]:
			continue
		var length: float = _player(asel).get_animation(clip).length
		for bone: String in ["head", "hand.L", "hand.R", "foot.L", "foot.R"]:
			var start: Vector3 = _bone_at(asel, clip, 0.0, bone)
			var end: Vector3 = _bone_at(asel, clip, length, bone)
			assert_almost_eq(start.distance_to(end), 0.0, 0.01, "%s %s" % [clip, bone])


## A hand on the floor goes back under her exactly as fast as she goes forward. The import thins the keys out, so that a hand
## may dip for a frame: hence the two centimetres.
func test_asel_does_not_slide() -> void:
	var asel: Node3D = _made(ASEL)
	for gait: Array in [[&"asel_crawl", CRAWL], [&"asel_scuttle", SCUTTLE]]:
		var clip: StringName = gait[0]
		var pace: float = float(gait[1]) / _player(asel).get_animation(clip).length
		var step: float = 1.0 / 30.0
		for bone: String in ["hand.L", "hand.R"]:
			var borne: int = 0
			var time: float = 0.0
			while time + step < _player(asel).get_animation(clip).length:
				var here: Vector3 = _bone_at(asel, clip, time, bone)
				var next: Vector3 = _bone_at(asel, clip, time + step, bone)
				if maxf(here.y, next.y) < WRIST_ON_FLOOR:
					borne += 1
					assert_almost_eq(here.z - next.z, pace * step, 0.02, "%s %s at %.2f" % [clip, bone, time])
				time += step
			assert_gt(borne, 5, "%s %s bears her for a while" % [clip, bone])


func test_asel_has_the_bones_of_the_others_and_the_tag_on_her_left_wrist() -> void:
	var skeleton: Skeleton3D = _skeleton(_made(ASEL))
	for bone: String in ["root", "hips", "spine", "chest", "neck", "head", "hand.L", "hand.R", "palm.L", "palm.R", "foot.L", "foot.R", "camera", "tag"]:
		assert_gte(skeleton.find_bone(bone), 0, bone)
	var tag: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("tag")).origin
	var left: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("hand.L")).origin
	assert_lt(tag.distance_to(left), 0.12)


func test_triangles_stay_within_what_was_agreed() -> void:
	assert_between(_triangles(_meshes(_made(ASEL))), 1500, 2300)
	assert_lt(_triangles([_mesh(_made(CASHIER), "cashier_scream_head")] as Array[MeshInstance3D]), 900)
	assert_lt(_triangles(_meshes(_made(FARMER))), 4300)
	assert_lt(_triangles(_meshes(_made(HOOK))), 900)


func test_no_scale_is_left_in_the_files() -> void:
	for scene: PackedScene in [CASHIER, ASEL, FARMER, HOOK, ScareFace.COAT]:
		var model: Node3D = _made(scene)
		for node: Node in model.find_children("*", "Node3D", true, false):
			assert_almost_eq((node as Node3D).scale, Vector3.ONE, Vector3.ONE * 0.001, "%s in %s" % [node.name, scene.resource_path])


func test_the_farmer_wears_the_coat_and_hangs_where_the_empty_one_hangs() -> void:
	var farmer: Node3D = _made(FARMER)
	var coat: MeshInstance3D = ScareFace.dress(farmer)
	assert_eq(coat.get_node(coat.skeleton), _skeleton(farmer) as Node)
	assert_eq(_skeleton(farmer).get_bone_count(), coat.skin.get_bind_count(), "the coat knows all his bones")
	var empty: AABB = _mesh(_made(HOOK), "coat_and_hat").get_aabb()
	var head: Vector3 = _bone_at(farmer, &"farmer_as_coat", 0.0, "head")
	assert_true(empty.has_point(head), "his head is under the hat of the empty one")
