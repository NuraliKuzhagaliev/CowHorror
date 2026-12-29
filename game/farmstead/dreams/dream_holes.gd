class_name DreamHoles
extends RefCounted
## Where the ground of a dream is missing: washouts, forked cracks, collapses with islets left in them, a scatter of pits,
## and in the house a floor that gave way (after the artist's generator, map set v20). They are shapes and no squares: the
## distance to the nearest edge says what is ground (above 0) and what is not. From the seed and the place alone.

enum Kind { WASHOUT, CRACK }

## None nearer to the start than this many pieces, or than this many metres beside its quiet stretch.
const FROM: int = 2
const BESIDE_INTRO: float = 13.0
## In so many of a hundred pieces.
const CHANCE: Dictionary[StringName, int] = {&"house": 46, &"bridge": 34, &"field": 36, &"tree": 40}
const NOTHING_NEAR: float = 99.0
const SPARES: float = 14.0
const BESIDE_TRAP: float = 1.0

## Whether a trap stands in a piece (DreamScenery.is_trap_piece): there the ground is whole, a step further too.
var is_trap: Callable = Callable()

var _theme: StringName
var _seed: int
var _intro: Rect2
var _made: Dictionary[Vector2i, Array] = {}
var _traps: Dictionary[Vector2i, PackedVector2Array] = {}
## Where somebody was put down: whole ground round it (x, z, radius).
var _spared: PackedVector3Array = PackedVector3Array()


class Hole:
	extends RefCounted
	var kind: Kind = Kind.WASHOUT
	var middle: Vector2
	var reach: float
	## A washout: how drawn out it is, and which way.
	var stretch: float = 1.0
	var turned: float = 0.0
	## A crack: its bends and its half width, narrower at the ends.
	var bends: PackedVector2Array = PackedVector2Array()
	var width: float = 0.0
	## How ragged the edge is, and which ragged it is.
	var ragged: float = 0.5
	var salt: float = 0.0
	## Ground left inside: (x, z, radius).
	var islets: PackedVector3Array = PackedVector3Array()


	func distance(at: Vector2, noise: float) -> float:
		var gap: float = NOTHING_NEAR
		if kind == Kind.WASHOUT:
			var off: Vector2 = (at - middle).rotated(-turned)
			gap = Vector2(off.x * stretch, off.y / stretch).length() - reach
		else:
			for index: int in bends.size() - 1:
				var narrowed: float = width * (0.35 + 0.65 * sin(PI * (index + 0.8) / bends.size()))
				gap = minf(gap, Geometry2D.get_closest_point_to_segment(at, bends[index], bends[index + 1]).distance_to(at) - narrowed)
		gap += noise * ragged
		for islet: Vector3 in islets:
			gap = maxf(gap, islet.z + noise * 0.5 - at.distance_to(Vector2(islet.x, islet.y)))
		return gap


static func create(theme: StringName, seed_number: int, intro: Rect2) -> DreamHoles:
	var holes: DreamHoles = DreamHoles.new()
	holes._theme = theme
	holes._seed = seed_number
	holes._intro = intro
	return holes


## The holes that belong to one piece; they may reach into its neighbours.
func of(piece: Vector2i) -> Array:
	if not _made.has(piece):
		_made[piece] = _make(piece)
	return _made[piece]


func is_near(piece: Vector2i) -> bool:
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			if not of(piece + Vector2i(x, z)).is_empty():
				return true
	return false


## To the nearest edge: above 0 on the ground, below 0 over a hole.
func distance(x: float, z: float) -> float:
	var at: Vector2 = Vector2(x, z)
	var here: Vector2i = Vector2i(roundi(x / DreamScenery.PIECE), roundi(z / DreamScenery.PIECE))
	var best: float = NOTHING_NEAR
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for hole: Hole in of(here + Vector2i(dx, dz)):
				if at.distance_to(hole.middle) <= hole.reach * 1.6 + 5.0:
					best = minf(best, hole.distance(at, _noise(x, z, hole.salt)))
	if best > SPARES:
		return best
	for spot: Vector3 in _spared:
		best = maxf(best, spot.z - at.distance_to(Vector2(spot.x, spot.y)))
	for middle: Vector2 in _traps_near(here):
		var off: Vector2 = (at - middle).abs()
		best = maxf(best, DreamScenery.PIECE / 2.0 + BESIDE_TRAP - maxf(off.x, off.y))
	return best


## The middles of the traps in a piece and round it.
func _traps_near(here: Vector2i) -> PackedVector2Array:
	if not _traps.has(here):
		var found: PackedVector2Array = PackedVector2Array()
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if is_trap.is_valid() and bool(is_trap.call(here + Vector2i(dx, dz))):
					found.append(Vector2(here + Vector2i(dx, dz)) * DreamScenery.PIECE)
		_traps[here] = found
	return _traps[here]


## The ground round this place is whole from now on.
func spare(at: Vector3) -> void:
	_spared.append(Vector3(at.x, at.z, SPARES))


static func _noise(x: float, z: float, salt: float) -> float:
	return sin(x * 0.9 + salt) * cos(z * 1.1 - salt) * 0.55 + sin(x * 2.3 - z * 1.7 + salt * 2.0) * 0.28 + sin(x * 4.9 + z * 5.7 - salt) * 0.14


func _number(piece: Vector2i, salt: int) -> int:
	return absi(hash(Vector4i(piece.x, piece.y, salt, _seed)))


func _make(piece: Vector2i) -> Array:
	var made: Array = []
	var middle: Vector2 = Vector2(piece) * DreamScenery.PIECE
	if maxi(absi(piece.x), absi(piece.y)) < FROM or _intro.grow(BESIDE_INTRO).has_point(middle) or _number(piece, 5) % 100 >= CHANCE[_theme]:
		return made
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _number(piece, 6)
	var kind: float = dice.randf()
	if _theme == &"house":
		for count: int in 2 if kind < 0.3 else 1:
			# In the rooms only: the corridor between them stays whole, and so do the thresholds.
			var room: Vector2 = Vector2(dice.randi_range(-2, 1) * DreamScenery.CELL + 2.0, 4.7 if dice.randf() < 0.5 else -4.7)
			made.append(_washout(middle + room, dice, Vector2(0.95, 1.45), Vector2(0.8, 1.25), 0.35))
	elif kind < 0.36:
		made.append(_washout(middle + _aside(dice, 3.0), dice, Vector2(1.8, 3.9), Vector2(0.55, 1.6), 1.0))
	elif kind < 0.68:
		_crack(made, middle, dice)
	elif kind < 0.86:
		var collapse: Hole = _washout(middle, dice, Vector2(5.2, 7.0), Vector2(0.75, 1.3), 1.7)
		for count: int in dice.randi_range(1, 3):
			var islet: Vector2 = middle + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.0, 4.0)
			collapse.islets.append(Vector3(islet.x, islet.y, dice.randf_range(0.8, 1.5)))
		made.append(collapse)
	else:
		for count: int in dice.randi_range(4, 7):
			made.append(_washout(middle + _aside(dice, 6.5), dice, Vector2(0.7, 1.5), Vector2(0.6, 1.5), 0.4))
	return made


static func _aside(dice: RandomNumberGenerator, most: float) -> Vector2:
	return Vector2(dice.randf_range(-most, most), dice.randf_range(-most, most))


static func _washout(middle: Vector2, dice: RandomNumberGenerator, reach: Vector2, stretch: Vector2, ragged: float) -> Hole:
	var hole: Hole = Hole.new()
	hole.middle = middle
	hole.reach = dice.randf_range(reach.x, reach.y)
	hole.stretch = dice.randf_range(stretch.x, stretch.y)
	hole.turned = dice.randf() * PI
	hole.salt = dice.randf() * 50.0
	hole.ragged = ragged
	return hole


## A crooked crack through the piece, most often with a fork.
static func _crack(made: Array, middle: Vector2, dice: RandomNumberGenerator) -> void:
	var angle: float = dice.randf() * TAU
	var crack: Hole = _crack_from(middle - Vector2.from_angle(angle) * 6.5, angle, 7, Vector2(1.4, 2.4), dice)
	crack.width = dice.randf_range(0.55, 1.25)
	crack.middle = middle
	made.append(crack)
	if dice.randf() < 0.6:
		var fork: Hole = _crack_from(crack.bends[3], angle + (1.1 if dice.randf() < 0.5 else -1.1), 4, Vector2(1.0, 1.8), dice)
		fork.width = dice.randf_range(0.4, 0.8)
		fork.middle = middle
		made.append(fork)


static func _crack_from(from: Vector2, angle: float, legs: int, length: Vector2, dice: RandomNumberGenerator) -> Hole:
	var crack: Hole = Hole.new()
	crack.kind = Kind.CRACK
	crack.reach = 9.0
	crack.salt = dice.randf() * 50.0
	crack.bends.append(from)
	for leg: int in legs:
		angle += dice.randf_range(-0.55, 0.55)
		from += Vector2.from_angle(angle) * dice.randf_range(length.x, length.y)
		crack.bends.append(from)
	return crack
