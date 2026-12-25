class_name DreamBuilder
extends RefCounted
## Collects the triangles and boxes of one piece of a dream and makes one mesh and one body of them. After the artist's
## `Builder` (docs/reference/artist_v15/godot/dream_world.gd).

## Visual layer 20: only the dream's own camera and lamps see it.
const LAYER: int = 1 << 19

var _surfaces: Dictionary[StringName, PieceSurface] = {}
var _box_centres: PackedVector3Array = PackedVector3Array()
var _box_sizes: PackedVector3Array = PackedVector3Array()
## Solid ground that is no box: its triangles.
var _ground: PackedVector3Array = PackedVector3Array()
## Where the piece lies in the dream: textures run on over the seams between pieces.
var _origin: Vector3


class PieceSurface:
	extends RefCounted
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()


func _init(origin: Vector3 = Vector3.ZERO) -> void:
	_origin = origin


## One four-sided face. Whatever order the corners come in, it is seen from the side of its normal.
func face(material: StringName, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, uv: PackedVector2Array) -> void:
	if not _surfaces.has(material):
		_surfaces[material] = PieceSurface.new()
	var surface: PieceSurface = _surfaces[material]
	var order: PackedInt32Array = PackedInt32Array([0, 1, 2, 0, 2, 3])
	if (b - a).cross(c - a).dot(normal) > 0.0:
		order = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var corners: PackedVector3Array = PackedVector3Array([a, b, c, d])
	for index: int in order:
		surface.points.append(corners[index])
		surface.normals.append(normal)
		surface.uvs.append(uv[index])


## `whole`: the picture begins at the corner of the box and not at that of the world, so a tile as wide as the box is
## never cut (paintings on a pillar).
func box(from: Vector3, to: Vector3, material: StringName, tile: float = 2.0, solid: bool = true, whole: bool = false) -> void:
	var lo: Vector3 = from.min(to)
	var hi: Vector3 = from.max(to)
	var p: PackedVector3Array = PackedVector3Array([
		Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z),
	])
	var zero: Vector3 = -lo if whole else _origin
	_side(material, p, [4, 5, 6, 7], Vector3.UP, tile, zero)
	_side(material, p, [3, 2, 1, 0], Vector3.DOWN, tile, zero)
	_side(material, p, [0, 1, 5, 4], Vector3.FORWARD, tile, zero)
	_side(material, p, [2, 3, 7, 6], Vector3.BACK, tile, zero)
	_side(material, p, [1, 2, 6, 5], Vector3.RIGHT, tile, zero)
	_side(material, p, [3, 0, 4, 7], Vector3.LEFT, tile, zero)
	if solid:
		wall_off((lo + hi) * 0.5, hi - lo)


func _side(material: StringName, corners: PackedVector3Array, pick: Array[int], normal: Vector3, tile: float, zero: Vector3) -> void:
	var uv: PackedVector2Array = PackedVector2Array()
	for index: int in pick:
		var at: Vector3 = corners[index] + zero
		if normal.x != 0.0:
			uv.append(Vector2(at.z, -at.y) / tile)
		elif normal.y != 0.0:
			uv.append(Vector2(at.x, at.z) / tile)
		else:
			uv.append(Vector2(at.x, -at.y) / tile)
	face(material, corners[pick[0]], corners[pick[1]], corners[pick[2]], corners[pick[3]], normal, uv)


## Something solid without a picture.
func wall_off(centre: Vector3, size: Vector3) -> void:
	_box_centres.append(centre)
	_box_sizes.append(size.max(Vector3.ONE * 0.02))


## A solid triangle of level ground, its corners in the order round the piece of it that is left.
func ground(material: StringName, a: Vector3, b: Vector3, c: Vector3, tile: float) -> void:
	if not _surfaces.has(material):
		_surfaces[material] = PieceSurface.new()
	var surface: PieceSurface = _surfaces[material]
	for corner: Vector3 in [a, b, c]:
		surface.points.append(corner)
		surface.normals.append(Vector3.UP)
		surface.uvs.append(Vector2(corner.x + _origin.x, corner.z + _origin.z) / tile)
		_ground.append(corner)


## A limb of a tree: a four-sided stick, thinner towards its end.
func limb(from: Vector3, to: Vector3, thick: float, thin: float, material: StringName) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	along = along.normalized()
	var side: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var other: Vector3 = along.cross(side).normalized()
	var ring: PackedVector3Array = PackedVector3Array([side, other, -side, -other])
	for k: int in 4:
		var one: Vector3 = ring[k]
		var next: Vector3 = ring[(k + 1) % 4]
		var u: float = k * 0.25
		face(material, to + one * thin, to + next * thin, from + next * thick, from + one * thick, (one + next).normalized(),
			PackedVector2Array([Vector2(u, length), Vector2(u + 0.25, length), Vector2(u + 0.25, 0.0), Vector2(u, 0.0)]))


## An upright trunk of level rings, without gaps where it bends: the middle and the radius of each ring from below.
func trunk(middles: Array[Vector3], radii: Array[float], material: StringName) -> void:
	const SIDES: int = 9
	for k: int in middles.size() - 1:
		for side: int in SIDES:
			var one: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, side * TAU / SIDES)
			var next: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, (side + 1) * TAU / SIDES)
			var u: float = side / float(SIDES) * 3.0
			face(material, middles[k + 1] + one * radii[k + 1], middles[k + 1] + next * radii[k + 1], middles[k] + next * radii[k],
				middles[k] + one * radii[k], (one + next).normalized(), PackedVector2Array([Vector2(u, -middles[k + 1].y * 0.5),
				Vector2(u + 3.0 / SIDES, -middles[k + 1].y * 0.5), Vector2(u + 3.0 / SIDES, -middles[k].y * 0.5), Vector2(u, -middles[k].y * 0.5)]))


## A crooked branch with smaller ones on it.
func branch(from: Vector3, way: Vector3, length: float, thick: float, material: StringName, rng: RandomNumberGenerator, depth: int = 1) -> void:
	const JOINTS: int = 5
	for i: int in JOINTS:
		var turn: Vector3 = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.15, 0.35), rng.randf_range(-0.35, 0.35))
		way = (way + turn).normalized()
		var to: Vector3 = from + way * (length / JOINTS)
		limb(from, to, thick * (1.0 - i / (JOINTS + 0.6)), thick * (1.0 - (i + 1) / (JOINTS + 0.6)), material)
		if depth > 0 and i > 0:
			var off: Vector3 = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.0, 0.7), rng.randf_range(-1.0, 1.0))
			branch(to, (way + off).normalized(), length * 0.42, thick * 0.4, material, rng, depth - 1)
		from = to


## An upright card (corn, dry grass).
func card(foot: Vector3, yaw: float, width: float, height: float, material: StringName, lean: Vector3 = Vector3.ZERO, u_to: float = 1.0) -> void:
	var half: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw)) * (width * 0.5)
	var top: Vector3 = Vector3(0.0, height, 0.0) + lean
	face(material, foot - half, foot + half, foot + half + top, foot - half + top, Vector3(sin(yaw), 0.0, cos(yaw)),
		PackedVector2Array([Vector2(0.0, 1.0), Vector2(u_to, 1.0), Vector2(u_to, 0.0), Vector2.ZERO]))


## A tuft of grass out of the artist's picture of four, crosswise, so that it does not vanish from the side.
func tuft(foot: Vector3, yaw: float, width: float, height: float, pick: int) -> void:
	# In the second picture only wormwood and dry heads: nothing green.
	var is_dry: bool = pick % 7 == 0
	var cell: int = [0, 2, 2, 0][pick % 4] if is_dry else pick % 4
	@warning_ignore("integer_division")
	var corner: Vector2 = Vector2(cell % 2, cell / 2) * 0.5
	for turn: int in 2:
		var angle: float = yaw + turn * PI / 2.0
		var half: Vector3 = Vector3(cos(angle), 0.0, -sin(angle)) * width / 2.0
		var top: Vector3 = Vector3.UP * height
		face(&"mat_l3_grass_tuft_b" if is_dry else &"mat_l3_grass_tuft", foot - half, foot + half, foot + half + top, foot - half + top, Vector3.UP,
			PackedVector2Array([corner + Vector2(0.01, 0.495), corner + Vector2(0.49, 0.495), corner + Vector2(0.49, 0.01), corner + Vector2(0.01, 0.01)]))


## A patch on the ground (a puddle, a stain).
func patch(at: Vector3, wide: float, deep: float, yaw: float, material: StringName, lift: float = 0.02) -> void:
	var x: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw)) * wide * 0.5
	var z: Vector3 = Vector3(sin(yaw), 0.0, cos(yaw)) * deep * 0.5
	var middle: Vector3 = at + Vector3.UP * lift
	face(material, middle - x - z, middle + x - z, middle + x + z, middle - x + z, Vector3.UP,
		PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))


## A puddle: a flat uneven round.
func puddle(at: Vector3, wide: float, deep: float, material: StringName, rng: RandomNumberGenerator) -> void:
	const SIDES: int = 12
	var rim: PackedVector3Array = PackedVector3Array()
	for k: int in SIDES:
		var angle: float = k * TAU / SIDES
		var reach: float = rng.randf_range(0.7, 1.0) * 0.5
		rim.append(at + Vector3(cos(angle) * wide * reach, 0.015, sin(angle) * deep * reach))
	var middle: Vector3 = at + Vector3.UP * 0.015
	var uv: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for k: int in range(0, SIDES, 2):
		face(material, middle, rim[k], rim[k + 1], rim[(k + 2) % SIDES], Vector3.UP, uv)


func commit(node: Node3D, materials: Dictionary[StringName, Material]) -> void:
	if not _surfaces.is_empty():
		var mesh: ArrayMesh = ArrayMesh.new()
		for material: StringName in _surfaces:
			var surface: PieceSurface = _surfaces[material]
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = surface.points
			arrays[Mesh.ARRAY_NORMAL] = surface.normals
			arrays[Mesh.ARRAY_TEX_UV] = surface.uvs
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials.get(material))
		var shown: MeshInstance3D = MeshInstance3D.new()
		shown.mesh = mesh
		shown.layers = LAYER
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(shown)
	if _box_centres.is_empty() and _ground.is_empty():
		return
	var body: StaticBody3D = StaticBody3D.new()
	for index: int in _box_centres.size():
		var shape: CollisionShape3D = CollisionShape3D.new()
		var form: BoxShape3D = BoxShape3D.new()
		form.size = _box_sizes[index]
		shape.shape = form
		shape.position = _box_centres[index]
		body.add_child(shape)
	if not _ground.is_empty():
		var shape: CollisionShape3D = CollisionShape3D.new()
		var form: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		form.set_faces(_ground)
		form.backface_collision = true
		shape.shape = form
		body.add_child(shape)
	node.add_child(body)
