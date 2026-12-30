extends GutTest
## The skater model of Timur (assets/models/characters/timur_skater/): the scan of the artist rigged on the game's
## skeleton. It must carry the bones and clips the game calls by name, keep the original drawing, face -Z like the
## other characters, and be what a `Player` of character 0 wears.

const MODEL: PackedScene = preload("res://assets/models/characters/timur_skater/timur_skater.glb")
const SOURCE: PackedScene = preload("res://assets/models/characters/timur_skater/skater.glb")
const BONES: Array[String] = ["hips", "spine", "head", "upper_arm.l", "forearm.l", "upper_arm.r", "forearm.r", "thigh.l", "shin.l", "thigh.r", "shin.r", "hand.L", "fingers.L", "thumb.L", "hand_item.L", "hand.R", "fingers.R", "thumb.R", "hand_item.R"]
const CLIPS: Array[String] = ["carry", "crouch_idle", "crouch_walk", "idle", "interact", "jump", "run", "sit", "throw", "walk"]


func _skeleton(model: Node) -> Skeleton3D:
	return model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func test_it_has_the_skeleton_the_game_calls_by_name() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate()) as Node3D
	var skeleton: Skeleton3D = _skeleton(model)
	assert_eq(skeleton.get_bone_count(), BONES.size() + RigMeasure.TWIST_BONES.size() + HandRig.PALM_BONES.size() + 2 * HandRig.DIGITS.size() * HandRig.JOINTS)
	for bone: String in BONES:
		assert_gte(skeleton.find_bone(bone), 0, "bone %s" % bone)
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	assert_true(rig.valid)
	assert_true(rig.has_hands(), "his fingers close round what he holds")
	assert_almost_eq(rig.scale, 1.0, 0.001, "he is the tallest of the four, as before")


func test_it_has_the_ten_clips_with_every_bone_animated() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate()) as Node3D
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip: String in CLIPS:
		assert_true(ap.has_animation(clip), clip)
		assert_gt(ap.get_animation(clip).length, 0.2, "%s has a length" % clip)
		# His own hand bones may carry a track at rest; every bone of the body moves in the clip.
		var moved: int = 0
		for track: int in ap.get_animation(clip).get_track_count():
			var bone: String = ap.get_animation(clip).track_get_path(track).get_concatenated_subnames()
			if BONES.find(bone) < 11:
				moved += 1
		assert_gte(moved, 11, "%s moves the body's bones" % clip)


func test_the_body_and_the_head_are_two_skinned_meshes_so_the_head_can_be_hidden() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate()) as Node3D
	var head: MeshInstance3D = model.find_child("Head", true, false) as MeshInstance3D
	var body: MeshInstance3D = model.find_child("Body", true, false) as MeshInstance3D
	assert_not_null(head)
	assert_not_null(body)
	assert_not_null(head.skin)
	assert_not_null(body.skin)
	assert_gt(head.get_aabb().position.y, 1.4, "the head mesh is only the head, the cap and the hair")
	assert_lt(body.get_aabb().position.y, 0.05, "the body reaches the soles")
	var top: float = maxf(body.get_aabb().end.y, head.get_aabb().end.y)
	assert_between(top, 1.7, 1.8, "a 1.75 m skater")


## The dirty clothes are the artist's own pictures, only the wall behind him is one flat colour and the colours are fewer
## (tools/heroes/make_hero_looks.py): inside his outline nothing may move or change to the eye.
func test_the_artists_drawing_is_kept_in_place() -> void:
	var wanted: Dictionary = _textures(add_child_autofree(SOURCE.instantiate()) as Node3D)
	var got: Dictionary = _textures(add_child_autofree(MODEL.instantiate()) as Node3D)
	assert_eq(wanted.size(), 2, "the scan has a front and a back image")
	for key: String in wanted:
		assert_true(got.has(key), "the image %s is in the rigged model" % key)
		var before: Image = wanted[key]
		var after: Image = got[key]
		var off: float = 0.0
		var count: int = 0
		# The chest, the legs and the face: from the shoulders' width in the middle of the picture.
		for y: int in range(460, 1290, 7):
			for x: int in range(440, 500, 5):
				var u: float = (x + 0.5) / before.get_width()
				var old: Color = before.get_pixel(x, y)
				if old.s < 0.05 and old.v > 0.65:
					continue
				var now: Color = after.get_pixel(int(u * after.get_width()), y)
				off += absf(old.r - now.r) + absf(old.g - now.g) + absf(old.b - now.b)
				count += 1
		assert_gt(count, 300, key)
		assert_lt(off / count / 3.0, 0.035, "%s: mean difference of a colour" % key)


func _textures(root: Node) -> Dictionary:
	var out: Dictionary = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var material: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if material != null and material.albedo_texture != null and material.resource_name.contains("scan"):
				var image: Image = material.albedo_texture.get_image()
				if image.is_compressed():
					image.decompress()
				out[material.resource_name.substr(0, 2)] = image
	return out


func test_he_keeps_the_ps1_look() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate()) as Node3D
	PsxMaterial.apply_to(model)
	var body: MeshInstance3D = model.find_child("Body", true, false) as MeshInstance3D
	var converted: int = 0
	for surface: int in body.mesh.get_surface_count():
		if body.get_surface_override_material(surface) is ShaderMaterial:
			converted += 1
	assert_gte(converted, 2, "the two scan materials take the PS1 shader (nearest, vertex snapping)")


func test_he_faces_minus_z_like_everybody() -> void:
	var model: Node3D = add_child_autofree(MODEL.instantiate()) as Node3D
	var head: MeshInstance3D = model.find_child("Head", true, false) as MeshInstance3D
	# the face is in front of the back of the head: nose side at -Z
	var aabb: AABB = head.get_aabb()
	var verts: PackedVector3Array = head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var front: float = 0.0
	for v: Vector3 in verts:
		if v.y > 1.55 and v.y < 1.65 and absf(v.x) < 0.03:
			front = minf(front, v.z)
	assert_lt(front, -0.05, "the nose and the brow stand out toward -Z")
	assert_gt(aabb.end.z, 0.05, "the cap strap and the hair at the back")


func test_a_player_of_character_zero_wears_him_and_plays_the_clips() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.character = 0
	add_child_autofree(player)
	await wait_physics_frames(3)
	var body: Node = player.get_node(^"%Body")
	var model: Node = body.get_child(body.get_child_count() - 1)
	assert_not_null(model.find_child("Body", true, false), "the body mesh of the skater")
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	assert_eq(ap.current_animation, "idle")
	assert_eq(ap.get_animation("walk").loop_mode, Animation.LOOP_LINEAR)
