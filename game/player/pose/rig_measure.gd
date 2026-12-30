class_name RigMeasure
extends RefCounted
## What a character skeleton looks like, measured from its rest pose: bone indices, segment vectors
## and limb lengths. Nothing is hardcoded for one character: the models differ in height and width, and every
## target is scaled by what is measured here.
##
## Two skeletons are in the game: the older 11-bone rig (Timur the skater: `upper_arm.r`, hands with fingers but no feet, faces -Z)
## and the shared `rig_human` of the other characters (`upper_arm.R`, hands, feet and item bones, faces +Z). Everything
## the planner works with is in one "canonical" space whatever the rig: forward is -Z, the right side is +X, up is +Y.
## `canon` turns skeleton space into canonical space (identity for the old rig, half a turn for the human one).

const LEFT: int = 0
const RIGHT: int = 1
const TALL_HIPS: float = 0.93
## An old-rig forearm bone ends in a hand; seen from its elbow the grip is this far (for a character of scale 1).
const HAND_IN_FOREARM: Vector3 = Vector3(0.03, -0.37, 0.0)
## The old-rig shin bone starts at the knee; the ankle is this far below it (scale 1). The sole is 0.09 further.
const ANKLE_IN_SHIN: Vector3 = Vector3(0.0, -0.415, 0.0)
const ANKLE_HEIGHT: float = 0.09
## The ball of the foot is this far in front of the ankle (scale 1).
const BALL_AHEAD: float = 0.13
## The palm bones of a model without separate fingers, and the feet.
const HAND_ITEM_BONES: Array[StringName] = [&"hand_item.L", &"hand_item.R"]
const FOOT_BONES: Array[StringName] = [&"foot.L", &"foot.R"]
const HAND_BONES: Array[StringName] = [&"hand.L", &"hand.R"]
const TWIST_BONES: Array[StringName] = [&"forearm_twist.L", &"forearm_twist.R"]

var valid: bool = false
## True for the shared rig_human (hands, feet, item bones).
var human: bool = false
## Skeleton space to canonical space (forward -Z, right +X).
var canon: Basis = Basis.IDENTITY
## 1.0 for the tallest character; the others are smaller (hips height over 0.93).
var scale: float = 1.0
var hips: int = -1
var spine: int = -1
## The bone the shoulders hang from: `chest` on the human rig, `spine` on the old one.
var torso: int = -1
var head: int = -1
var upper_arm: Array[int] = [-1, -1]
var forearm: Array[int] = [-1, -1]
var thigh: Array[int] = [-1, -1]
var shin: Array[int] = [-1, -1]
## The human rig's foot bones (-1 on the old rig) and the bones on the palms' skin (-1 on a model without hands).
var foot: Array[int] = [-1, -1]
var hand_item: Array[int] = [-1, -1]
var hand: Array[int] = [-1, -1]
## The finger joints of each hand (null on a model without them).
var digits: Array[HandRig] = [null, null]
## The axis the elbow bends about, in the upper arm's frame: across the body when the arm hangs, thumb ahead.
var hinge: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT]
## The bone that rolls the lower end of the forearm with the hand (-1 on a model without it).
var forearm_twist: Array[int] = [-1, -1]
## The hand bone's origin in the forearm's frame (the wrist): a solve that turns the hand aims the forearm here.
var wrist_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## The middle of the palm's skin in the hand's frame.
var palm_in_hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## The hand's own axes, unit vectors in the hand bone's frame: where the palm faces, where the straight fingers point
## (the bone's +Y) and the thumb's side across the palm. `handed` is +1 or -1: which way round those three are.
var palm_normal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var finger_dir: Array[Vector3] = [Vector3.UP, Vector3.UP]
var thumb_side: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var handed: Array[float] = [1.0, 1.0]
## The hand bone's rotation in the forearm at rest.
var hand_rest: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
## The segment from a bone's origin to its child joint, in the bone's own frame. The forearm's segment ends in the
## palm (the item bone on the human rig), so a solve puts the palm on its target; the shin's ends in the ankle.
var upper_arm_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var forearm_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var thigh_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var shin_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Rest positions in canonical space.
var hips_rest: Vector3 = Vector3.ZERO
var shoulder_rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hip_joint_rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var head_rest: Vector3 = Vector3.ZERO
var spine_rest: Vector3 = Vector3.ZERO
## The torso bone's rest transform in skeleton space (arm targets "in the spine" ride with it).
var torso_rest: Transform3D = Transform3D.IDENTITY


static func from_skeleton(skeleton: Skeleton3D) -> RigMeasure:
	var rig: RigMeasure = RigMeasure.new()
	rig.human = skeleton.find_bone(FOOT_BONES[RIGHT]) >= 0
	rig.canon = Basis(Vector3.UP, PI) if rig.human else Basis.IDENTITY
	rig.hips = skeleton.find_bone(&"hips")
	rig.spine = skeleton.find_bone(&"spine")
	rig.head = skeleton.find_bone(&"head")
	rig.torso = skeleton.find_bone(&"chest") if skeleton.find_bone(&"chest") >= 0 else rig.spine
	for side: int in 2:
		rig.upper_arm[side] = _side_bone(skeleton, "upper_arm", side)
		rig.forearm[side] = _side_bone(skeleton, "forearm", side)
		rig.thigh[side] = _side_bone(skeleton, "thigh", side)
		rig.shin[side] = _side_bone(skeleton, "shin", side)
		rig.foot[side] = skeleton.find_bone(FOOT_BONES[side]) if rig.human else -1
		rig.hand_item[side] = skeleton.find_bone(HandRig.PALM_BONES[side])
		if rig.hand_item[side] < 0:
			rig.hand_item[side] = skeleton.find_bone(HAND_ITEM_BONES[side])
	var all: Array[int] = [rig.hips, rig.spine, rig.head, rig.torso]
	all.append_array(rig.upper_arm)
	all.append_array(rig.forearm)
	all.append_array(rig.thigh)
	all.append_array(rig.shin)
	if rig.human:
		all.append_array(rig.foot)
		all.append_array(rig.hand_item)
	if all.has(-1):
		return rig
	rig.hips_rest = rig.canon * skeleton.get_bone_global_rest(rig.hips).origin
	rig.spine_rest = rig.canon * skeleton.get_bone_global_rest(rig.spine).origin
	rig.head_rest = rig.canon * skeleton.get_bone_global_rest(rig.head).origin
	rig.torso_rest = skeleton.get_bone_global_rest(rig.torso)
	rig.scale = rig.hips_rest.y / TALL_HIPS
	for side: int in 2:
		rig.upper_arm_vec[side] = skeleton.get_bone_rest(rig.forearm[side]).origin
		rig.thigh_vec[side] = skeleton.get_bone_rest(rig.shin[side]).origin
		# Hand bones: the human rig, and the skater (the older rig with hands added).
		if rig.hand_item[side] >= 0:
			var forearm_rest: Transform3D = skeleton.get_bone_global_rest(rig.forearm[side])
			var palm: Vector3 = skeleton.get_bone_global_rest(rig.hand_item[side]).origin
			rig.forearm_vec[side] = forearm_rest.affine_inverse() * palm
			rig._measure_hand(skeleton, side)
		else:
			rig.forearm_vec[side] = _mirror(HAND_IN_FOREARM, side) * rig.scale
		if rig.human:
			var shin_rest: Transform3D = skeleton.get_bone_global_rest(rig.shin[side])
			rig.shin_vec[side] = shin_rest.affine_inverse() * skeleton.get_bone_global_rest(rig.foot[side]).origin
		else:
			rig.shin_vec[side] = ANKLE_IN_SHIN * rig.scale
		rig.shoulder_rest[side] = rig.canon * skeleton.get_bone_global_rest(rig.upper_arm[side]).origin
		rig.hip_joint_rest[side] = rig.canon * skeleton.get_bone_global_rest(rig.thigh[side]).origin
	rig.valid = true
	return rig


## A hand: its wrist, the way its palm faces and its fingers and thumb point (the palm bone lies on the palm's skin, +Y to
## the fingers, +Z out of the palm).
func _measure_hand(skeleton: Skeleton3D, side: int) -> void:
	digits[side] = HandRig.find(skeleton, side)
	if digits[side] == null:
		return
	hand[side] = skeleton.find_bone(HAND_BONES[side])
	var placed: Transform3D = skeleton.get_bone_global_rest(hand[side])
	var palm: Transform3D = placed.affine_inverse() * skeleton.get_bone_global_rest(hand_item[side])
	wrist_vec[side] = skeleton.get_bone_global_rest(forearm[side]).affine_inverse() * placed.origin
	palm_in_hand[side] = palm.origin
	forearm_twist[side] = skeleton.find_bone(TWIST_BONES[side])
	var along: Vector3 = upper_arm_vec[side].normalized()
	var across_body: Vector3 = skeleton.get_bone_global_rest(upper_arm[side]).basis.orthonormalized().inverse() * to_skeleton(Vector3.RIGHT)
	hinge[side] = (across_body - along * across_body.dot(along)).normalized()
	hand_rest[side] = skeleton.get_bone_rest(hand[side]).basis.get_rotation_quaternion()
	palm_normal[side] = palm.basis.z.normalized()
	finger_dir[side] = palm.basis.y.normalized()
	var across: Vector3 = palm.basis.x.normalized()
	var knuckles: PackedInt32Array = digits[side].bones
	var to_thumb: Vector3 = placed.affine_inverse() * (
		skeleton.get_bone_global_rest(knuckles[3]).origin - skeleton.get_bone_global_rest(knuckles[12]).origin + placed.origin
	)
	thumb_side[side] = across if across.dot(to_thumb) > 0.0 else -across
	handed[side] = signf(thumb_side[side].dot(finger_dir[side].cross(palm_normal[side])))


## The hand's rotation (skeleton space) whose palm faces `normal` and whose thumb side is `thumb_way` (unit, skeleton
## space; `thumb_way` is made square to `normal`). The fingers then point where this hand's build sends them.
func hand_basis(side: int, normal: Vector3, thumb_way: Vector3) -> Basis:
	var n: Vector3 = normal.normalized()
	var u: Vector3 = (thumb_way - n * thumb_way.dot(n)).normalized()
	if u.length() < 0.001:
		u = n.cross(Vector3.UP).normalized()
	# (u, f, n) keeps the hand's own handedness: f = handed * (n x u).
	var f: Vector3 = n.cross(u) * handed[side]
	var wanted: Basis = Basis(u, f, n)
	var local: Basis = Basis(thumb_side[side], finger_dir[side], palm_normal[side])
	return (wanted * local.inverse()).orthonormalized()


## How a hand is bent against its forearm in the pose the skeleton has now (radians): x towards the palm, y towards the
## thumb, z rolled against the forearm's lower end, all from the rest pose. All zero: one straight line from the elbow to the knuckles.
func wrist_bend(skeleton: Skeleton3D, side: int) -> Vector3:
	var way: Vector3 = wrist_vec[side].normalized()
	var bend: Vector3 = bend_of(side, skeleton.get_bone_pose_rotation(hand[side]), way)
	if forearm_twist[side] >= 0:
		bend.z = wrapf(bend.z - InteractionPose.twist_about(skeleton.get_bone_pose_rotation(forearm_twist[side]), way), -PI, PI)
	return bend


## The same for a hand bone's local rotation `turned`, the forearm running along `way` (unit, the forearm's frame).
func bend_of(side: int, turned: Quaternion, way: Vector3) -> Vector3:
	var bend: Vector2 = bend_from(side, Basis(turned).inverse() * way)
	var from_rest: Quaternion = hand_rest[side].inverse() * turned
	return Vector3(bend.x, bend.y, InteractionPose.twist_about(from_rest, hand_rest[side].inverse() * way))


## The two bends when the forearm runs along `back` seen from the hand (unit, the hand bone's frame).
func bend_from(side: int, back: Vector3) -> Vector2:
	return Vector2(
		-atan2(back.dot(palm_normal[side]), back.dot(finger_dir[side])),
		-asin(clampf(back.dot(thumb_side[side]), -1.0, 1.0))
	)


## The last word on a wrist, whatever posed it (a solve, a clip): a hand bent too far comes back to what a wrist can do, and
## the arm shares its roll. Call it once, when the arm is where it is going to be.
func ease_wrist(skeleton: Skeleton3D, side: int) -> void:
	var fore: Basis = skeleton.get_bone_global_pose(forearm[side]).basis.orthonormalized()
	var turned: Basis = fore * Basis(skeleton.get_bone_pose_rotation(hand[side]))
	var allowed: Basis = WristJoint.limit(self, side, turned, fore * wrist_vec[side].normalized())
	if not allowed.is_equal_approx(turned):
		skeleton.set_bone_pose_rotation(hand[side], (fore.inverse() * allowed).get_rotation_quaternion())
	share_roll(skeleton, side)


## Shares the roll of a posed hand out over the arm (WristJoint): the upper arm, the elbow and the forearm go along with it,
## and the hand stays exactly where it is. Nothing is left that only the wrist would do.
func share_roll(skeleton: Skeleton3D, side: int) -> void:
	if forearm_twist[side] >= 0:
		skeleton.reset_bone_pose(forearm_twist[side])
	var elbow: Transform3D = skeleton.get_bone_global_pose(forearm[side])
	var above: Transform3D = skeleton.get_bone_global_pose(upper_arm[side])
	var fore: Basis = elbow.basis.orthonormalized()
	var axis: Vector3 = wrist_vec[side].normalized()
	var way: Vector3 = (elbow.origin - above.origin).normalized()
	var shoulder: float = WristJoint.shoulder_roll(above.basis.orthonormalized() * hinge[side], way, fore * axis)
	var roll: float = WristJoint.shared_roll(wrist_bend(skeleton, side).z, shoulder, side)
	if absf(roll) < 0.001:
		return
	var turned: Basis = skeleton.get_bone_global_pose(hand[side]).basis.orthonormalized()
	var upper: float = roll * WristJoint.UPPER_SHARE
	skeleton.set_bone_pose_rotation(
		upper_arm[side], skeleton.get_bone_pose_rotation(upper_arm[side]) * Quaternion(upper_arm_vec[side].normalized(), upper)
	)
	fore *= Basis(axis, upper + roll * WristJoint.ELBOW_SHARE)
	var rolled: Basis = skeleton.get_bone_global_pose(upper_arm[side]).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(forearm[side], (rolled.inverse() * fore).get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(hand[side], (fore.inverse() * turned).get_rotation_quaternion())
	if forearm_twist[side] >= 0:
		var rest: Quaternion = skeleton.get_bone_rest(forearm_twist[side]).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(forearm_twist[side], Quaternion(axis, roll * WristJoint.FOREARM_SHARE) * rest)


## True for a rig whose hands can turn and close (the five player and cashier models).
func has_hands() -> bool:
	return hand[RIGHT] >= 0 and hand[LEFT] >= 0


## `upper_arm.r` on the old rig, `upper_arm.R` on the human one.
static func _side_bone(skeleton: Skeleton3D, base: String, side: int) -> int:
	var lower: int = skeleton.find_bone("%s.%s" % [base, "l" if side == LEFT else "r"])
	return lower if lower >= 0 else skeleton.find_bone("%s.%s" % [base, "L" if side == LEFT else "R"])


static func _mirror(vector: Vector3, side: int) -> Vector3:
	return vector if side == RIGHT else Vector3(-vector.x, vector.y, vector.z)


## A canonical point or direction in skeleton space.
func to_skeleton(canonical: Vector3) -> Vector3:
	return canon.inverse() * canonical


## A skeleton-space point or direction in canonical space.
func to_canon(skeleton_space: Vector3) -> Vector3:
	return canon * skeleton_space


## A rotation written in canonical space, as the same rotation of skeleton space.
func basis_to_skeleton(canonical: Basis) -> Basis:
	return canon.inverse() * canonical * canon


## Where a node is drawn this frame. With physics interpolation on, a body moved on physics ticks is drawn between two
## ticks, and its `global_transform` read outside a tick is the newer tick, up to a tick's travel ahead of the picture:
## anything placed from it each frame (a hand on a camera-driven target, an item in that hand) stutters at the beat of
## the two rates. Inside a physics tick both are the same.
static func shown(node: Node3D) -> Transform3D:
	if node.is_inside_tree() and not Engine.is_in_physics_frame() and node.is_physics_interpolated_and_enabled():
		return node.get_global_transform_interpolated()
	return node.global_transform


## World space to canonical space, for a skeleton placed in the world.
func world_to_canon(skeleton: Skeleton3D) -> Transform3D:
	return Transform3D(canon, Vector3.ZERO) * skeleton.global_transform.affine_inverse()


func arm_length(side: int = RIGHT) -> float:
	return upper_arm_vec[side].length() + forearm_vec[side].length()


func leg_length(side: int = RIGHT) -> float:
	return thigh_vec[side].length() + shin_vec[side].length()


## The hips-to-shoulder distance: how long the trunk is.
func trunk_length() -> float:
	return (shoulder_rest[RIGHT] + shoulder_rest[LEFT]).y * 0.5 - hips_rest.y


## How far above the hips bone the seat surface is when sitting (the thigh root is a bit lower).
func seat_depth() -> float:
	return (hips_rest.y - hip_joint_rest[RIGHT].y) + 0.085 * scale


func ankle_drop() -> float:
	return ANKLE_HEIGHT * scale


func ball_ahead() -> float:
	return BALL_AHEAD * scale
