class_name MapDoors
extends RefCounted
## Turns the fixed door leaves of an artist's map into working doors (E to open) that keep the artist's mesh.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")


## `turn` (radians): how far the leaf lies from the door's own way (from the hinge along +X).
## `closed_yaw` (radians, in the holder): where the door is shut, for a leaf the artist left ajar.
static func hang(holder: Node3D, leaf_name: String, door_name: String, turn: float = 0.0, closed_yaw: float = NAN) -> Door:
	var leaf: MeshInstance3D = holder.find_child(leaf_name, true, false) as MeshInstance3D
	if leaf == null:
		push_error("MapDoors: no door '%s' in the model" % leaf_name)
		return null
	var at: Transform3D = in_holder(leaf, holder)
	if not is_nan(closed_yaw):
		at.basis = Basis(Vector3.UP, closed_yaw)
	# The leaf's box as seen from the door (x from the hinge, y up, z through).
	var box: AABB = Transform3D(Basis(Vector3.UP, -turn), Vector3.ZERO) * leaf.get_aabb()
	var door: Door = DOOR.instantiate() as Door
	door.name = door_name
	door.transform = at * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	panel.position = box.get_center()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = box.size
	(panel.get_node(^"CollisionShape3D") as CollisionShape3D).shape = shape
	var flat: MeshInstance3D = panel.get_node(^"Mesh") as MeshInstance3D
	var skin: MeshInstance3D = MeshInstance3D.new()
	skin.name = "Skin"
	skin.mesh = leaf.mesh
	for surface: int in leaf.mesh.get_surface_count():
		skin.set_surface_override_material(surface, leaf.get_surface_override_material(surface))
	skin.material_override = leaf.material_override
	skin.transform = Transform3D(Basis(Vector3.UP, -turn), -panel.position)
	panel.remove_child(flat)
	flat.free()
	panel.add_child(skin)
	leaf.get_parent().remove_child(leaf)
	leaf.free()
	holder.add_child(door)
	return door


## A node's transform in the holder's frame (the model's own coordinates), before anything is in the tree.
static func in_holder(node: Node3D, holder: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	var up: Node = node.get_parent()
	while up != holder:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at
