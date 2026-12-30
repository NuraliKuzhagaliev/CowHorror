extends SceneTree
## Not shipped. Lists what of the farm's map stands in a box: godot --headless --path . -s tools/probe_farm_map.gd -- x0 y0 z0 x1 y1 z1 [NAME_PART]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = Node3D.new()
	root.add_child(level)
	await process_frame
	var farm: Node3D = FarmsteadKit.place(level)
	await process_frame
	var file: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	for node: Node in farm.find_children("*", "Node3D", true, false):
		var one: Node3D = node as Node3D
		var mesh: MeshInstance3D = node as MeshInstance3D
		var box: AABB = one.global_transform * mesh.get_aabb() if mesh != null else AABB(one.global_position, Vector3.ZERO)
		file.store_line("%s|%s|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.0f" % [one.name, one.get_class(), box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z, rad_to_deg(one.global_rotation.y)])
	file.close()
	quit()
