class_name MapDoors
extends RefCounted
## Turns the fixed door leaves of an artist's map into working doors (E to open) that keep the artist's mesh.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
## Leaves with these words in their names: a cage is taken by its own bar, a farm door by a pull, the rest have levers.
const BARRED: String = "cage"
const PULLED: Array[String] = ["cowshed", "barn", "basement", "gate", "slaughter", "fridge"]


## What the leaf is made of, told by its name.
static func leaf_kind(leaf_name: String) -> Door.Leaf:
	if leaf_name.contains(BARRED):
		return Door.Leaf.CAGE
	if leaf_name.contains("fridge"):
		return Door.Leaf.FRIDGE
	return Door.Leaf.GLASS if leaf_name.contains("door_shop") else Door.Leaf.WOOD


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
	door.leaf = leaf_kind(leaf_name)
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
	_add_handles(door, leaf_name, leaf.mesh.get_faces(), Basis(Vector3.UP, -turn), box)
	leaf.get_parent().remove_child(leaf)
	leaf.free()
	holder.add_child(door)
	return door


static func handle_kind(leaf_name: String) -> DoorHandle.Kind:
	if leaf_name.contains(BARRED):
		return DoorHandle.Kind.BAR
	for word: String in PULLED:
		if leaf_name.contains(word):
			return DoorHandle.Kind.PULL
	return DoorHandle.Kind.LEVER


## The artist's leaves have no handles: they go on its real faces near the free edge. In a cage the hand takes the bar
## nearest to that place.
static func _add_handles(door: Door, leaf_name: String, faces: PackedVector3Array, to_door: Basis, box: AABB) -> void:
	door.handles = handle_kind(leaf_name)
	var at: Vector3 = Vector3(box.end.x - Door.HANDLE_IN, box.position.y + Door.HANDLE_HEIGHT, 0.0)
	var reach: Array[float] = [-INF, INF]
	for step: int in 24:
		# Sideways from the wanted place until the ray meets something (always at once on a plain leaf).
		var x: float = at.x + (0.008 * ceilf(step / 2.0)) * (1.0 if step % 2 == 0 else -1.0)
		reach = _faces_at(faces, to_door, Vector3(x, at.y, 0.0))
		if is_finite(reach[0]):
			at.x = x
			break
	if not is_finite(reach[0]):
		reach = [box.end.z, box.position.z]
	if door.handles == DoorHandle.Kind.BAR:
		var middle: float = (reach[0] + reach[1]) / 2.0
		door.add_handles(at, middle, -middle)
	else:
		door.add_handles(at, reach[0], -reach[1])


## The front-most and back-most Z of the leaf (door space) at a point of its face.
static func _faces_at(faces: PackedVector3Array, to_door: Basis, at: Vector3) -> Array[float]:
	var front: float = -INF
	var back: float = INF
	for i: int in range(0, faces.size() - 2, 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(
			Vector3(at.x, at.y, 1.0), Vector3(at.x, at.y, -1.0), to_door * faces[i], to_door * faces[i + 1], to_door * faces[i + 2])
		if hit is Vector3:
			front = maxf(front, (hit as Vector3).z)
			back = minf(back, (hit as Vector3).z)
	return [front, back]


## A node's transform in the holder's frame (the model's own coordinates), before anything is in the tree.
static func in_holder(node: Node3D, holder: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	var up: Node = node.get_parent()
	while up != holder:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at
