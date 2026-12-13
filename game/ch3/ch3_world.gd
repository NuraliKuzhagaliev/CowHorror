class_name Ch3World
extends RefCounted
## Graybox geometry for chapter 3: plain boxes, nothing but collision and colour. The part that
## Zorka walks on foot (canal to barn) goes under a navigation region; the long road does not.

const BARN_WALL: float = 6.0
const FENCE_HEIGHT: float = 2.4
const THICK: float = 0.4

## A field is thick enough that a crouching player cannot be seen from a few metres.
const SUNFLOWER_COUNT: int = 16000

var level: Node3D
## Everything the navigation mesh is baked from.
var statics: Node3D
## Everything else solid.
var far_statics: Node3D
var region: NavigationRegion3D


func _init(owner_level: Node3D) -> void:
	level = owner_level
	region = NavigationRegion3D.new()
	region.name = "NavRegion"
	level.add_child(region)
	statics = Node3D.new()
	statics.name = "Statics"
	region.add_child(statics)
	far_statics = Node3D.new()
	far_statics.name = "FarStatics"
	level.add_child(far_statics)


## The whole map.
func build() -> void:
	_build_road_ground()
	_build_corridor_walls()
	_build_canal()
	_build_foot_zone()
	_build_fence_and_barn()
	_build_scenery()


# ---- road and track ---------------------------------------------------------------------

func _build_road_ground() -> void:
	solid(far_statics, Vector3(840.0, 1.0, 1160.0), Vector3(0.0, -0.5, -520.0), Color(0.12, 0.13, 0.09))
	strip(Ch3Layout.road(), 6.0, Color(0.22, 0.2, 0.17))
	strip(Ch3Layout.track(), 6.0, Color(0.27, 0.2, 0.12))
	# The lantern at the fork, and the road beyond it closed by hay.
	var lantern: OmniLight3D = OmniLight3D.new()
	lantern.position = Vector3(3.5, 2.6, Ch3Layout.FORK.z + 2.0)
	lantern.light_color = Color(1.0, 0.75, 0.35)
	lantern.omni_range = 14.0
	lantern.light_energy = 1.4
	level.add_child(lantern)
	solid(far_statics, Vector3(0.2, 2.6, 0.2), Vector3(3.5, 1.3, Ch3Layout.FORK.z + 2.0), Color(0.25, 0.18, 0.1))
	solid(far_statics, Vector3(70.0, 4.0, 1.0), Vector3(0.0, 2.0, Ch3Layout.ROAD_END_Z), Color(0.3, 0.25, 0.12))
	for hazard: Dictionary in Ch3Layout.hazards():
		_hazard_mark(hazard)


func _hazard_mark(hazard: Dictionary) -> void:
	var at: Vector3 = hazard["at"]
	var mark: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	if int(hazard["kind"]) == 0:
		mesh.size = Vector3(2.0, 0.04, 2.0)
	else:
		mesh.size = Vector3(0.3, 0.3, 2.6)
	mesh.material = paint(Color(0.05, 0.04, 0.03) if int(hazard["kind"]) == 0 else Color(0.35, 0.25, 0.14))
	mark.mesh = mesh
	mark.position = at + Vector3(0.0, mesh.size.y / 2.0 + 0.02, 0.0)
	level.add_child(mark)


## Invisible walls 35 m either side of the road and the track (a guided corridor in the fog).
## They stop short of the fork so that the track can leave, and before the foot zone.
func _build_corridor_walls() -> void:
	for path: PackedVector3Array in [Ch3Layout.road(), Ch3Layout.track()]:
		var length: float = Ch3Layout.length_of(path)
		var piece: float = 20.0
		var walked: float = 0.0
		while walked < length:
			var middle: Vector3 = Ch3Layout.point_at(path, walked + piece / 2.0)
			var ahead: Vector3 = Ch3Layout.point_at(path, walked + piece) - Ch3Layout.point_at(path, walked)
			walked += piece
			if middle.distance_to(Ch3Layout.FORK) < 70.0 or middle.z < Ch3Layout.FOOT_ZONE_START_Z:
				continue
			var yaw: float = atan2(-ahead.x, -ahead.z)
			for side: float in [-1.0, 1.0]:
				var wall: StaticBody3D = StaticBody3D.new()
				wall.collision_layer = 1
				wall.rotation.y = yaw
				wall.position = middle + Vector3(-ahead.z, 0.0, ahead.x).normalized() * side * Ch3Layout.CORRIDOR_HALF_WIDTH
				wall.position.y = 3.0
				add_box_shape(wall, Vector3(2.0, 6.0, piece + 3.0))
				far_statics.add_child(wall)
	# The road's far end behind the fog wall and the open back of the start.
	solid(far_statics, Vector3(70.0, 6.0, 1.0), Vector3(0.0, 3.0, 14.0), Color.BLACK, false)


# ---- canal, bridge, ramps ----------------------------------------------------------------

func _build_canal() -> void:
	var south: float = Ch3Layout.CANAL_SOUTH_Z
	var north: float = Ch3Layout.CANAL_NORTH_Z
	var ground: Color = Color(0.14, 0.15, 0.1)
	# South bank: whole width above the ramp, the ramp gap below it.
	var start_z: float = -1100.0
	solid(statics, Vector3(260.0, 3.0, 38.0), Vector3(-70.0, -1.5, (start_z + -1138.0) / 2.0), ground)
	for piece: Vector2 in pieces(-200.0, 60.0, [Vector2(Ch3Layout.RAMP_SOUTH_X - 3.0, Ch3Layout.RAMP_SOUTH_X + 3.0)] as Array[Vector2]):
		solid(statics, Vector3(piece.y - piece.x, 3.0, 8.0), Vector3((piece.x + piece.y) / 2.0, -1.5, -1142.0), ground)
	# North bank.
	solid(statics, Vector3(260.0, 3.0, 440.0), Vector3(-70.0, -1.5, -1162.0 - 220.0), ground)
	for piece: Vector2 in pieces(-200.0, 60.0, [Vector2(Ch3Layout.RAMP_NORTH_X - 3.0, Ch3Layout.RAMP_NORTH_X + 3.0)] as Array[Vector2]):
		solid(statics, Vector3(piece.y - piece.x, 3.0, 8.0), Vector3((piece.x + piece.y) / 2.0, -1.5, -1158.0), ground)
	# The channel floor.
	solid(statics, Vector3(260.0, 1.0, south - north), Vector3(-70.0, Ch3Layout.CANAL_FLOOR_Y - 0.5, (south + north) / 2.0), Color(0.1, 0.11, 0.1))
	ramp(Vector3(Ch3Layout.RAMP_SOUTH_X, 0.0, south + 8.0), Vector3(Ch3Layout.RAMP_SOUTH_X, Ch3Layout.CANAL_FLOOR_Y, south), 6.0)
	ramp(Vector3(Ch3Layout.RAMP_NORTH_X, 0.0, north - 8.0), Vector3(Ch3Layout.RAMP_NORTH_X, Ch3Layout.CANAL_FLOOR_Y, north), 6.0)
	# The half of the deck that is left, over the north end of the channel, and the broken rubble.
	solid(statics, Vector3(6.2, 0.6, 20.0), Vector3(Ch3Layout.BRIDGE_X, -0.3, -1160.0), Color(0.45, 0.45, 0.42))
	solid(statics, Vector3(2.5, 1.0, 3.0), Vector3(Ch3Layout.BRIDGE_X + 8.0, -2.0, south - 3.5), Color(0.4, 0.4, 0.38))
	solid(statics, Vector3(3.0, 0.8, 1.6), Vector3(Ch3Layout.BRIDGE_X + 9.5, -2.1, south - 2.0), Color(0.38, 0.38, 0.36))
	# Railings along the approach, broken at the edge.
	for side: float in [-1.0, 1.0]:
		solid(statics, Vector3(0.3, 0.9, 26.0), Vector3(Ch3Layout.BRIDGE_X + side * 3.1, 0.45, -1133.0), Color(0.5, 0.5, 0.48))


# ---- field, yard -------------------------------------------------------------------------

func _build_foot_zone() -> void:
	var length: float = Ch3Layout.FOOT_ZONE_START_Z - Ch3Layout.FOOT_ZONE_END_Z
	var middle: float = (Ch3Layout.FOOT_ZONE_START_Z + Ch3Layout.FOOT_ZONE_END_Z) / 2.0
	# Walls of the foot zone: invisible, in the fog.
	for x: float in [Ch3Layout.WEST_WALL_X, Ch3Layout.EAST_WALL_X]:
		solid(statics, Vector3(2.0, 6.0, length), Vector3(x, 3.0, middle), Color.BLACK, false)
	solid(statics, Vector3(Ch3Layout.EAST_WALL_X - Ch3Layout.WEST_WALL_X, 6.0, 2.0), Vector3((Ch3Layout.EAST_WALL_X + Ch3Layout.WEST_WALL_X) / 2.0, 3.0, Ch3Layout.FOOT_ZONE_END_Z), Color.BLACK, false)
	# The machinery: the combine, the tractor, the tanks, two toolboxes.
	solid(statics, Vector3(4.0, 2.2, 7.0), Ch3Layout.COMBINE_AT + Vector3(0.0, 1.1, 0.0), Color(0.55, 0.3, 0.1))
	solid(statics, Vector3(2.4, 1.6, 3.6), Ch3Layout.HORN_AT + Vector3(0.0, 0.8, 0.0), Color(0.15, 0.4, 0.2))
	for index: int in 3:
		solid(statics, Vector3(2.0, 2.0, 2.0), Vector3(-112.0 + 3.0 * float(index), 1.0, -1440.0), Color(0.45, 0.45, 0.4))
	for spot: Vector3 in Ch3Layout.TOOLBOX_SPOTS:
		solid(statics, Vector3(0.9, 0.5, 0.5), spot + Vector3(0.0, 0.25, 0.0), Color(0.5, 0.15, 0.1))
	solid(statics, Vector3(1.2, 0.6, 0.8), Ch3Layout.FLARE_CRATE + Vector3(0.0, 0.3, 0.0), Color(0.35, 0.3, 0.15))
	solid(far_statics, Vector3(1.2, 0.6, 0.8), Ch3Layout.STOP_AT + Vector3(0.0, 0.3, 0.0), Color(0.35, 0.3, 0.15))


# ---- the fence and the barn -------------------------------------------------------------------

func _build_fence_and_barn() -> void:
	var gaps: Array[Vector2] = [
		Vector2(Ch3Layout.BOOST_X - 1.5, Ch3Layout.BOOST_X + 1.5),
		Vector2(Ch3Layout.CUT_X - 0.6, Ch3Layout.CUT_X + 0.6),
		Vector2(Ch3Layout.GATE_X - 0.5, Ch3Layout.GATE_X + 0.5),
	]
	for piece: Vector2 in pieces(Ch3Layout.WEST_WALL_X, Ch3Layout.EAST_WALL_X, gaps):
		solid(statics, Vector3(piece.y - piece.x, FENCE_HEIGHT, THICK), Vector3((piece.x + piece.y) / 2.0, FENCE_HEIGHT / 2.0, Ch3Layout.FENCE_Z), Color(0.3, 0.27, 0.22))
	# The barn: front with the door gap, sides and back.
	var front: float = Ch3Layout.BARN_FRONT_Z
	var back: float = Ch3Layout.BARN_BACK_Z
	var left: float = Ch3Layout.BARN_X - 14.0
	var right: float = Ch3Layout.BARN_X + 14.0
	var door_gap: Array[Vector2] = [Vector2(Ch3Layout.BARN_X - Ch3Layout.DOOR_HALF_GAP, Ch3Layout.BARN_X + Ch3Layout.DOOR_HALF_GAP)]
	for piece: Vector2 in pieces(left, right, door_gap):
		solid(statics, Vector3(piece.y - piece.x, BARN_WALL, THICK), Vector3((piece.x + piece.y) / 2.0, BARN_WALL / 2.0, front), Color(0.38, 0.28, 0.2))
	solid(statics, Vector3(right - left, BARN_WALL, THICK), Vector3(Ch3Layout.BARN_X, BARN_WALL / 2.0, back), Color(0.38, 0.28, 0.2))
	for x: float in [left, right]:
		solid(statics, Vector3(THICK, BARN_WALL, front - back), Vector3(x, BARN_WALL / 2.0, (front + back) / 2.0), Color(0.38, 0.28, 0.2))
	solid(statics, Vector3(right - left, 0.4, front - back), Vector3(Ch3Layout.BARN_X, BARN_WALL + 0.2, (front + back) / 2.0), Color(0.25, 0.2, 0.15))
	# Stall partitions inside, for the cows.
	for z: float in [-1530.0, -1538.0, -1546.0]:
		solid(statics, Vector3(8.0, 1.2, 0.2), Vector3(Ch3Layout.BARN_X + 8.0, 0.6, z), Color(0.4, 0.3, 0.2))


func _build_scenery() -> void:
	# Reed stalks in the canal and a few dead trees along the road.
	for index: int in 14:
		var reed: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.08, 1.6, 0.08)
		mesh.material = paint(Color(0.2, 0.28, 0.12))
		reed.mesh = mesh
		reed.position = Vector3(Ch3Layout.BRIDGE_X - 18.0 - float(index) * 2.0, Ch3Layout.CANAL_FLOOR_Y + 0.8, Ch3Layout.CANAL_SOUTH_Z - 1.5 - float(index % 3) * 0.8)
		level.add_child(reed)
	for index: int in 40:
		var tree: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.3, 4.5, 0.3)
		mesh.material = paint(Color(0.12, 0.09, 0.07))
		tree.mesh = mesh
		var side: float = 1.0 if index % 2 == 0 else -1.0
		tree.position = Vector3(side * (9.0 + float(index % 5) * 2.0), 2.25, 5.0 - float(index) * 11.0)
		level.add_child(tree)


# ---- the sunflower field (plants, with a conceal volume) -------------------------------------

## A MultiMesh of stalks over the field; the volume is the rule, the stalks are the look.
func build_sunflowers(volume: ConcealVolume) -> void:
	var stalk: BoxMesh = BoxMesh.new()
	stalk.size = Vector3(0.1, 2.2, 0.1)
	stalk.material = paint(Color(0.22, 0.34, 0.1))
	var head: BoxMesh = BoxMesh.new()
	head.size = Vector3(0.4, 0.4, 0.1)
	head.material = paint(Color(0.55, 0.42, 0.06))
	var stalks: MultiMesh = _multi(stalk, SUNFLOWER_COUNT)
	var heads: MultiMesh = _multi(head, SUNFLOWER_COUNT)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 303
	for index: int in SUNFLOWER_COUNT:
		var at: Vector3 = volume.position + Vector3(
			random.randf_range(-volume.size.x / 2.0, volume.size.x / 2.0), 0.0,
			random.randf_range(-volume.size.z / 2.0, volume.size.z / 2.0)
		)
		var turn: Basis = Basis(Vector3.UP, random.randf_range(-0.8, 0.8)) * Basis(Vector3.RIGHT, 0.35)
		stalks.set_instance_transform(index, Transform3D(Basis(), Vector3(at.x, 1.1, at.z)))
		heads.set_instance_transform(index, Transform3D(turn, Vector3(at.x, 2.15, at.z)))
	for pair: Array in [["Sunflowers", stalks], ["SunflowerHeads", heads]]:
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.name = pair[0]
		instance.multimesh = pair[1]
		level.add_child(instance)


static func _multi(mesh: Mesh, count: int) -> MultiMesh:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	return multi


# ---- navigation -------------------------------------------------------------------------------

func bake_navigation() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.7
	mesh.agent_height = 1.9
	mesh.cell_size = 0.7
	mesh.cell_height = 0.1
	mesh.agent_max_climb = 0.3
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	# The map must use the same cells as the mesh (and goes back to the defaults when the level leaves).
	var map: RID = region.get_navigation_map()
	NavigationServer3D.map_set_cell_size(map, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, mesh.cell_height)
	region.navigation_mesh = mesh
	region.bake_navigation_mesh(false)


## Gives the shared navigation map its default cells back.
func restore_navigation_map() -> void:
	var map: RID = region.get_navigation_map()
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)


# ---- helpers -------------------------------------------------------------------------------------

func paint(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	return material


## A solid box (collision layer 1) with a coloured mesh; `visible_mesh` false makes an invisible wall.
func solid(parent: Node, size: Vector3, at: Vector3, colour: Color, visible_mesh: bool = true) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	add_box_shape(body, size)
	if visible_mesh:
		var mesh: MeshInstance3D = MeshInstance3D.new()
		var box_mesh: BoxMesh = BoxMesh.new()
		box_mesh.size = size
		box_mesh.material = paint(colour)
		mesh.mesh = box_mesh
		body.add_child(mesh)
	parent.add_child(body)
	return body


static func add_box_shape(body: Node3D, size: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)


## A flat coloured stripe along a path (look only).
func strip(path: PackedVector3Array, width: float, colour: Color) -> void:
	for index: int in range(1, path.size()):
		var from: Vector3 = path[index - 1]
		var to: Vector3 = path[index]
		var length: float = from.distance_to(to)
		var mesh: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(width, 0.03, length + 0.5)
		box.material = paint(colour)
		mesh.mesh = box
		mesh.position = (from + to) / 2.0 + Vector3(0.0, 0.015, 0.0)
		mesh.rotation.y = atan2(-(to.x - from.x), -(to.z - from.z))
		level.add_child(mesh)


## A walkable slope from a top point down to a bottom point.
func ramp(top: Vector3, bottom: Vector3, width: float) -> void:
	var direction: Vector3 = (bottom - top).normalized()
	var basis: Basis = Basis.looking_at(direction, Vector3.UP)
	var length: float = top.distance_to(bottom)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.transform = Transform3D(basis, (top + bottom) / 2.0 - basis.y * 0.15)
	add_box_shape(body, Vector3(width, 0.3, length))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, 0.3, length)
	box.material = paint(Color(0.2, 0.18, 0.12))
	mesh.mesh = box
	body.add_child(mesh)
	statics.add_child(body)


## [from, to] stretches of a line from `from` to `to` that are left after cutting out the gaps.
static func pieces(from: float, to: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var cursor: float = from
	var sorted: Array[Vector2] = gaps.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for gap: Vector2 in sorted:
		if gap.x > cursor:
			result.append(Vector2(cursor, gap.x))
		cursor = maxf(cursor, gap.y)
	if cursor < to:
		result.append(Vector2(cursor, to))
	return result
