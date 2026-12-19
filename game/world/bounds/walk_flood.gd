class_name WalkFlood
extends RefCounted
## Walks a whole built level on a grid from its starting points, the way a player could (no jumping, any drop),
## and reports where that walk ends up somewhere it never should: under the map, in deep water or at the outer
## safety ring. A fall that kills ends the walk. A map is closed when nothing is reported (docs/MAP_RULES.md).

const CELL: float = 0.5
## What a body steps up without jumping, per cell (slopes included).
const CLIMB: float = 0.45
const RADIUS: float = 0.25
## The outer ring is a safety net: a walk must be stopped before it gets this close.
const RING_CLEARANCE: float = 0.75
## Heights above the feet at which a wall between two cells is looked for.
const PROBES: Array[float] = [0.75, 1.5]


## Places (feet positions) where a walk from `starts` leaves the playable map. `water_y` is the lowest dry height.
static func leaks(
		bounds: MapBounds, starts: Array[Vector3], water_y: float, reached: PackedVector3Array = []) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = bounds.get_world_3d().direct_space_state
	var found: PackedVector3Array = PackedVector3Array()
	var seen: Dictionary[Vector3i, bool] = {}
	var todo: Array[Vector3] = []
	var body: SphereShape3D = SphereShape3D.new()
	body.radius = RADIUS
	var shape: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	shape.shape = body
	shape.collision_mask = 1
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for start: Vector3 in starts:
		todo.append(Vector3(snappedf(start.x, CELL), start.y, snappedf(start.z, CELL)))
	while not todo.is_empty():
		var at: Vector3 = todo.pop_back()
		for step: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			var next: Vector3 = at + step * CELL
			ray.from = next + Vector3.UP * (CLIMB + 0.05)
			ray.to = Vector3(next.x, bounds.config.kill_y - 2.0, next.z)
			var ground: Dictionary = space.intersect_ray(ray)
			var height: float = (ground["position"] as Vector3).y if not ground.is_empty() else bounds.config.kill_y
			next.y = height
			# Cells on separate storeys (a bridge and what is under it) are told apart by their height.
			var key: Vector3i = Vector3i(roundi(next.x / CELL), roundi(height), roundi(next.z / CELL))
			if seen.has(key):
				continue
			var blocked: bool = false
			for above: float in PROBES:
				ray.from = at + Vector3.UP * above
				ray.to = Vector3(next.x, at.y + above, next.z)
				blocked = blocked or not space.intersect_ray(ray).is_empty()
			if not blocked:
				shape.transform = Transform3D(Basis(), Vector3(next.x, maxf(at.y, height) + CLIMB + RADIUS, next.z))
				blocked = not space.intersect_shape(shape, 1).is_empty()
			if blocked:
				continue
			seen[key] = true
			# Dead there: the walk ends, and the checkpoint is no way out.
			if bounds.config.is_deadly(next) or bounds.config.lethal_fall > 0.0 and at.y - height > bounds.config.lethal_fall:
				continue
			reached.append(next)
			if height < water_y or not bounds.contains(next) or bounds.edge_distance(next) < RING_CLEARANCE:
				found.append(next)
				continue
			todo.append(next)
	return found


## The reported places gathered into squares of `size` metres: square corner -> how many.
static func summary(places: PackedVector3Array, size: float = 20.0) -> Dictionary:
	var squares: Dictionary = {}
	for place: Vector3 in places:
		var square: Vector2i = Vector2i(floori(place.x / size), floori(place.z / size)) * int(size)
		squares[square] = int(squares.get(square, 0)) + 1
	return squares
