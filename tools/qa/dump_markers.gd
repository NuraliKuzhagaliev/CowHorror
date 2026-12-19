extends SceneTree
## QA helper (not shipped): world positions of the steppe markers.
func _initialize() -> void:
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	var model: Node3D = (load("res://assets/steppe/models/env_steppe_loc03.glb") as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	await process_frame
	for node: Node in model.find_children("*", "Node3D", true, false):
		if not node is MeshInstance3D and not node is CollisionObject3D and not node is CollisionShape3D:
			var n: String = String(node.name)
			if n.begins_with("marker") or n.begins_with("trigger") or n.begins_with("path") or n.begins_with("spawn") or n.begins_with("event"):
				print("%s %s" % [n, (node as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	quit()
