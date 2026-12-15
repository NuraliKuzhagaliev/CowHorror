class_name N1World
extends RefCounted
## The graybox map of chapter 1 outside the shop and the corn (docs/story/NEW_STORY_SPEC.md 1.1): steppe ground with the
## washed-out creek, the road with its posts, the petrol station, the elm on its mound with the bushes, the barrier,
## the walls that keep the way through the corn the only way, and the farm backdrop. Raw boxes: no art.

const GRASS: Color = Color(0.17, 0.2, 0.12)
const ASPHALT: Color = Color(0.2, 0.2, 0.21)
const CONCRETE: Color = Color(0.38, 0.38, 0.36)
const WOOD: Color = Color(0.3, 0.2, 0.12)
const STEEL: Color = Color(0.35, 0.37, 0.4)
const WATER: Color = Color(0.06, 0.11, 0.17)
const CREEK_FROM_X: float = -400.0
const CREEK_TO_X: float = 34.0
const CREEK_DEPTH: float = 3.0
const FENCE_HEIGHT: float = 1.6
## Where a rider that fell into the creek is put back.
const CREEK_SAFE_SPOT: Vector3 = Vector3(30.0, 0.5, -1280.0)


## Ground, road, station, tree, barrier, fences and the farm backdrop under `level`.
static func build_all(level: Node3D) -> void:
	build_ground(level)
	build_road(level)
	N1Roadside.build(level)
	build_station(level)
	build_elm(level)
	build_barrier(level)
	build_fences(level)
	build_farm_backdrop(level)


static func build_ground(level: Node3D) -> void:
	var low: Vector2 = N1Rules.GROUND_MIN
	var high: Vector2 = N1Rules.GROUND_MAX
	var width: float = high.x - low.x
	var creek_z: Vector2 = N1Rules.CULVERT_Z
	# North of the creek (the way from the river): the whole width.
	_ground(level, "GroundNorth", Vector2(low.x, creek_z.y), Vector2(high.x, high.y), width)
	# The creek strip east of the corn's west edge is dry ground (the corn field lies across it).
	_ground(level, "GroundCreekEast", Vector2(CREEK_TO_X, creek_z.x), Vector2(high.x, creek_z.y), high.x - CREEK_TO_X)
	_ground(level, "GroundSouth", Vector2(low.x, low.y), Vector2(high.x, creek_z.x), width)
	# The creek: water over a floor 3 m down, with banks that cannot be climbed.
	var length: float = CREEK_TO_X - CREEK_FROM_X
	var middle: float = (CREEK_FROM_X + CREEK_TO_X) / 2.0
	var z: float = (creek_z.x + creek_z.y) / 2.0
	var bed: StaticBody3D = Graybox.box(level, Vector3(length, 1.0, creek_z.y - creek_z.x), Vector3(middle, -CREEK_DEPTH - 0.5, z), Color(0.05, 0.05, 0.04))
	bed.name = "CreekBed"
	var surface: MeshInstance3D = Graybox.visual(level, Vector3(length, 0.05, creek_z.y - creek_z.x), Vector3(middle, -1.2, z), WATER)
	surface.name = "CreekWater"
	var sign_wreck: StaticBody3D = Graybox.box(level, Vector3(7.0, 0.5, 4.0), Vector3(30.0, 0.25, -1327.0), Color(0.12, 0.1, 0.08))
	sign_wreck.name = "RoadEdge"


static func _ground(level: Node3D, node_name: String, from: Vector2, to: Vector2, width: float) -> void:
	var depth: float = absf(to.y - from.y)
	var body: StaticBody3D = Graybox.box(level, Vector3(width, 1.0, depth), Vector3(from.x + width / 2.0, -0.5, (from.y + to.y) / 2.0), GRASS)
	body.name = node_name
	body.set_meta(&"surface", &"grass")


static func build_road(level: Node3D) -> void:
	var points: PackedVector3Array = N1Rules.ROAD
	for index: int in range(1, points.size()):
		var strip: MeshInstance3D = Graybox.strip(level, Vector2(points[index - 1].x, points[index - 1].z), Vector2(points[index].x, points[index].z), N1Rules.ROAD_WIDTH, ASPHALT)
		strip.name = "Road%d" % index
	var length: float = PathWalker.length(points)
	var along: float = 50.0
	while along < length - 20.0:
		for side: float in [-5.0, 5.0]:
			var at: Vector3 = PathWalker.point_at(points, along)
			Graybox.visual(level, Vector3(0.2, 1.2, 0.2), at + Vector3(side, 0.6, 0.0), WOOD)
		along += 50.0


static func build_station(level: Node3D) -> void:
	var yard: MeshInstance3D = Graybox.visual(level, Vector3(N1Rules.FORECOURT_SIZE.x, 0.05, N1Rules.FORECOURT_SIZE.y), N1Rules.FORECOURT_CENTRE + Vector3(0.0, 0.03, 0.0), CONCRETE)
	yard.name = "Forecourt"
	# The canopy: four posts and a flat roof, 16 x 10 m, 4.5 m high.
	var canopy: Vector3 = N1Rules.CANOPY_CENTRE
	for x: float in [-7.0, 7.0]:
		for z: float in [-4.0, 4.0]:
			Graybox.box(level, Vector3(0.4, 4.5, 0.4), canopy + Vector3(x, 2.25, z), STEEL)
	Graybox.box(level, Vector3(16.0, 0.4, 10.0), canopy + Vector3(0.0, 4.7, 0.0), Color(0.5, 0.12, 0.08))
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.name = "CanopyLamp"
	lamp.position = canopy + Vector3(0.0, 4.4, 0.0)
	lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lamp.spot_range = 12.0
	lamp.spot_angle = 70.0
	lamp.light_energy = 1.4
	lamp.light_color = Color(0.85, 0.9, 0.7)
	level.add_child(lamp)
	for at: Vector3 in [Vector3(44.0, 0.0, -947.0), Vector3(48.0, 0.0, -953.0)]:
		var pump: StaticBody3D = Graybox.box(level, Vector3(0.7, 1.6, 0.5), at + Vector3(0.0, 0.8, 0.0), Color(0.55, 0.12, 0.1))
		pump.name = "Pump%d" % int(absf(at.z))
	var sign_post: StaticBody3D = Graybox.box(level, Vector3(0.3, 6.0, 0.3), Vector3(34.0, 3.0, -930.0), STEEL)
	sign_post.name = "StationPost"
	var sign: Label3D = Graybox.label(level, TranslationServer.translate("N1_SIGN_STATION"), Vector3(34.0, 6.4, -930.0), 120)
	sign.name = "StationSign"
	sign.rotation.y = -PI / 2.0
	# The outhouse stands at the east end of the yard, and the rack of bikes by the road.
	var shed: N1Outhouse = N1Outhouse.build(level, N1Rules.OUTHOUSE)
	shed.rotation.y = 0.0


## The elm on its mound (96, -982) with bushes to the east: Arman's tree.
static func build_elm(level: Node3D) -> void:
	var mound: CylinderMesh = CylinderMesh.new()
	mound.top_radius = N1Rules.MOUND_RADIUS * 0.8
	mound.bottom_radius = N1Rules.MOUND_RADIUS
	mound.height = 1.0
	mound.radial_segments = 20
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "ElmMound"
	body.collision_layer = 1
	body.position = N1Rules.ELM + Vector3(0.0, 0.5, 0.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = mound.create_trimesh_shape()
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = mound
	mesh.material_override = Graybox.material(Color(0.2, 0.18, 0.1))
	body.add_child(mesh)
	level.add_child(body)
	var trunk: StaticBody3D = Graybox.box(level, Vector3(1.1, 8.0, 1.1), N1Rules.ELM + Vector3(0.0, 5.0, 0.0), Color(0.22, 0.17, 0.12))
	trunk.name = "ElmTrunk"
	Graybox.visual(trunk, Vector3(9.0, 4.0, 9.0), Vector3(0.0, 5.0, 0.0), Color(0.08, 0.14, 0.07))
	var bushes: Array[Vector3] = [
		Vector3(103.0, 0.0, -985.0), Vector3(105.0, 0.0, -990.5), Vector3(108.0, 0.0, -986.0), Vector3(110.0, 0.0, -992.0),
		Vector3(103.5, 0.0, -993.5), Vector3(107.0, 0.0, -994.5), Vector3(111.0, 0.0, -987.5),
	]
	for index: int in bushes.size():
		var bush: StaticBody3D = Graybox.box(level, Vector3(2.4, 1.6, 2.2), bushes[index] + Vector3(0.0, 0.8, 0.0), Color(0.07, 0.13, 0.06))
		bush.name = "Bush%d" % index


## The barrier and the detour sign in front of the washed-out road.
static func build_barrier(level: Node3D) -> void:
	var at: Vector3 = N1Rules.BARRIER
	var bar: StaticBody3D = Graybox.box(level, Vector3(8.0, 0.9, 0.3), at + Vector3(0.0, 0.8, 0.0), Color(0.75, 0.55, 0.1))
	bar.name = "Barrier"
	for side: float in [-3.6, 3.6]:
		Graybox.box(level, Vector3(0.3, 1.3, 0.3), at + Vector3(side, 0.65, 0.0), STEEL)
	var sign_label: Label3D = Graybox.label(level, TranslationServer.translate("N1_SIGN_DETOUR"), at + Vector3(5.5, 1.8, 0.0), 100)
	sign_label.name = "DetourSign"
	sign_label.rotation.y = 0.0
	Graybox.box(level, Vector3(0.2, 2.2, 0.2), at + Vector3(5.5, 1.1, 0.0), STEEL).name = "DetourPost"


## Walls that leave the corn as the only way to the farm (the steppe ground is open all round otherwise).
static func build_fences(level: Node3D) -> void:
	var west: float = N1Rules.CORN_MIN.x
	var east: float = N1Rules.FARM_FENCE_X
	var north: float = N1Rules.CORN_MAX.y - 8.0
	var south: float = N1Rules.CORN_MIN.y - 30.0
	var fence_colour: Color = Color(0.25, 0.2, 0.15)
	var north_fence: StaticBody3D = Graybox.box(level, Vector3(east - west, FENCE_HEIGHT, 0.4), Vector3((east + west) / 2.0, FENCE_HEIGHT / 2.0, north), fence_colour)
	north_fence.name = "FenceNorth"
	var south_fence: StaticBody3D = Graybox.box(level, Vector3(east - west, FENCE_HEIGHT, 0.4), Vector3((east + west) / 2.0, FENCE_HEIGHT / 2.0, south), fence_colour)
	south_fence.name = "FenceSouth"
	# The farm's own fence: closed (chapter 2 is another level), with the gap left open at the arrival zone.
	var farm_fence: StaticBody3D = Graybox.box(level, Vector3(0.4, FENCE_HEIGHT * 1.5, north - south), Vector3(east, FENCE_HEIGHT * 0.75, (north + south) / 2.0), Color(0.3, 0.25, 0.2))
	farm_fence.name = "FarmFence"


static func build_farm_backdrop(level: Node3D) -> void:
	var tower: Vector3 = N1Rules.WATER_TOWER
	var legs: StaticBody3D = Graybox.box(level, Vector3(3.0, 14.0, 3.0), tower + Vector3(0.0, 7.0, 0.0), Color(0.18, 0.18, 0.2))
	legs.name = "WaterTower"
	Graybox.visual(legs, Vector3(7.0, 4.0, 7.0), Vector3(0.0, 8.0, 0.0), Color(0.22, 0.22, 0.25))
	var barn: StaticBody3D = Graybox.box(level, Vector3(20.0, 7.0, 12.0), Vector3(500.0, 3.5, -1580.0), Color(0.28, 0.12, 0.1))
	barn.name = "BarnSilhouette"
	var glow: OmniLight3D = OmniLight3D.new()
	glow.name = "FarmGlow"
	glow.position = Vector3(440.0, 6.0, -1600.0)
	glow.omni_range = 45.0
	glow.light_energy = 2.5
	glow.light_color = Color(0.9, 0.75, 0.45)
	level.add_child(glow)
	var gate_sign: Label3D = Graybox.label(level, TranslationServer.translate("N1_SIGN_FARM"), Vector3(lerpf(N1Rules.EDGE_X, N1Rules.FARM_FENCE_X, 0.5), 2.6, -1600.0), 100)
	gate_sign.name = "FarmSign"
	gate_sign.rotation.y = -PI / 2.0
