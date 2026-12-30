class_name BrokenBar
extends RefCounted
## Half of a bar of chocolate: the shop's bar cut through, its wrapper torn open, the broken end of the chocolate out of it.
## The mesh is made once from the whole one, so that both have the same label.

## Where it is broken (metres along the bar, its middle is 0); the wrapper is torn unevenly by so much.
const BROKEN_AT: float = 0.004
const TORN: float = 0.006
## The chocolate comes so far out of the wrapper, and is so much thinner than it.
const COMES_OUT: float = 0.021
const THINNER: float = 0.86
const CHOCOLATE: Color = Color(0.17, 0.085, 0.045)
const BROKEN_FACE: Color = Color(0.29, 0.16, 0.085)
const FOIL: Color = Color(0.62, 0.61, 0.58)
## The flaps of the wrapper stand off so far (metres).
const FLAP: float = 0.012

static var _half: ArrayMesh


## The bar this item is drawn as is a half from now on.
static func halve(item: Node3D) -> void:
	for node: Node in item.find_children("*", "MeshInstance3D", true, false):
		var shown: MeshInstance3D = node as MeshInstance3D
		if shown.mesh is ArrayMesh and shown.mesh != _half:
			shown.mesh = _half_of(shown)


static func _half_of(whole: MeshInstance3D) -> ArrayMesh:
	if _half != null:
		return _half
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = whole.mesh.surface_get_arrays(0)
	var order: PackedInt32Array = faces[Mesh.ARRAY_INDEX]
	for index: int in range(0, order.size(), 3):
		_add_cut(tool, faces, [order[index], order[index + 1], order[index + 2]])
	_half = tool.commit()
	_half.surface_set_material(0, whole.mesh.surface_get_material(0))
	_add_inside(_half, whole.get_aabb())
	return _half


## The part of a triangle that is on the near side of the break.
static func _add_cut(tool: SurfaceTool, faces: Array, corners: Array[int]) -> void:
	var kept: Array[Array] = []
	for index: int in 3:
		var here: Array = _corner(faces, corners[index])
		var next: Array = _corner(faces, corners[(index + 1) % 3])
		var is_in: bool = (here[0] as Vector3).x <= BROKEN_AT
		if is_in:
			kept.append(here)
		if is_in != ((next[0] as Vector3).x <= BROKEN_AT):
			var share: float = (BROKEN_AT - (here[0] as Vector3).x) / ((next[0] as Vector3).x - (here[0] as Vector3).x)
			var edge: Vector3 = (here[0] as Vector3).lerp(next[0] as Vector3, share)
			edge.x += TORN * sin(edge.y * 700.0 + edge.z * 900.0)
			kept.append([edge, here[1], (here[2] as Vector2).lerp(next[2] as Vector2, share)])
	for index: int in range(1, kept.size() - 1):
		for corner: Array in [kept[0], kept[index], kept[index + 1]]:
			tool.set_normal(corner[1] as Vector3)
			tool.set_uv(corner[2] as Vector2)
			tool.add_vertex(corner[0] as Vector3)


static func _corner(faces: Array, index: int) -> Array:
	return [(faces[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index], (faces[Mesh.ARRAY_NORMAL] as PackedVector3Array)[index],
		(faces[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[index]]


## The chocolate with its broken end, and the foil torn back round it.
static func _add_inside(mesh: ArrayMesh, whole: AABB) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle: Vector3 = whole.get_center()
	var out: Vector3 = whole.size * 0.5 * THINNER
	var near: Array[Vector3] = []
	var far: Array[Vector3] = []
	var rim: Array[Vector3] = []
	var flap: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var side: Vector3 = Vector3(0.0, corner.x * out.y, corner.y * out.z) + Vector3(0.0, middle.y, middle.z)
		near.append(side + Vector3(BROKEN_AT - 0.012, 0.0, 0.0))
		# Not broken straight.
		far.append(side + Vector3(BROKEN_AT + COMES_OUT * (0.72 + 0.28 * corner.x * corner.y), 0.0, 0.0))
		rim.append(side + Vector3(BROKEN_AT - 0.002, corner.x * 0.002, corner.y * 0.002))
		flap.append(rim[-1] + Vector3(FLAP * 0.8, corner.x * FLAP * 0.55, corner.y * FLAP))
	for index: int in 4:
		var next: int = (index + 1) % 4
		_quad(tool, near[index], far[index], far[next], near[next], CHOCOLATE)
		_flap(tool, rim[index], rim[next], flap[index].lerp(flap[next], 0.3 + 0.4 * (index % 2)))
	_quad(tool, far[0], far[1], far[2], far[3], BROKEN_FACE)
	tool.generate_normals()
	tool.commit(mesh)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.7
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(1, paint)


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	tool.set_smooth_group(-1)
	tool.set_color(colour)
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(corner)


static func _flap(tool: SurfaceTool, a: Vector3, b: Vector3, tip: Vector3) -> void:
	tool.set_smooth_group(-1)
	tool.set_color(FOIL)
	for corner: Vector3 in [a, b, tip]:
		tool.add_vertex(corner)
