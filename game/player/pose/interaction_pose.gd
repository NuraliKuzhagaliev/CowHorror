class_name InteractionPose
extends SkeletonModifier3D
## Puts a body where the interaction layer says: hips, trunk lean and turn, and a two-bone solve for each arm and
## leg, blended over whatever the baked animation did. It runs after the AnimationPlayer and before the head look,
## because the skeleton processes its modifiers in child order. Targets are in the rig's canonical space
## (RigMeasure): this node turns them into the skeleton's own space, so both rigs take the same plans.

var rig: RigMeasure
var targets: PoseTargets = PoseTargets.new()
## What the hands hold (an item, the torch): asked during the solve for the newest view, then told where the palms
## ended up so the held things sit in them. Null for a body that holds nothing (tests, the capture stage).
var hands: HeldHands
## Canonical position of each palm and ankle after the last update (for items, tests and debugging).
var hand_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var foot_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Where the hips ended up (canonical).
var hips_out: Vector3 = Vector3.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or rig == null or not rig.valid:
		return
	if hands != null:
		hands.plan(rig, skeleton)
	var holding: bool = hands != null and hands.any()
	if targets.any_weight() or holding:
		_apply_trunk(skeleton)
		var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
		for side: int in 2:
			var weight: float = targets.arm_weight[side]
			var goal: Vector3 = rig.to_skeleton(targets.arm_target[side])
			var pole: Vector3 = rig.to_skeleton(targets.arm_pole[side])
			if weight > 0.001 and targets.arm_in_spine[side]:
				var moved: Transform3D = skeleton.get_bone_global_pose(rig.torso) * rig.torso_rest.affine_inverse()
				goal = moved * goal
				pole = moved.basis * pole
			if holding and hands.weight[side] > 0.001:
				# A gesture (a throw, a reach) takes the hand from the hold for as long as it lasts.
				var hold_goal: Vector3 = to_skeleton * hands.target[side]
				var hold_pole: Vector3 = rig.to_skeleton(HeldPose.side_point(HeldHands.ARM_POLE, side))
				goal = hold_goal.lerp(goal, weight) if weight > 0.001 else hold_goal
				pole = hold_pole.lerp(pole, weight) if weight > 0.001 else hold_pole
				weight = maxf(weight, hands.weight[side])
			if weight > 0.001:
				solve_limb(skeleton, rig.upper_arm[side], rig.forearm[side], rig.upper_arm_vec[side], rig.forearm_vec[side], goal, pole, weight)
			if targets.leg_weight[side] > 0.001:
				solve_limb(
					skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side],
					rig.to_skeleton(targets.leg_target[side]), rig.to_skeleton(targets.leg_pole[side]), targets.leg_weight[side]
				)
	_measure(skeleton)
	if hands != null:
		hands.place(rig, skeleton, hand_position)


## Where the palms, ankles and hips are now, whether or not this node moved them.
func _measure(skeleton: Skeleton3D) -> void:
	hips_out = rig.to_canon(skeleton.get_bone_global_pose(rig.hips).origin)
	for side: int in 2:
		# The human rig's palm bone also moves with the wrist of the animation; the old rig has no hand bone.
		var palm: Vector3 = skeleton.get_bone_global_pose(rig.hand_item[side]).origin if rig.human \
			else skeleton.get_bone_global_pose(rig.forearm[side]) * rig.forearm_vec[side]
		hand_position[side] = rig.to_canon(palm)
		var shin: Transform3D = skeleton.get_bone_global_pose(rig.shin[side])
		foot_position[side] = rig.to_canon(shin * rig.shin_vec[side])


func _apply_trunk(skeleton: Skeleton3D) -> void:
	var hips_w: float = targets.hips_weight
	if hips_w > 0.001:
		var position: Vector3 = skeleton.get_bone_pose_position(rig.hips).lerp(rig.to_skeleton(targets.hips_position), hips_w)
		skeleton.set_bone_pose_position(rig.hips, position)
		var wanted: Basis = rig.basis_to_skeleton(Basis(Vector3.BACK, -targets.hips_roll) * Basis(Vector3.RIGHT, -targets.hips_pitch))
		var rotation: Quaternion = skeleton.get_bone_pose_rotation(rig.hips).slerp(wanted.get_rotation_quaternion(), hips_w)
		skeleton.set_bone_pose_rotation(rig.hips, rotation)
	var spine_w: float = targets.spine_weight
	if spine_w > 0.001:
		var wanted: Basis = rig.basis_to_skeleton(Basis(Vector3.BACK, -targets.spine_roll) * Basis(Vector3.RIGHT, -targets.spine_pitch))
		var rest: Quaternion = skeleton.get_bone_rest(rig.spine).basis.get_rotation_quaternion()
		var rotation: Quaternion = skeleton.get_bone_pose_rotation(rig.spine).slerp(wanted.get_rotation_quaternion() * rest, spine_w)
		skeleton.set_bone_pose_rotation(rig.spine, rotation)
	# The chest turning after the look and the lean of the run: added to the spine, whatever posed it.
	var extra: Basis = (
		Basis(Vector3.UP, targets.spine_yaw) * Basis(Vector3.BACK, -targets.lean_roll) * Basis(Vector3.RIGHT, -targets.lean_pitch)
	)
	if not extra.is_equal_approx(Basis.IDENTITY):
		var pose: Transform3D = skeleton.get_bone_global_pose(rig.spine)
		pose.basis = rig.basis_to_skeleton(extra) * pose.basis
		skeleton.set_bone_global_pose(rig.spine, pose)


## Rotates the two bones of a limb so that its end reaches the target (as far as the lengths allow). Skeleton space.
static func solve_limb(
	skeleton: Skeleton3D, upper: int, lower: int, upper_vec: Vector3, lower_vec: Vector3,
	target: Vector3, pole: Vector3, weight: float
) -> void:
	var root_pose: Transform3D = skeleton.get_bone_global_pose(upper)
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(root_pose.origin, target, upper_vec.length(), lower_vec.length(), pole)
	var parent: int = skeleton.get_bone_parent(upper)
	var parent_basis: Basis = skeleton.get_bone_global_pose(parent).basis
	var current_upper: Quaternion = skeleton.get_bone_pose_rotation(upper)
	var upper_local: Quaternion = _aim(current_upper, parent_basis, upper_vec, solution.joint - root_pose.origin)
	skeleton.set_bone_pose_rotation(upper, current_upper.slerp(upper_local, weight))
	var joint_pose: Transform3D = skeleton.get_bone_global_pose(lower)
	var current_lower: Quaternion = skeleton.get_bone_pose_rotation(lower)
	var upper_basis: Basis = skeleton.get_bone_global_pose(upper).basis
	var lower_local: Quaternion = _aim(current_lower, upper_basis, lower_vec, solution.end - joint_pose.origin)
	skeleton.set_bone_pose_rotation(lower, current_lower.slerp(lower_local, weight))


## The local rotation that turns a bone from its current one by the shortest arc, so that its segment points along
## `direction` (skeleton space). Starting from the animated rotation keeps the bone's own twist (the palm's way).
static func _aim(current: Quaternion, parent_basis: Basis, segment: Vector3, direction: Vector3) -> Quaternion:
	var have: Vector3 = (Basis(current) * segment).normalized()
	var wanted: Vector3 = (parent_basis.inverse() * direction).normalized()
	if have.dot(wanted) < -0.99999:
		var axis: Vector3 = have.cross(Vector3.RIGHT)
		if axis.length_squared() < 0.0001:
			axis = have.cross(Vector3.UP)
		return Quaternion(axis.normalized(), PI) * current
	return (Quaternion(have, wanted) * current).normalized()
