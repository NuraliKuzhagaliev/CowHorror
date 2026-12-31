class_name DreamPath
extends RefCounted
## Finds a place some metres away that the sleeper can walk to, and the way there: from their feet it feels its way over
## the ground of the dream towards a heading, a little each tick. Whatever is found has been walked, so it can be reached.
## With `to` it looks whether one certain place can be walked to (`is_there`); if not, the way leads as near to it as one comes.

## The usual grid, and the fine one that finds a doorway of 0.95 m.
const CELL: float = 0.4
const FINE: float = 0.3
## So long it may take in one tick (microseconds), and so many cells in all: then the farthest one has to do.
const BUDGET: int = 1500
const MOST_CELLS: int = 9000
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
## The body that is pushed through: a little thicker than the sleeper, over the ground's own bumps.
const RADIUS: float = 0.31
const LOW: float = 0.06
const HIGH: float = 1.76
## Cells round the end that have to be free: what stands there must not stand in a wall.
const ROOM: int = 2
## What a metre of way costs against a metre in the wanted direction.
const DETOUR: float = 0.6
## So much further than asked it looks for a place with room, and no further: from too far off nothing calls
## (DreamWay.TOO_FAR), and its place would be looked for again and again.
const FURTHER: float = 8.0
## A straight line is looked over for holes at such steps (metres).
const LOOK: float = 0.35
## Fewer cells than this: the feet are wedged in.
const WEDGED: int = 60

var is_done: bool = false
## The certain place was reached.
var is_there: bool = false

var _world: DreamWorld
var _from: Vector3
var _heading: Vector3
var _metres: float = 0.0
var _cell: float = CELL
var _came: Dictionary[Vector2i, Vector2i] = {}
var _steps: Dictionary[Vector2i, int] = {}
## The open cells as (worth, x, y), the best one last.
var _open: PackedVector3Array = PackedVector3Array()
var _query: PhysicsShapeQueryParameters3D
var _end: Vector2i = Vector2i.ZERO
var _target: Vector3 = Vector3.INF


## From these feet to a place `metres` away as the crow flies, rather towards `heading`; `slim`: a thinner body, for feet
## in a tight spot.
static func create(world: DreamWorld, from: Vector3, heading: Vector3, metres: float, cell: float = CELL, slim: float = 1.0) -> DreamPath:
	var path: DreamPath = DreamPath.new()
	path._world = world
	path._from = from * Vector3(1.0, 0.0, 1.0)
	path._heading = heading
	path._metres = metres
	path._cell = cell
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = RADIUS * slim
	body.height = HIGH - LOW
	path._query = PhysicsShapeQueryParameters3D.new()
	path._query.shape = body
	path._query.collision_mask = DreamWorld.SOLID
	path._came[Vector2i.ZERO] = Vector2i.ZERO
	path._steps[Vector2i.ZERO] = 0
	path._open.append(Vector3.ZERO)
	return path


## From these feet to that place: the way there, or none (`is_there` stays false).
static func to(world: DreamWorld, from: Vector3, target: Vector3, cell: float = CELL) -> DreamPath:
	var there: Vector3 = (target - from) * Vector3(1.0, 0.0, 1.0)
	var path: DreamPath = create(world, from, there.normalized(), there.length(), cell)
	path._target = path._from + there
	return path


## Call it in the physics step until it returns true.
func advance() -> bool:
	var space: PhysicsDirectSpaceState3D = _world.get_world_3d().direct_space_state
	var since: int = Time.get_ticks_usec()
	while not is_done and Time.get_ticks_usec() - since < BUDGET:
		if _open.is_empty() or _came.size() > MOST_CELLS:
			_end = _farthest() if not _target.is_finite() else _nearest()
			is_done = true
			break
		var best: Vector3 = _open[-1]
		_open.remove_at(_open.size() - 1)
		_look_round(Vector2i(roundi(best.y), roundi(best.z)), space)
	return is_done


## The way to the place, from the feet on. Never empty.
func way() -> PackedVector3Array:
	return _way_to(_end)


func is_for_one_place() -> bool:
	return _target.is_finite()


## A certain place was looked for: it was reached, and what is to stand there does not stand in a wall.
func is_roomy() -> bool:
	return not _target.is_finite() or (is_there and _has_room(_end, _world.get_world_3d().direct_space_state))


## Whether there is anywhere to go at all.
func leads_somewhere() -> bool:
	return _came.size() >= WEDGED


func _look_round(cell: Vector2i, space: PhysicsDirectSpaceState3D) -> void:
	var off: float = Vector2(cell).length() * _cell
	if _target.is_finite():
		if _place(cell).distance_to(_target) < _cell:
			_end = cell
			is_there = true
			is_done = true
			return
	elif off >= _metres and _has_room(cell, space):
		_end = cell
		is_done = true
		return
	if off >= _metres + FURTHER:
		return
	for side: Vector2i in SIDES:
		var to: Vector2i = cell + side
		if _came.has(to) or not _is_free(to, space):
			continue
		_came[to] = cell
		_steps[to] = _steps[cell] + 1
		var onward: float = Vector3(to.x, 0.0, to.y).dot(_heading) * _cell
		if _target.is_finite():
			onward = -2.0 * _place(to).distance_to(_target)
		var entry: Vector3 = Vector3(onward - DETOUR * _steps[to] * _cell, to.x, to.y)
		_open.insert(_open.bsearch(entry), entry)


func _farthest() -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	for cell: Vector2i in _came:
		if cell.length_squared() > best.length_squared():
			best = cell
	return best


## Where a certain place cannot be reached: as near to it as one comes.
func _nearest() -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	for cell: Vector2i in _came:
		if _place(cell).distance_squared_to(_target) < _place(best).distance_squared_to(_target):
			best = cell
	return best


func _has_room(cell: Vector2i, space: PhysicsDirectSpaceState3D) -> bool:
	for side: Vector2i in SIDES:
		for step: int in range(1, ROOM + 1):
			if not _is_free(cell + side * step, space):
				return false
	return true


func _is_free(cell: Vector2i, space: PhysicsDirectSpaceState3D) -> bool:
	var at: Vector3 = _place(cell)
	if not _world.is_ground(at, _query_radius()):
		return false
	_query.transform = Transform3D(Basis(), _world.to_global(at + Vector3.UP * (LOW + HIGH) / 2.0))
	return space.intersect_shape(_query, 1).is_empty()


func _query_radius() -> float:
	return (_query.shape as CapsuleShape3D).radius


func _place(cell: Vector2i) -> Vector3:
	return _from + Vector3(cell.x, 0.0, cell.y) * _cell


## Straightened: a corner is left out where the body can be pushed straight past it.
func _way_to(end: Vector2i) -> PackedVector3Array:
	var cells: Array[Vector2i] = [end]
	while cells[-1] != Vector2i.ZERO:
		cells.append(_came[cells[-1]])
	cells.reverse()
	var points: PackedVector3Array = PackedVector3Array([_place(cells[0])])
	var from: int = 0
	while from < cells.size() - 1:
		# The farthest first, then half as far: few looks, and in the open only one.
		var to: int = cells.size() - 1
		while to > from + 1 and not _is_straight(cells[from], cells[to]):
			@warning_ignore("integer_division")
			to = from + (to - from) / 2
		points.append(_place(cells[to]))
		from = to
	return points


func _is_straight(from: Vector2i, to: Vector2i) -> bool:
	var space: PhysicsDirectSpaceState3D = _world.get_world_3d().direct_space_state
	_query.transform = Transform3D(Basis(), _world.to_global(_place(from) + Vector3.UP * (LOW + HIGH) / 2.0))
	# A cast does not see what it begins in: feet close to a wall would be sent through it.
	if not space.intersect_shape(_query, 1).is_empty():
		return false
	_query.motion = _place(to) - _place(from)
	var free: PackedFloat32Array = space.cast_motion(_query)
	_query.motion = Vector3.ZERO
	if free[0] < 1.0:
		return false
	var line: Vector2 = Vector2(to - from)
	# A crack may be a step wide only.
	var parts: int = ceili(line.length() * _cell / LOOK)
	for part: int in range(1, parts):
		var at: Vector2 = Vector2(from) + line * part / parts
		if not _world.is_ground(_from + Vector3(at.x, 0.0, at.y) * _cell, _query_radius()):
			return false
	return true
