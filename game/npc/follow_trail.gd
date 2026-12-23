class_name FollowTrail
extends RefCounted
## The way somebody has gone, as points a stride apart, and their pace. Whoever follows them along it (StrayDog) goes where
## they went: round the corners, through the doors and over the bridge, and never gets stuck behind a wall.

const SPACING: float = 0.8
const MOST: int = 160
## Further than this between two notes is not walking: they were put somewhere, the old way leads nowhere.
const JUMP: float = 6.0
## This near to a point of the trail one is on it; this far off one can still step onto it (metres).
const ON_IT: float = 1.8
const REACH: float = 4.0
## The follower heads for the point so many further on.
const AHEAD: int = 2
const PACE_SECONDS: float = 0.25

var points: PackedVector3Array = []
## How fast they go now (m/s, flat).
var pace: float = 0.0

var _last: Vector3 = Vector3.INF


## Every tick: they are `at`; a point is kept only while they stand on something.
func note(at: Vector3, grounded: bool, delta: float) -> void:
	if _last.is_finite():
		var way: Vector3 = at - _last
		if way.length() > JUMP:
			points.clear()
			pace = 0.0
		else:
			pace = lerpf(pace, Vector2(way.x, way.z).length() / delta, 1.0 - exp(-delta / PACE_SECONDS))
	_last = at
	if not grounded or (not points.is_empty() and points[-1].distance_to(at) < SPACING):
		return
	points.append(at)
	if points.size() > MOST:
		points.remove_at(0)


## The index of the point one stands at: the latest one near `from`, else the nearest within reach; -1 off the trail.
func index_near(from: Vector3) -> int:
	var nearest: int = -1
	var nearest_at: float = REACH
	for index: int in range(points.size() - 1, -1, -1):
		var away: float = points[index].distance_to(from)
		if away < ON_IT:
			return index
		if away < nearest_at:
			nearest_at = away
			nearest = index
	return nearest


## Where to head from `from`, following it; INF off the trail or at its end.
func next_from(from: Vector3) -> Vector3:
	var index: int = index_near(from)
	return points[index + AHEAD] if index >= 0 and index + AHEAD < points.size() else Vector3.INF
