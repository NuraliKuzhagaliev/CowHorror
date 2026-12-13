class_name Ch5World
extends RefCounted
## Graybox geometry and small helpers for chapter 5: the farm road, the steppe track with its
## fences, the canal bridge, plus box and lookup helpers the other parts share.

const GROUND_COLOUR: Color = Color(0.3, 0.32, 0.22)
const ROAD_COLOUR: Color = Color(0.36, 0.33, 0.28)
const CONCRETE: Color = Color(0.45, 0.45, 0.42)
const FENCE_COLOUR: Color = Color(0.3, 0.22, 0.14)
const BRIDGE_Z_NORTH: float = 628.0
const BRIDGE_Z_SOUTH: float = 652.0
const BRIDGE_WIDTH: float = 7.0
const CANAL_FLOOR_Y: float = -4.5
const WATER_Y: float = -3.2
const FENCE_PIECE_STEPS: int = 2
## The layer the interactable props use: players walk through it, the E ray and flares hit it.
const PROP_LAYER: int = 1 << 2


## A flat-coloured box, with a static body when `solid` is true. Returns the body or the mesh.
static func box(parent: Node, size: Vector3, at: Vector3, colour: Color, solid: bool = true, shade: bool = true) -> Node3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	if not shade:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shape.material = paint
	mesh.mesh = shape
	if not solid:
		mesh.position = at
		parent.add_child(mesh)
		return mesh
	var body: StaticBody3D = StaticBody3D.new()
	body.position = at
	var collider: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = size
	collider.shape = bounds
	body.add_child(collider)
	body.add_child(mesh)
	parent.add_child(body)
	return body


## A small body to carry an Interactable: players walk through it, the E ray and a flare hit it.
static func prop_body(parent: Node, body_name: String, size: Vector3, at: Vector3, colour: Color) -> StaticBody3D:
	var body: StaticBody3D = box(parent, size, at, colour) as StaticBody3D
	body.name = body_name
	body.collision_layer = PROP_LAYER
	body.collision_mask = 0
	return body


static func interactable(body: Node, prompt: String, kind: Interactable.Kind, hold: float = 1.0) -> Interactable:
	var found: Interactable = Interactable.new()
	found.name = "Interactable"
	found.prompt_key = prompt
	found.kind = kind
	found.hold_seconds = hold
	body.add_child(found)
	return found


static func living_players(tree: SceneTree) -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			list.append(player)
	return list


## The team size for the numbers of GDD section 14 (1 when offline).
static func team_size(tree: SceneTree) -> int:
	var registered: int = Net.registry.entries.size()
	return registered if registered > 0 else maxi(tree.get_nodes_in_group(&"players").size(), 1)


## A shell node of the farm by its agreed name, or null.
static func shell(farm: Node, node_name: String) -> Node3D:
	return farm.get_node_or_null(NodePath(node_name)) as Node3D


static func monsters_of(tree: SceneTree) -> Dictionary:
	var found: Dictionary = {"cow": null, "farmer": null}
	for node: Node in tree.get_nodes_in_group(&"monsters"):
		if node is Farmer:
			found["farmer"] = node
		elif node is Zorka:
			found["cow"] = node
	return found


## Everything that is not the track itself: the ground, the canal and the bridge.
static func build_land(parent: Node3D) -> void:
	var north_depth: float = BRIDGE_Z_NORTH - 48.0
	box(parent, Vector3(760.0, 1.0, north_depth), Vector3(0.0, -0.5, 48.0 + north_depth / 2.0), GROUND_COLOUR)
	var south_depth: float = 820.0 - BRIDGE_Z_SOUTH
	box(parent, Vector3(760.0, 1.0, south_depth), Vector3(0.0, -0.5, BRIDGE_Z_SOUTH + south_depth / 2.0), GROUND_COLOUR)
	var canal_depth: float = BRIDGE_Z_SOUTH - BRIDGE_Z_NORTH
	box(parent, Vector3(760.0, 1.0, canal_depth), Vector3(0.0, CANAL_FLOOR_Y - 0.5, (BRIDGE_Z_NORTH + BRIDGE_Z_SOUTH) / 2.0), Color(0.2, 0.2, 0.18))
	var water: MeshInstance3D = MeshInstance3D.new()
	var quad: BoxMesh = BoxMesh.new()
	quad.size = Vector3(760.0, 0.05, canal_depth)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.1, 0.18, 0.22, 0.85)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = paint
	water.mesh = quad
	water.position = Vector3(0.0, WATER_Y, (BRIDGE_Z_NORTH + BRIDGE_Z_SOUTH) / 2.0)
	parent.add_child(water)
	var centre: float = (BRIDGE_Z_NORTH + BRIDGE_Z_SOUTH) / 2.0
	box(parent, Vector3(BRIDGE_WIDTH, 0.8, canal_depth + 2.0), Vector3(0.0, -0.4, centre), CONCRETE)
	for side: float in [-1.0, 1.0]:
		box(parent, Vector3(0.4, 1.2, canal_depth + 2.0), Vector3(side * (BRIDGE_WIDTH / 2.0 + 0.2), 0.6, centre), CONCRETE)


## The road surface (visual only) and the fences on both sides (solid).
static func build_track(parent: Node3D) -> void:
	var points: PackedVector3Array = Ch5Track.points()
	var road: Node3D = Node3D.new()
	road.name = "Road"
	parent.add_child(road)
	for index: int in range(0, points.size() - 1):
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + 1]
		if _on_bridge(a.z) or _on_bridge(b.z):
			continue
		var piece: Node3D = box(road, Vector3(Ch5Track.HALF_WIDTH * 2.0, 0.06, a.distance_to(b) + 0.4), (a + b) / 2.0 + Vector3(0.0, 0.03, 0.0), ROAD_COLOUR, false)
		piece.look_at_from_position(piece.position, b + Vector3(0.0, 0.03, 0.0), Vector3.UP)
	var fences: Node3D = Node3D.new()
	fences.name = "Fences"
	parent.add_child(fences)
	var step: int = FENCE_PIECE_STEPS
	for index: int in range(2, points.size() - step, step):
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + step]
		if _on_bridge(a.z) or _on_bridge(b.z):
			continue
		var direction: Vector3 = (b - a).normalized()
		var right: Vector3 = direction.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			var middle: Vector3 = (a + b) / 2.0 + right * side * Ch5Track.FENCE_OFFSET + Vector3(0.0, 0.8, 0.0)
			var wall: Node3D = box(fences, Vector3(0.2, 1.6, a.distance_to(b) + 0.3), middle, FENCE_COLOUR)
			wall.look_at_from_position(middle, middle + direction, Vector3.UP)


static func _on_bridge(z: float) -> bool:
	return z > BRIDGE_Z_NORTH - 2.0 and z < BRIDGE_Z_SOUTH + 2.0
