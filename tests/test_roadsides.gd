extends GutTest
## The dressing of the roads of chapters 2 and 3 (N2Roadside, N3Roadside, RoadDressing): present, off the lane, the same on every peer.


func _positions(root: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for child: Node in root.get_children():
		if child is Node3D:
			out.append((child as Node3D).position)
	return out


func test_chapter_2_road_and_field_are_dressed() -> void:
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	N2Roadside.build(level)
	var roadside: Node3D = level.get_node(^"Roadside") as Node3D
	assert_gt(roadside.get_child_count(), 120)
	for piece: String in ["BusStopWall", "Wreck", "CrossPost", "ShedBack", "Furrow-50"]:
		assert_not_null(roadside.get_node_or_null(NodePath(piece)), piece)
	for child: Node in roadside.get_children():
		var node: Node3D = child as Node3D
		if node != null and (node.position.x > 340.0):
			assert_gt(absf(node.position.z - N2Rules.ROAD_Z), N2Rules.ROAD_HALF_WIDTH + 0.5, "%s is on the lane" % node.name)


func test_chapter_3_roads_are_dressed_and_the_post_stays_clear() -> void:
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	N3Roadside.build(level)
	var roadside: Node3D = level.get_node(^"Roadside") as Node3D
	assert_gt(roadside.get_child_count(), 60)
	assert_not_null(roadside.get_node_or_null(^"SignBoard"))
	for child: Node in roadside.get_children():
		var node: Node3D = child as Node3D
		if node == null:
			continue
		var at: Vector3 = node.position
		assert_false(at.x > 90.0 and at.z > -580.0 and at.z < -525.0 and not String(node.name).begins_with("Cart"), "%s is in the police post yard" % node.name)


func test_the_layout_is_the_same_on_every_peer() -> void:
	for builder: Callable in [N2Roadside.build, N3Roadside.build]:
		var first: Node3D = add_child_autofree(Node3D.new()) as Node3D
		builder.call(first)
		var second: Node3D = add_child_autofree(Node3D.new()) as Node3D
		builder.call(second)
		assert_eq(_positions(first.get_node(^"Roadside") as Node3D), _positions(second.get_node(^"Roadside") as Node3D))
