class_name Ch5Track
extends RefCounted
## The escape route: the farm road, then a serpentine dirt track over the steppe (about 3 km, so
## a full-speed run is close to 3 minutes), then the straight to the canal bridge at z 640.
## Everything is built once from a few arcs and straight lines, resampled every STEP metres.

const STEP: float = 12.0
const HALF_WIDTH: float = 3.0
const FENCE_OFFSET: float = 5.5
const ARC_RADIUS: float = 30.0
const LEG_X: float = 180.0
const LEG_Z: Array[float] = [170.0, 230.0, 290.0, 350.0, 410.0, 470.0, 530.0]
const END_Z: float = 760.0

static var _points: PackedVector3Array = PackedVector3Array()
static var _length: float = 0.0


static func points() -> PackedVector3Array:
	if _points.is_empty():
		_build()
	return _points


static func length() -> float:
	points()
	return _length


## The point on the track centre line at arc length `s`.
static func at(s: float) -> Vector3:
	var all: PackedVector3Array = points()
	var f: float = clampf(s, 0.0, _length) / STEP
	var index: int = mini(int(f), all.size() - 2)
	return all[index].lerp(all[index + 1], f - float(index))


## The unit direction of travel at `s`.
static func tangent(s: float) -> Vector3:
	var all: PackedVector3Array = points()
	var index: int = clampi(int(clampf(s, 0.0, _length) / STEP), 0, all.size() - 2)
	return (all[index + 1] - all[index]).normalized()


## Where a point is on the track: x = arc length, y = sideways offset (right of travel is positive),
## z = the segment index. `hint` limits the search to segments near a known one (-1 = all).
static func locate(point: Vector3, hint: int = -1) -> Vector3:
	var all: PackedVector3Array = points()
	var first: int = 0
	var last: int = all.size() - 2
	if hint >= 0:
		first = maxi(hint - 8, 0)
		last = mini(hint + 8, all.size() - 2)
	var best: Vector3 = Vector3(0.0, INF, 0.0)
	var best_distance: float = INF
	for index: int in range(first, last + 1):
		var a: Vector3 = all[index]
		var ab: Vector3 = all[index + 1] - a
		var t: float = clampf((point - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var distance: float = (a + ab * t - point).length()
		if distance < best_distance:
			best_distance = distance
			var side: float = -signf(ab.cross(point - a).y)
			best = Vector3((float(index) + t) * STEP, best_distance * (side if side != 0.0 else 1.0), float(index))
	return best


## Arc length at which the track passes a z on its final straight.
static func s_at_final_z(z: float) -> float:
	var all: PackedVector3Array = points()
	for index: int in range(all.size() - 1, 0, -1):
		if all[index - 1].z <= z and all[index].z >= z and absf(all[index].x) < 1.0:
			return (float(index - 1) + inverse_lerp(all[index - 1].z, all[index].z, z)) * STEP
	return _length


static func _build() -> void:
	var raw: PackedVector3Array = PackedVector3Array()
	raw.append(Vector3(0.0, 0.0, 56.0))
	raw.append(Vector3(0.0, 0.0, 140.0))
	_arc(raw, Vector2(-ARC_RADIUS, 140.0), 0.0, PI / 2.0)
	_line(raw, Vector2(-ARC_RADIUS, LEG_Z[0]), Vector2(-LEG_X, LEG_Z[0]))
	for index: int in range(1, LEG_Z.size()):
		var going_east: bool = index % 2 == 1
		var prev_z: float = LEG_Z[index - 1]
		if going_east:
			_arc(raw, Vector2(-LEG_X, prev_z + ARC_RADIUS), -PI / 2.0, -3.0 * PI / 2.0)
			_line(raw, Vector2(-LEG_X, LEG_Z[index]), Vector2(LEG_X, LEG_Z[index]))
		else:
			_arc(raw, Vector2(LEG_X, prev_z + ARC_RADIUS), -PI / 2.0, PI / 2.0)
			var is_last: bool = index == LEG_Z.size() - 1
			_line(raw, Vector2(LEG_X, LEG_Z[index]), Vector2(ARC_RADIUS if is_last else -LEG_X, LEG_Z[index]))
	var last_z: float = LEG_Z[LEG_Z.size() - 1]
	_arc(raw, Vector2(ARC_RADIUS, last_z + ARC_RADIUS), -PI / 2.0, -PI)
	raw.append(Vector3(0.0, 0.0, END_Z))
	_resample(raw)


static func _line(into: PackedVector3Array, from: Vector2, to: Vector2) -> void:
	into.append(Vector3(from.x, 0.0, from.y))
	into.append(Vector3(to.x, 0.0, to.y))


## Points on a circle (x, z) from angle a0 to a1, in 12 pieces.
static func _arc(into: PackedVector3Array, centre: Vector2, a0: float, a1: float) -> void:
	for i: int in range(0, 13):
		var angle: float = lerpf(a0, a1, float(i) / 12.0)
		into.append(Vector3(centre.x + ARC_RADIUS * cos(angle), 0.0, centre.y + ARC_RADIUS * sin(angle)))


static func _resample(raw: PackedVector3Array) -> void:
	var cleaned: PackedVector3Array = PackedVector3Array()
	for point: Vector3 in raw:
		if cleaned.is_empty() or cleaned[cleaned.size() - 1].distance_to(point) > 0.01:
			cleaned.append(point)
	_points = PackedVector3Array()
	_points.append(cleaned[0])
	var carried: float = 0.0
	for index: int in range(1, cleaned.size()):
		var a: Vector3 = cleaned[index - 1]
		var b: Vector3 = cleaned[index]
		var piece: float = a.distance_to(b)
		var along: float = STEP - carried
		while along <= piece:
			_points.append(a.lerp(b, along / piece))
			along += STEP
		carried = piece - (along - STEP)
	_length = float(_points.size() - 1) * STEP
