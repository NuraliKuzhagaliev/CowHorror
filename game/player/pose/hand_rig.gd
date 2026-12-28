class_name HandRig
extends RefCounted
## The fingers of a character: five digits of three joints each (art_source/characters/hands/build_hands.py puts the same
## hand on every model). A hand's shape is 16 angles in radians: digit by digit from the thumb to the little finger, each
## from the knuckle to the tip (0 is straight, more closes towards the palm), then how far the thumb swings sideways.
## In each digit bone +Y runs along the digit and turning about +X closes it, on both hands.

const DIGITS: Array[StringName] = [&"thumb", &"index", &"middle", &"ring", &"little"]
const JOINTS: int = 3
const COUNT: int = 16
const THUMB_SWING: int = 15
const PALM_BONES: Array[StringName] = [&"palm.L", &"palm.R"]
## How far each joint is bent in the model's rest pose (degrees): the same numbers as in build_hands.py.
const REST: Dictionary[StringName, Vector3] = {
	&"thumb": Vector3(0.0, 8.0, 10.0), &"index": Vector3(12.0, 20.0, 10.0), &"middle": Vector3(15.0, 24.0, 12.0),
	&"ring": Vector3(18.0, 27.0, 13.0), &"little": Vector3(20.0, 28.0, 14.0),
}
## The old clips bend one bone for all four fingers: each joint takes this share of that bend.
const CLIP_SHARE: Vector3 = Vector3(0.55, 0.65, 0.35)

## The digit bones of one side (DIGITS x JOINTS), their rest rotations, and the one `fingers` bone the clips move.
var bones: PackedInt32Array = PackedInt32Array()
var _rests: Array[Quaternion] = []
var _clip_bone: int = -1
var _clip_rest: Quaternion = Quaternion.IDENTITY
var _clip_axis: Vector3 = Vector3.RIGHT


## The hand of one side, or null when the model has no separate fingers.
static func find(skeleton: Skeleton3D, side: int) -> HandRig:
	var hand: HandRig = HandRig.new()
	var tag: String = "L" if side == RigMeasure.LEFT else "R"
	for digit: StringName in DIGITS:
		for joint: int in JOINTS:
			var bone: int = skeleton.find_bone("%s%d.%s" % [digit, joint + 1, tag])
			if bone < 0:
				return null
			hand.bones.append(bone)
			hand._rests.append(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	hand._clip_bone = skeleton.find_bone("fingers." + tag)
	if hand._clip_bone >= 0:
		var palm: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(PALM_BONES[side]))
		var rest: Transform3D = skeleton.get_bone_global_rest(hand._clip_bone)
		hand._clip_rest = skeleton.get_bone_rest(hand._clip_bone).basis.get_rotation_quaternion()
		# Turning about (fingers x palm) takes the fingers to the palm.
		hand._clip_axis = (rest.basis.inverse() * palm.basis.y.cross(palm.basis.z)).normalized()
	return hand


## An idle hand: hanging loose, half open.
static func relaxed() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for digit: StringName in DIGITS:
		for joint: int in JOINTS:
			out.append(deg_to_rad(REST[digit][joint]))
	out.append(0.0)
	return out


## A shape written as degrees per finger joint (the same for all four fingers) and for the thumb.
static func shape(finger: Vector3, thumb: Vector3, swing: float = 0.0) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for digit: int in DIGITS.size():
		var bend: Vector3 = thumb if digit == 0 else finger
		for joint: int in JOINTS:
			out.append(deg_to_rad(bend[joint]))
	out.append(deg_to_rad(swing))
	return out


## An open palm laid against something (a wall, a door's panel).
static func open_palm() -> PackedFloat32Array:
	return shape(Vector3(-6.0, 4.0, 3.0), Vector3(-8.0, 4.0, 4.0), -10.0)


## The index finger out, the others closed: a button, a key of a till.
static func pointing() -> PackedFloat32Array:
	var out: PackedFloat32Array = shape(Vector3(70.0, 85.0, 45.0), Vector3(25.0, 30.0, 30.0), 0.0)
	out[3] = deg_to_rad(6.0)
	out[4] = deg_to_rad(10.0)
	out[5] = deg_to_rad(6.0)
	return out


## The palm cupped, the fingers half closed: reaching for something to take it.
static func cupped() -> PackedFloat32Array:
	return shape(Vector3(26.0, 34.0, 20.0), Vector3(8.0, 14.0, 14.0), 0.0)


static func blend(from: PackedFloat32Array, to: PackedFloat32Array, amount: float) -> PackedFloat32Array:
	if from.size() != COUNT:
		return to
	if to.size() != COUNT or amount <= 0.0:
		return from
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(COUNT)
	for i: int in COUNT:
		out[i] = lerpf(from[i], to[i], amount)
	return out


## A joint's rotation at an angle from straight.
func joint_rotation(index: int, angle: float, swing: float = 0.0) -> Quaternion:
	var digit: StringName = DIGITS[index / JOINTS]
	var straight: Quaternion = _rests[index] * Quaternion(Vector3.RIGHT, -deg_to_rad(REST[digit][index % JOINTS]))
	if index == 0 and not is_zero_approx(swing):
		straight *= Quaternion(Vector3.BACK, swing)
	return straight * Quaternion(Vector3.RIGHT, angle)


## The loose hand as the clip wants it: at rest, closed by as much as the clip bends its one finger bone.
func clip_shape(skeleton: Skeleton3D) -> PackedFloat32Array:
	var out: PackedFloat32Array = relaxed()
	if _clip_bone < 0:
		return out
	var turned: Quaternion = _clip_rest.inverse() * skeleton.get_bone_pose_rotation(_clip_bone)
	var bend: float = wrapf(2.0 * atan2(Vector3(turned.x, turned.y, turned.z).dot(_clip_axis), turned.w), -PI, PI)
	bend = clampf(bend, deg_to_rad(-20.0), deg_to_rad(110.0))
	for digit: int in range(1, DIGITS.size()):
		for joint: int in JOINTS:
			out[digit * JOINTS + joint] += bend * CLIP_SHARE[joint]
	return out


## A loose hand closes by so much more than the clip has it (radians): the half fist of somebody who runs.
func close(skeleton: Skeleton3D, by: float) -> void:
	if _clip_bone >= 0:
		skeleton.set_bone_pose_rotation(_clip_bone, skeleton.get_bone_pose_rotation(_clip_bone) * Quaternion(_clip_axis, by))


func apply(skeleton: Skeleton3D, angles: PackedFloat32Array) -> void:
	for index: int in bones.size():
		skeleton.set_bone_pose_rotation(bones[index], joint_rotation(index, angles[index], angles[THUMB_SWING]))
