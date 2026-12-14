class_name N4Forest
extends RefCounted
## The raw graybox forest of chapter 4 (docs/story/NEW_STORY_SPEC.md 4.1): ground, ~3,500 pine trunks, the trail, the
## three spokes to the panels, the kiosks with the fuse panels, hiding places, patrol and backstage markers and the
## navigation mesh. Built on every peer in the same order (names and positions are the same), the mesh only on the host.
## Visuals of trunks are two MultiMeshes; the colliders are shapes of ONE static body (plan risk R4).

const GROUND: Color = Color(0.1, 0.12, 0.08)
const TRAIL: Color = Color(0.27, 0.22, 0.15)
const SPOKE: Color = Color(0.14, 0.18, 0.1)
const BARK: Color = Color(0.2, 0.14, 0.09)
const NEEDLES: Color = Color(0.05, 0.14, 0.08)
const KIOSK: Color = Color(0.35, 0.37, 0.34)
const LOG_COLOUR: Color = Color(0.27, 0.19, 0.11)
const TREE_COLLIDER_HEIGHT: float = 3.0
const TREE_COLLIDER_RADIUS: float = 0.35
const KIOSK_SIZE: float = 3.0
const KIOSK_HEIGHT: float = 2.5
const NAV_CELL: float = 1.0
## Everything solid that the cow must walk around: the ground, the trunks, the kiosks, the tower, the seats.
const NAV_GROUP: StringName = &"n4_nav"

var level: Node3D
var region: NavigationRegion3D
## Everything the navigation mesh is baked from.
var statics: Node3D
var tree_count: int = 0
var kiosks: Array[Node3D] = []
var panels: Array[FusePanel] = []
var hide_spots: Array[HideSpot] = []
var thickets: Array[ConcealVolume] = []

var _map: RID


func _init(owner_level: Node3D) -> void:
	level = owner_level
	region = NavigationRegion3D.new()
	region.name = "NavRegion"
	level.add_child(region)
	statics = Node3D.new()
	statics.name = "Statics"
	statics.add_to_group(NAV_GROUP)
	region.add_child(statics)


## Everything but the navigation mesh.
func build() -> void:
	_build_ground()
	_build_trees()
	_build_paths()
	_build_kiosks()
	_build_high_seats()
	_build_hiding()
	_build_markers()


## Host only: bakes the mesh the cow walks on.
func bake_navigation() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 1.0
	mesh.agent_height = 2.0
	mesh.cell_size = NAV_CELL
	mesh.cell_height = 0.25
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = NAV_GROUP
	_map = region.get_navigation_map()
	var map: RID = _map
	NavigationServer3D.map_set_cell_size(map, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, mesh.cell_height)
	region.navigation_mesh = mesh
	region.bake_navigation_mesh(false)


## Gives the shared navigation map its default cells back (the next level may be baked differently).
func restore_navigation_map() -> void:
	# The region has left the tree by now, so its map is the one remembered at the bake (a bare client never baked).
	if _map.is_valid():
		NavigationServer3D.map_set_cell_size(_map, 0.25)
		NavigationServer3D.map_set_cell_height(_map, 0.25)


# ---- ground and trees -----------------------------------------------------------------------------

func _build_ground() -> void:
	var size: Vector3 = Vector3(N4Rules.FOREST_X.y - N4Rules.FOREST_X.x + 80.0, 1.0, N4Rules.FOREST_Z.y - N4Rules.FOREST_Z.x + 80.0)
	var middle: Vector3 = Vector3(0.0, -0.5, (N4Rules.FOREST_Z.x + N4Rules.FOREST_Z.y) / 2.0)
	var floor_body: StaticBody3D = Graybox.box(statics, size, middle, GROUND)
	floor_body.name = "Ground"
	# A wall of trunks that nobody can pass closes the forest on every side.
	var wall_height: float = 6.0
	var half_x: float = size.x / 2.0
	var half_z: float = size.z / 2.0
	Graybox.box(statics, Vector3(size.x, wall_height, 1.0), Vector3(0.0, wall_height / 2.0, middle.z - half_z), BARK).name = "WallNorth"
	Graybox.box(statics, Vector3(size.x, wall_height, 1.0), Vector3(0.0, wall_height / 2.0, middle.z + half_z), BARK).name = "WallSouth"
	Graybox.box(statics, Vector3(1.0, wall_height, size.z), Vector3(-half_x, wall_height / 2.0, middle.z), BARK).name = "WallWest"
	Graybox.box(statics, Vector3(1.0, wall_height, size.z), Vector3(half_x, wall_height / 2.0, middle.z), BARK).name = "WallEast"


func _build_trees() -> void:
	var spots: PackedVector2Array = N4Rules.tree_positions()
	tree_count = spots.size()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TreeColliders"
	body.collision_layer = 1
	statics.add_child(body)
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = TREE_COLLIDER_RADIUS
	shape.height = TREE_COLLIDER_HEIGHT
	var trunks: MultiMesh = _multimesh(_trunk_mesh(), spots.size())
	var crowns: MultiMesh = _multimesh(_crown_mesh(), spots.size())
	for index: int in spots.size():
		var spot: Vector2 = spots[index]
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(spot.x, TREE_COLLIDER_HEIGHT / 2.0, spot.y)
		body.add_child(collider)
		var scale_y: float = 0.85 + float(index % 7) * 0.06
		trunks.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3(1.0, scale_y, 1.0)), Vector3(spot.x, 4.5 * scale_y, spot.y)))
		crowns.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3(1.0, scale_y, 1.0)), Vector3(spot.x, 7.2 * scale_y, spot.y)))
	_add_multimesh("TrunkVisuals", trunks)
	_add_multimesh("CrownVisuals", crowns)


func _trunk_mesh() -> Mesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.32
	mesh.height = 9.0
	mesh.radial_segments = 5
	mesh.rings = 1
	mesh.material = Graybox.material(BARK)
	return mesh


func _crown_mesh() -> Mesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 2.2
	mesh.height = 6.5
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.material = Graybox.material(NEEDLES)
	return mesh


func _multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	return multi


func _add_multimesh(node_name: String, multi: MultiMesh) -> void:
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(instance)


# ---- paths -------------------------------------------------------------------------------------------

func _build_paths() -> void:
	var trail: PackedVector2Array = N4Rules.trail_points()
	for index: int in range(1, trail.size()):
		Graybox.strip(level, trail[index - 1], trail[index], N4Rules.TRAIL_WIDTH, TRAIL, 0.04)
	var tower: Vector2 = Vector2(N4Rules.TOWER.x, N4Rules.TOWER.z)
	for panel: Vector3 in N4Rules.PANELS:
		Graybox.strip(level, tower, Vector2(panel.x, panel.z), N4Rules.SPOKE_WIDTH, SPOKE, 0.03)
	# The clearing itself: a flat disc of packed earth (a square mat under the floodlights).
	Graybox.visual(level, Vector3(N4Rules.CLEARING_RADIUS * 1.6, 0.05, N4Rules.CLEARING_RADIUS * 1.6), N4Rules.TOWER + Vector3(0.0, 0.02, 0.0), TRAIL)


# ---- the kiosks and the panels -------------------------------------------------------------------

func _build_kiosks() -> void:
	for index: int in N4Rules.PANELS.size():
		kiosks.append(_build_kiosk(index))


## A 3 x 3 m room with a 1 m door facing the tower and a fuse panel on the back wall.
func _build_kiosk(index: int) -> Node3D:
	var at: Vector3 = N4Rules.PANELS[index]
	var to_tower: Vector3 = (N4Rules.TOWER - at) * Vector3(1.0, 0.0, 1.0)
	var root: Node3D = Node3D.new()
	root.name = "Kiosk%s" % N4Rules.PANEL_NAMES[index].trim_prefix("Panel")
	root.position = at
	root.rotation.y = atan2(to_tower.x, to_tower.z)
	root.add_to_group(NAV_GROUP)
	level.add_child(root)
	var half: float = KIOSK_SIZE / 2.0
	var solid: Node3D = Node3D.new()
	solid.name = "Walls"
	root.add_child(solid)
	Graybox.wall_x(solid, -half, half, half, [Vector2(-0.5, 0.5)] as Array[Vector2], KIOSK_HEIGHT, 0.2, KIOSK)
	Graybox.wall_x(solid, -half, half, -half, [] as Array[Vector2], KIOSK_HEIGHT, 0.2, KIOSK)
	Graybox.wall_z(solid, -half, half, -half, [] as Array[Vector2], KIOSK_HEIGHT, 0.2, KIOSK)
	Graybox.wall_z(solid, -half, half, half, [] as Array[Vector2], KIOSK_HEIGHT, 0.2, KIOSK)
	Graybox.box(solid, Vector3(KIOSK_SIZE + 0.4, 0.2, KIOSK_SIZE + 0.4), Vector3(0.0, KIOSK_HEIGHT + 0.1, 0.0), Color(0.22, 0.24, 0.22))
	var door: Door = Graybox.door(root, "Door", Vector3(-0.5, 0.0, half), 0.0, false)
	door.breakable_by_monsters = false
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0.0, 2.2, 0.0)
	lamp.omni_range = 4.5
	lamp.light_energy = 0.6
	lamp.light_color = Color(0.9, 0.55, 0.3)
	root.add_child(lamp)
	var panel: FusePanel = FusePanel.new()
	panel.name = N4Rules.PANEL_NAMES[index]
	panel.position = Vector3(0.0, 1.3, -half + 0.35)
	panel.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "N4Shape"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.7, 1.0, 0.25)
	shape.shape = box
	panel.add_child(shape)
	root.add_child(panel)
	Graybox.visual(panel, Vector3(0.7, 1.0, 0.25), Vector3.ZERO, Color(0.18, 0.2, 0.2))
	Graybox.visual(panel, Vector3(0.18, 0.18, 0.05), Vector3(0.0, 0.2, 0.14), Color(0.8, 0.2, 0.15), true)
	panels.append(panel)
	return root


# ---- seats, trunks, thickets ---------------------------------------------------------------------

## A hunter's high seat: a 2 x 2 m platform 3 m up reached by two climbable steps (the cow cannot climb).
func _build_high_seats() -> void:
	for index: int in N4Rules.HIGH_SEATS.size():
		var at: Vector3 = N4Rules.HIGH_SEATS[index]
		var seat: Node3D = Node3D.new()
		seat.name = "HighSeat%d" % index
		seat.position = at
		seat.add_to_group(NAV_GROUP)
		level.add_child(seat)
		Graybox.box(seat, Vector3(2.0, 0.2, 2.0), Vector3(0.0, 2.9, 0.0), LOG_COLOUR).name = "Platform"
		Graybox.box(seat, Vector3(2.0, 0.9, 0.1), Vector3(0.0, 3.45, -0.95), LOG_COLOUR)
		for corner: Vector2 in [Vector2(-0.9, -0.9), Vector2(0.9, -0.9), Vector2(-0.9, 0.9), Vector2(0.9, 0.9)]:
			Graybox.box(seat, Vector3(0.2, 2.8, 0.2), Vector3(corner.x, 1.4, corner.y), BARK)
		_climbable_step(seat, "Step1", Vector3(1.4, 1.0, 1.0), Vector3(0.0, 0.5, 2.5))
		_climbable_step(seat, "Step2", Vector3(1.4, 2.0, 1.0), Vector3(0.0, 1.0, 1.6))
		_climbable_step(seat, "Step3", Vector3(1.4, 3.0, 0.6), Vector3(0.0, 1.5, 1.0))


func _climbable_step(parent: Node, node_name: String, size: Vector3, at: Vector3) -> Climbable:
	var step: Climbable = Climbable.new()
	step.name = node_name
	step.collision_layer = 1
	step.position = at
	Graybox.add_parts(step, size, LOG_COLOUR)
	Graybox.add_interactable(step, "PROMPT_CLIMB")
	parent.add_child(step)
	return step


func _build_hiding() -> void:
	var trunks: PackedVector2Array = N4Rules.ring_points(N4Rules.FALLEN_TRUNKS, 4_201, 45.0, 200.0)
	for index: int in trunks.size():
		var at: Vector3 = Vector3(trunks[index].x, 0.0, trunks[index].y)
		var yaw: float = float(index) * 0.9
		var log_body: Node3D = Node3D.new()
		log_body.name = "FallenTrunk%d" % index
		log_body.position = at
		log_body.rotation.y = yaw
		level.add_child(log_body)
		var mesh: MeshInstance3D = MeshInstance3D.new()
		var cylinder: CylinderMesh = CylinderMesh.new()
		cylinder.top_radius = 0.45
		cylinder.bottom_radius = 0.45
		cylinder.height = 5.0
		cylinder.radial_segments = 6
		cylinder.material = Graybox.material(LOG_COLOUR)
		mesh.mesh = cylinder
		mesh.rotation.z = PI / 2.0
		mesh.position = Vector3(0.0, 0.45, 0.0)
		log_body.add_child(mesh)
		# The place to crouch behind the trunk, facing away from it (-Z of the spot is the way the player looks).
		hide_spots.append(Graybox.hide_spot(level, "TrunkSpot%d" % index, at + Vector3(0.0, 0.0, 0.0), yaw, Vector3(1.0, 1.0, 1.0), 1, 0.8))
	var thicket_spots: PackedVector2Array = N4Rules.ring_points(N4Rules.THICKETS, 4_301, 40.0, 220.0)
	for index: int in thicket_spots.size():
		var thicket: ConcealVolume = ConcealVolume.new()
		thicket.name = "Thicket%d" % index
		thicket.position = Vector3(thicket_spots[index].x, 1.1, thicket_spots[index].y)
		thicket.size = Vector3(10.0, 2.2, 10.0)
		level.add_child(thicket)
		thickets.append(thicket)
		_build_thicket_visuals(thicket)


## A ring of low pines around a thicket's centre (looks only).
func _build_thicket_visuals(thicket: ConcealVolume) -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.1
	cone.height = 3.0
	cone.radial_segments = 6
	cone.material = Graybox.material(NEEDLES)
	for index: int in 9:
		var angle: float = TAU * float(index) / 9.0
		var pine: MeshInstance3D = MeshInstance3D.new()
		pine.mesh = cone
		pine.position = Vector3(cos(angle) * 3.4, -1.1 + 1.5, sin(angle) * 3.4)
		thicket.add_child(pine)


# ---- markers the cow uses --------------------------------------------------------------------------

func _build_markers() -> void:
	for spot: Vector2 in N4Rules.patrol_points():
		Graybox.marker(level, Vector3(spot.x, 0.0, spot.y), &"patrol_points")
	for corner: Vector2 in N4Rules.BACKSTAGE_CORNERS:
		Graybox.marker(level, Vector3(corner.x, 0.0, corner.y), &"backstage_points")
