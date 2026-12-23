class_name PathWalker
extends RefCounted
## Distances along a polyline: where a scripted walker or rider is, which way it faces, and how
## fast it should go so that nobody is left far behind. Pure functions.


static func length(points: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


## The point `distance` metres along the path (clamped to its ends).
static func point_at(points: PackedVector3Array, distance: float) -> Vector3:
	if points.is_empty():
		return Vector3.ZERO
	var left: float = maxf(distance, 0.0)
	for index: int in range(1, points.size()):
		var segment: float = points[index - 1].distance_to(points[index])
		if left <= segment:
			return points[index - 1].lerp(points[index], left / maxf(segment, 0.0001))
		left -= segment
	return points[points.size() - 1]


## What is left of the path from `distance` metres on.
static func rest_of(points: PackedVector3Array, distance: float) -> PackedVector3Array:
	var out: PackedVector3Array = [point_at(points, distance)]
	var walked: float = 0.0
	for index: int in range(1, points.size()):
		walked += points[index - 1].distance_to(points[index])
		if walked > distance + 0.01:
			out.append(points[index])
	return out


## The direction of travel at that distance (flat, normalised).
static func heading_at(points: PackedVector3Array, distance: float) -> Vector3:
	var left: float = maxf(distance, 0.0)
	for index: int in range(1, points.size()):
		var segment: float = points[index - 1].distance_to(points[index])
		if left <= segment or index == points.size() - 1:
			var flat: Vector3 = points[index] - points[index - 1]
			flat.y = 0.0
			return flat.normalized() if flat.length() > 0.0001 else Vector3.FORWARD
		left -= segment
	return Vector3.FORWARD


## The distance along the path of the point nearest to `where`.
static func project(points: PackedVector3Array, where: Vector3) -> float:
	var best: float = INF
	var best_distance: float = 0.0
	var walked: float = 0.0
	for index: int in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var along: Vector3 = points[index] - from
		var segment: float = along.length()
		var t: float = clampf((where - from).dot(along) / maxf(segment * segment, 0.0001), 0.0, 1.0)
		var gap: float = where.distance_to(from + along * t)
		if gap < best:
			best = gap
			best_distance = walked + segment * t
		walked += segment
	return best_distance


## How fast a leader goes when the one furthest behind is `lag` metres back: full speed up to
## `slow_from`, then down to `floor_speed` at `slow_from + slow_span`. Never below the floor.
static func follow_speed(lag: float, full_speed: float, floor_speed: float, slow_from: float, slow_span: float) -> float:
	var t: float = clampf((lag - slow_from) / maxf(slow_span, 0.0001), 0.0, 1.0)
	return lerpf(full_speed, floor_speed, t)


## The yaw (rotation about Y) of a node whose -Z axis looks along `direction`.
static func yaw_of(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)
