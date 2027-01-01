extends SceneTree
## Not shipped. Heights of the farm's shapes on a grid: godot --headless --path . -s tools/probe_farm_rays.gd -- OUT x0 x1 z0 z1 from_y to_y step


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = Node3D.new()
	root.add_child(level)
	await process_frame
	FarmsteadKit.place(level)
	for tick: int in 4:
		await physics_frame
	var file: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
	for first: int in range(1, args.size(), 7):
		var of: PackedFloat64Array = []
		for index: int in 7:
			of.append(float(args[first + index]))
		file.store_line("== x %.2f..%.2f z %.2f.. from y %.2f to %.2f (columns x, rows z)" % [of[0], of[1], of[2], of[4], of[5]])
		var z: float = of[2]
		while z <= of[3] + 0.001:
			var line: String = "%7.2f " % z
			var x: float = of[0]
			while x <= of[1] + 0.001:
				var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, of[4], z), Vector3(x, of[5], z), 1))
				line += " ...." if hit.is_empty() else " %4.2f" % absf((hit["position"] as Vector3).y)
				x += of[6]
			file.store_line(line)
			z += of[6]
	file.close()
	quit()
