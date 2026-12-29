class_name DreamHouse
extends DreamScenery
## The endless flat: long corridors along x, one for each row of pieces, with shut doors on both sides (DreamDoor). Behind a
## door is a room, behind that one the room of the next corridor; some have a hole in the ceiling or in the floor, and some
## are no room but a yard under the sky.

const HEIGHT: float = 2.7
const HALF_WALL: float = 0.08
## Half the width of a corridor, and as far as the outer side of its walls.
const CORRIDOR: float = 1.15
const EDGE: float = CORRIDOR + 2.0 * HALF_WALL
## Rooms so wide along the corridor, a door in each.
const ROOM: float = 8.0
const PAPER: StringName = &"mat_fh_wallpaper"
const PLAIN: StringName = &"mat_fh_wall_int"
const OUTSIDE: StringName = &"mat_fh_plaster_ext"
const CEILING: StringName = &"mat_fh_ceiling"
const PLANKS: StringName = &"mat_wood_planks"
## The picture of a wall goes once from the skirting to the ceiling.
const PAPER_TILE: float = 2.7
const WARM: Color = Color(1.0, 0.78, 0.5)
const COLD: Color = Color(0.86, 1.0, 0.88)
const NIGHT: Color = Color(0.45, 0.55, 0.85)

## The doors that stand now, by (room, row, side of the corridor), and what each of them is (DreamDoor.Kind) while it is
## more than a locked one: that stays when its piece is taken away and made again.
var doors: Dictionary[Vector3i, DreamDoor] = {}
var kinds: Dictionary[Vector3i, DreamDoor.Kind] = {}


func intro_area() -> Rect2:
	return Rect2(-16.0, -24.0, 32.0, 38.8)


# ---- where things are ------------------------------------------------------------------------------------------

## The room `gx` of the corridor `row`, on the side +1 (towards +Z) or -1.
static func room_area(gx: int, row: int, side: int) -> Rect2:
	return Rect2(gx * ROOM - 8.0, row * PIECE + (EDGE if side > 0 else -8.0), ROOM, 8.0 - EDGE)


## There is a room: the start of the dream does not stand there.
func is_room(gx: int, row: int, side: int) -> bool:
	return not room_area(gx, row, side).grow(-0.3).intersects(intro_area())


func is_corridor(gx: int, row: int) -> bool:
	return not Rect2(gx * ROOM - 8.0, row * PIECE - CORRIDOR, ROOM, CORRIDOR * 2.0).grow(-0.1).intersects(intro_area())


## A yard under the open sky instead of a room.
func is_yard(gx: int, row: int, side: int) -> bool:
	return roll(gx, row * 2 + int(side > 0), 3) < 16


func door_x(gx: int, row: int, side: int) -> float:
	return gx * ROOM - 4.0 + (roll(gx, row * 2 + int(side > 0), 51) / 100.0 - 0.5) * 3.2


## The doorway in the back wall of a room, into the room of the next corridor.
func back_x(gx: int, row: int, side: int) -> float:
	var north: int = row if side > 0 else row - 1
	return gx * ROOM - 8.0 + 1.55 + (number(gx, north, 14) % 50) * 0.1


static func row_of(z: float) -> int:
	return roundi(z / PIECE)


## Whether these feet are in a corridor (the first one begins in the hall of the start).
func is_in_corridor(at: Vector3) -> bool:
	var row: int = row_of(at.z)
	if absf(at.z - row * PIECE) > CORRIDOR + 0.05:
		return false
	return is_corridor(floori(at.x / ROOM) + 1, row) or (row == -1 and at.x < -12.0 and at.x > -16.5)


func is_long(at: Vector3) -> bool:
	return is_in_corridor(at) or (absf(at.x) < CORRIDOR and at.z > -23.0 and at.z < 11.0)


# ---- the pieces ------------------------------------------------------------------------------------------------

func build_piece(build: DreamBuilder, node: Node3D, piece: Vector2i, rng: RandomNumberGenerator) -> DreamGround:
	var ground: DreamGround = DreamGround.lay(build, self, piece, &"mat_fh_floor", &"pit_mat_wood_planks", 2.0)
	for half: int in 2:
		var gx: int = piece.x * 2 + half
		if is_corridor(gx, piece.y):
			_corridor(build, node, gx, piece.y)
		for side: int in [-1, 1]:
			if is_room(gx, piece.y, side):
				_room(build, node, gx, piece.y, side, rng)
	return ground


func _corridor(build: DreamBuilder, node: Node3D, gx: int, row: int) -> void:
	var from: float = gx * ROOM - 8.0 - node.position.x
	var to: float = from + ROOM
	var paper: StringName = PAPER if number(0, row, 12) % 4 != 0 else PLAIN
	build.box(Vector3(from, HEIGHT, -EDGE), Vector3(to, HEIGHT + 0.15, EDGE), CEILING)
	for side: int in [-1, 1]:
		var holes: Array[Vector4] = []
		if is_room(gx, row, side):
			var middle: float = door_x(gx, row, side) - node.position.x
			holes.append(Vector4(middle - from - 0.5, middle - from + 0.5, 0.0, 2.1))
			_frame(build, Vector3(middle, 0.0, side * CORRIDOR), side)
			_door(node, Vector3i(gx, row, side), Vector3(middle, 0.0, side * (CORRIDOR + HALF_WALL)))
		wall(build, false, side * (CORRIDOR + HALF_WALL), from, to, HEIGHT, HALF_WALL, holes, paper, PAPER_TILE)
	# Against the start of the dream it is walled up, but for the one that begins there.
	if not is_corridor(gx - 1, row):
		wall(build, true, from + HALF_WALL, -CORRIDOR, CORRIDOR, HEIGHT, HALF_WALL, [], paper, PAPER_TILE)
	if not is_corridor(gx + 1, row) and not (row == -1 and gx == -2):
		wall(build, true, to - HALF_WALL, -CORRIDOR, CORRIDOR, HEIGHT, HALF_WALL, [], paper, PAPER_TILE)
	_corridor_lamp(build, node, Vector3(from + 3.0 + (number(gx, row, 24) % 20) * 0.1, HEIGHT, 0.0), gx, row)
	_corridor_thing(build, from + 0.6 + (number(gx, row, 26) % 10) * 0.1, gx, row)


## All the lamps of one corridor are of one kind: tubes as in a hospital, or bulbs.
func _corridor_lamp(build: DreamBuilder, node: Node3D, top: Vector3, gx: int, row: int) -> void:
	var is_tubes: bool = number(0, row, 27) % 5 < 3
	var burns: bool = roll(gx, row, 23) < 62
	if is_tubes:
		var broken: int = number(gx, row, 28) % 6
		build.tubes(top, Vector3.RIGHT, 1.2, 2 if not burns else int(broken == 2 or broken >= 4), broken >= 4)
	elif burns:
		build.bulb(top, 0.26, number(gx, row, 28) % 3 > 0)
	if burns:
		lamp(node, top + Vector3.DOWN * 0.42, COLD if is_tubes else WARM, 0.55, 6.5)


func _corridor_thing(build: DreamBuilder, x: float, gx: int, row: int) -> void:
	var chance: int = roll(gx, row, 25)
	var side: float = 1.0 if chance % 2 == 0 else -1.0
	if chance < 16:
		_chair(build, Vector3(x + 0.21, 0.0, side * 0.87), Vector3(0.0, 0.0, side))
	elif chance < 26:
		build.box(Vector3(x, 0.0, side * 0.72), Vector3(x + 0.95, 0.85, side * CORRIDOR), PLANKS, 1.0)
	elif chance < 34:
		build.box(Vector3(x, 0.0, side * 0.6), Vector3(x + 0.6, 0.18, side), &"mat_bloody_clothes", 1.0, false)


static func _frame(build: DreamBuilder, at: Vector3, side: int) -> void:
	for post: float in [-1.0, 1.0]:
		build.box(at + Vector3(post * 0.5, 0.0, -side * 0.03), at + Vector3(post * 0.62, 2.22, side * 0.02), PLANKS, 1.0, false)
	build.box(at + Vector3(-0.62, 2.1, -side * 0.035), at + Vector3(0.62, 2.24, side * 0.02), PLANKS, 1.0, false)


func _door(node: Node3D, key: Vector3i, at: Vector3) -> void:
	var door: DreamDoor = DreamDoor.create(self, key)
	door.position = at
	# Its face to the corridor (-Z), it opens into the room.
	door.rotation.y = 0.0 if key.z > 0 else PI
	node.add_child(door)
	doors[key] = door
	door.set_kind(kinds.get(key, DreamDoor.Kind.LOCKED))


## What a door is from now on.
func set_kind(key: Vector3i, kind: DreamDoor.Kind) -> void:
	if kind == DreamDoor.Kind.LOCKED:
		kinds.erase(key)
	else:
		kinds[key] = kind
	if doors.has(key) and is_instance_valid(doors[key]):
		doors[key].set_kind(kind)


## The doors that stand now.
func standing() -> Dictionary[Vector3i, DreamDoor]:
	for key: Vector3i in doors.keys():
		if not is_instance_valid(doors[key]) or doors[key].is_queued_for_deletion():
			doors.erase(key)
	return doors


func _room(build: DreamBuilder, node: Node3D, gx: int, row: int, side: int, rng: RandomNumberGenerator) -> void:
	var area: Rect2 = room_area(gx, row, side)
	area.position -= Vector2(node.position.x, node.position.z)
	var yard: bool = is_yard(gx, row, side)
	var paper: StringName = OUTSIDE if yard else (PLAIN if number(gx, row * 2 + side, 13) % 3 == 0 else PAPER)
	_room_walls(build, node, area, gx, row, side, paper, yard)
	var middle: Vector3 = Vector3(area.get_center().x, 0.0, area.get_center().y)
	if yard:
		lamp(node, middle + Vector3.UP * 2.6, NIGHT, 0.35, 7.0)
		if has_floor(node, middle, 3.4):
			build.box(Vector3(area.position.x, 0.0, area.position.y), Vector3(area.end.x, 0.02, area.end.y), &"mat_ug_mudfloor", 2.0, false)
			dead_tree(build, middle, rng, 0.6)
		return
	if roll(gx, row * 2 + side, 41) < 14:
		_broken_ceiling(build, area, rng)
	else:
		build.box(Vector3(area.position.x, HEIGHT, area.position.y), Vector3(area.end.x, HEIGHT + 0.15, area.end.y), CEILING)
	_furnish(build, node, area, gx, row, side, rng)
	if rng.randf() < 0.3:
		lamp(node, middle + Vector3.UP * (HEIGHT - 0.42), WARM, 0.6, 5.5)
		build.bulb(middle + Vector3.UP * HEIGHT, 0.26, rng.randf() < 0.5)


## The back wall, which two rooms share, with a doorway without a door; the side walls with one, a window, or neither.
func _room_walls(build: DreamBuilder, node: Node3D, area: Rect2, gx: int, row: int, side: int, paper: StringName, yard: bool) -> void:
	var goes_on: bool = is_room(gx, row + side, -side)
	if side > 0 or not goes_on:
		var back: Array[Vector4] = []
		if goes_on:
			var middle: float = back_x(gx, row, side) - node.position.x - area.position.x
			back.append(Vector4(middle - 0.55, middle + 0.55, 0.0, 2.1))
		wall(build, false, 8.0 - HALF_WALL if side > 0 else -8.0 + HALF_WALL, area.position.x, area.end.x, HEIGHT, HALF_WALL, back, paper, PAPER_TILE)
	var openings: Array[Vector4] = []
	if is_room(gx - 1, row, side):
		var chance: int = roll(gx, row * 2 + int(side > 0), 15)
		if chance < 38:
			openings.append(Vector4(2.4, 3.5, 0.0, 2.1))
		elif chance < 62 or yard:
			openings.append(Vector4(2.2, 3.6, 0.9, 1.95))
	wall(build, true, area.position.x + HALF_WALL, area.position.y, area.end.y, HEIGHT, HALF_WALL, openings, paper, PAPER_TILE)
	if not is_room(gx + 1, row, side):
		wall(build, true, area.end.x - HALF_WALL, area.position.y, area.end.y, HEIGHT, HALF_WALL, [], paper, PAPER_TILE)


## A hole in the ceiling with boards hanging from it: the sky is seen.
func _broken_ceiling(build: DreamBuilder, area: Rect2, rng: RandomNumberGenerator) -> void:
	const HOLE: Vector2 = Vector2(2.2, 2.0)
	var top: float = HEIGHT + 0.15
	var from: Vector2 = area.get_center() - HOLE / 2.0 + Vector2(rng.randf_range(-1.5, 1.0), 0.0)
	var to: Vector2 = from + HOLE
	build.box(Vector3(area.position.x, HEIGHT, area.position.y), Vector3(area.end.x, top, from.y), CEILING)
	build.box(Vector3(area.position.x, HEIGHT, to.y), Vector3(area.end.x, top, area.end.y), CEILING)
	build.box(Vector3(area.position.x, HEIGHT, from.y), Vector3(from.x, top, to.y), CEILING)
	build.box(Vector3(to.x, HEIGHT, from.y), Vector3(area.end.x, top, to.y), CEILING)
	for board: int in 5:
		var x: float = from.x + 0.1 + board * 0.42
		build.box(Vector3(x, HEIGHT - rng.randf_range(0.0, 0.6), from.y - 0.1), Vector3(x + 0.12, HEIGHT + 0.04, from.y + rng.randf_range(0.3, 1.1)), PLANKS, 1.0, false)


## Two or three things, none between the door and the doorway in the back wall.
func _furnish(build: DreamBuilder, node: Node3D, area: Rect2, gx: int, row: int, side: int, rng: RandomNumberGenerator) -> void:
	const CLEAR: float = 1.35
	var out: float = area.position.y if side > 0 else area.end.y
	var back: float = area.end.y if side > 0 else area.position.y
	var from: Vector2 = Vector2(door_x(gx, row, side) - node.position.x, out)
	var to: Vector2 = Vector2(back_x(gx, row, side) - node.position.x, back)
	for count: int in rng.randi_range(2, 3):
		var at: Vector2 = Vector2(rng.randf_range(area.position.x + 1.2, area.end.x - 1.2), rng.randf_range(area.position.y + 1.3, area.end.y - 1.3))
		var place: Vector3 = Vector3(at.x, 0.0, at.y)
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) > CLEAR and has_floor(node, place, 1.1):
			_thing(build, place, rng)


func _thing(build: DreamBuilder, at: Vector3, rng: RandomNumberGenerator) -> void:
	var kind: float = rng.randf()
	if kind < 0.24:
		build.box(at + Vector3(-0.5, 0.0, -1.0), at + Vector3(0.5, 0.42, 1.0), PLANKS, 1.0)
		build.box(at + Vector3(-0.46, 0.42, -0.96), at + Vector3(0.46, 0.58, 0.96), &"mat_bloody_clothes", 1.0, false)
	elif kind < 0.42:
		build.box(at + Vector3(-0.5, 0.0, -0.3), at + Vector3(0.5, 2.1, 0.3), PLANKS, 1.0)
	elif kind < 0.62:
		_table(build, at)
	elif kind < 0.74:
		# Clothes in a heap; later blood comes through under them.
		build.box(at + Vector3(-0.4, 0.0, -0.3), at + Vector3(0.3, 0.25, 0.35), &"mat_bloody_clothes", 1.0, false)
		build.patch(at, 1.8, 1.8, rng.randf() * TAU, &"mat_blood_decal")
	elif kind < 0.86:
		# A cot like a cage.
		for bar: int in 6:
			for back: float in [-0.35, 0.31]:
				build.box(at + Vector3(-0.5 + bar * 0.2, 0.0, back), at + Vector3(-0.46 + bar * 0.2, 0.9, back + 0.04), &"mat_metal_rust", 1.0, false)
		build.box(at + Vector3(-0.5, 0.3, -0.35), at + Vector3(0.54, 0.38, 0.35), PLANKS, 1.0, false)
		build.wall_off(at + Vector3.UP * 0.45, Vector3(1.04, 0.9, 0.7))
	else:
		_chair(build, at, Vector3.BACK)


static func _table(build: DreamBuilder, at: Vector3) -> void:
	build.box(at + Vector3(-0.6, 0.72, -0.4), at + Vector3(0.6, 0.78, 0.4), PLANKS, 1.0)
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.32, 0.32]:
			build.box(at + Vector3(x - 0.04, 0.0, z - 0.04), at + Vector3(x + 0.04, 0.72, z + 0.04), PLANKS, 1.0)


## A chair with its back towards `back` (+Z or -Z).
static func _chair(build: DreamBuilder, at: Vector3, back: Vector3) -> void:
	build.box(at + Vector3(-0.21, 0.42, -0.21), at + Vector3(0.21, 0.47, 0.21), PLANKS, 1.0)
	build.box(at + Vector3(-0.21, 0.47, back.z * 0.17), at + Vector3(0.21, 0.98, back.z * 0.21), PLANKS, 1.0, false)
	for x: float in [-0.19, 0.15]:
		for z: float in [-0.19, 0.15]:
			build.box(at + Vector3(x, 0.0, z), at + Vector3(x + 0.04, 0.42, z + 0.04), PLANKS, 1.0, false)


# ---- the start -------------------------------------------------------------------------------------------------

## A long corridor. One turns into the room on the left, one into the room on the right (both without another door), the
## third goes round the corner at the end. There is a hall, and out of it the first of the endless corridors.
func build_intro(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var right: Array[Vector4] = [Vector4(9.7, 10.65, 0.0, 2.1), Vector4(26.5, 27.8, 0.9, 1.95)]
	# The left wall begins 2.2 m later: the holes are measured from there.
	var left: Array[Vector4] = [Vector4(6.5, 7.8, 0.9, 1.95), Vector4(14.7, 15.65, 0.0, 2.1)]
	wall(build, true, 1.18, -23.1, 11.0, HEIGHT, 0.08, right, PAPER, PAPER_TILE)
	wall(build, true, 1.27, -23.1, 11.0, HEIGHT, 0.01, right, OUTSIDE)
	wall(build, true, -1.18, -20.9, 11.0, HEIGHT, 0.08, left, PAPER, PAPER_TILE)
	wall(build, true, -1.27, -20.9, 11.0, HEIGHT, 0.01, left, OUTSIDE)
	build.box(Vector3(-1.26, 0.0, 11.0), Vector3(1.26, HEIGHT, 11.15), PAPER, PAPER_TILE)
	build.box(Vector3(-12.0, 0.0, -23.25), Vector3(1.26, HEIGHT, -23.1), PAPER, PAPER_TILE)
	build.box(Vector3(-12.0, 0.0, -20.9), Vector3(-1.1, HEIGHT, -20.75), PAPER, PAPER_TILE)
	build.box(Vector3(-1.3, HEIGHT, -20.8), Vector3(1.3, HEIGHT + 0.15, 11.2), CEILING)
	build.box(Vector3(-12.0, HEIGHT, -23.3), Vector3(1.3, HEIGHT + 0.15, -20.8), CEILING)
	_blind_room(build, -4.8, -1.26, -8.6, -3.0)
	_blind_room(build, 1.26, 4.8, -15.6, -10.2)
	build.box(Vector3(-4.6, 0.0, -8.4), Vector3(-3.6, 0.5, -6.4), PLANKS, 1.0)
	_chair(build, Vector3(3.1, 0.0, -12.9), Vector3.BACK)
	# Doors that are no doors.
	for door: Vector2 in [Vector2(1.0, 9.0), Vector2(1.0, -1.8), Vector2(-1.0, -10.4), Vector2(1.0, -18.6), Vector2(-1.0, 6.6)]:
		build.box(Vector3(door.x * 1.05, 0.0, door.y), Vector3(door.x * 1.11, 2.1, door.y + 0.9), PLANKS, 1.0, false)
		var x: float = door.x * 1.045
		build.face(&"dream_door", Vector3(x, 0.02, door.y + 0.03), Vector3(x, 0.02, door.y + 0.87), Vector3(x, 2.06, door.y + 0.87), Vector3(x, 2.06, door.y + 0.03),
			Vector3.LEFT * door.x, PackedVector2Array([Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, Vector2.ZERO]))
	_hall(build, node)
	# The yards behind the windows.
	for yard: Rect2 in [Rect2(1.4, -24.0, 14.6, 38.7), Rect2(-16.0, -2.9, 14.6, 17.6), Rect2(-16.0, -14.6, 14.6, 11.7), Rect2(-11.8, -20.7, 10.4, 6.1)]:
		build.box(Vector3(yard.position.x, 0.0, yard.position.y), Vector3(yard.end.x, 0.03, yard.end.y), &"mat_ug_mudfloor", 2.0, false)
	dead_tree(build, Vector3(6.0, 0.0, 5.5), rng, 0.8)
	dead_tree(build, Vector3(-7.5, 0.0, -12.0), rng, 0.8)
	lamp(node, Vector3(5.0, 3.2, 4.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	lamp(node, Vector3(-5.5, 3.2, -13.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	for z: float in [5.5, -4.0, -17.0]:
		build.bulb(Vector3(0.0, HEIGHT, z))
		lamp(node, Vector3(0.0, HEIGHT - 0.42, z), WARM, 0.55 if z > -10.0 else 0.35, 6.5)
	routes = [
		DreamRoute.create([Vector3(0.0, 0.0, 2.6), Vector3(0.0, 0.0, -22.0), Vector3(-4.0, 0.0, -22.0), Vector3(-10.5, 0.0, -22.0)], 0.4, WALK * 1.12),
		DreamRoute.create([Vector3(-0.35, 0.0, 0.6), Vector3(-0.3, 0.0, -5.6), Vector3(-2.2, 0.0, -5.75), Vector3(-3.6, 0.0, -3.8)], 0.3, WALK),
		DreamRoute.create([Vector3(0.4, 0.0, 1.6), Vector3(0.3, 0.0, -12.9), Vector3(2.0, 0.0, -13.0), Vector3(3.8, 0.0, -11.0)], 0.5, WALK),
	]
	realize_at = Vector3(0.0, 0.0, -20.7)
	realize_radius = 3.0


## Round the corner: from the end of the way, x -12 to -16, to the corridor of the row -1.
func _hall(build: DreamBuilder, node: Node3D) -> void:
	build.box(Vector3(-16.0, HEIGHT, -24.0), Vector3(-12.0, HEIGHT + 0.15, -14.7), CEILING)
	wall(build, true, -11.92, -24.0, -23.1, HEIGHT, HALF_WALL, [], PAPER, PAPER_TILE)
	wall(build, true, -11.92, -20.9, -14.69, HEIGHT, HALF_WALL, [], PAPER, PAPER_TILE)
	wall(build, true, -15.92, -24.0, -17.15, HEIGHT, HALF_WALL, [], PAPER, PAPER_TILE)
	wall(build, false, -23.92, -16.0, -12.0, HEIGHT, HALF_WALL, [], PAPER, PAPER_TILE)
	wall(build, false, -17.23, -16.0, -12.0, HEIGHT, HALF_WALL, [Vector4(1.4, 2.5, 0.0, 2.1)], PAPER, PAPER_TILE)
	wall(build, false, -14.77, -16.0, -12.0, HEIGHT, HALF_WALL, [], PAPER, PAPER_TILE)
	build.box(Vector3(-15.5, 0.0, -23.8), Vector3(-14.5, 0.85, -23.35), PLANKS, 1.0)
	build.bulb(Vector3(-14.0, HEIGHT, -20.5), 0.26, false)
	lamp(node, Vector3(-14.0, HEIGHT - 0.42, -20.5), WARM, 0.45, 6.0)


static func _blind_room(build: DreamBuilder, x0: float, x1: float, z0: float, z1: float) -> void:
	var out: float = x0 if x0 < -2.0 else x1
	build.box(Vector3(out - 0.08, 0.0, z0), Vector3(out + 0.08, HEIGHT, z1), PLAIN, PAPER_TILE)
	build.box(Vector3(x0, 0.0, z0 - 0.08), Vector3(x1, HEIGHT, z0 + 0.08), PLAIN, PAPER_TILE)
	build.box(Vector3(x0, 0.0, z1 - 0.08), Vector3(x1, HEIGHT, z1 + 0.08), PLAIN, PAPER_TILE)
	build.box(Vector3(x0, HEIGHT, z0), Vector3(x1, HEIGHT + 0.15, z1), CEILING)
