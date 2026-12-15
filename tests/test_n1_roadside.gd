extends GutTest
## The dressing along the road of chapter 1 (N1Roadside): there is something to see, the lane stays free, the layout is the same everywhere.


func _built() -> Node3D:
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	N1Roadside.build(level)
	return level.get_node(^"Roadside") as Node3D


func test_the_road_has_trees_bushes_poles_and_set_pieces() -> void:
	var roadside: Node3D = _built()
	assert_gt(roadside.get_child_count(), 150, "the road is not empty")
	for piece: String in ["Wreck", "BusStopWall", "SignBoard", "FarmTrack", "Bale0"]:
		assert_not_null(roadside.get_node_or_null(NodePath(piece)), piece)


func test_nothing_stands_in_the_lane() -> void:
	var roadside: Node3D = _built()
	for child: Node in roadside.get_children():
		var node: Node3D = child as Node3D
		if node == null or node.name.begins_with("FarmTrack") or node.name.begins_with("Gate"):
			continue
		var nearest: Vector3 = PathWalker.point_at(N1Rules.ROAD, PathWalker.project(N1Rules.ROAD, node.global_position))
		var from_road: float = Vector2(nearest.x - node.global_position.x, nearest.z - node.global_position.z).length()
		assert_gt(from_road, N1Rules.ROAD_WIDTH / 2.0 + 0.5, "%s is %.1f m from the middle of the road" % [node.name, from_road])


func test_the_layout_is_the_same_on_every_peer() -> void:
	var first: Array[Vector3] = []
	for child: Node in _built().get_children():
		if child is Node3D:
			first.append((child as Node3D).position)
	var second: Array[Vector3] = []
	for child: Node in _built().get_children():
		if child is Node3D:
			second.append((child as Node3D).position)
	assert_eq(first, second)
