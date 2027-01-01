extends SceneTree
## Not shipped. What of the farm's drawn meshes lies in a box, as cells of a grid: godot --headless --path . -s tools/probe_farm_verts.gd -- OUT x0 y0 z0 x1 y1 z1 CELL


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = Node3D.new()
	root.add_child(level)
	await process_frame
	var farm: Node3D = FarmsteadKit.place(level)
	await process_frame
	var file: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	var low: Vector3 = Vector3(float(args[1]), float(args[2]), float(args[3]))
	var box: AABB = AABB(low, Vector3(float(args[4]), float(args[5]), float(args[6])) - low)
	var cell: float = float(args[7])
	for node: Node in farm.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if not (mesh.global_transform * mesh.get_aabb()).intersects(box):
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var points: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var cells: Dictionary[Vector3i, AABB] = {}
			for point: Vector3 in points:
				var at: Vector3 = mesh.global_transform * point
				if box.has_point(at):
					var key: Vector3i = Vector3i((at / cell).floor())
					cells[key] = cells[key].expand(at) if cells.has(key) else AABB(at, Vector3.ZERO)
			var paint: Material = mesh.get_active_material(surface)
			for key: Vector3i in cells:
				file.store_line("%s|%s|%s|%s" % [mesh.name, paint.resource_name if paint != null else "-", cells[key].position.snappedf(0.01), cells[key].end.snappedf(0.01)])
	file.close()
	quit()
