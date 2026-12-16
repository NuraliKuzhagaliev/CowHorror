extends SceneTree
## Prints, row by row along the route, how far the ground of the two riverside locations reaches to each side, and
## the outline polygons to paste into levels/riverside_road/bounds.tres (godot --headless -s tools/maps/ground_extent.gd).

const ROW: float = 20.0
const INSET: float = 3.0


func _initialize() -> void:
	run()


func run() -> void:
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	RiversideKit.place(holder)
	RiversideKit.place_far(holder)
	for tick: int in 4:
		await physics_frame
	var space: PhysicsDirectSpaceState3D = holder.get_world_3d().direct_space_state
	for span: Vector2 in [Vector2(8.0, 560.0), Vector2(-1520.0, -968.0)]:
		var left: PackedStringArray = []
		var right: PackedStringArray = []
		var z: float = span.x
		while true:
			var low: float = -999.0
			var high: float = -999.0
			# The unbroken run of ground that holds the middle of the route (world x = 0).
			for side: float in [-1.0, 1.0]:
				var x: float = 0.0
				while absf(x) < 320.0:
					var clear: bool = true
					for dz: float in [-ROW / 2.0, -ROW / 4.0, 0.0, ROW / 4.0, ROW / 2.0]:
						var at_z: float = clampf(z + dz, span.x, span.y)
						var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
							Vector3(x, 2.5, at_z), Vector3(x, -13.0, at_z), 1)
						clear = clear and not space.intersect_ray(query).is_empty()
					if not clear:
						break
					x += side
				if side < 0.0:
					low = x + INSET
				else:
					high = x - INSET
			left.append("%d, %d" % [roundi(low), roundi(z)])
			right.append("%d, %d" % [roundi(high), roundi(z)])
			if z >= span.y:
				break
			z = minf(z + ROW, span.y)
		right.reverse()
		print("RING ", ", ".join(left), ", ", ", ".join(right))
	quit()
