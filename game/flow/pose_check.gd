class_name PoseCheck
extends RefCounted
## What a pose from another copy of the game may be. Finite is not enough: script numbers have 64 bits and transforms
## 32, so a huge finite angle becomes infinite inside the body, and everything that measures its distance to it breaks.

## Metres from the origin, far beyond every map.
const FARTHEST: float = 20000.0
const FASTEST: float = 200.0
const WIDEST_ANGLE: float = 1000.0
const SCALE_ERROR: float = 0.1


static func is_place(at: Vector3) -> bool:
	return at.is_finite() and absf(at.x) <= FARTHEST and absf(at.y) <= FARTHEST and absf(at.z) <= FARTHEST


static func is_angle(radians: float) -> bool:
	return is_finite(radians) and absf(radians) <= WIDEST_ANGLE


static func is_speed(metres_per_second: float) -> bool:
	return is_finite(metres_per_second) and absf(metres_per_second) <= FASTEST


## Turned and put somewhere, neither stretched nor mirrored.
static func is_pose(pose: Transform3D) -> bool:
	if not is_place(pose.origin) or not pose.basis.is_finite():
		return false
	for axis: Vector3 in [pose.basis.x, pose.basis.y, pose.basis.z]:
		if absf(axis.length() - 1.0) > SCALE_ERROR:
			return false
	return pose.basis.determinant() > 1.0 - 3.0 * SCALE_ERROR
