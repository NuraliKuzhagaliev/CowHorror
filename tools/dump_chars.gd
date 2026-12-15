extends SceneTree
func _init() -> void:
	for p: String in ["p2", "p3", "p4"]:
		var t: Node3D = (load("res://assets/models/characters/%s/char_%s.glb" % [p, p]) as PackedScene).instantiate()
		print("=== ", p)
		_d(t, 0)
		var s: Skeleton3D = t.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var names: Array[String] = []
		for i: int in s.get_bone_count():
			names.append("%d:%s<%d" % [i, s.get_bone_name(i), s.get_bone_parent(i)])
		print("BONES ", names)
		for b: String in ["camera", "hand_item.R", "hand_item.L", "bike_seat", "head", "root"]:
			var i: int = s.find_bone(b)
			if i >= 0:
				print(" ", b, " rest ", s.get_bone_global_rest(i).origin)
		var ap: AnimationPlayer = t.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var line: Array[String] = []
		for a: String in ap.get_animation_list():
			var an: Animation = ap.get_animation(a)
			line.append("%s %.2f L%d T%d" % [a, an.length, an.loop_mode, an.get_track_count()])
		print("ANIMS ", line)
	quit()
func _d(n: Node, d: int) -> void:
	var e: String = ""
	if n is MeshInstance3D:
		var m: MeshInstance3D = n as MeshInstance3D
		e = " surf=%d skin=%s aabb=%s" % [m.mesh.get_surface_count(), m.skin != null, m.get_aabb()]
		for i: int in m.mesh.get_surface_count():
			var mat: StandardMaterial3D = m.get_active_material(i) as StandardMaterial3D
			if mat: e += " [%s cull=%d tr=%d filter=%d tex=%s]" % [mat.resource_name, mat.cull_mode, mat.transparency, mat.texture_filter, str(mat.albedo_texture.get_size()) if mat.albedo_texture else "-"]
	print("  ".repeat(d), n.name, " [", n.get_class(), "]", e)
	for c: Node in n.get_children(): _d(c, d + 1)
