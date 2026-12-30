extends SceneTree
## Not shipped. Draws the plan of a piece of the farm from its collision: walls black, floors by their height.
## godot --headless --path . -s tools/probe_farm_plan.gd -- OUT.png x0 z0 x1 z1 FLOOR_Y [pixels a metre]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = Node3D.new()
	root.add_child(level)
	await process_frame
	FarmsteadKit.place(level)
	for tick: int in 4:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	for job: int in range(0, args.size(), 7):
		var from: Vector2 = Vector2(float(args[job + 1]), float(args[job + 2]))
		var to: Vector2 = Vector2(float(args[job + 3]), float(args[job + 4]))
		var base: float = float(args[job + 5])
		var fine: float = float(args[job + 6])
		var size: Vector2i = Vector2i(((to - from) * fine).ceil())
		var plan: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
		for y: int in size.y:
			for x: int in size.x:
				var at: Vector2 = from + Vector2(x + 0.5, y + 0.5) / fine
				var top: Vector3 = Vector3(at.x, base + 1.75, at.y)
				var point: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
				point.position = top
				var colour: Color = Color(0.0, 0.0, 0.0)
				var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 6.0, 1)
				ray.hit_from_inside = true
				var hit: Dictionary = space.intersect_ray(ray)
				if hit.is_empty():
					colour = Color(0.6, 0.0, 0.6)
				else:
					var high: float = (hit["position"] as Vector3).y - base
					if high > 1.7:
						colour = Color.BLACK
					elif high > 0.12:
						colour = Color(1.0, 1.0 - high * 0.55, 0.2)
					elif high > -0.12:
						colour = Color(0.85, 0.85, 0.85)
					else:
						colour = Color(0.2, 0.5, clampf(1.2 + high * 0.25, 0.3, 1.0))
				for way: Vector3 in [Vector3.RIGHT, Vector3.BACK] as Array[Vector3]:
					var beside: Vector3 = Vector3(at.x, base + 2.15, at.y)
					for side: Vector3 in [way, -way] as Array[Vector3]:
						if not space.intersect_ray(PhysicsRayQueryParameters3D.create(beside - side * 0.6 / fine, beside + side * 0.6 / fine, 1)).is_empty():
							colour = Color.BLACK
				var metre: bool = fposmod(at.x, 1.0) < 1.0 / fine or fposmod(at.y, 1.0) < 1.0 / fine
				var five: bool = fposmod(at.x, 5.0) < 1.0 / fine or fposmod(at.y, 5.0) < 1.0 / fine
				if colour != Color.BLACK and (metre or five):
					colour = colour.lerp(Color(0.8, 0.0, 0.0) if five else Color(0.3, 0.3, 0.3), 0.7 if five else 0.25)
				plan.set_pixel(x, y, colour)
		plan.save_png(args[job])
	quit()
