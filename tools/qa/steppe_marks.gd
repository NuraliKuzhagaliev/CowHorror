extends SceneTree
## QA helper (not shipped): world positions of the steppe story's markers, the herd and the corn, as the level places them.
func _initialize() -> void:
	var level: Node3D = (load("res://levels/steppe_road/steppe_road.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(level)
	for i: int in 5:
		await physics_frame
	var steppe: Node3D = level.get(&"steppe") as Node3D
	for prefix: String in ["marker_cow", "marker_herd", "trigger_", "path_swath", "path_field", "marker_field", "marker_bikes", "marker_corn"]:
		for node: Node in steppe.find_children(prefix + "*", "Node3D", true, false):
			print("%s %s" % [node.name, (node as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	for node: Node in level.find_children("HerdCow*", "Node3D", true, false):
		print("%s %s" % [node.name, (node as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	quit()
