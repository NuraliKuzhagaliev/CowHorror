class_name FieldRoute
extends RefCounted
## The trampled track through the field, from where the steppe's corn begins to the fence of the farm: some 540 m, half on
## either map (`FieldJoin`). A place in the field is told as metres along the track and metres to the side of it (right is
## positive), so both levels and everybody's bikes reckon alike.

const STEPPE_FIRST: String = "trigger_field_enter"
const STEPPE_REST: String = "path_field_guide_"
const FARM_FIRST: String = "path_ride_"
const FARM_REST: String = "path_arrive_"

var points: PackedVector2Array = []
## Metres from the start to each of the points.
var lengths: PackedFloat32Array = []


## `steppe` and `farm` are the maps, or the pieces of them that this level holds.
static func of(steppe: Node3D, farm: Node3D) -> FieldRoute:
	var way: PackedVector3Array = [SteppeKit.marker(steppe, STEPPE_FIRST)]
	way.append_array(SteppeKit.markers(steppe, STEPPE_REST))
	way.append_array(SteppeKit.markers(farm, FARM_FIRST))
	way.append_array(SteppeKit.markers(farm, FARM_REST))
	return through(way)


static func through(way: PackedVector3Array) -> FieldRoute:
	var route: FieldRoute = FieldRoute.new()
	for point: Vector3 in way:
		var flat: Vector2 = Vector2(point.x, point.z)
		if route.points.is_empty():
			route.lengths.append(0.0)
		elif flat.distance_to(route.points[-1]) < 0.5:
			continue
		else:
			route.lengths.append(route.lengths[-1] + flat.distance_to(route.points[-1]))
		route.points.append(flat)
	return route


func length() -> float:
	return lengths[-1]


## Where a point is: x metres along the track, y to its right. Before the start and past the end the track goes straight on.
func project(at: Vector3) -> Vector2:
	var flat: Vector2 = Vector2(at.x, at.z)
	var best: Vector2 = Vector2.ZERO
	var nearest: float = INF
	for index: int in points.size() - 1:
		var along: Vector2 = points[index + 1] - points[index]
		var size: float = along.length()
		var way: Vector2 = along / size
		var off: Vector2 = flat - points[index]
		var run: float = off.dot(way)
		run = clampf(run, -INF if index == 0 else 0.0, INF if index == points.size() - 2 else size)
		var apart: float = flat.distance_to(points[index] + way * run)
		if apart < nearest:
			nearest = apart
			best = Vector2(lengths[index] + run, signf(way.cross(off)) * apart)
	return best


## The way of the track at this metre, flat.
func way_at(metre: float) -> Vector3:
	var index: int = _piece(metre)
	var way: Vector2 = (points[index + 1] - points[index]).normalized()
	return Vector3(way.x, 0.0, way.y)


## The point of this place (y is 0: ask the ground).
func at(place: Vector2) -> Vector3:
	var index: int = _piece(place.x)
	var way: Vector2 = (points[index + 1] - points[index]).normalized()
	var flat: Vector2 = points[index] + way * (place.x - lengths[index]) + way.orthogonal() * -place.y
	return Vector3(flat.x, 0.0, flat.y)


func _piece(metre: float) -> int:
	var index: int = lengths.bsearch(metre) - 1
	return clampi(index, 0, points.size() - 2)
