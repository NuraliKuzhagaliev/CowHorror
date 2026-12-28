class_name Graybox
extends RefCounted
## Building blocks for the chapter levels: boxes, walls with gaps, doors, items, hiding places.
## Everything is plain boxes with flat colours (the raw graybox of docs/CHAPTERS_SPEC.md).

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")

static var _materials: Dictionary[Color, StandardMaterial3D] = {}


static func material(colour: Color) -> StandardMaterial3D:
	if not _materials.has(colour):
		var made: StandardMaterial3D = StandardMaterial3D.new()
		made.albedo_color = colour
		_materials[colour] = made
	return _materials[colour]


## A solid box (collision layer 1) centred at `at`.
static func box(parent: Node, size: Vector3, at: Vector3, colour: Color) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	add_parts(body, size, colour)
	parent.add_child(body)
	return body


## A box that is only seen: no collision.
static func visual(parent: Node, size: Vector3, at: Vector3, colour: Color, glow: bool = false) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.position = at
	if glow:
		var lit: StandardMaterial3D = StandardMaterial3D.new()
		lit.albedo_color = colour
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = lit
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mesh.material_override = material(colour)
	parent.add_child(mesh)
	return mesh


## Adds the collision box and the mesh of `size` to a body.
static func add_parts(body: Node3D, size: Vector3, colour: Color) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Shape"
	var shape_box: BoxShape3D = BoxShape3D.new()
	shape_box.size = size
	shape.shape = shape_box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Mesh"
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material(colour)
	body.add_child(mesh)


## A flat strip from one ground point to another (a road): seen, not solid.
static func strip(parent: Node, from: Vector2, to: Vector2, width: float, colour: Color, height: float = 0.03) -> MeshInstance3D:
	var length: float = from.distance_to(to)
	var middle: Vector2 = (from + to) / 2.0
	var mesh: MeshInstance3D = visual(parent, Vector3(width, 0.05, length + width * 0.5), Vector3(middle.x, height, middle.y), colour)
	mesh.rotation.y = atan2(to.x - from.x, to.y - from.y)
	return mesh


## Pieces of a line from `from` to `to` that are left after cutting the gaps (each gap is [start, end]).
static func pieces(from: float, to: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var cursor: float = from
	var sorted: Array[Vector2] = gaps.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for gap: Vector2 in sorted:
		if gap.x > cursor:
			result.append(Vector2(cursor, gap.x))
		cursor = gap.y
	if cursor < to:
		result.append(Vector2(cursor, to))
	return result


## A wall along X at this z (x0..x1) with gaps given in x.
static func wall_x(parent: Node, x0: float, x1: float, z: float, gaps: Array[Vector2], height: float, thick: float, colour: Color) -> void:
	for piece: Vector2 in pieces(x0, x1, gaps):
		box(parent, Vector3(piece.y - piece.x, height, thick), Vector3((piece.x + piece.y) / 2.0, height / 2.0, z), colour)


## A wall along Z at this x (z0..z1) with gaps given in z.
static func wall_z(parent: Node, z0: float, z1: float, x: float, gaps: Array[Vector2], height: float, thick: float, colour: Color) -> void:
	for piece: Vector2 in pieces(z0, z1, gaps):
		box(parent, Vector3(thick, height, piece.y - piece.x), Vector3(x, height / 2.0, (piece.x + piece.y) / 2.0), colour)


## A door whose hinge is at `at`; yaw 0 puts the panel along +X, 90 degrees along -Z.
static func door(parent: Node, node_name: String, at: Vector3, yaw_degrees: float, locked: bool, breakable: bool = false) -> Door:
	var made: Door = DOOR.instantiate() as Door
	made.name = node_name
	made.is_locked = locked
	# A locked door of a level is a puzzle door unless the level says the monsters may break it.
	made.breakable_by_monsters = breakable
	made.position = at
	# Turned before it enters the tree: a door takes its closed angle from where it stands then.
	made.rotation_degrees.y = yaw_degrees
	parent.add_child(made)
	return made


static func item(parent: Node, node_name: String, data: ItemData, at: Vector3) -> WorldItem:
	var made: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	made.name = node_name
	made.data = data
	made.position = at
	parent.add_child(made)
	return made


static func hide_spot(parent: Node, node_name: String, at: Vector3, yaw: float, size: Vector3, capacity: int, eye: float) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.name = node_name
	spot.position = at
	spot.rotation.y = yaw
	spot.size = size
	spot.capacity = capacity
	spot.eye_height = eye
	add_interactable(spot)
	parent.add_child(spot)
	return spot


static func add_interactable(body: Node, prompt_key: String = "") -> Interactable:
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_key = prompt_key
	body.add_child(interactable)
	return interactable


static func marker(parent: Node, at: Vector3, group: StringName) -> Marker3D:
	var made: Marker3D = Marker3D.new()
	made.position = at
	made.add_to_group(group)
	parent.add_child(made)
	return made


static func label(parent: Node, text: String, at: Vector3, size: int = 36) -> Label3D:
	var made: Label3D = Label3D.new()
	made.text = text
	made.position = at
	made.font_size = size
	made.pixel_size = 0.004
	made.modulate = Color(0.9, 0.9, 0.8)
	parent.add_child(made)
	return made


## A trigger volume that reports bodies of layer 2 (players).
static func zone(parent: Node, node_name: String, size: Vector3, at: Vector3) -> Area3D:
	var area: Area3D = Area3D.new()
	area.name = node_name
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var shape_box: BoxShape3D = BoxShape3D.new()
	shape_box.size = size
	shape.shape = shape_box
	area.add_child(shape)
	parent.add_child(area)
	return area


## True if a world point is inside a box zone made by zone().
static func inside(area: Area3D, point: Vector3) -> bool:
	var shape: CollisionShape3D = area.get_child(0) as CollisionShape3D
	var half: Vector3 = (shape.shape as BoxShape3D).size / 2.0
	var local: Vector3 = area.to_local(point)
	return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z


## The players that are alive and in the tree.
static func players(tree: SceneTree) -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			found.append(player)
	return found


## The others: whoever watches until the next checkpoint.
static func dead(tree: SceneTree) -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_dead:
			found.append(player)
	return found
