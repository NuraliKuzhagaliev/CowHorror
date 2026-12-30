class_name DreamTree
extends DreamScenery
## Fields with lonely dry trees (the same tree again and again), fences, bales, ruins, pits. Late dusk.

const PLANKS: StringName = &"mat_wood_planks"
const BARK: StringName = &"mat_tree_bark"
const TREE_AT: Vector3 = Vector3(0.0, 0.0, -26.0)

## Where that tree stands, by its piece: somebody can hang in it (DreamFrightHanging).
var trees: Dictionary[Vector2i, Vector3] = {}


func intro_area() -> Rect2:
	return Rect2(-12.0, -36.0, 24.0, 48.0)


func plan_piece(piece: DreamPiece) -> void:
	if is_swallowed or is_trap_piece(piece.place):
		DreamTrapCorn.plan_piece(piece, self)
		return
	DreamGround.plan(piece, self, &"mat_ground_grass_dry", &"pit_mat_field_soil", 3.0)
	for part: int in 4:
		piece.then(_grass.bind(piece, 10))
	if in_intro(piece.node.position.x, piece.node.position.z, 4.0):
		return
	piece.then(func() -> void:
		var trunk: Vector3 = Vector3(piece.rng.randf_range(-3.0, 3.0), 0.0, piece.rng.randf_range(-3.0, 3.0))
		if posmod(piece.place.x * 3 + piece.place.y * 5, 4) == 0 and has_floor(piece.node, trunk):
			trees[piece.place] = piece.node.position + trunk
			_that_tree(piece.build, trunk, piece.rng))
	piece.then(_things.bind(piece))


func _grass(piece: DreamPiece, tufts: int) -> void:
	var rng: RandomNumberGenerator = piece.rng
	for k: int in tufts:
		var at: Vector3 = Vector3(rng.randf_range(-7.5, 7.5), -0.03, rng.randf_range(-7.5, 7.5))
		if not in_intro(piece.node.position.x + at.x, piece.node.position.z + at.z, 0.5) and has_floor(piece.node, at, 0.4):
			piece.build.tuft(at, rng.randf() * PI, rng.randf_range(0.8, 1.5), rng.randf_range(0.4, 0.9), rng.randi())


func _things(piece: DreamPiece) -> void:
	var rng: RandomNumberGenerator = piece.rng
	_thing(piece.build, piece.node, rng)
	for k: int in 3:
		var at: Vector3 = Vector3(rng.randf_range(-7.0, 7.0), -0.03, rng.randf_range(-7.0, 7.0))
		if has_floor(piece.node, at, 0.4):
			piece.build.tuft(at, rng.randf() * PI, rng.randf_range(1.0, 1.6), rng.randf_range(1.1, 1.5), rng.randi())


## The same tree, branch for branch, wherever it stands.
func _that_tree(build: DreamBuilder, at: Vector3, rng: RandomNumberGenerator) -> void:
	var same: RandomNumberGenerator = RandomNumberGenerator.new()
	same.seed = seed_value
	dead_tree(build, at, same, 1.3)
	if rng.randf() < 0.5:
		build.box(at + Vector3(1.6, 1.0, -0.25), at + Vector3(2.4, 1.06, 0.25), PLANKS, 1.0, false)
		for x: float in [1.62, 2.36]:
			build.box(at + Vector3(x, 1.06, -0.01), at + Vector3(x + 0.02, 3.9, 0.01), &"mat_hay", 1.0, false)


func _thing(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var kind: float = rng.randf()
	var at: Vector3 = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
	if not has_floor(node, at, 3.0):
		return
	if kind < 0.35:
		_fence(build, at, rng.randf() < 0.5)
	elif kind < 0.5:
		build.box(at + Vector3(-0.7, 0.0, -0.5), at + Vector3(0.7, 1.0, 0.5), &"mat_hay", 1.0)
	elif kind < 0.78:
		# What is left of a brick shed.
		var length: float = rng.randf_range(3.0, 6.0)
		var height: float = rng.randf_range(1.2, 3.2)
		var along_z: bool = rng.randf() < 0.5
		var holes: Array[Vector4] = []
		if height > 2.2:
			holes.append(Vector4(length * 0.4, length * 0.4 + 0.9, 0.9, 1.9))
		var middle: float = at.z if along_z else at.x
		wall(build, along_z, at.x if along_z else at.z, middle - length * 0.5, middle + length * 0.5, height, 0.18, holes, &"mat_brick_red")


static func _fence(build: DreamBuilder, at: Vector3, along_z: bool) -> void:
	var way: Vector3 = Vector3.BACK if along_z else Vector3.RIGHT
	for k: int in 5:
		var post: Vector3 = at + way * (k * 1.5 - 3.0)
		build.box(post + Vector3(-0.06, 0.0, -0.06), post + Vector3(0.06, 1.3, 0.06), PLANKS, 1.0)
	var thick: Vector3 = Vector3(0.03, 0.0, 0.03)
	build.box(at - way * 3.1 + Vector3.UP * 0.9 - thick, at + way * 3.1 + Vector3.UP + thick, PLANKS, 1.0, false)


## An open field, an old fence that leads to a huge dry tree. The cameras come later (DreamMark). All of them go behind the trunk, and nobody is behind it.
func build_intro(build: DreamBuilder, _node: Node3D, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		for k: int in 13:
			if posmod(k * 5 + int(side), 7) == 0:
				continue
			var z: float = 10.0 - k * 2.4
			var x: float = side * (3.2 + 0.4 * sin(k * 1.3 + side))
			build.box(Vector3(x - 0.06, 0.0, z - 0.06), Vector3(x + 0.06, 1.25, z + 0.06), PLANKS, 1.0)
			if posmod(k + int(side), 4) != 0:
				build.box(Vector3(x - 0.03, 0.85, z - 2.4), Vector3(x + 0.03, 0.97, z), PLANKS, 1.0, false)
	huge_tree(build, rng)
	for k: int in 26:
		var at: Vector3 = Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(1.8, 11.0), -0.03, rng.randf_range(-34.0, 11.0))
		build.tuft(at, rng.randf() * PI, rng.randf_range(0.8, 1.5), rng.randf_range(0.5, 1.0), rng.randi())
	routes = [
		DreamRoute.create([Vector3(0.0, 0.0, 2.6), Vector3(0.0, 0.0, -14.0), Vector3(-2.0, 0.0, -24.8)], 0.9, WALK * 1.15).hidden_behind(TREE_AT, 1.75),
		DreamRoute.create([Vector3(-0.6, 0.0, 0.8), Vector3(-0.5, 0.0, -14.0), Vector3(-2.0, 0.0, -25.0)], 0.3, WALK * 1.1).hidden_behind(TREE_AT, 1.75),
		DreamRoute.create([Vector3(0.6, 0.0, 1.6), Vector3(0.5, 0.0, -14.0), Vector3(2.0, 0.0, -25.0)], 0.5, WALK * 1.05).hidden_behind(TREE_AT, 1.75),
	]
	realize_at = TREE_AT
	realize_radius = 3.6


## Its trunk is wider than a man.
static func huge_tree(build: DreamBuilder, rng: RandomNumberGenerator) -> void:
	var stem: Array[Vector3] = [Vector3(0.0, -0.3, 0.0), Vector3(0.05, 1.6, 0.0), Vector3(-0.08, 3.6, 0.06), Vector3(0.06, 6.0, 0.0), Vector3(0.1, 8.4, 0.05)]
	var thick: Array[float] = [1.45, 1.15, 0.95, 0.68, 0.36]
	var middles: Array[Vector3] = []
	for ring: Vector3 in stem:
		middles.append(TREE_AT + ring)
	build.trunk(middles, thick, BARK)
	build.wall_off(TREE_AT + Vector3.UP * 2.5, Vector3(1.7, 5.4, 1.7))
	for k: int in 6:
		var angle: float = k * TAU / 6.0 + 0.4
		var way: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		build.limb(TREE_AT + way * 0.7 + Vector3.UP * 0.55, TREE_AT + way * 2.1 + Vector3.DOWN * 0.04, 0.32, 0.08, BARK)
	for k: int in 9:
		var angle: float = k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var from: Vector3 = TREE_AT + Vector3.UP * rng.randf_range(4.0, 7.6)
		var way: Vector3 = Vector3(cos(angle), rng.randf_range(0.25, 0.8), sin(angle)).normalized()
		build.branch(from, way, rng.randf_range(4.0, 6.5), 0.26, BARK, rng, 2)
	build.branch(TREE_AT + Vector3(0.1, 8.2, 0.0), Vector3.UP, 4.0, 0.34, BARK, rng, 2)
