class_name RigMeasure
extends RefCounted
## What a character skeleton looks like, measured from its rest pose: bone indices, segment vectors
## and limb lengths. Nothing is hardcoded for one character: the four models differ in height and width
## (art_source/characters/lowpoly/cast.py BUILD), and every target is scaled by what is measured here.

const LEFT: int = 0
const RIGHT: int = 1
const TALL_HIPS: float = 0.93
## A forearm bone ends in a hand; seen from its elbow the grip is this far (for a character of scale 1).
const HAND_IN_FOREARM: Vector3 = Vector3(0.03, -0.37, 0.0)
## The shin bone starts at the knee; the ankle is this far below it (scale 1). The sole is 0.09 further.
const ANKLE_IN_SHIN: Vector3 = Vector3(0.0, -0.415, 0.0)
const ANKLE_HEIGHT: float = 0.09
## The ball of the foot is this far in front of the ankle (scale 1).
const BALL_AHEAD: float = 0.13

var valid: bool = false
## 1.0 for the tallest character; the others are smaller (hips height over 0.93).
var scale: float = 1.0
var hips: int = -1
var spine: int = -1
var head: int = -1
var upper_arm: Array[int] = [-1, -1]
var forearm: Array[int] = [-1, -1]
var thigh: Array[int] = [-1, -1]
var shin: Array[int] = [-1, -1]
## The segment from a bone's origin to its child joint, in the bone's own frame.
var upper_arm_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var forearm_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var thigh_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var shin_vec: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Rest positions in model space.
var hips_rest: Vector3 = Vector3.ZERO
var shoulder_rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hip_joint_rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var head_rest: Vector3 = Vector3.ZERO
var spine_rest: Vector3 = Vector3.ZERO


static func from_skeleton(skeleton: Skeleton3D) -> RigMeasure:
	var rig: RigMeasure = RigMeasure.new()
	rig.hips = skeleton.find_bone(&"hips")
	rig.spine = skeleton.find_bone(&"spine")
	rig.head = skeleton.find_bone(&"head")
	for side: int in 2:
		var tag: String = "l" if side == LEFT else "r"
		rig.upper_arm[side] = skeleton.find_bone("upper_arm." + tag)
		rig.forearm[side] = skeleton.find_bone("forearm." + tag)
		rig.thigh[side] = skeleton.find_bone("thigh." + tag)
		rig.shin[side] = skeleton.find_bone("shin." + tag)
	var all: Array[int] = [rig.hips, rig.spine, rig.head]
	all.append_array(rig.upper_arm)
	all.append_array(rig.forearm)
	all.append_array(rig.thigh)
	all.append_array(rig.shin)
	if all.has(-1):
		return rig
	rig.hips_rest = skeleton.get_bone_global_rest(rig.hips).origin
	rig.spine_rest = skeleton.get_bone_global_rest(rig.spine).origin
	rig.head_rest = skeleton.get_bone_global_rest(rig.head).origin
	rig.scale = rig.hips_rest.y / TALL_HIPS
	for side: int in 2:
		rig.upper_arm_vec[side] = skeleton.get_bone_rest(rig.forearm[side]).origin
		rig.forearm_vec[side] = _mirror(HAND_IN_FOREARM, side) * rig.scale
		rig.thigh_vec[side] = skeleton.get_bone_rest(rig.shin[side]).origin
		rig.shin_vec[side] = ANKLE_IN_SHIN * rig.scale
		rig.shoulder_rest[side] = skeleton.get_bone_global_rest(rig.upper_arm[side]).origin
		rig.hip_joint_rest[side] = skeleton.get_bone_global_rest(rig.thigh[side]).origin
	rig.valid = true
	return rig


static func _mirror(vector: Vector3, side: int) -> Vector3:
	return vector if side == RIGHT else Vector3(-vector.x, vector.y, vector.z)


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
