class_name DreamField
extends DreamScenery
## The labyrinth in the corn: rows higher than a head, straight paths every 12 m, carcasses, rusty machines. Where two paths
## cross nothing stands: there the marks of the way appear, scarecrows (DreamWayField).

const CORN: StringName = &"mat_l3_corn_row"
## Every third line of cells is a path.
const PATHS: int = 3
const FORK: Vector2 = Vector2(0.0, -15.0)
const ARMS: Array[Vector2] = [Vector2(-11.0, -24.0), Vector2(11.0, -21.5), Vector2(1.0, -31.5)]


func intro_area() -> Rect2:
	return Rect2(-12.0, -32.0, 24.0, 44.0)


func is_path(gx: int, gz: int) -> bool:
	return posmod(gx, PATHS) == 0 or posmod(gz, PATHS) == 0 or roll(gx, gz, 32) < 12


func is_long(at: Vector3) -> bool:
	var off: Vector3 = (at - crossing_near(at)).abs()
	return off.x < CELL / 2.0 or off.z < CELL / 2.0


## The middle of the crossing nearest to a place.
static func crossing_near(at: Vector3) -> Vector3:
	const EVERY: float = PATHS * CELL
	const MIDDLE: float = CELL / 2.0
	return Vector3(roundf((at.x - MIDDLE) / EVERY) * EVERY + MIDDLE, 0.0, roundf((at.z - MIDDLE) / EVERY) * EVERY + MIDDLE)


func build_piece(build: DreamBuilder, node: Node3D, piece: Vector2i, rng: RandomNumberGenerator) -> DreamGround:
	if is_swallowed or is_trap_piece(piece):
		return DreamTrapRing.build_piece(build, self, node, piece, rng)
	var ground: DreamGround = DreamGround.lay(build, self, piece, &"mat_field_soil", &"pit_mat_field_soil", 3.0)
	for row: int in 4:
		for column: int in 4:
			var gx: int = piece.x * 4 - 2 + column
			var gz: int = piece.y * 4 - 2 + row
			if in_intro(gx * CELL + 2.0, gz * CELL + 2.0, 0.5):
				continue
			var x: float = gx * CELL - node.position.x
			var z: float = gz * CELL - node.position.z
			if is_path(gx, gz):
				var is_crossing: bool = posmod(gx, PATHS) == 0 and posmod(gz, PATHS) == 0
				if not is_crossing and has_floor(node, Vector3(x + 2.0, 0.0, z + 2.0), 1.8):
					_thing(build, Vector3(x + 2.0, 0.0, z + 2.0), rng)
			else:
				_corn(build, node, x, z, rng)
	return ground


static func _thing(build: DreamBuilder, at: Vector3, rng: RandomNumberGenerator) -> void:
	var kind: float = rng.randf()
	if kind < 0.06:
		build.box(at + Vector3(-1.0, 0.0, -0.45), at + Vector3(1.0, 0.7, 0.45), &"mat_bloody_clothes", 1.0)
		build.patch(at, 2.6, 2.0, rng.randf() * TAU, &"mat_blood_decal")
	elif kind < 0.075:
		build.box(at + Vector3(-1.6, 0.0, -1.2), at + Vector3(1.6, 2.4, 1.2), &"mat_metal_rust", 1.5)
		build.box(at + Vector3(-1.9, 0.3, -1.5), at + Vector3(-1.6, 1.1, 1.5), &"mat_metal_rust", 1.0)
	elif kind < 0.11:
		build.box(at + Vector3(-0.6, 0.0, -0.45), at + Vector3(0.6, 0.9, 0.45), &"mat_hay", 1.0)


## None hangs over a hole.
func _corn(build: DreamBuilder, node: Node3D, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	const HIGH: float = 2.9
	for row: int in 4:
		var z: float = z0 + 0.5 + row
		var x: float = x0 + rng.randf_range(0.0, 0.5)
		while x < x0 + CELL - 0.3:
			var to: float = minf(x + rng.randf_range(1.6, 2.2), x0 + CELL)
			var lean: Vector3 = Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
			var foot: Vector3 = Vector3((x + to) * 0.5, -0.05, z + rng.randf_range(-0.2, 0.2))
			if has_floor(node, foot, 0.4):
				build.card(foot, rng.randf_range(-0.15, 0.15), to - x, HIGH * rng.randf_range(0.85, 1.15), CORN, lean)
			x = to
		x = x0 + rng.randf_range(0.3, 1.5)
		while x < x0 + CELL:
			var foot: Vector3 = Vector3(x, -0.05, z + rng.randf_range(-0.3, 0.3))
			if has_floor(node, foot, 0.4):
				build.card(foot, PI / 2.0 + rng.randf_range(-0.5, 0.5), 1.2, HIGH * rng.randf_range(0.8, 1.1), CORN, Vector3.ZERO, 0.6)
			x += rng.randf_range(1.3, 2.0)


## A path in the corn and a fork. They part there, each their own way, and step into the corn.
func build_intro(build: DreamBuilder, _node: Node3D, rng: RandomNumberGenerator) -> void:
	for gz: int in range(-8, 3):
		for gx: int in range(-3, 3):
			_corn_beside_path(build, gx * CELL, gz * CELL, rng)
	routes = [
		DreamRoute.create([Vector3(0.0, 0.0, 2.4), Vector3(0.0, 0.0, -15.6), Vector3(0.5, 0.0, -23.0), Vector3(4.6, 0.0, -25.5)], 0.5, WALK * 1.08).lost_in_corn(),
		DreamRoute.create([Vector3(-0.5, 0.0, 1.4), Vector3(-0.3, 0.0, -14.6), Vector3(-5.0, 0.0, -19.1), Vector3(-5.6, 0.0, -23.6)], 0.4, WALK).lost_in_corn(),
		DreamRoute.create([Vector3(0.5, 0.0, 0.8), Vector3(0.5, 0.0, -14.8), Vector3(5.6, 0.0, -18.3), Vector3(8.6, 0.0, -15.0)], 0.6, WALK).lost_in_corn(),
	]
	realize_at = Vector3(FORK.x, 0.0, FORK.y)
	realize_radius = 2.6


static func is_intro_path(x: float, z: float) -> bool:
	var at: Vector2 = Vector2(x, z)
	if _off(at, Vector2(0.6 * sin(z * 0.3), 11.0), FORK) < 1.35 or at.distance_to(FORK) < 2.4:
		return true
	for arm: Vector2 in ARMS:
		if _off(at, FORK, arm) < 1.05:
			return true
	return false


static func _off(at: Vector2, from: Vector2, to: Vector2) -> float:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))


static func _corn_beside_path(build: DreamBuilder, x0: float, z0: float, rng: RandomNumberGenerator) -> void:
	for row: int in 8:
		var z: float = z0 + 0.25 + row * 0.5
		var x: float = x0
		while x < x0 + CELL:
			var to: float = x + rng.randf_range(0.9, 1.3)
			var middle: float = (x + to) * 0.5
			if not is_intro_path(middle, z) and not is_intro_path(middle, z + 0.6) and not is_intro_path(middle, z - 0.6):
				var yaw: float = rng.randf_range(-0.3, 0.3) + (PI / 2.0 if row % 2 == 1 else 0.0)
				build.card(Vector3(middle, -0.05, z), yaw, to - x, 2.9 * rng.randf_range(0.9, 1.15), CORN, Vector3(rng.randf_range(-0.2, 0.2), 0.0, 0.0))
			x = to
