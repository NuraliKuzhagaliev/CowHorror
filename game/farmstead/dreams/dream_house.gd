class_name DreamHouse
extends DreamScenery
## The endless flat: rooms of 4 m, doors, windows into other rooms and into yards where the sky is seen, holes in the
## ceiling and in the floor.

const HEIGHT: float = 2.7
const HALF_WALL: float = 0.08
const PAPER: StringName = &"mat_fh_wallpaper"
const PLAIN: StringName = &"mat_fh_wall_int"
const CEILING: StringName = &"mat_fh_ceiling"
const PLANKS: StringName = &"mat_wood_planks"


func intro_area() -> Rect2:
	return Rect2(-12.0, -24.0, 24.0, 36.0)


func build_piece(build: DreamBuilder, node: Node3D, piece: Vector2i, rng: RandomNumberGenerator) -> DreamGround:
	var ground: DreamGround = DreamGround.lay(build, self, piece, &"mat_fh_floor", &"pit_mat_wood_planks", 2.0)
	for row: int in 4:
		for column: int in 4:
			_room(build, node, piece.x * 4 - 2 + column, piece.y * 4 - 2 + row, rng)
	return ground


func _is_intro_cell(gx: int, gz: int) -> bool:
	return in_intro(gx * CELL + 2.0, gz * CELL + 2.0, 1.0)


func is_yard(gx: int, gz: int) -> bool:
	return not _is_intro_cell(gx, gz) and roll(gx, gz, 3) < 13


func _room(build: DreamBuilder, node: Node3D, gx: int, gz: int, rng: RandomNumberGenerator) -> void:
	if _is_intro_cell(gx, gz):
		return
	var x: float = gx * CELL - node.position.x
	var z: float = gz * CELL - node.position.z
	var yard: bool = is_yard(gx, gz)
	# Whether the floor is whole from wall to wall.
	var is_floor_whole: bool = has_floor(node, Vector3(x + 2.0, 0.0, z + 2.0), 2.9)
	if yard and is_floor_whole:
		build.box(Vector3(x, 0.0, z), Vector3(x + CELL, 0.02, z + CELL), &"mat_ug_mudfloor", 2.0, false)
		if rng.randf() < 0.5:
			dead_tree(build, Vector3(x + 2.0, 0.0, z + 2.0), rng, 0.6)
		lamp(node, Vector3(x + 2.0, 2.4, z + 2.0), Color(0.45, 0.55, 0.85), 0.35, 6.0)
	elif yard:
		lamp(node, Vector3(x + 2.0, 2.4, z + 2.0), Color(0.45, 0.55, 0.85), 0.35, 6.0)
	elif is_floor_whole and roll(gx, gz, 41) < 14:
		_broken_ceiling(build, x, z, gx, gz, rng)
	else:
		build.box(Vector3(x, HEIGHT, z), Vector3(x + CELL, HEIGHT + 0.15, z + CELL), CEILING)
	for along_z: bool in [true, false]:
		var next_yard: bool = is_yard(gx - 1, gz) if along_z else is_yard(gx, gz - 1)
		if not (yard and next_yard):
			_side_wall(build, along_z, x, z, gx, gz, yard or next_yard)
	if not yard and is_floor_whole:
		_furnish(build, node, x, z, rng)


## The west (along z) or north wall of a room, with a door, a window or neither.
func _side_wall(build: DreamBuilder, along_z: bool, x: float, z: float, gx: int, gz: int, to_yard: bool) -> void:
	var dice: int = number(gx, gz, 11 if along_z else 12)
	var chance: int = dice % 100
	# Every third line of rooms is a passage, so there is always a way on; and one leads out of the corridor of the start.
	var door: bool = posmod(gz if along_z else gx, 3) == 1 or chance < 55 or (along_z and gz == -6)
	var from: float = 1.0 + (dice % 7) * 0.2
	var holes: Array[Vector4] = []
	if door:
		holes.append(Vector4(from, from + 1.0, 0.0, 2.1))
	elif chance < 75 or to_yard:
		holes.append(Vector4(from, from + 1.1, 0.9, 1.9))
	var start: float = z if along_z else x
	wall(build, along_z, x if along_z else z, start, start + CELL, HEIGHT, HALF_WALL, holes, PAPER if floori(dice / 7.0) % 4 != 0 else PLAIN)


## A hole in the ceiling with boards hanging from it: the sky is seen.
func _broken_ceiling(build: DreamBuilder, x: float, z: float, gx: int, gz: int, rng: RandomNumberGenerator) -> void:
	const HOLE: float = 1.9
	var u: float = x + 0.7 + (number(gx, gz, 42) % 8) * 0.1
	var v: float = z + 0.7 + (number(gx, gz, 43) % 8) * 0.1
	var top: float = HEIGHT + 0.15
	build.box(Vector3(x, HEIGHT, z), Vector3(x + CELL, top, v), CEILING)
	build.box(Vector3(x, HEIGHT, v + HOLE), Vector3(x + CELL, top, z + CELL), CEILING)
	build.box(Vector3(x, HEIGHT, v), Vector3(u, top, v + HOLE), CEILING)
	build.box(Vector3(u + HOLE, HEIGHT, v), Vector3(x + CELL, top, v + HOLE), CEILING)
	for k: int in 4:
		var a: float = u + 0.2 + k * 0.45
		build.box(Vector3(a, HEIGHT - rng.randf_range(0.0, 0.5), v - 0.1), Vector3(a + 0.12, HEIGHT + 0.04, v + rng.randf_range(0.2, 0.9)), PLANKS, 1.0, false)
		build.box(Vector3(a, 0.0, v + 0.3 + rng.randf()), Vector3(a + 0.3, rng.randf_range(0.06, 0.2), v + 1.4), CEILING, 1.0, false)


func _furnish(build: DreamBuilder, node: Node3D, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var kind: float = rng.randf()
	var middle: Vector3 = Vector3(x + 2.0, 0.0, z + 2.0)
	if kind < 0.18:
		build.box(Vector3(x + 0.4, 0.0, z + 0.4), Vector3(x + 1.4, 0.45, z + 2.4), PLANKS, 1.0)
		build.box(Vector3(x + 0.45, 0.45, z + 0.45), Vector3(x + 1.35, 0.6, z + 2.35), &"mat_bloody_clothes" if rng.randf() < 0.3 else CEILING, 1.0, false)
	elif kind < 0.34:
		build.box(Vector3(x + 0.25, 0.0, z + 2.6), Vector3(x + 0.85, 2.1, z + 3.8), PLANKS, 1.0)
	elif kind < 0.5:
		_table(build, middle)
		if rng.randf() < 0.5:
			build.box(middle + Vector3(0.9, 0.0, -0.2), middle + Vector3(1.3, 0.45, 0.2), PLANKS, 1.0)
	elif kind < 0.58:
		build.box(middle + Vector3(-0.4, 0.0, -0.3), middle + Vector3(0.3, 0.25, 0.35), &"mat_bloody_clothes", 1.0, false)
		build.patch(middle, 1.6, 1.6, rng.randf() * TAU, &"mat_blood_decal")
	elif kind < 0.64:
		# A cot like a cage.
		for k: int in 6:
			for back: float in [0.4, 1.16]:
				build.box(Vector3(x + 2.6 + k * 0.19, 0.0, z + back), Vector3(x + 2.64 + k * 0.19, 0.9, z + back + 0.04), &"mat_metal_rust", 1.0)
		build.box(Vector3(x + 2.6, 0.3, z + 0.4), Vector3(x + 3.6, 0.36, z + 1.2), PLANKS, 1.0)
	if rng.randf() < 0.07:
		_bulb(build, node, Vector3(middle.x, HEIGHT, middle.z), 0.8, 5.5)


static func _table(build: DreamBuilder, at: Vector3) -> void:
	build.box(at + Vector3(-0.6, 0.72, -0.4), at + Vector3(0.6, 0.78, 0.4), PLANKS, 1.0)
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.32, 0.32]:
			build.box(at + Vector3(x - 0.04, 0.0, z - 0.04), at + Vector3(x + 0.04, 0.72, z + 0.04), PLANKS, 1.0)


## A bare bulb on its wire.
func _bulb(build: DreamBuilder, node: Node3D, top: Vector3, energy: float, reach: float) -> void:
	lamp(node, top + Vector3.DOWN * 0.4, Color(1.0, 0.78, 0.5), energy, reach)
	build.box(top + Vector3(-0.05, -0.45, -0.05), top + Vector3(0.05, -0.33, 0.05), &"dream_bulb", 1.0, false)
	build.box(top + Vector3(-0.01, -0.33, -0.01), top + Vector3(0.01, 0.0, 0.01), &"mat_metal_rust", 1.0, false)


## A long corridor. One turns into the room on the left, one into the room on the right (both without another door), the
## third goes round the corner at the end.
func build_intro(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void:
	const OUTSIDE: StringName = &"mat_fh_plaster_ext"
	var right: Array[Vector4] = [Vector4(9.7, 10.65, 0.0, 2.1), Vector4(26.5, 27.8, 0.9, 1.95)]
	# The left wall begins 2.2 m later: the holes are measured from there.
	var left: Array[Vector4] = [Vector4(6.5, 7.8, 0.9, 1.95), Vector4(14.7, 15.65, 0.0, 2.1)]
	wall(build, true, 1.18, -23.1, 11.0, HEIGHT, 0.08, right, PAPER)
	wall(build, true, 1.27, -23.1, 11.0, HEIGHT, 0.01, right, OUTSIDE)
	wall(build, true, -1.18, -20.9, 11.0, HEIGHT, 0.08, left, PAPER)
	wall(build, true, -1.27, -20.9, 11.0, HEIGHT, 0.01, left, OUTSIDE)
	build.box(Vector3(-1.26, 0.0, 11.0), Vector3(1.26, HEIGHT, 11.15), PAPER)
	build.box(Vector3(-12.0, 0.0, -23.25), Vector3(1.26, HEIGHT, -23.1), PAPER)
	build.box(Vector3(-12.0, 0.0, -20.9), Vector3(-1.1, HEIGHT, -20.75), PAPER)
	build.box(Vector3(-1.3, HEIGHT, -20.8), Vector3(1.3, HEIGHT + 0.15, 11.2), CEILING)
	build.box(Vector3(-12.0, HEIGHT, -23.3), Vector3(1.3, HEIGHT + 0.15, -20.8), CEILING)
	_blind_room(build, -4.8, -1.26, -8.6, -3.0)
	_blind_room(build, 1.26, 4.8, -15.6, -10.2)
	build.box(Vector3(-4.6, 0.0, -8.4), Vector3(-3.6, 0.5, -6.4), PLANKS, 1.0)
	build.box(Vector3(2.9, 0.42, -13.1), Vector3(3.35, 0.47, -12.65), PLANKS, 1.0)
	build.box(Vector3(3.3, 0.0, -13.1), Vector3(3.35, 1.0, -12.65), PLANKS, 1.0)
	build.box(Vector3(2.9, 0.0, -13.1), Vector3(2.95, 0.42, -12.65), PLANKS, 1.0)
	# Boarded-up doors.
	for door: Vector2 in [Vector2(1.0, 9.0), Vector2(1.0, -1.8), Vector2(-1.0, -10.4), Vector2(1.0, -18.6), Vector2(-1.0, 6.6)]:
		build.box(Vector3(door.x * 1.05, 0.0, door.y), Vector3(door.x * 1.11, 2.1, door.y + 0.9), PLANKS, 1.0, false)
	# The yards behind the windows.
	for yard: Rect2 in [Rect2(1.4, -10.0, 10.6, 22.0), Rect2(-12.0, -2.9, 10.6, 14.9), Rect2(-12.0, -20.7, 7.1, 17.8)]:
		build.box(Vector3(yard.position.x, 0.0, yard.position.y), Vector3(yard.end.x, 0.03, yard.end.y), &"mat_ug_mudfloor", 2.0, false)
	dead_tree(build, Vector3(6.0, 0.0, 5.5), rng, 0.8)
	dead_tree(build, Vector3(-7.5, 0.0, -12.0), rng, 0.8)
	lamp(node, Vector3(5.0, 3.2, 4.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	lamp(node, Vector3(-5.5, 3.2, -13.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	for z: float in [5.5, -4.0, -17.0]:
		_bulb(build, node, Vector3(0.0, HEIGHT, z), 0.55 if z > -10.0 else 0.35, 6.5)
	routes = [
		DreamRoute.create([Vector3(0.0, 0.0, 2.6), Vector3(0.0, 0.0, -22.0), Vector3(-4.0, 0.0, -22.0), Vector3(-10.5, 0.0, -22.0)], 0.4, WALK * 1.12),
		DreamRoute.create([Vector3(-0.35, 0.0, 0.6), Vector3(-0.3, 0.0, -5.6), Vector3(-2.2, 0.0, -5.75), Vector3(-3.6, 0.0, -3.8)], 0.3, WALK),
		DreamRoute.create([Vector3(0.4, 0.0, 1.6), Vector3(0.3, 0.0, -12.9), Vector3(2.0, 0.0, -13.0), Vector3(3.8, 0.0, -11.0)], 0.5, WALK),
	]
	realize_at = Vector3(0.0, 0.0, -20.7)
	realize_radius = 3.0


static func _blind_room(build: DreamBuilder, x0: float, x1: float, z0: float, z1: float) -> void:
	var out: float = x0 if x0 < -2.0 else x1
	build.box(Vector3(out - 0.08, 0.0, z0), Vector3(out + 0.08, HEIGHT, z1), PLAIN)
	build.box(Vector3(x0, 0.0, z0 - 0.08), Vector3(x1, HEIGHT, z0 + 0.08), PLAIN)
	build.box(Vector3(x0, 0.0, z1 - 0.08), Vector3(x1, HEIGHT, z1 + 0.08), PLAIN)
	build.box(Vector3(x0, HEIGHT, z0), Vector3(x1, HEIGHT + 0.15, z1), CEILING)
