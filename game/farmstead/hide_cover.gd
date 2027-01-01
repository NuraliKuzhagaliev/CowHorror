class_name HideCover
extends Node3D
## What whoever hides on the farm hides behind, where the artist's map has bare floor: a curtain, sacks, crates, bales, a
## tarpaulin over the head. Each leaves a gap before the eyes: one looks out through it, and his face comes to it.
## In the space of the hiding place: -Z is the way out, the body sits at the origin, some 0.4 m to every side and 0.95 m high.
## Cloth stops nobody; crates, sacks and bales do (they are part of the map, so that the farmer's ways go round them).
##   HideCover.dress(spot, "hide_pantry", farm)        # on every peer, before the ways are baked

const TEXTURE: String = "res://assets/farm/models/env_farm_tex_%s.png"
const TICKING: String = "fh_fabric"
const WOOL: String = "fh_upholstery"
const SACKING: String = "sacking"
const HIDE: String = "fh_hide_rot"
const CLOTHES: String = "bloody_clothes"
const RUG: String = "fh_rug"
const BALE: String = "hangar_bale"
const HAY: String = "hay"
const PLANKS: String = "wood_planks"
const CORD: Color = Color(0.2, 0.17, 0.13)
## Half the gap before the eyes: at the floor and as high as the eyes are.
const GAP: Vector2 = Vector2(0.05, 0.125)
const EYES: float = 0.74
## Cloth: so long is a piece between two folds, so deep are they at the hem.
const FOLD: float = 0.16
const FOLD_DEEP: float = 0.045
const CLOTH_ROWS: int = 4
## A cloth thrown over somebody, from the crown to the floor: how far out it is (metres) and how high (a share of its height).
const THROWN: Array[Vector2] = [
	Vector2(0.03, 1.0), Vector2(0.2, 0.985), Vector2(0.33, 0.9), Vector2(0.43, 0.7), Vector2(0.5, 0.45), Vector2(0.58, 0.2), Vector2(0.7, 0.0),
]
const THROWN_SIDES: int = 16
## Over the eyes its two edges nearly meet (metres).
const THROWN_SHUTS: float = 0.96
## Half of the slit that stays up there: his face, bent down to it, is seen through it.
const THROWN_SLIT: float = 0.045
## Half the gap between two stacks of bales.
const BETWEEN_BALES: float = 0.12
## A bale of the hangar.
const BALE_SIZE: Vector3 = Vector3(0.62, 0.41, 0.46)
const SEEN_FROM: float = 45.0
## The clothes in a wardrobe: cloth, how far to the right, how long; the rail they hang from.
const OLD_COATS: Array[Array] = [[WOOL, 0.44, 0.5], [SACKING, 0.55, 0.46], [WOOL, 0.66, 0.6], [CLOTHES, 0.76, 0.7]]
const COATS_FROM: float = 1.84
const RAIL_HOOK: float = 0.085
## The hand finds the place on its cover too, this far out of it.
const REACH: float = 0.03

var _tools: Dictionary[String, SurfaceTool] = {}
var _body: StaticBody3D
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()

static var _materials: Dictionary[String, Material] = {}


## Null when the place needs nothing. `farm`: where solid things are put; null for a place that has none.
static func dress(spot: HideSpot, mark: String, farm: Node3D) -> HideCover:
	var cover: HideCover = HideCover.new()
	cover.name = "Cover"
	cover._dice.seed = mark.hash()
	cover._build(mark)
	if cover._tools.is_empty():
		cover.free()
		return null
	var bounds: AABB = cover._finish()
	spot.add_child(cover)
	cover._let_the_hand_find(spot, bounds)
	if cover._body != null:
		cover._body.name = mark.to_pascal_case() + "Cover"
		cover._body.transform = spot.transform
		farm.add_child(cover._body)
		StepSurface.mark(cover._body, &"wood")
	return cover


## Old winter clothes on the rail of a wardrobe, to the right of whoever stands in it, and a full sack or two under them.
## Nobody is any less seen for it.
static func hang_clothes(spot: HideSpot) -> HideCover:
	var clothes: HideCover = HideCover.new()
	clothes.name = "OldClothes"
	clothes._dice.seed = String(spot.name).hash()
	for coat: Array in OLD_COATS:
		var at: float = float(coat[1])
		clothes._hang(str(coat[0]), Vector3(at, COATS_FROM, -0.2), Vector3(at + 0.03, COATS_FROM, 0.26), float(coat[2]))
	# The rail: in the side of the wardrobe, its near end on a hook under the top.
	clothes._cord(Vector3(0.41, COATS_FROM, 0.03), Vector3(0.9, COATS_FROM, 0.03))
	clothes._cord(Vector3(0.42, COATS_FROM, 0.03), Vector3(0.42, COATS_FROM + RAIL_HOOK, 0.031))
	clothes._sack(Vector3(0.6, 0.0, 0.06), 90.0)
	clothes._sack(Vector3(0.61, 0.2, 0.04), 84.0)
	clothes._finish()
	# Nobody walks there.
	clothes._body.free()
	clothes._body = null
	spot.add_child(clothes)
	return clothes


## An old blanket on a cord between two points, `drop` long; nothing that stops anybody.
static func hang_cloth(from: Vector3, to: Vector3, drop: float) -> HideCover:
	var cloth: HideCover = HideCover.new()
	cloth.name = "Blanket"
	cloth._dice.seed = 1406
	cloth._hang(WOOL, from, to, drop)
	cloth._finish()
	return cloth


func _build(mark: String) -> void:
	match mark:
		"hide_pantry":
			# Between the two shelves, from upright to upright.
			_curtain(TICKING, -0.76, 0.76, -0.42, 1.5, 0.05)
			_hang(TICKING, Vector3(-0.76, 1.5, -0.1), Vector3(-0.76, 1.5, -0.42), 1.4)
			_hang(TICKING, Vector3(0.76, 1.5, -0.42), Vector3(0.76, 1.5, -0.1), 1.4)
		"hide_drying_sheets":
			# Beside the artist's sheet, on the same line, and one on a line to the wall.
			_curtain(TICKING, -1.0, 1.0, -0.78, 2.04, 0.04)
			_hang(TICKING, Vector3(1.0, 2.04, -0.78), Vector3(1.0, 2.04, 0.62), 1.99)
			_hang(TICKING, Vector3(-1.0, 2.04, 0.62), Vector3(-1.0, 2.04, -0.78), 1.9)
		"hide_closet":
			_curtain(WOOL, -0.92, 0.62, -0.5, 1.72, 0.05)
			_hang(WOOL, Vector3(0.62, 1.72, -0.5), Vector3(0.62, 1.72, 0.6), 1.62)
			_cord(Vector3(0.62, 1.72, -0.5), Vector3(1.82, 1.72, -0.5))
		"hide_under_stairs":
			_curtain(SACKING, -0.5, 0.62, -0.59, 1.24, 0.04, 0.0, 2.2)
		"hide_summer_kitchen_table":
			# The cloth of the table hangs down to the floor on the side of the room.
			_curtain(TICKING, -0.86, 2.26, -0.59, 0.775, 0.06)
			_hang(TICKING, Vector3(-0.87, 0.775, 0.58), Vector3(-0.87, 0.775, -0.59), 0.7)
			_hang(TICKING, Vector3(2.27, 0.775, -0.59), Vector3(2.27, 0.775, 0.58), 0.7)
		"hide_ug_shelter_bunk":
			_curtain(WOOL, -0.67, 1.37, -0.78, 0.5, 0.03)
			_hang(WOOL, Vector3(-0.67, 0.5, 0.05), Vector3(-0.67, 0.5, -0.78), 0.46)
			_hang(WOOL, Vector3(1.37, 0.5, -0.78), Vector3(1.37, 0.5, 0.05), 0.46)
		"hide_combine":
			# Straw of many years hangs from the reel.
			_curtain(HAY, -0.95, 0.95, -0.62, 1.16, 0.02, 0.4)
		"hide_cowshed_stall":
			_bales(-BETWEEN_BALES - BALE_SIZE.x, 3, -0.62)
			_bales(BETWEEN_BALES, 3, -0.62)
			for side: float in [-1.0, 1.0]:
				_over_the_rail(WOOL if side < 0.0 else SACKING, side * 0.8, 1.17, Vector2(-0.5, 1.25))
		"hide_hangar_bales":
			_bales(-BETWEEN_BALES - BALE_SIZE.x, 3, -0.6)
			_bales(BETWEEN_BALES, 3, -0.6)
			_bales(-0.78, 3, 0.62)
			_bales(-0.14, 3, 0.62)
		"hide_hangar_tank":
			_crate(Vector3(-0.36, 0.0, -0.66), Vector3(0.44, 0.56, 0.42), 4.0)
			_crate(Vector3(-0.35, 0.56, -0.66), Vector3(0.4, 0.66, 0.38), -5.0)
			_crate(Vector3(0.36, 0.0, -0.66), Vector3(0.42, 0.62, 0.42), -3.0)
			_crate(Vector3(0.37, 0.62, -0.65), Vector3(0.4, 0.6, 0.36), 6.0)
			for at: float in [-0.34, 0.12, 0.56]:
				_sack(Vector3(-0.58, 0.0, at), 88.0)
				_sack(Vector3(-0.58, 0.2, at + 0.05), 94.0)
			_crate(Vector3(-0.28, 0.0, 0.92), Vector3(0.5, 0.62, 0.46), -6.0)
			_crate(Vector3(0.26, 0.0, 0.9), Vector3(0.48, 0.62, 0.44), 4.0)
			_crate(Vector3(0.0, 0.62, 0.92), Vector3(0.5, 0.4, 0.4), 9.0)
		"hide_hangar_under_truck":
			# To both sides of the head and the arms; in front one sees out, and his face.
			for layer: int in 2:
				_sack(Vector3(-0.74, layer * 0.2, -0.22), 84.0 + layer * 9.0)
				_sack(Vector3(0.76, layer * 0.2, -0.26), 97.0 - layer * 8.0)
				_sack(Vector3(-0.8, layer * 0.2, 0.44), 92.0 - layer * 5.0)
				_sack(Vector3(0.8, layer * 0.2, 0.4), 88.0 + layer * 6.0)
		"hide_slaughter":
			_crate(Vector3(-0.37, 0.0, -0.66), Vector3(0.44, 0.6, 0.44), 3.0)
			_crate(Vector3(-0.36, 0.6, -0.65), Vector3(0.4, 0.62, 0.4), -4.0)
			_crate(Vector3(0.34, 0.0, -0.66), Vector3(0.4, 0.5, 0.44), 0.0)
			_crate(Vector3(0.34, 0.5, -0.66), Vector3(0.38, 0.76, 0.4), 2.0)
			_hang(HIDE, Vector3(-0.62, 1.23, -0.89), Vector3(-0.15, 1.23, -0.89), 0.85)
		"hide_barn_sacks":
			for layer: int in 5:
				var high: float = layer * 0.2
				_sack(Vector3(0.4, high, -0.6), -6.0 + layer * 5.0)
				_sack(Vector3(0.66, high, -0.12), 84.0 + layer * 3.0)
				if layer < 4:
					_sack(Vector3(0.7, high, 0.48), 96.0 - layer * 4.0)
		"hide_garage_shelf":
			_throw_over(SACKING, 1.0, 1.1, 1.35)
		"hide_hangar_catwalk_end":
			_throw_over(SACKING, 1.1, 1.08, 1.1)
		"hide_hangar_tyres":
			_throw_over(SACKING, 1.05, 1.12, 1.3)
			_sack(Vector3(-0.45, 0.0, -0.78), 12.0)
		"hide_ruined_room":
			_throw_over(RUG, 1.05, 1.1, 1.2)
		"hide_ug_den_clothes":
			_throw_over(CLOTHES, 1.15, 1.04, 1.0)
		"hide_ug_collector_pipes":
			_throw_over(SACKING, 1.0, 1.08, 0.9)


# ---- cloth -----------------------------------------------------------------------------------------------------------

## Two halves on one line across the way out, the gap between them. `ragged`: the hem is torn up to so high (metres).
## `shuts`: where the halves would meet, when the cloth hangs from something lower than that.
func _curtain(cloth: String, from: float, to: float, z: float, top: float, bottom: float, ragged: float = 0.0, shuts: float = 0.0) -> void:
	var tool: SurfaceTool = _tool(cloth)
	for half: int in 2:
		var outer: float = from if half == 0 else to
		var side: float = -1.0 if half == 0 else 1.0
		var folds: int = maxi(roundi(absf(outer) / FOLD), 2)
		var rows: Array[PackedVector3Array] = []
		for row: int in CLOTH_ROWS + 1:
			var down: float = float(row) / CLOTH_ROWS
			var y: float = lerpf(top, bottom, down)
			var line: PackedVector3Array = PackedVector3Array()
			for fold: int in folds + 1:
				var x: float = lerpf(outer, side * gap_at(y, maxf(top, shuts)), float(fold) / folds)
				line.append(Vector3(x, y + _dice.randf() * ragged * down, z + _wave(fold, down)))
			rows.append(line)
		_weave(tool, rows)
	if top > 1.0 and cloth != HAY:
		_cord(Vector3(from, top, z), Vector3(to, top, z))


## A single cloth from the line between two points, `drop` long.
func _hang(cloth: String, from: Vector3, to: Vector3, drop: float) -> void:
	var across: Vector3 = (to - from).normalized().cross(Vector3.UP)
	var folds: int = maxi(roundi(from.distance_to(to) / FOLD), 2)
	var rows: Array[PackedVector3Array] = []
	for row: int in CLOTH_ROWS + 1:
		var down: float = float(row) / CLOTH_ROWS
		var line: PackedVector3Array = PackedVector3Array()
		for fold: int in folds + 1:
			line.append(from.lerp(to, float(fold) / folds) + Vector3.DOWN * drop * down + across * _wave(fold, down))
		rows.append(line)
	_weave(_tool(cloth), rows)
	if from.y > 1.2:
		_cord(from, to)


## A blanket thrown over a rail that runs along the way out: down to the straw inside, a hand's breadth outside.
func _over_the_rail(cloth: String, x: float, high: float, along: Vector2) -> void:
	var inward: float = -signf(x)
	_hang(cloth, Vector3(x + inward * 0.05, high, along.x), Vector3(x + inward * 0.05, high, along.y), high - 0.08)
	_hang(cloth, Vector3(x - inward * 0.05, high, along.x), Vector3(x - inward * 0.05, high, along.y), 0.42)
	_weave(_tool(cloth), [
		PackedVector3Array([Vector3(x + inward * 0.05, high, along.x), Vector3(x + inward * 0.05, high, along.y)]),
		PackedVector3Array([Vector3(x - inward * 0.05, high, along.x), Vector3(x - inward * 0.05, high, along.y)]),
	])


## A cloth thrown over whoever crouches: it falls from the head over the shoulders to the floor in folds, open in front by
## the gap alone. How much wider than a body it is, its height, how much longer it trails behind.
func _throw_over(cloth: String, wide: float, high: float, trail: float) -> void:
	var tool: SurfaceTool = _tool(cloth)
	var folds: PackedFloat32Array = PackedFloat32Array()
	for step: int in THROWN_SIDES + 1:
		folds.append(_dice.randf_range(0.93, 1.09) * (1.05 if step % 2 == 0 else 0.95))
	var rows: Array[PackedVector3Array] = []
	for level: Vector2 in THROWN:
		var y: float = maxf(level.y * high, 0.012)
		var row: PackedVector3Array = PackedVector3Array()
		for step: int in THROWN_SIDES + 1:
			# Round from one edge of the gap by the back to the other one.
			var angle: float = TAU * step / THROWN_SIDES
			var loose: float = lerpf(1.0, folds[step], 1.0 - level.y)
			var at: Vector3 = Vector3(-sin(angle) * wide, 0.0, -cos(angle) * (1.0 if cos(angle) > 0.0 else trail)) * level.x * loose
			if step == 0 or step == THROWN_SIDES:
				at.x = (-1.0 if step == 0 else 1.0) * maxf(gap_at(y, THROWN_SHUTS), THROWN_SLIT)
				at.z = -level.x
			row.append(at + Vector3.UP * y)
		rows.append(row)
	_weave(tool, rows)


## Half the gap at this height of a cloth that hangs from `top`: narrow at both ends, widest before the eyes.
static func gap_at(y: float, top: float) -> float:
	var eyes: float = minf(EYES, top * 0.7)
	if y <= eyes:
		return lerpf(GAP.x, GAP.y, clampf(y / eyes, 0.0, 1.0))
	return lerpf(GAP.y, 0.02, clampf((y - eyes) / maxf(top - eyes, 0.01), 0.0, 1.0))


func _wave(fold: int, down: float) -> float:
	return (1.0 if fold % 2 == 0 else -1.0) * FOLD_DEEP * (0.35 + 0.65 * down) * _dice.randf_range(0.6, 1.0)


func _cord(from: Vector3, to: Vector3) -> void:
	var along: Vector3 = to - from
	var turned: Basis = Basis.looking_at(along.normalized(), Vector3.UP)
	_block(_tool(""), Transform3D(turned, (from + to) / 2.0 + Vector3.UP * 0.01), Vector3(0.012, 0.012, along.length()))


# ---- solid things ----------------------------------------------------------------------------------------------------

## A stack of bales with its left edge at `x`, each a little askew.
func _bales(x: float, count: int, z: float) -> void:
	for layer: int in count:
		var at: Vector3 = Vector3(x + BALE_SIZE.x / 2.0, BALE_SIZE.y * layer, z)
		_solid(BALE, at, BALE_SIZE - Vector3.ONE * 0.01, _dice.randf_range(-3.0, 3.0))


func _crate(at: Vector3, size: Vector3, turned: float) -> void:
	_solid(PLANKS, at, size, turned)


## `at`: the middle of its underside.
func _solid(looks: String, at: Vector3, size: Vector3, turned: float) -> void:
	var place: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turned)), at + Vector3.UP * size.y / 2.0)
	_block(_tool(looks), place, size)
	_stop(place, size)


## A full sack on its side, some 0.6 m long.
func _sack(at: Vector3, turned: float) -> void:
	var half: Vector3 = Vector3(0.32, 0.125, 0.21)
	var place: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turned)), at + Vector3.UP * half.y)
	var rows: Array[PackedVector3Array] = []
	for ring: int in 8:
		var along: float = [-1.0, -0.98, -0.72, -0.3, 0.2, 0.7, 0.96, 1.0][ring]
		var thick: float = [0.02, 0.5, 0.92, 1.0, 1.0, 0.94, 0.48, 0.02][ring]
		var row: PackedVector3Array = PackedVector3Array()
		for step: int in 9:
			var angle: float = TAU * (step % 8) / 8.0
			var lump: float = thick * (1.0 + 0.07 * sin(float((step % 8) * 5 + ring * 3)))
			row.append(place * (Vector3(along, sin(angle) * lump, cos(angle) * lump) * half))
		rows.append(row)
	_weave(_tool(SACKING), rows)
	_stop(place, half * 1.8)


func _stop(place: Transform3D, size: Vector3) -> void:
	if _body == null:
		_body = StaticBody3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = form
	shape.transform = place
	_body.add_child(shape)


# ---- meshes ----------------------------------------------------------------------------------------------------------

## One mesh for everything of one looks; "" is cord.
func _tool(looks: String) -> SurfaceTool:
	if not _tools.has(looks):
		_tools[looks] = SurfaceTool.new()
		_tools[looks].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[looks].set_smooth_group(-1)
	return _tools[looks]


## Rows of points sewn together; the texture lies on them metre for metre.
func _weave(tool: SurfaceTool, rows: Array[PackedVector3Array]) -> void:
	for row: int in rows.size() - 1:
		var along: float = 0.0
		for index: int in rows[row].size() - 1:
			var corners: PackedVector3Array = [rows[row][index], rows[row][index + 1], rows[row + 1][index + 1], rows[row + 1][index]]
			var wide: float = corners[0].distance_to(corners[1])
			var deep: float = corners[0].distance_to(corners[3])
			_quad(tool, corners, Rect2(along, row * deep, wide, deep))
			along += wide


func _block(tool: SurfaceTool, place: Transform3D, size: Vector3) -> void:
	var half: Vector3 = size / 2.0
	for face: int in 6:
		var out: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD][face]
		var up: Vector3 = Vector3.UP if face != 2 and face != 3 else Vector3.BACK
		var right: Vector3 = up.cross(out)
		var middle: Vector3 = out * half
		var a: Vector3 = right * half
		var b: Vector3 = up * half
		_quad(
			tool, PackedVector3Array([place * (middle - a + b), place * (middle + a + b), place * (middle + a - b), place * (middle - a - b)]),
			Rect2(0.0, 0.0, a.length() * 2.0, b.length() * 2.0)
		)


static func _quad(tool: SurfaceTool, corners: PackedVector3Array, on: Rect2) -> void:
	var marks: PackedVector2Array = [on.position, Vector2(on.end.x, on.position.y), on.end, Vector2(on.position.x, on.end.y)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(marks[index])
		tool.add_vertex(corners[index])


## Makes the meshes; returns the space they take.
func _finish() -> AABB:
	var bounds: AABB = AABB()
	for looks: String in _tools:
		_tools[looks].generate_normals()
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.name = "Cord" if looks.is_empty() else looks.to_pascal_case()
		piece.mesh = _tools[looks].commit()
		piece.material_override = _material(looks)
		piece.visibility_range_end = SEEN_FROM
		add_child(piece)
		if not looks.is_empty():
			bounds = piece.mesh.get_aabb() if not bounds.has_volume() else bounds.merge(piece.mesh.get_aabb())
	return bounds


static func _material(looks: String) -> Material:
	if looks.is_empty():
		return FarmThings.paint(CORD)
	if not _materials.has(looks):
		var plain: StandardMaterial3D = StandardMaterial3D.new()
		plain.albedo_texture = load(TEXTURE % looks) as Texture2D
		plain.roughness = 1.0
		_materials[looks] = PsxMaterial.two_sided(PsxMaterial.convert_material(plain))
	return _materials[looks]


## Whoever looks at the crates in front looks at the hiding place.
func _let_the_hand_find(spot: HideSpot, bounds: AABB) -> void:
	var form: BoxShape3D = BoxShape3D.new()
	form.size = bounds.size + Vector3.ONE * REACH * 2.0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = form
	shape.position = bounds.get_center()
	spot.add_child(shape)
