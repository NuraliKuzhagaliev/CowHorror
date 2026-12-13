class_name Ch3Layout
extends RefCounted
## Where everything of chapter 3 is (docs/chapters/ch3_mechanics.md section 1). Pure data and
## geometry, no nodes: the level builds from it and the tests check the numbers.
## Travel is towards -Z; the spawn is the origin.

const SPAWN: Vector3 = Vector3(0.0, 0.5, 0.0)
const STOP_AT: Vector3 = Vector3(4.0, 0.0, -60.0)
const PHONE_AT: Vector3 = Vector3(1.4, 0.2, -380.0)
const BLOOD_END: Vector3 = Vector3(-11.0, 0.0, -386.0)
## The fog wall that waits for the phone, and the line that starts the encounter.
const GATE_Z: float = -450.0
const FORK: Vector3 = Vector3(0.0, 0.0, -468.0)
const ZORKA_START: Vector3 = Vector3(0.0, 0.0, -500.0)
const ROAD_END_Z: float = -540.0
const ROAD_HALF_WIDTH: float = 3.0
## Further than this from the road or the track is soft ground.
const PATH_HALF_WIDTH: float = 4.5
const CORRIDOR_HALF_WIDTH: float = 35.0

const CRASH_Z: float = -1138.0
const BRIDGE_X: float = -95.0
const CANAL_NORTH_Z: float = -1154.0
const CANAL_SOUTH_Z: float = -1146.0
const CANAL_FLOOR_Y: float = -2.5
## Where Zorka stops before the broken edge.
const EDGE_STOP: Vector3 = Vector3(-95.0, 0.0, -1142.0)
const RAMP_SOUTH_X: float = -150.0
const RAMP_NORTH_X: float = -70.0
const RAMP_LENGTH: float = 8.0

const FIELD_NORTH_Z: float = -1162.0
const FIELD_SOUTH_END_Z: float = -1352.0
const YARD_ENTRANCE: Vector3 = Vector3(-70.0, 0.0, -1362.0)
const FENCE_Z: float = -1475.0
const RUN_Z: float = -1480.0
const BARN_FRONT_Z: float = -1515.0
const BARN_BACK_Z: float = -1555.0
const BARN_X: float = -70.0
const DOOR_HALF_GAP: float = 2.2
const SLAM_POINT: Vector3 = Vector3(-70.0, 0.0, -1509.0)
const BOOST_X: float = -100.0
const CUT_X: float = -40.0
const GATE_X: float = -70.0
const TOOLBOX_SPOTS: Array[Vector3] = [Vector3(-100.0, 0.0, -1372.0), Vector3(-45.0, 0.0, -1445.0)]
const HORN_AT: Vector3 = Vector3(-50.0, 0.0, -1400.0)
const COMBINE_AT: Vector3 = Vector3(-95.0, 0.0, -1405.0)
## Where she can be put in the dark for the barn run.
const FINALE_POINTS: Array[Vector3] = [Vector3(-30.0, 0.0, -1500.0), Vector3(-110.0, 0.0, -1500.0), Vector3(-70.0, 0.0, -1535.0)]
const WEST_WALL_X: float = -170.0
const EAST_WALL_X: float = 45.0
const FOOT_ZONE_START_Z: float = -1060.0
const FOOT_ZONE_END_Z: float = -1600.0
const FLARE_CRATE: Vector3 = Vector3(-62.0, 0.0, -1368.0)


## The road from the start to the end stub.
static func road() -> PackedVector3Array:
	return PackedVector3Array([Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.0, ROAD_END_Z)])


## The field track that the bikes follow after the fork, ending at the broken bridge.
static func track() -> PackedVector3Array:
	var xz: Array[Vector2] = [
		Vector2(0.0, -468.0), Vector2(-30.0, -470.0), Vector2(-70.0, -490.0), Vector2(-95.0, -530.0),
		Vector2(-100.0, -600.0), Vector2(-85.0, -680.0), Vector2(-60.0, -760.0), Vector2(-45.0, -840.0),
		Vector2(-50.0, -920.0), Vector2(-70.0, -1000.0), Vector2(-85.0, -1070.0), Vector2(-95.0, -1120.0),
		Vector2(-95.0, -1146.0),
	]
	var points: PackedVector3Array = PackedVector3Array()
	for point: Vector2 in xz:
		points.append(Vector3(point.x, 0.0, point.y))
	return points


## What Zorka runs along in the chase: from her place back to the fork, then the track.
static func chase_path() -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array([ZORKA_START])
	path.append_array(track())
	return path


static func length_of(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, path.size()):
		total += _flat(path[index] - path[index - 1]).length()
	return total


## Distance along the path of the point on it nearest to `at` (flat, y ignored).
static func progress(path: PackedVector3Array, at: Vector3) -> float:
	var best_distance: float = INF
	var best_progress: float = 0.0
	var walked: float = 0.0
	for index: int in range(1, path.size()):
		var from: Vector3 = path[index - 1]
		var segment: Vector3 = _flat(path[index] - from)
		var length: float = segment.length()
		var along: float = 0.0
		if length > 0.001:
			along = clampf(_flat(at - from).dot(segment / length), 0.0, length)
		var closest: Vector3 = from + (segment / length) * along if length > 0.001 else from
		var distance: float = _flat(at - closest).length()
		if distance < best_distance:
			best_distance = distance
			best_progress = walked + along
		walked += length
	return best_progress


## The point `distance` along the path (clamped to its ends).
static func point_at(path: PackedVector3Array, distance: float) -> Vector3:
	var remaining: float = maxf(distance, 0.0)
	for index: int in range(1, path.size()):
		var segment: Vector3 = _flat(path[index] - path[index - 1])
		var length: float = segment.length()
		if remaining <= length and length > 0.001:
			return path[index - 1] + segment / length * remaining
		remaining -= length
	return path[path.size() - 1]


static func distance_to_path(path: PackedVector3Array, at: Vector3) -> float:
	var nearest: Vector3 = point_at(path, progress(path, at))
	return _flat(at - nearest).length()


## True when a vehicle at this point is on the road or the track (hard ground).
static func is_hard_ground(at: Vector3) -> bool:
	return (
		distance_to_path(road(), at) <= PATH_HALF_WIDTH or distance_to_path(track(), at) <= PATH_HALF_WIDTH
	)


## Where the n-th rider lands in the canal.
static func landing_spot(index: int) -> Vector3:
	return Vector3(BRIDGE_X - 2.0 + 1.5 * float(index % 4), CANAL_FLOOR_Y + 0.1, CANAL_SOUTH_Z - 3.0)


## The spots a hazard sits at along the track (distance along it), kind 0 pothole, 1 fallen post.
static func hazards() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var along: Array[float] = [40.0, 95.0, 150.0, 205.0, 270.0, 330.0, 395.0, 470.0, 520.0, 590.0, 640.0]
	var kinds: Array[int] = [0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0]
	for index: int in along.size():
		var path: PackedVector3Array = track()
		var centre: Vector3 = point_at(path, along[index])
		# Offset to one side so that the middle of the track is clear for a careful rider.
		var ahead: Vector3 = point_at(path, along[index] + 1.0) - centre
		var side: Vector3 = Vector3(-ahead.z, 0.0, ahead.x).normalized() * (2.2 if index % 2 == 0 else -2.2)
		list.append({"at": centre + side, "kind": kinds[index], "radius": 1.2})
	return list


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
