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
var knee_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hip_position: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Where the hips ended up (canonical).
var hips_out: Vector3 = Vector3.ZERO

## The hand and the arm that has to come to it are worked out from each other so many times.
const WRIST_ROUNDS: int = 2
## An arm this straight (share of its length) reaches no further by itself.
const STRAIGHT_ARM: float = 0.97
## The viewer's own shoulder comes out no further than this (metres): its open end would come into the picture. A body that
## is further behind its eyes than usual (on the knees) has so much more to give (HeldHands.behind).
const OWN_SHOULDER: float = 0.12
## On all fours the shoulders are behind the eyes: there they may come out further (CrawlPose says how far).
var own_shoulder: float = OWN_SHOULDER

## The bones of each arm as they are now: the upper arm, the forearm to the palm, the forearm to the wrist.
var _upper: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fore: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _wrist: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or rig == null or not rig.valid:
		return
	if hands != null:
		hands.delta = delta
		hands.plan(rig, skeleton)
	var holding: bool = hands != null and hands.any()
	if targets.any_weight() or holding:
		_apply_trunk(skeleton)
		var to_skeleton: Transform3D = RigMeasure.shown(skeleton).affine_inverse()
		for side: int in 2:
			var weight: float = targets.arm_weight[side]
			var goal: Vector3 = rig.to_skeleton(targets.arm_target[side])
			var pole: Vector3 = rig.to_skeleton(targets.arm_pole[side])
			var turn: float = targets.hand_weight[side] * weight
			var palm_normal: Vector3 = rig.to_skeleton(targets.hand_normal[side])
			var thumb_way: Vector3 = rig.to_skeleton(targets.hand_thumb[side])
			var shape: PackedFloat32Array = targets.hand_shape[side]
			var closed: float = turn if not shape.is_empty() else 0.0
			if weight > 0.001 and targets.arm_in_spine[side]:
				var moved: Transform3D = skeleton.get_bone_global_pose(rig.torso) * rig.torso_rest.affine_inverse()
				goal = moved * goal
				pole = moved.basis * pole
			if holding and hands.weight[side] > 0.001:
				# A gesture (a throw, a reach) takes the hand from the hold for as long as it lasts.
				var hold_goal: Vector3 = to_skeleton * hands.target[side]
				var hold_pole: Vector3 = rig.to_skeleton(HeldPose.side_point(hands.pole(side), side))
				goal = hold_goal.lerp(goal, weight) if weight > 0.001 else hold_goal
				pole = hold_pole.lerp(pole, weight) if weight > 0.001 else hold_pole
				var held_turn: float = hands.oriented[side] * (1.0 - (0.0 if targets.keeps_hold[side] else weight))
				if held_turn > turn:
					turn = held_turn
					palm_normal = to_skeleton.basis * hands.normal[side]
					thumb_way = to_skeleton.basis * hands.thumb[side]
				if hands.oriented[side] > 0.0 and (closed <= 0.0 or hands.oriented[side] * (1.0 - closed) > closed):
					# The fingers keep what they hold, also while a throw swings the arm.
					shape = hands.shape[side]
					closed = hands.oriented[side]
				weight = maxf(weight, hands.weight[side])
			if weight > 0.001:
				_reach_out(skeleton, side, goal, maxf(targets.shoulder_shift[side], hands.shoulder_out() if holding else 0.0) * weight)
				solve_limb(skeleton, rig.upper_arm[side], rig.forearm[side], _upper[side], _fore[side], goal, pole, weight)
				if turn > 0.001 and rig.has_hands():
					_turn_hand(skeleton, side, goal, pole, weight, rig.hand_basis(side, palm_normal, thumb_way), turn)
			_pose_fingers(skeleton, side, shape, closed)
			if targets.leg_weight[side] > 0.001:
				solve_limb(
					skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side],
					rig.to_skeleton(targets.leg_target[side]), rig.to_skeleton(targets.leg_pole[side]), targets.leg_weight[side]
				)
	else:
		for side: int in 2:
			_pose_fingers(skeleton, side, targets.hand_shape[side], 0.0)
	if rig.has_hands():
		for side: int in 2:
			_ease_wrist(skeleton, side)
	_measure(skeleton)
	if hands != null:
		hands.place(rig, skeleton, hand_position)


## A goal the arm does not quite reach: the shoulder comes out towards it, by `most` metres at the most. The viewer's own
## shoulder stays out of sight: past OWN_SHOULDER the arm itself grows longer, which nobody sees from behind it. The bones
## are moved in the posed skeleton only, so nothing is left over in the next frame.
func _reach_out(skeleton: Skeleton3D, side: int, goal: Vector3, most: float) -> void:
	_upper[side] = rig.upper_arm_vec[side]
	_fore[side] = rig.forearm_vec[side]
	_wrist[side] = rig.wrist_vec[side]
	if most <= 0.0:
		return
	var bone: int = rig.upper_arm[side]
	var shoulder: Vector3 = skeleton.get_bone_global_pose(bone).origin
	var missing: float = clampf(goal.distance_to(shoulder) - rig.arm_length(side) * STRAIGHT_ARM, 0.0, most)
	if missing <= 0.0:
		return
	var shift: float = minf(missing, own_shoulder + hands.behind) if hands != null and hands.is_own and rig.has_hands() else missing
	var longer: float = (missing - shift) / 2.0
	if longer > 0.0:
		for part: Array in [[rig.forearm[side], _upper], [rig.hand[side], _wrist]]:
			var way: Vector3 = (part[1] as Array[Vector3])[side].normalized() * longer
			skeleton.set_bone_pose_position(part[0], skeleton.get_bone_pose_position(part[0]) + way)
			(part[1] as Array[Vector3])[side] += way
		_fore[side] += _wrist[side].normalized() * longer
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
	var moved: Vector3 = parent.inverse() * (shoulder.direction_to(goal) * shift)
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + moved)


## Turns the hand to `wanted` (skeleton space; blended in by `amount`) and moves the arm so that the palm, not the
## wrist, stays on `goal`: the wrist goes to the palm point minus the turned hand's own palm offset. Where that would bend
## the wrist further than one bends the elbow goes round for it, and what is still too much the hand gives up.
func _turn_hand(
	skeleton: Skeleton3D, side: int, goal: Vector3, pole: Vector3, weight: float, wanted: Basis, amount: float
) -> void:
	var hand_bone: int = rig.hand[side]
	var forearm_bone: int = rig.forearm[side]
	var now: Basis = skeleton.get_bone_global_pose(hand_bone).basis.orthonormalized()
	var turned: Basis = Basis(now.get_rotation_quaternion().slerp(wanted.get_rotation_quaternion(), amount))
	var shoulder: Vector3 = skeleton.get_bone_global_pose(rig.upper_arm[side]).origin
	for time: int in WRIST_ROUNDS:
		var wrist: Vector3 = goal - turned * rig.palm_in_hand[side]
		var way_out: Vector3 = WristJoint.elbow_pole(
			rig, side, turned, shoulder, wrist, _upper[side].length(), _wrist[side].length(), pole
		)
		solve_limb(skeleton, rig.upper_arm[side], forearm_bone, _upper[side], _wrist[side], wrist, way_out, weight)
		var way: Vector3 = skeleton.get_bone_global_pose(forearm_bone).basis.orthonormalized() * rig.wrist_vec[side].normalized()
		turned = WristJoint.limit(rig, side, turned, way)
	var forearm: Basis = skeleton.get_bone_global_pose(forearm_bone).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(hand_bone, (forearm.inverse() * turned).get_rotation_quaternion())


## The last word on each wrist, whatever posed it: a hand a clip bends too far comes back to what a wrist can do, and the
## arm shares its roll.
func _ease_wrist(skeleton: Skeleton3D, side: int) -> void:
	var forearm: Basis = skeleton.get_bone_global_pose(rig.forearm[side]).basis.orthonormalized()
	var turned: Basis = forearm * Basis(skeleton.get_bone_pose_rotation(rig.hand[side]))
	var allowed: Basis = WristJoint.limit(rig, side, turned, forearm * rig.wrist_vec[side].normalized())
	if not allowed.is_equal_approx(turned):
		skeleton.set_bone_pose_rotation(rig.hand[side], (forearm.inverse() * allowed).get_rotation_quaternion())
	rig.share_roll(skeleton, side)


## Puts the fingers where `shape` has them by `amount`, the rest of the way where the clip leaves a loose hand.
func _pose_fingers(skeleton: Skeleton3D, side: int, shape: PackedFloat32Array, amount: float) -> void:
	var digits: HandRig = rig.digits[side]
	if digits == null:
		return
	var loose: PackedFloat32Array = digits.clip_shape(skeleton) if amount < 1.0 or shape.is_empty() else shape
	digits.apply(skeleton, HandRig.blend(loose, shape, amount) if not shape.is_empty() else loose)


## The angle (radians) of a rotation's twist about a unit axis (swing-twist split).
static func twist_about(rotation: Quaternion, axis: Vector3) -> float:
	var along: float = Vector3(rotation.x, rotation.y, rotation.z).dot(axis)
	return wrapf(2.0 * atan2(along, rotation.w), -PI, PI)


## Where the palms, ankles and hips are now, whether or not this node moved them.
func _measure(skeleton: Skeleton3D) -> void:
	hips_out = rig.to_canon(skeleton.get_bone_global_pose(rig.hips).origin)
	for side: int in 2:
		# The palm bone also moves with the wrist of the animation; a model without hands has none.
		var palm: Vector3 = skeleton.get_bone_global_pose(rig.hand_item[side]).origin if rig.hand_item[side] >= 0 \
			else skeleton.get_bone_global_pose(rig.forearm[side]) * rig.forearm_vec[side]
		hand_position[side] = rig.to_canon(palm)
		var shin: Transform3D = skeleton.get_bone_global_pose(rig.shin[side])
		foot_position[side] = rig.to_canon(shin * rig.shin_vec[side])
		knee_position[side] = rig.to_canon(shin.origin)
		hip_position[side] = rig.to_canon(skeleton.get_bone_global_pose(rig.thigh[side]).origin)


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
