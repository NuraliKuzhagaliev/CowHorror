class_name DreamGround
extends RefCounted
## The floor of one piece of a dream: a slab, or, where holes reach in (DreamHoles), a grid cut along their edges with walls
## that hang over the dark, and boards, bars or roots sticking out of the rim. After the artist's generator (map set v20).

const CELLS: int = 22
const STEP: float = DreamScenery.PIECE / CELLS
const HALF: float = DreamScenery.PIECE / 2.0
## The rim from above to below: (height, how far under the ground it goes back). A thin crust over a wider hollow.
const PROFILE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-0.22, 0.05), Vector2(-0.5, 0.55), Vector2(-2.2, 0.9), Vector2(-5.0, 0.5), Vector2(-11.5, 0.2)]
const BOTTOM: float = -11.3
const RIM_THINGS: Dictionary[StringName, float] = {&"house": 0.42, &"bridge": 0.3, &"field": 0.3, &"tree": 0.3}

## The distances to the nearest edge at the corners of the grid, row by row; empty when the piece is whole.
var _edges: PackedFloat32Array = PackedFloat32Array()
## While it is made: the smallest of them, and the edges of what is not there (two points each).
var _least: float = DreamHoles.NOTHING_NEAR
var _rim: Array[PackedVector3Array] = []
## A square opening in a piece that is whole otherwise (x, z).
var _well: Rect2 = Rect2()


static func whole() -> DreamGround:
	return DreamGround.new()


## Whole but for a square opening.
static func with_well(well: Rect2) -> DreamGround:
	var ground: DreamGround = DreamGround.new()
	ground._well = well
	return ground


## The floor of a piece, `pit` being the material of the walls of its holes. Round holes it is a lot of work: in parts.
static func plan(piece: DreamPiece, scenery: DreamScenery, floor_of: StringName, pit: StringName, tile: float) -> void:
	const PARTS: int = 4
	var ground: DreamGround = DreamGround.new()
	piece.ground = ground
	var build: DreamBuilder = piece.build
	var origin: Vector3 = piece.node.position
	if scenery.holes.is_near(piece.place):
		for part: int in PARTS:
			piece.then(func() -> void: ground._measure(scenery.holes, origin, _share(CELLS + 1, part, PARTS)))
	piece.then(func() -> void:
		if ground._least > 0.0:
			ground._edges.clear()
			build.box(Vector3(-HALF, -0.3, -HALF), Vector3(HALF, 0.0, HALF), floor_of, tile))
	if not scenery.holes.is_near(piece.place):
		return
	for part: int in PARTS:
		piece.then(func() -> void: ground._cut(build, floor_of, tile, _share(CELLS, part, PARTS)))
	for part: int in PARTS:
		piece.then(func() -> void:
			var edges: Vector2i = _share(ground._rim.size(), part, PARTS)
			for index: int in range(edges.x, edges.y):
				_wall(build, scenery, origin, ground._rim[index], pit))
	piece.then(func() -> void:
		if not ground._rim.is_empty():
			build.face(&"dream_dark", Vector3(-HALF, BOTTOM, -HALF), Vector3(HALF, BOTTOM, -HALF), Vector3(HALF, BOTTOM, HALF), Vector3(-HALF, BOTTOM, HALF),
				Vector3.UP, PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))
			_dress_rim(build, scenery, piece.place, origin, ground._rim)
			ground._rim.clear())


## The first and the last (not itself in it) of `count` things that are done in this part of so many.
static func _share(count: int, part: int, parts: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(count * part / parts, count * (part + 1) / parts)


## Ground everywhere within `margin` of a place (in the space of the piece).
func is_solid(x: float, z: float, margin: float) -> bool:
	if _edges.is_empty():
		return not _well.has_area() or not _well.grow(margin).has_point(Vector2(x, z))
	return (
		_edge_at(x + margin, z + margin) > 0.0 and _edge_at(x - margin, z + margin) > 0.0
		and _edge_at(x + margin, z - margin) > 0.0 and _edge_at(x - margin, z - margin) > 0.0 and _edge_at(x, z) > 0.0
	)


func _edge_at(x: float, z: float) -> float:
	var u: float = clampf((x + HALF) / STEP, 0.0, CELLS - 0.001)
	var v: float = clampf((z + HALF) / STEP, 0.0, CELLS - 0.001)
	var at: int = int(v) * (CELLS + 1) + int(u)
	var along: float = fposmod(u, 1.0)
	return lerpf(lerpf(_edges[at], _edges[at + 1], along), lerpf(_edges[at + CELLS + 1], _edges[at + CELLS + 2], along), fposmod(v, 1.0))


func _measure(holes: DreamHoles, origin: Vector3, rows: Vector2i) -> void:
	for row: int in range(rows.x, rows.y):
		for column: int in CELLS + 1:
			var gap: float = holes.distance(origin.x - HALF + column * STEP, origin.z - HALF + row * STEP)
			_edges.append(gap)
			_least = minf(_least, gap)


## The ground that is left, and the edges of what is not (two points each).
func _cut(build: DreamBuilder, floor_of: StringName, tile: float, rows: Vector2i) -> void:
	const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	if _edges.is_empty():
		return
	for row: int in range(rows.x, rows.y):
		for column: int in CELLS:
			var left: PackedVector3Array = PackedVector3Array()
			var edge: PackedVector3Array = PackedVector3Array()
			for corner: int in 4:
				var one: Vector2i = Vector2i(column, row) + CORNERS[corner]
				var next: Vector2i = Vector2i(column, row) + CORNERS[(corner + 1) % 4]
				var here: float = _edges[one.y * (CELLS + 1) + one.x]
				var there: float = _edges[next.y * (CELLS + 1) + next.x]
				if here > 0.0:
					left.append(_place(one))
				if (here > 0.0) != (there > 0.0):
					var crossing: Vector3 = _place(one).lerp(_place(next), here / (here - there))
					left.append(crossing)
					edge.append(crossing)
			for index: int in range(1, left.size() - 1):
				build.ground(floor_of, left[0], left[index], left[index + 1], tile)
			for index: int in range(0, edge.size() - 1, 2):
				_rim.append(PackedVector3Array([edge[index], edge[index + 1]]))


static func _place(corner: Vector2i) -> Vector3:
	return Vector3(corner.x * STEP - HALF, 0.0, corner.y * STEP - HALF)


## From an edge towards the ground.
static func _outward(holes: DreamHoles, at: Vector3) -> Vector3:
	const LOOK: float = 0.25
	var slope: Vector3 = Vector3(
		holes.distance(at.x + LOOK, at.z) - holes.distance(at.x - LOOK, at.z), 0.0,
		holes.distance(at.x, at.z + LOOK) - holes.distance(at.x, at.z - LOOK))
	return slope.normalized() if slope.length() > 0.001 else Vector3.RIGHT


static func _wall(build: DreamBuilder, scenery: DreamScenery, origin: Vector3, edge: PackedVector3Array, pit: StringName) -> void:
	var one: Vector3 = _outward(scenery.holes, origin + edge[0])
	var next: Vector3 = _outward(scenery.holes, origin + edge[1])
	var u: float = edge[0].x + edge[0].z
	for index: int in PROFILE.size() - 1:
		var high: Vector2 = PROFILE[index]
		var low: Vector2 = PROFILE[index + 1]
		build.face(pit, edge[0] + one * high.y + Vector3.UP * high.x, edge[1] + next * high.y + Vector3.UP * high.x,
			edge[1] + next * low.y + Vector3.UP * low.x, edge[0] + one * low.y + Vector3.UP * low.x, -one,
			PackedVector2Array([Vector2(u, -high.x) * 0.5, Vector2(u + STEP, -high.x) * 0.5, Vector2(u + STEP, -low.x) * 0.5, Vector2(u, -low.x) * 0.5]))


## What sticks out of the rim: broken boards in the house, bars and lumps under the bridge, turf and roots in the fields.
static func _dress_rim(build: DreamBuilder, scenery: DreamScenery, piece: Vector2i, origin: Vector3, rim: Array[PackedVector3Array]) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = scenery.number(piece.x, piece.y, 8)
	for edge: PackedVector3Array in rim:
		if dice.randf() > RIM_THINGS[scenery.theme]:
			continue
		var at: Vector3 = (edge[0] + edge[1]) / 2.0
		var out: Vector3 = _outward(scenery.holes, origin + at)
		match scenery.theme:
			&"house":
				var length: float = dice.randf_range(0.35, 0.95)
				build.limb(at + out * 0.5 + Vector3.DOWN * 0.05, at - out * length + Vector3.DOWN * (0.05 + length * dice.randf_range(0.05, 0.6)), 0.075, 0.05, &"mat_wood_planks")
			&"bridge":
				if dice.randf() < 0.6:
					build.limb(at + Vector3.DOWN * 0.12, at - out * dice.randf_range(0.4, 1.1) + Vector3.UP * dice.randf_range(-0.7, 0.15), 0.018, 0.014, &"mat_metal_rust")
				else:
					var size: float = dice.randf_range(0.18, 0.5)
					var lump: Vector3 = at + out * (size + dice.randf_range(0.1, 0.5))
					build.box(lump + Vector3(-size, -0.05, -size * 0.8), lump + Vector3(size, size * 0.9, size * 0.7), &"mat_bridge_old_concrete", 1.0, false)
			_:
				if dice.randf() < 0.62:
					build.tuft(at + out * 0.1 + Vector3.DOWN * 0.02, atan2(-out.x, -out.z) + dice.randf_range(-0.5, 0.5), dice.randf_range(0.7, 1.2), dice.randf_range(0.4, 0.8), dice.randi())
				else:
					build.limb(at + Vector3.DOWN * 0.15, at - out * dice.randf_range(0.2, 0.6) + Vector3.DOWN * dice.randf_range(0.4, 1.3), 0.03, 0.008, &"mat_tree_bark")
