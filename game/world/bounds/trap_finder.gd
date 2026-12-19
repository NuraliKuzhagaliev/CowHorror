class_name TrapFinder
extends RefCounted
## Looks for places one can get into and neither leave nor die in (docs/MAP_EDGES.md): walks, jumps and falls over a part
## of a built level from its way, then asks of every place reached whether the way, or a deadly fall, can be reached from
## it. Getting in is judged generously (long jumps), getting out strictly (a short hop, a low step).

const CELL: float = 0.5
const RADIUS: float = 0.25
## Getting in: how high a hop carries and how far it goes (cells).
const IN_UP: float = 0.85
const IN_CELLS: int = 6
## Getting out: the step a body climbs by walking and the hop it surely makes, to the next cell.
const OUT_STEP: float = 0.3
const OUT_UP: float = 0.7


## Feet positions without a way out. `way` is what one can always go on from, `area` the part that is looked at.
static func traps(bounds: MapBounds, way: PackedVector3Array, area: AABB) -> PackedVector3Array:
	var finder: TrapFinder = TrapFinder.new()
	return finder._search(bounds, way, area)


var _space: PhysicsDirectSpaceState3D
var _ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _bottom: float


func _search(bounds: MapBounds, way: PackedVector3Array, area: AABB) -> PackedVector3Array:
	_space = bounds.get_world_3d().direct_space_state
	_bottom = bounds.config.kill_y - 2.0
	_ray.collision_mask = 1
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = RADIUS
	_body.shape = ball
	_body.collision_mask = 1
	var places: Dictionary[Vector3i, Vector3] = {}
	# From a place back to those that lead to it.
	var back: Dictionary[Vector3i, Array] = {}
	var safe: Array[Vector3i] = []
	var todo: Array[Vector3i] = []
	for point: Vector3 in way:
		var start: Vector3 = _floor_at(Vector3(snappedf(point.x, CELL), point.y + 0.6, snappedf(point.z, CELL)))
		if start.is_finite() and not places.has(_key(start)):
			places[_key(start)] = start
			todo.append(_key(start))
			safe.append(_key(start))
	while not todo.is_empty():
		var here: Vector3i = todo.pop_back()
		var at: Vector3 = places[here]
		if not area.has_point(at):
			# Past the part that is looked at, on foot: the map goes on there.
			safe.append(here)
			continue
		for way_x: int in range(-1, 2):
			for way_z: int in range(-1, 2):
				if way_x == 0 and way_z == 0:
					continue
				for far: int in range(1, IN_CELLS + 1):
					var next: Vector3 = _hop(at, Vector3(way_x, 0.0, way_z) * CELL * far, IN_UP)
					if not next.is_finite():
						break
					var key: Vector3i = _key(next)
					var drop: float = at.y - next.y
					var is_end: bool = bounds.config.is_deadly(next) or drop > bounds.config.lethal_fall or bounds.is_out(next) or bounds.deep_water_at(next) != null
					if not is_end and not places.has(key):
						places[key] = next
						todo.append(key)
					if far > 1 or next.y - at.y > OUT_UP or next.y - at.y > OUT_STEP and not _hop(at, Vector3(way_x, 0.0, way_z) * CELL, OUT_UP).is_finite():
						continue
					if is_end:
						safe.append(here)
					else:
						(back.get_or_add(key, []) as Array).append(here)
	var free: Dictionary[Vector3i, bool] = {}
	while not safe.is_empty():
		var one: Vector3i = safe.pop_back()
		if free.has(one):
			continue
		free[one] = true
		for from: Vector3i in back.get(one, []):
			safe.append(from)
	var found: PackedVector3Array = []
	for key: Vector3i in places:
		if not free.has(key):
			found.append(places[key])
	return found


static func _key(at: Vector3) -> Vector3i:
	return Vector3i(roundi(at.x / CELL), roundi(at.y / CELL), roundi(at.z / CELL))


func _floor_at(from: Vector3) -> Vector3:
	_ray.from = from
	_ray.to = Vector3(from.x, _bottom, from.z)
	var hit: Dictionary = _space.intersect_ray(_ray)
	return hit["position"] if not hit.is_empty() else Vector3(from.x, _bottom, from.z)


## Where a body lands that goes `by` this way from `at`, up to `up` metres high; INF when something is in between.
func _hop(at: Vector3, by: Vector3, up: float) -> Vector3:
	var next: Vector3 = _floor_at(at + by + Vector3.UP * (up + 0.02))
	for lift: float in [up + 0.1, 1.5]:
		_ray.from = at + Vector3.UP * lift
		_ray.to = _ray.from + by
		if not _space.intersect_ray(_ray).is_empty():
			return Vector3.INF
	# Room for the legs and the chest over the place itself.
	for lift: float in [0.35 + RADIUS, 1.2]:
		_body.transform = Transform3D(Basis(), next + Vector3.UP * lift)
		if not _space.intersect_shape(_body, 1).is_empty():
			return Vector3.INF
	return next
