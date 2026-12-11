class_name NetInterpolator
extends RefCounted
## Shows a remote body slightly in the past, blending between the two snapshots around that moment
## (docs/TECH_ARCHITECTURE.md section 5.6).

const DELAY: float = 0.1
## A jump this large is a teleport, not movement.
const TELEPORT_DISTANCE: float = 3.0

var position: Vector3 = Vector3.ZERO
var yaw: float = 0.0

var _times: PackedFloat64Array = []
var _positions: PackedVector3Array = []
var _yaws: PackedFloat64Array = []


## Stores a snapshot that arrived at the given time, in seconds.
func push(time: float, new_position: Vector3, new_yaw: float) -> void:
	if not _positions.is_empty():
		if _positions[-1].distance_to(new_position) > TELEPORT_DISTANCE:
			clear()
	_times.append(time)
	_positions.append(new_position)
	_yaws.append(new_yaw)


## Updates position and yaw for the given time. Returns false until a snapshot has arrived.
func sample(now: float) -> bool:
	if _times.is_empty():
		return false
	var shown: float = now - DELAY
	while _times.size() > 2 and _times[1] <= shown:
		_times.remove_at(0)
		_positions.remove_at(0)
		_yaws.remove_at(0)
	if _times.size() == 1:
		position = _positions[0]
		yaw = _yaws[0]
		return true
	var weight: float = clampf(inverse_lerp(_times[0], _times[1], shown), 0.0, 1.0)
	position = _positions[0].lerp(_positions[1], weight)
	yaw = lerp_angle(_yaws[0], _yaws[1], weight)
	return true


func clear() -> void:
	_times.clear()
	_positions.clear()
	_yaws.clear()
