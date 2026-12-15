class_name RigMeasure
extends RefCounted
## What a character skeleton looks like, measured from its rest pose: bone indices, segment vectors
## and limb lengths. Nothing is hardcoded for one character: the models differ in height and width, and every
## target is scaled by what is measured here.
##
## Two skeletons are in the game: the older 11-bone rig (Timur the skater: `upper_arm.r`, no hands or feet, faces -Z)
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
## The human rig's palm bones (where an item sits) and feet.
const HAND_ITEM_BONES: Array[StringName] = [&"hand_item.L", &"hand_item.R"]
const FOOT_BONES: Array[StringName] = [&"foot.L", &"foot.R"]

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
## The human rig's foot bones and palm (item) bones (-1 on the old rig).
var foot: Array[int] = [-1, -1]
var hand_item: Array[int] = [-1, -1]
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
	rig.human = skeleton.find_bone(HAND_ITEM_BONES[RIGHT]) >= 0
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
		rig.hand_item[side] = skeleton.find_bone(HAND_ITEM_BONES[side]) if rig.human else -1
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
		if rig.human:
			var forearm_rest: Transform3D = skeleton.get_bone_global_rest(rig.forearm[side])
			var palm: Vector3 = skeleton.get_bone_global_rest(rig.hand_item[side]).origin
			rig.forearm_vec[side] = forearm_rest.affine_inverse() * palm
			var shin_rest: Transform3D = skeleton.get_bone_global_rest(rig.shin[side])
			rig.shin_vec[side] = shin_rest.affine_inverse() * skeleton.get_bone_global_rest(rig.foot[side]).origin
		else:
			rig.forearm_vec[side] = _mirror(HAND_IN_FOREARM, side) * rig.scale
			rig.shin_vec[side] = ANKLE_IN_SHIN * rig.scale
		rig.shoulder_rest[side] = rig.canon * skeleton.get_bone_global_rest(rig.upper_arm[side]).origin
		rig.hip_joint_rest[side] = rig.canon * skeleton.get_bone_global_rest(rig.thigh[side]).origin
	rig.valid = true
	return rig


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
