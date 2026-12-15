class_name N2Field
extends Node
## Everything outside the farm fence: the north cornfield the team arrives from, the stubble field south of the gate
## (a fence across it with a gap, a dike with one crossing, hay bales and a dead tractor), the district road, the
## village sign and the lights of the village (docs/story/NEW_STORY_SPEC.md section 2.1). All of it is graybox
## and built on every peer. It sits under its own node, outside the farm's navigation group.

const GRASS: Color = Color(0.27, 0.3, 0.2)
const ASPHALT: Color = Color(0.1, 0.1, 0.11)
const REACH: float = 700.0

var statics: Node3D
var sign_body: StaticBody3D
var lights: Array[OmniLight3D] = []

var _b: GrayBuilder
var _level: Node3D


func build(level: Node3D, builder: GrayBuilder) -> void:
	_level = level
	_b = builder
	statics = Node3D.new()
	statics.name = "FieldStatics"
	level.add_child(statics)
	_build_ground()
	_build_arrival()
	_build_stubble_field()
	_build_road()
	_build_village()
	N2Roadside.build(level)


func _build_ground() -> void:
	# One big slab 3 cm under the yard floor and the road, so the farm's own floors stay on top.
	_b.box(statics, Vector3(2600.0, 1.0, 1300.0), Vector3(900.0, -0.53, 330.0), GRASS, "Slab")


func _build_arrival() -> void:
	# Four bikes thrown down at the corn edge, and the corn around the clearing (cards, no collision).
	for index: int in 4:
		var bike: MeshInstance3D = _b.decor(_level, Vector3(0.5, 0.12, 1.9), N2Rules.SPAWN + Vector3(-1.6 + 1.1 * index, -0.4, 3.0 + 0.4 * (index % 2)), Color(0.15, 0.15, 0.18), "ThrownBike%d" % index)
		bike.rotation.y = 0.5 * index - 0.4
	var stalks: MultiMeshInstance3D = MultiMeshInstance3D.new()
	stalks.name = "Corn"
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var card: BoxMesh = BoxMesh.new()
	card.size = Vector3(0.3, 2.6, 0.3)
	multi.mesh = card
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 2006
	var spots: Array[Vector3] = []
	while spots.size() < 900:
		var at: Vector3 = Vector3(random.randf_range(-80.0, 120.0), 1.3, random.randf_range(-160.0, -64.0))
		# A clearing round the spawn and the path to the fence gap stay free.
		if Vector2(at.x - N2Rules.SPAWN.x, at.z - N2Rules.SPAWN.z).length() < 7.0 or (at.x > 33.0 and at.x < 45.0 and at.z > -90.0):
			continue
		spots.append(at)
	multi.instance_count = spots.size()
	for index: int in spots.size():
		multi.set_instance_transform(index, Transform3D(Basis.IDENTITY, spots[index]))
	stalks.multimesh = multi
	stalks.material_override = GrayBuilder.material(Color(0.28, 0.33, 0.14))
	_level.add_child(stalks)


func _build_stubble_field() -> void:
	# The fence across the field with its gap, and the dike with the one crossing.
	_wall_across(N2Rules.FIELD_FENCE_Z, N2Rules.FIELD_FENCE_GAP_X, 2.0, 0.3, Color(0.35, 0.3, 0.22), "FieldFence")
	_wall_across((N2Rules.DITCH_Z.x + N2Rules.DITCH_Z.y) / 2.0, N2Rules.DITCH_CROSSING_X, 2.2, N2Rules.DITCH_Z.y - N2Rules.DITCH_Z.x, Color(0.22, 0.2, 0.16), "Dike")
	var crossing: Vector2 = N2Rules.DITCH_CROSSING_X
	N2Obstacle.make(_level, "DitchCrossing", N2Obstacle.Kind.DITCH, Vector3((crossing.x + crossing.y) / 2.0, 0.0, (N2Rules.DITCH_Z.x + N2Rules.DITCH_Z.y) / 2.0), Vector3(crossing.y - crossing.x, 1.0, N2Rules.DITCH_Z.y - N2Rules.DITCH_Z.x))
	for entry: Array in [["HayBale1", N2Obstacle.Kind.BALE, Vector3(30.0, 0.0, 170.0), Vector3(2.6, 1.6, 2.6)], ["DeadTractor", N2Obstacle.Kind.TRACTOR, Vector3(58.0, 0.0, 240.0), Vector3(4.2, 2.2, 2.4)], ["HayBale2", N2Obstacle.Kind.BALE, Vector3(44.0, 0.0, 400.0), Vector3(2.6, 1.6, 2.6)], ["HayBale3", N2Obstacle.Kind.BALE, Vector3(150.0, 0.0, 640.0), Vector3(2.6, 1.6, 2.6)]]:
		N2Obstacle.make(_level, str(entry[0]), entry[1] as N2Obstacle.Kind, entry[2] as Vector3, entry[3] as Vector3)


## A solid wall across the field at `z` from far west to far east, with a gap `gap` (x range).
func _wall_across(z: float, gap: Vector2, height: float, thick: float, colour: Color, node_name: String) -> void:
	var gaps: Array[Vector2] = [gap]
	var index: int = 0
	for piece: Vector2 in GrayBuilder.pieces(-REACH, REACH, gaps):
		_b.box(statics, Vector3(piece.y - piece.x, height, thick), Vector3((piece.x + piece.y) / 2.0, height / 2.0, z), colour, "%s%d" % [node_name, index])
		index += 1


func _build_road() -> void:
	var length: float = N2Rules.ROAD_X.y - N2Rules.ROAD_X.x
	var middle: float = (N2Rules.ROAD_X.x + N2Rules.ROAD_X.y) / 2.0
	var road: StaticBody3D = _b.box(statics, Vector3(length, 0.4, N2Rules.ROAD_HALF_WIDTH * 2.0), Vector3(middle, -0.2, N2Rules.ROAD_Z), ASPHALT, "Road")
	road.set_meta(&"surface", &"road")
	for side: float in [-1.0, 1.0]:
		_b.decor(statics, Vector3(length, 0.02, 0.2), Vector3(middle, 0.01, N2Rules.ROAD_Z + side * (N2Rules.ROAD_HALF_WIDTH - 0.4)), Color(0.75, 0.75, 0.7), "Edge%d" % int(side))
	# A white post every 100 m so speed can be felt.
	var x: float = N2Rules.ROAD_X.x
	var index: int = 0
	while x <= N2Rules.ROAD_X.y:
		_b.decor(statics, Vector3(0.25, 1.1, 0.25), Vector3(x, 0.55, N2Rules.ROAD_Z + N2Rules.ROAD_HALF_WIDTH + 1.0), Color(0.8, 0.8, 0.75), "Post%d" % index)
		x += 100.0
		index += 1


func _build_village() -> void:
	# The village sign at the turn-off north, and the lights of Karaagash far off.
	var at: Vector3 = N2Rules.SIGN_AT
	sign_body = _b.box(statics, Vector3(0.2, 3.0, 0.2), at + Vector3(0.0, 1.5, 0.0), Color(0.35, 0.3, 0.25), "SignPost")
	_b.decor(sign_body, Vector3(2.6, 1.0, 0.1), Vector3(0.0, 1.0, 0.0), Color(0.12, 0.35, 0.2), "SignBoard")
	Graybox.label(sign_body, tr("N2_SIGN_VILLAGE"), Vector3(0.0, 1.0, 0.08), 48)
	Graybox.strip(statics, Vector2(at.x, N2Rules.ROAD_Z - N2Rules.ROAD_HALF_WIDTH), Vector2(at.x, 700.0), 5.0, Color(0.2, 0.17, 0.12))
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1999
	for index: int in 26:
		var spot: Vector3 = Vector3(random.randf_range(N2Rules.VILLAGE_X.x, N2Rules.VILLAGE_X.y), 0.0, random.randf_range(600.0, 700.0))
		_b.decor(statics, Vector3(8.0, 3.5, 6.0), spot + Vector3(0.0, 1.75, 0.0), Color(0.08, 0.08, 0.1), "House%d" % index)
		Graybox.visual(statics, Vector3(0.6, 0.6, 0.1), spot + Vector3(0.0, 1.8, 3.1), Color(1.0, 0.8, 0.4), true)
		if index % 5 == 0:
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.name = "VillageLamp%d" % index
			lamp.position = spot + Vector3(0.0, 4.0, 4.0)
			lamp.light_color = Color(1.0, 0.8, 0.5)
			lamp.omni_range = 40.0
			lamp.light_energy = 2.0
			statics.add_child(lamp)
			lights.append(lamp)
