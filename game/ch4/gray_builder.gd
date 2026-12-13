class_name GrayBuilder
extends RefCounted
## Boxes, walls with gaps, doors, items and markers for the graybox farm. One builder is shared by
## every module of the farm; `root` is where interactive things go, `statics` holds the solid geometry
## (the navigation meshes are baked from it).

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const THICK: float = 0.4

var root: Node3D
var statics: Node3D
var wall_colour: Color = Color(0.42, 0.38, 0.33)
var wall_height: float = 5.0


func _init(level: Node3D, solid: Node3D) -> void:
	root = level
	statics = solid


static func material(colour: Color) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = colour
	return made


## A solid box (layer 1) under `parent`.
func box(parent: Node, size: Vector3, at: Vector3, colour: Color, node_name: String = "") -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	if node_name != "":
		body.name = node_name
	body.collision_layer = 1
	body.position = at
	add_parts(body, size, colour)
	parent.add_child(body)
	return body


## A collision box and a mesh of the same size inside a body.
func add_parts(body: Node3D, size: Vector3, colour: Color) -> void:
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


## A box with no collision, only to look at.
func decor(parent: Node, size: Vector3, at: Vector3, colour: Color, node_name: String = "") -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	if node_name != "":
		mesh.name = node_name
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material(colour)
	mesh.position = at
	parent.add_child(mesh)
	return mesh


## A wall along X at this z, with full-height gaps given as [from, to] in x.
func wall_x(x0: float, x1: float, z: float, gaps: Array[Vector2], base_y: float = 0.0, height: float = -1.0) -> void:
	var tall: float = wall_height if height < 0.0 else height
	for piece: Vector2 in pieces(x0, x1, gaps):
		box(statics, Vector3(piece.y - piece.x, tall, THICK), Vector3((piece.x + piece.y) / 2.0, base_y + tall / 2.0, z), wall_colour)


## A wall along Z at this x, with gaps given as [from, to] in z.
func wall_z(z0: float, z1: float, x: float, gaps: Array[Vector2], base_y: float = 0.0, height: float = -1.0) -> void:
	var tall: float = wall_height if height < 0.0 else height
	for piece: Vector2 in pieces(z0, z1, gaps):
		box(statics, Vector3(THICK, tall, piece.y - piece.x), Vector3(x, base_y + tall / 2.0, (piece.x + piece.y) / 2.0), wall_colour)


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


## A flat floor that leaves out the rectangles in `holes` (position = x, z; size = extent in x, z).
func floor_with_holes(rect: Rect2, holes: Array[Rect2], top_y: float, thickness: float, colour: Color) -> void:
	var rows: Array[Vector2] = []
	var cuts: Array[float] = [rect.position.y, rect.end.y]
	for hole: Rect2 in holes:
		cuts.append(clampf(hole.position.y, rect.position.y, rect.end.y))
		cuts.append(clampf(hole.end.y, rect.position.y, rect.end.y))
	cuts.sort()
	for i: int in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] > 0.01:
			rows.append(Vector2(cuts[i], cuts[i + 1]))
	for row: Vector2 in rows:
		var mid: float = (row.x + row.y) / 2.0
		var gaps: Array[Vector2] = []
		for hole: Rect2 in holes:
			if mid > hole.position.y and mid < hole.end.y:
				gaps.append(Vector2(hole.position.x, hole.end.x))
		for piece: Vector2 in pieces(rect.position.x, rect.end.x, gaps):
			box(statics, Vector3(piece.y - piece.x, thickness, row.y - row.x),
				Vector3((piece.x + piece.y) / 2.0, top_y - thickness / 2.0, mid), colour)


## A hinged door. `yaw` 90 for a gap in a wall along Z (the hinge is at the gap's far end in z), 0 for a wall along X.
func door(node_name: String, at: Vector3, locked: bool, yaw: float = 90.0, breakable: bool = false) -> Door:
	var made: Door = DOOR.instantiate() as Door
	made.name = node_name
	made.is_locked = locked
	# A locked door of the farm is a puzzle door unless the level says the monsters may break it.
	made.breakable_by_monsters = breakable
	made.position = at
	# Turned before it enters the tree: a door takes its closed angle from where it stands then.
	made.rotation_degrees.y = yaw
	root.add_child(made)
	return made


func item(node_name: String, data: ItemData, at: Vector3) -> WorldItem:
	var made: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	made.name = node_name
	made.data = data
	made.position = at
	root.add_child(made)
	return made


## An item that is not in the world yet (a spark plug in the tractor, keys on a hanging body).
## It is taken out of play the way a used item is, on every peer, and appears when the host releases it.
func hidden_item(node_name: String, data: ItemData, at: Vector3) -> WorldItem:
	var made: WorldItem = item(node_name, data, at)
	made._apply_consumed()
	return made


func hide_spot(node_name: String, at: Vector3, yaw: float, size: Vector3, capacity: int, eye: float) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.name = node_name
	spot.position = at
	spot.rotation.y = yaw
	spot.size = size
	spot.capacity = capacity
	spot.eye_height = eye
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	spot.add_child(interactable)
	root.add_child(spot)
	return spot


## Adds the "Interactable" child that the E ray looks for.
func make_interactable(body: Node, prompt_key: String = "", kind: Interactable.Kind = Interactable.Kind.TAP) -> Interactable:
	var found: Interactable = Interactable.new()
	found.name = "Interactable"
	found.prompt_key = prompt_key
	found.kind = kind
	body.add_child(found)
	return found


## A readable note on a small board.
func note(node_name: String, at: Vector3, title_key: String, text_key: String, objective_key: String = "", bark: String = "") -> NoteSheet:
	var sheet: NoteSheet = NoteSheet.new()
	sheet.name = node_name
	sheet.title_key = title_key
	sheet.text_key = text_key
	sheet.objective_key = objective_key
	sheet.bark = bark
	sheet.position = at
	add_parts(sheet, Vector3(0.5, 0.35, 0.08), Color(0.85, 0.85, 0.75))
	make_interactable(sheet, "PROMPT_READ")
	root.add_child(sheet)
	return sheet


func marker(group: StringName, at: Vector3, zone: StringName) -> Marker3D:
	var point: Marker3D = Marker3D.new()
	point.position = at
	point.set_meta(&"zone", zone)
	point.add_to_group(group)
	root.add_child(point)
	return point


## A marked weak barrier (planks, hay, crates): solid until a monster breaks it in chapter 4.
func weak_barrier(node_name: String, at: Vector3, size: Vector3, colour: Color) -> WeakBarrier:
	var made: WeakBarrier = WeakBarrier.new()
	made.name = node_name
	made.size = size
	made.colour = colour
	made.position = at
	root.add_child(made)
	return made


## A lit place (docs/TECH_ARCHITECTURE.md 7): a player inside it is "lit" for the monsters while one of `lamps` is on.
func lit_area(node_name: String, centre: Vector3, size: Vector3, lamps: Array[OmniLight3D]) -> LitArea:
	var area: LitArea = LitArea.new()
	area.name = node_name
	area.position = centre
	area.size = size
	for lamp: OmniLight3D in lamps:
		area.lamps.append(lamp)
	root.add_child(area)
	return area


func light(at: Vector3, colour: Color, energy: float, reach: float, on: bool) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_color = colour
	lamp.visible = on
	root.add_child(lamp)
	return lamp
