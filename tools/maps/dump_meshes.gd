extends Node
## Prints every mesh of a level whose box touches an area of the world: what the edge of a map is made of.
## godot --headless --path . res://tools/maps/dump_meshes.tscn -- LEVEL_PATH X0 Z0 X1 Z1 [FILTER]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node = (load(args[0]) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	var area: Rect2 = Rect2(Vector2(float(args[1]), float(args[2])), Vector2.ZERO).expand(Vector2(float(args[3]), float(args[4])))
	var wanted: String = args[5] if args.size() > 5 else ""
	for node: Node in level.find_children("*", "VisualInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		var flat: Rect2 = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		if not area.intersects(flat) or wanted != "" and not String(mesh.name).contains(wanted):
			continue
		var looks: PackedStringArray = []
		for surface: int in mesh.mesh.get_surface_count():
			looks.append(String(mesh.mesh.surface_get_material(surface).resource_name) if mesh.mesh.surface_get_material(surface) != null else "-")
		print("M %s | x %.1f..%.1f y %.2f..%.2f z %.1f..%.1f | %s" % [mesh.name, box.position.x, box.end.x, box.position.y,
			box.end.y, box.position.z, box.end.z, ",".join(looks)])
	for node: Node in level.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		var faces: ConcavePolygonShape3D = shape.shape as ConcavePolygonShape3D
		if faces == null or shape.get_parent().get_parent() is MeshInstance3D or wanted != "" and not String(shape.get_parent().name).contains(wanted):
			continue
		var bounds: AABB = AABB(shape.global_transform * faces.get_faces()[0], Vector3.ZERO)
		for point: Vector3 in faces.get_faces():
			bounds = bounds.expand(shape.global_transform * point)
		if area.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
			print("C %s | x %.1f..%.1f y %.2f..%.2f z %.1f..%.1f" % [shape.get_parent().name, bounds.position.x, bounds.end.x,
				bounds.position.y, bounds.end.y, bounds.position.z, bounds.end.z])
	get_tree().quit()
