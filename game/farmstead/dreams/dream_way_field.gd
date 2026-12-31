class_name DreamWayField
extends DreamWayOpen
## The forks in the corn: scarecrows on the crossings of the paths, which lie 12 m apart, so one sees from the one to the next.
## The first three stand at the ends of the paths by which the friends parted.

const ARM_ENDS: Array[Vector3] = [Vector3(-10.0, 0.0, -22.6), Vector3(9.9, 0.0, -20.8), Vector3(0.95, 0.0, -29.6)]
const FROM_HOLE: float = 1.6

var _arms: Array[Vector3] = []


func begin() -> void:
	super()
	_arms = ARM_ENDS.duplicate()
	for swap: int in 2:
		var other: int = _rng.randi_range(swap, 2)
		var kept: Vector3 = _arms[swap]
		_arms[swap] = _arms[other]
		_arms[other] = kept
	_ahead.append(_arms[0])
	_ways.append(PackedVector3Array([_arms[0]]))
	_false_places.append_array(_arms.slice(1))
	_wanted = 2


## By the fork of the start, and along the arm.
func path_there() -> PackedVector3Array:
	var fork: Vector3 = Vector3(DreamField.FORK.x, 0.0, DreamField.FORK.y)
	return PackedVector3Array([fork]) if _arms.has(right_place()) else PackedVector3Array()


## The paths decide where a mark can stand.
func _is_choosy() -> bool:
	return false


## The first ones are seen from the fork, and that may be far off.
func _too_far() -> float:
	return INF if _arms.has(marks[0].position) else TOO_FAR


## The three at the ends of the arms are where they are: from the start one may have to walk past one.
func _is_in_the_way(at: Vector3) -> bool:
	return false if _arms.has(at) else super(at)


func _start_from(at: Vector3, heading: Vector3, wait: float) -> void:
	super(at, heading, wait)
	_arms.clear()


func _path_to_right(from: Vector3, heading: Vector3) -> DreamPath:
	return _path_to_one_of(from, heading, _arms.has(from))


func _path_to_false(from: Vector3, right_way: Vector3) -> DreamPath:
	return _path_to_one_of(from, right_way, false)


## Of the crossings round a place, not the one behind: each try takes another one.
func _path_to_one_of(from: Vector3, heading: Vector3, is_from_arm: bool) -> DreamPath:
	var middle: Vector3 = DreamField.crossing_near(from)
	var there: Array[Vector3] = []
	for x: int in range(-2, 3):
		for z: int in range(-2, 3):
			var at: Vector3 = middle + Vector3(x, 0.0, z) * DreamField.PATHS * DreamScenery.CELL
			var to: Vector3 = flat(at - from)
			# Along the paths; from the end of an arm or from the midst of the corn the nearest ones will do.
			var is_neighbour: bool = absi(x) + absi(z) == 1 and from.distance_to(middle) < 1.0
			if (is_neighbour or (from.distance_to(middle) >= 1.0 and to.length() > 7.5 and to.length() < 20.0)) and _is_free(at) and to.normalized().dot(heading) > -0.4:
				there.append(at)
	if there.is_empty():
		return DreamPath.create(world, from, heading.rotated(Vector3.UP, 1.3 * _tries), STEP, DreamPath.CELL)
	if _is_first_leg() and is_from_arm:
		# The first scarecrow looks clearly aside of the way one comes.
		there.sort_custom(func(a: Vector3, b: Vector3) -> bool: return absf(flat(a - from).normalized().dot(heading)) < absf(flat(b - from).normalized().dot(heading)))
		return DreamPath.to(world, from, there[_tries % there.size()])
	if from.distance_to(middle) >= 1.0 or is_from_arm:
		there.sort_custom(func(a: Vector3, b: Vector3) -> bool: return flat(a - from).normalized().dot(heading) - a.distance_to(from) * 0.03 > flat(b - from).normalized().dot(heading) - b.distance_to(from) * 0.03)
		return DreamPath.to(world, from, there[_tries % there.size()])
	return DreamPath.to(world, from, there[(_rng.randi() + _tries) % there.size()])


func _is_free(at: Vector3) -> bool:
	return not world.scenery.in_intro(at.x, at.z, 1.0) and not world.scenery.is_trap_piece(DreamWorld.piece_of(at)) and world.scenery.holes.distance(at.x, at.z) > FROM_HOLE


func _is_good(at: Vector3, search_of_it: DreamPath) -> bool:
	return (search_of_it.is_there or _tries > TRIES - 2) and super(at, search_of_it)
