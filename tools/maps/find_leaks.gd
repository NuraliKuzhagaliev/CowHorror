extends Node3D
## godot --headless res://tools/maps/find_leaks.tscn : where the two riverside locations let a walker out.


func _ready() -> void:
	run()


func run() -> void:
	var level: Node3D = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	for tick: int in 4:
		await get_tree().physics_frame
	var started: int = Time.get_ticks_msec()
	var bounds: MapBounds = level.get_node(MapBounds.NODE_NAME) as MapBounds
	var starts: Array[Vector3] = [level.spawn_point, level.far_spot(0)]
	# Also from the story's places further on (model coordinates).
	for local: Vector3 in [Vector3(1492.4, 0.4, 51.2), Vector3(1745.6, 0.4, 82.3), Vector3(1913.2, 0.4, 58.5), Vector3(1917.0, 0.4, 170.3)]:
		starts.append(RiversideKit.to_world(local))
	var reached: PackedVector3Array = []
	var places: PackedVector3Array = []
	# One start at a time, to see how far each of them gets.
	for start: Vector3 in starts:
		var walked: PackedVector3Array = []
		places.append_array(WalkFlood.leaks(bounds, [start], -4.4, walked))
		var box: AABB = AABB(walked[0], Vector3.ZERO) if not walked.is_empty() else AABB()
		for at: Vector3 in walked:
			box = box.expand(at)
		print("FROM ", start, " walked ", walked.size(), " ", box.position, " .. ", box.end)
	print("LEAKS ", places.size(), " in ", (Time.get_ticks_msec() - started) / 1000.0, " s")
	for place: Vector3 in places:
		print("AT ", place)
	var squares: Dictionary = WalkFlood.summary(places)
	for square: Variant in squares:
		var sample: Vector3 = Vector3.ZERO
		for place: Vector3 in places:
			if floori(place.x / 20.0) * 20 == (square as Vector2i).x and floori(place.z / 20.0) * 20 == (square as Vector2i).y:
				sample = place
				break
		print("SQ ", square, " ", squares[square], " ", sample)
	get_tree().quit()
