class_name PaperMesh
extends RefCounted
## How the papers look in the world: a slightly crumpled sheet, a folded newspaper, the diary (after the map artist's
## `papers.gd`). They lie face up (+Y), the top of the page towards -Z.

const PICTURE: String = "res://assets/papers/%s.png"
const SHEET: Vector2 = Vector2(0.15, 0.2)
const NEWS: Vector2 = Vector2(0.205, 0.282)
const NEWS_THICK: float = 0.006
const BOOK: Vector3 = Vector3(0.152, 0.022, 0.21)
## The torn edge of a lower half reaches a little over the middle of the page.
const TORN_FROM: float = 0.44
const COLUMNS: int = 5
const ROWS: int = 5
## Where the cover, the spine and the edge of the pages are on the cover's picture (x, width).
const COVER: Vector2 = Vector2(0.0, 0.707)
const SPINE: Vector2 = Vector2(0.715, 0.086)
const EDGE: Vector2 = Vector2(0.809, 0.187)


## Null for an id that is no paper.
static func of(id: String) -> Node3D:
	if id == "diary_book":
		return _book()
	var picture: String = PICTURE % (id + ("_bottom" if id.begins_with("diary_") else "_a"))
	if not ResourceLoader.exists(picture):
		return null
	var texture: Texture2D = load(picture) as Texture2D
	return _sheet(texture, SHEET, TORN_FROM, 0.0, id.hash()) if id.begins_with("diary_") else _newspaper(texture, id.hash())


static func _paint(texture: Texture2D, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = texture
	paint.albedo_color = tint
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	paint.roughness = 1.0
	paint.metallic_specular = 0.1
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


## The part of the picture from `top` (0 to 1) down, its corners raised a little at random.
static func _sheet(texture: Texture2D, size: Vector2, top: float, lift: float, seed_of: int) -> MeshInstance3D:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = seed_of
	var heights: PackedFloat32Array = []
	for point: int in (COLUMNS + 1) * (ROWS + 1):
		var on_edge: bool = point % (COLUMNS + 1) in [0, COLUMNS] or point / (COLUMNS + 1) in [0, ROWS]
		heights.append(lift + 0.001 + dice.randf() * (0.007 if on_edge else 0.0035))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in ROWS:
		for column: int in COLUMNS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var point: Vector2i = Vector2i(column, row) + corner
				var uv: Vector2 = Vector2(float(point.x) / COLUMNS, lerpf(top, 1.0, float(point.y) / ROWS))
				tool.set_uv(uv)
				tool.add_vertex(Vector3((uv.x - 0.5) * size.x, heights[point.y * (COLUMNS + 1) + point.x], (uv.y - 0.5 - top / 2.0) * size.y))
	tool.generate_normals()
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = tool.commit()
	sheet.material_override = _paint(texture)
	return sheet


static func _newspaper(texture: Texture2D, seed_of: int) -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(_sheet(texture, NEWS, 0.0, NEWS_THICK, seed_of))
	var inside: MeshInstance3D = MeshInstance3D.new()
	inside.name = "Folded"
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(NEWS.x * 0.97, NEWS_THICK, NEWS.y * 0.97)
	inside.mesh = box
	inside.material_override = _paint(load(PICTURE % "paper_back") as Texture2D, Color(0.92, 0.91, 0.88))
	inside.position.y = NEWS_THICK / 2.0
	root.add_child(inside)
	return root


static func _book() -> MeshInstance3D:
	var half: Vector3 = Vector3(BOOK.x / 2.0, BOOK.y, BOOK.z / 2.0)
	var low: Array[Vector3] = [Vector3(-half.x, 0.0, -half.z), Vector3(half.x, 0.0, -half.z), Vector3(half.x, 0.0, half.z), Vector3(-half.x, 0.0, half.z)]
	var high: Array[Vector3] = []
	for corner: Vector3 in low:
		high.append(corner + Vector3.UP * half.y)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(tool, [high[0], high[1], high[2], high[3]], COVER)
	_face(tool, [low[3], low[2], low[1], low[0]], COVER)
	_face(tool, [high[3], low[3], low[0], high[0]], SPINE)
	for side: Array in [[high[1], low[1], low[2], high[2]], [high[2], low[2], low[3], high[3]], [high[0], low[0], low[1], high[1]]]:
		_face(tool, side, EDGE)
	tool.generate_normals()
	var book: MeshInstance3D = MeshInstance3D.new()
	book.name = "Book"
	book.mesh = tool.commit()
	book.material_override = _paint(load(PICTURE % "diary_cover") as Texture2D)
	return book


static func _face(tool: SurfaceTool, corners: Array, strip: Vector2) -> void:
	var uvs: Array[Vector2] = [Vector2(strip.x, 0.0), Vector2(strip.x + strip.y, 0.0), Vector2(strip.x + strip.y, 1.0), Vector2(strip.x, 1.0)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(uvs[index])
		tool.add_vertex(corners[index])
