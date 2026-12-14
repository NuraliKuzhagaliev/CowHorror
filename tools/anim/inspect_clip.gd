extends SceneTree

func _init() -> void:
	var m: Node3D = (load("res://assets/models/characters/timur.glb") as PackedScene).instantiate()
	root.add_child(m)
	print("rig xf ", (m.get_node("rig") as Node3D).transform)
	var ap: AnimationPlayer = m.get_node("AnimationPlayer")
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	print("anims ", ap.get_animation_list(), " root ", ap.root_node, " mixer cb ", sk.modifier_callback_mode_process)
	for clip: String in ["sit", "interact", "carry"]:
		ap.play(clip)
		ap.seek(0.35, true)
		ap.advance(0.0)
		print(clip, " hips ", sk.get_bone_global_pose(0).origin, " knee ", sk.get_bone_global_pose(sk.find_bone("shin.l")).origin, " elbow.r ", sk.get_bone_global_pose(sk.find_bone("forearm.r")).origin, " shin_rot ", sk.get_bone_pose_rotation(sk.find_bone("shin.l")).get_euler())
	print("hand rest in model: ", sk.get_bone_global_rest(sk.find_bone("forearm.r")) * Vector3(0.03, -0.33, 0.06))
	print("bone lens: ", ap.get_animation("sit").get_track_count())
	for i: int in 3:
		print(ap.get_animation("sit").track_get_path(i), " type ", ap.get_animation("sit").track_get_type(i))
	quit()
