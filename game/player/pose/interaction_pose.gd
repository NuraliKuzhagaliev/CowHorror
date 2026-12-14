class_name InteractionPose
extends SkeletonModifier3D
## Puts a body where the interaction layer says: hips, trunk lean, and a two-bone solve for each arm and
## leg, blended over whatever the baked animation did. It runs after the AnimationPlayer and before the
## head look, because the skeleton processes its modifiers in child order.

var rig: RigMeasure
var targets: PoseTargets = PoseTargets.new()
## Model-space position of each hand and foot after the last solve (for tests and debugging).
var hand_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var foot_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Where the hips ended up (model space).
var hips_out: Vector3 = Vector3.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or rig == null or not rig.valid or not targets.any_weight():
		return
	_apply_trunk(skeleton)
	hips_out = skeleton.get_bone_global_pose(rig.hips).origin
	for side: int in 2:
		if targets.arm_weight[side] > 0.001:
			var goal: Vector3 = targets.arm_target[side]
			var pole: Vector3 = targets.arm_pole[side]
			if targets.arm_in_spine[side]:
				var spine_pose: Transform3D = skeleton.get_bone_global_pose(rig.spine)
				goal = spine_pose * (goal - rig.spine_rest)
				pole = spine_pose.basis * pole
			_solve_limb(
				skeleton, rig.upper_arm[side], rig.forearm[side], rig.upper_arm_vec[side], rig.forearm_vec[side],
				goal, pole, targets.arm_weight[side], hand_position, side
			)
		if targets.leg_weight[side] > 0.001:
			_solve_limb(
				skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side],
				targets.leg_target[side], targets.leg_pole[side], targets.leg_weight[side], foot_position, side
			)


func _apply_trunk(skeleton: Skeleton3D) -> void:
	var hips_w: float = targets.hips_weight
	if hips_w > 0.001:
		var position: Vector3 = skeleton.get_bone_pose_position(rig.hips).lerp(targets.hips_position, hips_w)
		skeleton.set_bone_pose_position(rig.hips, position)
		var wanted: Basis = Basis(Vector3.BACK, -targets.hips_roll) * Basis(Vector3.RIGHT, -targets.hips_pitch)
		var rotation: Quaternion = skeleton.get_bone_pose_rotation(rig.hips).slerp(wanted.get_rotation_quaternion(), hips_w)
		skeleton.set_bone_pose_rotation(rig.hips, rotation)
	var spine_w: float = targets.spine_weight
	if spine_w > 0.001:
		var wanted: Basis = Basis(Vector3.BACK, -targets.spine_roll) * Basis(Vector3.RIGHT, -targets.spine_pitch)
		var rotation: Quaternion = skeleton.get_bone_pose_rotation(rig.spine).slerp(wanted.get_rotation_quaternion(), spine_w)
		skeleton.set_bone_pose_rotation(rig.spine, rotation)


## Rotates the two bones of a limb so that its end reaches the target (as far as the lengths allow).
func _solve_limb(
	skeleton: Skeleton3D, upper: int, lower: int, upper_vec: Vector3, lower_vec: Vector3,
	target: Vector3, pole: Vector3, weight: float, ends: Array[Vector3], side: int
) -> void:
	var root_pose: Transform3D = skeleton.get_bone_global_pose(upper)
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(root_pose.origin, target, upper_vec.length(), lower_vec.length(), pole)
	var parent: int = skeleton.get_bone_parent(upper)
	var parent_basis: Basis = skeleton.get_bone_global_pose(parent).basis
	var upper_local: Basis = TwoBoneIk.aim_basis(parent_basis, upper_vec, solution.joint - root_pose.origin)
	var blended: Quaternion = skeleton.get_bone_pose_rotation(upper).slerp(upper_local.get_rotation_quaternion(), weight)
	skeleton.set_bone_pose_rotation(upper, blended)
	var joint_pose: Transform3D = skeleton.get_bone_global_pose(lower)
	var lower_local: Basis = TwoBoneIk.aim_basis(skeleton.get_bone_global_pose(upper).basis, lower_vec, solution.end - joint_pose.origin)
	var lower_blended: Quaternion = skeleton.get_bone_pose_rotation(lower).slerp(lower_local.get_rotation_quaternion(), weight)
	skeleton.set_bone_pose_rotation(lower, lower_blended)
	var final_pose: Transform3D = skeleton.get_bone_global_pose(lower)
	ends[side] = final_pose.origin + final_pose.basis * lower_vec
