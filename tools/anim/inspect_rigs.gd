extends SceneTree

func _init() -> void:
	for path: String in ["res://assets/models/characters/timur.glb", "res://assets/models/characters/alina.glb", "res://assets/models/characters/danil.glb", "res://assets/models/characters/kira.glb"]:
		var m: Node3D = (load(path) as PackedScene).instantiate()
		root.add_child(m)
		print("== ", path, " scale ", m.scale, " rot ", m.rotation_degrees)
		for n: Node in m.find_children("*", "", true, false):
			print("  node ", m.get_path_to(n), " ", n.get_class())
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		print("  skel xf ", sk.transform, " global ", sk.global_transform.basis.get_euler())
		for i: int in sk.get_bone_count():
			print("  bone ", sk.get_bone_name(i), " parent ", sk.get_bone_parent(i), " restpos ", sk.get_bone_rest(i).origin, " rest_euler ", sk.get_bone_rest(i).basis.get_euler(), " gpos ", sk.get_bone_global_rest(i).origin)
		m.queue_free()
	for path: String in ["res://assets/models/vehicles/bicycle.glb", "res://assets/models/vehicles/car.glb"]:
		var m: Node3D = (load(path) as PackedScene).instantiate()
		root.add_child(m)
		print("== ", path)
		for n: Node in m.find_children("*", "Node3D", true, false):
			var s: String = ""
			if n is MeshInstance3D:
				var a: AABB = (n as MeshInstance3D).get_aabb()
				s = " aabb pos %s size %s" % [a.position, a.size]
			print("  ", n.name, " ", n.get_class(), " origin ", (n as Node3D).transform.origin, s)
	quit()
