class_name TwoBoneIk
extends RefCounted
## An analytic two-bone solver (shoulder-elbow-hand, hip-knee-foot): a pure function of the root, the
## target, the two lengths and a pole direction. No scene, no engine IK node: the same input always
## gives the same joint, so it can be unit-tested.

## A limb is never locked straight: the root-target distance is capped to this share of the full length.
const MAX_EXTENSION: float = 0.995
## Elbows and knees do not fold tighter than this, in radians (the interior angle at the joint).
const MIN_INTERIOR: float = deg_to_rad(18.0)
const EPSILON: float = 0.00001


## Where the solver put the limb.
class Solution:
	extends RefCounted
	var joint: Vector3 = Vector3.ZERO
	var end: Vector3 = Vector3.ZERO
	## True when the target itself was reached (not stretched out to, not folded back from).
	var reached: bool = true
	## The interior angle at the joint, in radians (PI is a straight limb).
	var interior: float = PI


## Solves the chain root -> joint -> end. `pole` is the side the joint bends towards (any non-zero
## direction; the part of it along the limb is ignored).
static func solve(root: Vector3, target: Vector3, length_a: float, length_b: float, pole: Vector3) -> Solution:
	var result: Solution = Solution.new()
	var offset: Vector3 = target - root
	var distance: float = offset.length()
	var longest: float = (length_a + length_b) * MAX_EXTENSION
	var shortest: float = sqrt(
		maxf(length_a * length_a + length_b * length_b - 2.0 * length_a * length_b * cos(MIN_INTERIOR), 0.0)
	)
	var axis: Vector3 = offset / distance if distance > EPSILON else _fallback_axis(pole)
	var used: float = clampf(distance, shortest, longest)
	result.reached = distance >= shortest and distance <= longest
	result.end = root + axis * used
	var along: float = (length_a * length_a - length_b * length_b + used * used) / (2.0 * used)
	var height: float = sqrt(maxf(length_a * length_a - along * along, 0.0))
	result.joint = root + axis * along + _bend_direction(axis, pole) * height
	result.interior = acos(clampf(
		(length_a * length_a + length_b * length_b - used * used) / (2.0 * length_a * length_b), -1.0, 1.0
	))
	return result


## The farthest a limb of these lengths can be asked to reach.
static func max_reach(length_a: float, length_b: float) -> float:
	return (length_a + length_b) * MAX_EXTENSION


## The unit direction, perpendicular to the limb axis, that the joint bends towards.
static func _bend_direction(axis: Vector3, pole: Vector3) -> Vector3:
	var side: Vector3 = pole - axis * pole.dot(axis)
	if side.length_squared() < EPSILON:
		side = axis.cross(Vector3.RIGHT)
		if side.length_squared() < EPSILON:
			side = axis.cross(Vector3.UP)
	return side.normalized()


static func _fallback_axis(pole: Vector3) -> Vector3:
	return pole.normalized() if pole.length_squared() > EPSILON else Vector3.DOWN


## The rotation that turns a bone so that its segment vector (in the bone's own frame, from the
## bone's origin to the next joint) points along `world_direction`, given the parent's global basis.
## Returns the bone's new local basis. Twist about the segment is the shortest-arc one.
static func aim_basis(parent_basis: Basis, segment_local: Vector3, world_direction: Vector3) -> Basis:
	var wanted: Vector3 = (parent_basis.inverse() * world_direction).normalized()
	var have: Vector3 = segment_local.normalized()
	if have.dot(wanted) < -0.99999:
		return Basis(have.cross(Vector3.RIGHT).normalized(), PI)
	return Basis(Quaternion(have, wanted))
