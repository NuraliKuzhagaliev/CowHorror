class_name N1Corn
extends Node3D
## The corn field of chapter 1 (docs/story/NEW_STORY_SPEC.md 1.1, NEW_MECHANICS M8.5): 346 x 350 m of stalks 2.6 m
## tall, drawn as MultiMesh clumps in 50 m chunks (the stalks have no collision), a 3 m wide track of ruts with three
## junctions, one `ConcealVolume` over the whole field and the two dead ends. The clumps keep clear of the ruts so
## the lamp of a bike shows the track.

const CHUNK: float = 50.0
## Square metres of field per clump (one clump = two crossed quads, 1.4 m wide).
const AREA_PER_CLUMP: float = 3.2
const CLUMP_WIDTH: float = 1.5
const VISIBLE_RANGE: float = 90.0
const STALK: Color = Color(0.2, 0.28, 0.1)
const RUTS: Color = Color(0.17, 0.13, 0.09)

## How many clumps were made (tests and the performance note read it).
var clump_count: int = 0
var conceal: ConcealVolume


## Builds the field under `parent` with its own seed (the same on every peer).
static func build(parent: Node) -> N1Corn:
	var made: N1Corn = N1Corn.new()
	made.name = "Corn"
	parent.add_child(made)
	return made


func _ready() -> void:
	_build_ground()
	_build_ruts()
	_build_stalks()
	_build_conceal()
	_build_dead_ends()


func _build_ground() -> void:
	var size: Vector2 = Vector2(N1Rules.CORN_MAX.x - N1Rules.CORN_MIN.x, N1Rules.CORN_MAX.y - N1Rules.CORN_MIN.y)
	var centre: Vector2 = (N1Rules.CORN_MIN + N1Rules.CORN_MAX) / 2.0
	Graybox.visual(self, Vector3(size.x, 0.02, absf(size.y)), Vector3(centre.x, 0.015, centre.y), Color(0.12, 0.1, 0.07))


func _build_ruts() -> void:
	for path: PackedVector3Array in N1Rules.rut_paths():
		for index: int in range(1, path.size()):
			var from: Vector3 = path[index - 1]
			var to: Vector3 = path[index]
			var strip: MeshInstance3D = Graybox.strip(self, Vector2(from.x, from.z), Vector2(to.x, to.z), N1Rules.RUT_WIDTH, RUTS, 0.04)
			strip.name = "Ruts%d" % get_child_count()


func _build_conceal() -> void:
	conceal = ConcealVolume.new()
	conceal.name = "CornConceal"
	var centre: Vector2 = (N1Rules.CORN_MIN + N1Rules.CORN_MAX) / 2.0
	conceal.size = Vector3(N1Rules.CORN_MAX.x - N1Rules.CORN_MIN.x, N1Rules.CORN_HEIGHT, absf(N1Rules.CORN_MAX.y - N1Rules.CORN_MIN.y))
	conceal.position = Vector3(centre.x, N1Rules.CORN_HEIGHT / 2.0, centre.y)
	add_child(conceal)


## A clump: two crossed quads of one tall blade each.
static func clump_mesh() -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = CLUMP_WIDTH / 2.0
	var top: float = N1Rules.CORN_HEIGHT
	for angle: float in [0.0, PI / 2.0]:
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * half
		var corners: Array[Vector3] = [-side, side, side * 0.6 + Vector3(0.0, top, 0.0), -side * 0.6 + Vector3(0.0, top, 0.0)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(corners[index])
	return surface.commit()


func _build_stalks() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = STALK
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh: ArrayMesh = clump_mesh()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 20061214
	var x: float = N1Rules.CORN_MIN.x
	while x < N1Rules.CORN_MAX.x:
		var z: float = N1Rules.CORN_MIN.y
		while z < N1Rules.CORN_MAX.y:
			_build_chunk(mesh, material, Rect2(x, z, minf(CHUNK, N1Rules.CORN_MAX.x - x), minf(CHUNK, N1Rules.CORN_MAX.y - z)), random)
			z += CHUNK
		x += CHUNK


func _build_chunk(mesh: Mesh, material: Material, area: Rect2, random: RandomNumberGenerator) -> void:
	var wanted: int = int(area.size.x * area.size.y / AREA_PER_CLUMP)
	var transforms: Array[Transform3D] = []
	for i: int in wanted:
		var at: Vector3 = Vector3(random.randf_range(area.position.x, area.end.x), 0.0, random.randf_range(area.position.y, area.end.y))
		if N1Rules.on_ruts(at) or at.distance_to(N1Rules.FARM_ZONE_CENTRE) < 6.0:
			continue
		var basis: Basis = Basis(Vector3.UP, random.randf_range(0.0, PI)).scaled(Vector3(1.0, random.randf_range(0.85, 1.1), 1.0))
		transforms.append(Transform3D(basis, at))
	if transforms.is_empty():
		return
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index: int in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var holder: MultiMeshInstance3D = MultiMeshInstance3D.new()
	holder.name = "Stalks%d" % get_child_count()
	holder.multimesh = multi
	holder.material_override = material
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.visibility_range_end = VISIBLE_RANGE
	holder.visibility_range_end_margin = 10.0
	holder.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(holder)
	clump_count += transforms.size()


## The harvester at the end of the first dead end, the ditch at the end of the second, and the loop's stub.
func _build_dead_ends() -> void:
	var harvester: StaticBody3D = Graybox.box(self, Vector3(3.0, 2.4, 6.0), Vector3(133.0, 1.2, -1424.0), Color(0.45, 0.12, 0.08))
	harvester.name = "Harvester"
	harvester.rotation.y = 0.5
	Graybox.visual(harvester, Vector3(2.4, 1.0, 2.4), Vector3(0.0, 1.8, -1.0), Color(0.12, 0.12, 0.14))
	var ditch: MeshInstance3D = Graybox.visual(self, Vector3(14.0, 0.05, 3.0), Vector3(260.0, 0.05, -1501.0), Color(0.03, 0.03, 0.02))
	ditch.name = "DitchPit"
	ditch.rotation.y = 0.5
	var warn: StaticBody3D = Graybox.box(self, Vector3(8.0, 0.8, 0.3), Vector3(262.0, 0.4, -1503.0), Color(0.3, 0.22, 0.12))
	warn.name = "DitchEdge"
