class_name DreamBridge
extends DreamScenery
## The endless way under a bridge: pillars, the deck overhead, graffiti, puddles, cold barrels (one that burns is a mark of the way: DreamMark). Further on the deck
## has holes and the ground is torn open.

const DECK: float = 6.5
const BEAM: float = 5.7
## The deck has gaps from this many pieces on.
const GAPS_FROM: int = 3
## The paintings run on over the seams, so a pillar shows whole eyes and words and each side of it others.
const PAINT_TILE: float = 3.6
const CONCRETE: StringName = &"mat_bridge_old_concrete"

## Where pillars have been built so far (x, z), and half their width: somebody can stand behind them (DreamFrightPillar).
var pillars: Dictionary[Vector2i, float] = {}


func intro_area() -> Rect2:
	return Rect2(-10.0, -34.0, 20.0, 46.0)


## The whole way under a bridge is one long corridor.
func is_long(_at: Vector3) -> bool:
	return true


func plan_piece(piece: DreamPiece) -> void:
	var floor_of: StringName = &"mat_ug_mudfloor" if posmod(piece.place.x + piece.place.y, 3) != 0 else &"mat_l3_asphalt"
	var is_trap: bool = is_trap_piece(piece.place)
	if is_trap:
		DreamTrapStairs.plan_piece(piece, self, floor_of)
		piece.ground = DreamGround.with_well(DreamTrapStairs.OPENING)
	else:
		DreamGround.plan(piece, self, floor_of, &"pit_mat_bridge_old_concrete", 3.0)
	piece.then(_deck.bind(piece))
	if in_intro(piece.node.position.x, piece.node.position.z, 6.0):
		return
	piece.then(func() -> void:
		var rng: RandomNumberGenerator = piece.rng
		for index: int in rng.randi_range(1, 4):
			var at: Vector3 = Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(-6.0, 6.0))
			if not (is_trap and absf(at.x) < 4.5 and at.z > -6.0):
				_thing(piece.build, piece.node, at, rng))


## Overhead, and what bears it.
func _deck(piece: DreamPiece) -> void:
	var build: DreamBuilder = piece.build
	var node: Node3D = piece.node
	if maxi(absi(piece.place.x), absi(piece.place.y)) < GAPS_FROM or roll(piece.place.x, piece.place.y, 9) >= 18:
		build.box(Vector3(-8.0, DECK, -8.0), Vector3(8.0, 7.4, 8.0), CONCRETE, 4.0, false)
		for z: float in [-4.0, 4.0]:
			build.box(Vector3(-8.0, BEAM, z - 0.5), Vector3(8.0, DECK, z + 0.5), CONCRETE, 2.0, false)
	for x: float in [-4.0, 4.0]:
		for z: float in [-4.0, 4.0]:
			# One at the edge hangs over the hole; in the middle of it there is none.
			if has_floor(node, Vector3(x, 0.0, z), -1.2):
				_pillar(build, node.position, x, z)


func _pillar(build: DreamBuilder, at: Vector3, x: float, z: float) -> void:
	var wx: int = int(at.x + x)
	var wz: int = int(at.z + z)
	if in_intro(wx, wz, 1.0) or roll(wx, wz, 21) >= 70:
		return
	pillars[Vector2i(wx, wz)] = 0.7
	build.box(Vector3(x - 0.7, 0.0, z - 0.7), Vector3(x + 0.7, BEAM, z + 0.7), _paint(number(wx, wz, 22)), PAINT_TILE)


static func _paint(index: int) -> StringName:
	match posmod(index, 3):
		0:
			return &"mat_graffiti_a"
		1:
			return &"mat_graffiti_b"
	return CONCRETE


func _thing(build: DreamBuilder, node: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	if in_intro(node.position.x + at.x, node.position.z + at.z, 1.0) or not has_floor(node, at, 1.8):
		return
	var kind: float = rng.randf()
	if kind < 0.3:
		# A piece of a wall, along x or z.
		var half: float = rng.randf_range(1.5, 3.5)
		var height: float = rng.randf_range(2.2, 3.4)
		var size: Vector3 = Vector3(half, 0.0, 0.15) if rng.randf() < 0.5 else Vector3(0.15, 0.0, half)
		build.box(at - size, at + size + Vector3.UP * height, &"mat_graffiti_b" if rng.randf() < 0.5 else &"mat_graffiti_a", PAINT_TILE)
	elif kind < 0.5:
		if rng.randf() < 0.6:
			build.barrel(at)
			build.wall_off(at + Vector3.UP * 0.44, Vector3(0.5, 0.88, 0.5))
		else:
			build.limb(at + Vector3(-0.44, 0.27, 0.0), at + Vector3(0.44, 0.27, 0.1), 0.29, 0.29, &"mat_metal_rust")
	elif kind < 0.7:
		build.puddle(at, rng.randf_range(2.0, 4.0), rng.randf_range(1.5, 3.0), &"dream_water", rng)
	elif kind < 0.82:
		build.box(at + Vector3(-0.5, 0.0, -0.3), at + Vector3(0.5, 0.2, 0.3), &"mat_bloody_clothes", 1.0, false)
		build.patch(at + Vector3(0.6, 0.0, 0.0), 1.5, 1.2, rng.randf() * TAU, &"mat_blood_decal")
	else:
		build.box(at + Vector3(-0.8, 0.0, -0.4), at + Vector3(0.8, 0.5, 0.4), &"mat_metal_rust", 1.0)


## A long nave under the deck. One after another they go behind the pillars, and nobody comes out on the other side.
func build_intro(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		for row: int in 5:
			var z: float = 4.0 - row * 8.0
			pillars[Vector2i(roundi(side * 3.8), int(z))] = 0.95
			build.box(Vector3(side * 3.8 - 0.8, 0.0, z - 0.8), Vector3(side * 3.8 + 0.8, BEAM, z + 0.8), _paint(row + int(side > 0.0)), PAINT_TILE)
			build.box(Vector3(side * 3.8 - 1.0, 5.3, z - 1.0), Vector3(side * 3.8 + 1.0, 5.75, z + 1.0), CONCRETE, 2.0, false)
		# The side walls hide the sky.
		build.box(Vector3(side * 9.5, 0.0, -16.0), Vector3(side * 9.9, DECK, 12.0), CONCRETE, 3.0)
		build.box(Vector3(side * 9.5, 0.0, -34.0), Vector3(side * 9.9, DECK, -21.0), CONCRETE, 3.0)
	build.box(Vector3(-9.9, 0.0, 11.6), Vector3(9.9, DECK, 12.0), &"mat_graffiti_a", PAINT_TILE)
	for k: int in 6:
		build.puddle(Vector3(rng.randf_range(-2.0, 2.0), 0.0, 6.0 - k * 6.5), rng.randf_range(1.5, 3.0), rng.randf_range(1.0, 2.0), &"dream_water", rng)
	for k: int in 5:
		var at: Vector3 = Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(5.6, 8.6), 0.0, 7.0 - k * 8.0)
		build.box(at + Vector3(-0.5, 0.0, -0.3), at + Vector3(0.5, rng.randf_range(0.2, 0.7), 0.3), &"mat_bloody_clothes" if k == 3 else &"mat_metal_rust", 1.0, k != 3)
	lamp(node, Vector3(0.0, 5.0, 3.0), Color(0.92, 0.98, 0.86), 1.2, 11.0)
	lamp(node, Vector3(0.0, 5.0, -13.0), Color(0.92, 0.98, 0.86), 0.9, 10.0)
	lamp(node, Vector3(0.0, 5.0, -27.0), Color(0.92, 0.98, 0.86), 0.5, 8.0)
	for z: float in [3.0, -13.0, -27.0]:
		build.limb(Vector3(0.0, 5.3, z), Vector3(0.0, DECK, z), 0.01, 0.01, &"lamp_cord")
		build.tubes(Vector3(0.0, 5.3, z), Vector3.BACK, 1.8, 0 if z > 0.0 else 1, z < -20.0)
	routes = [
		DreamRoute.create([Vector3(0.0, 0.0, 2.2), Vector3(0.0, 0.0, -14.0), Vector3(-1.9, 0.0, -21.8)], 0.5, WALK * 1.08)
			.hidden_behind(Vector3(-3.8, 0.0, -20.0), 1.45),
		DreamRoute.create([Vector3(-0.7, 0.0, 1.5), Vector3(-0.9, 0.0, -4.5), Vector3(-1.9, 0.0, -13.9)], 0.3, WALK)
			.hidden_behind(Vector3(-3.8, 0.0, -12.0), 1.45),
		DreamRoute.create([Vector3(0.6, 0.0, 0.6), Vector3(0.8, 0.0, -4.5), Vector3(1.9, 0.0, -14.0)], 0.6, WALK * 0.95)
			.hidden_behind(Vector3(3.8, 0.0, -12.0), 1.45),
	]
	realize_at = Vector3(0.0, 0.0, -17.5)
	realize_radius = 4.0
