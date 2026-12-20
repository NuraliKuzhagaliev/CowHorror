class_name SittingPose
extends CarriedPose
## Somebody who sits on a bench turned to the one beside them, on top of the idle clip (which keeps the breathing): the
## hands reach `clasp`, the face looks at `face` (both in the world). Made for `rig_human`.

## How the turn to the other is shared out between the bones (radians).
const TURN_SPINE: float = 0.22
const TURN_CHEST: float = 0.24
const LEAN_BACK: float = 0.06
## The neck takes this part of what the head still has to turn, and the head never turns further than this on the body.
const NECK_SHARE: float = 0.4
const HEAD_LIMIT: float = 1.15
const TILT_LIMIT: float = 0.35
## From the wrist to the middle of the palm, and the two hands of one person one above the other.
const PALM: float = 0.075
const HANDS_APART: float = 0.035
const NOD: float = 0.07
const NOD_RATE: float = 6.5

## Where the other one sits: 1 to the model's left (+X), -1 to its right.
var beside: float = 1.0
## The knees together (0) or apart (1).
var knees_apart: float = 1.0
var clasp: Vector3 = Vector3.ZERO
var face: Vector3 = Vector3.ZERO
## 0 to 1: speaks now.
var speaking: float = 0.0

## The fingers closed round the other's hand.
var _hands: Array[HandRig] = []
var _closed: PackedFloat32Array = HandRig.shape(Vector3(48.0, 55.0, 28.0), Vector3(20.0, 24.0, 20.0))


func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	super(skeleton, faces_back)
	for index: int in skeleton.get_bone_count():
		var key: String = skeleton.get_bone_name(index).to_lower()
		if key in ["foot.r", "foot.l"]:
			_bones[StringName(key)] = index
	for side: int in 2:
		var hand: HandRig = HandRig.find(skeleton, side)
		if hand != null:
			_hands.append(hand)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	clock += delta
	var side_axis: Vector3 = Vector3.UP.cross(_forward).normalized()
	_turn(skeleton, &"spine", side_axis, -LEAN_BACK)
	_turn(skeleton, &"spine", Vector3.UP, TURN_SPINE * beside)
	_turn(skeleton, &"chest", Vector3.UP, TURN_CHEST * beside)
	_look(skeleton, side_axis)
	var to: Vector3 = skeleton.global_transform.affine_inverse() * clasp
	for tag: String in ["r", "l"]:
		var out: Vector3 = Vector3.RIGHT * signf(skeleton.get_bone_global_rest(bone(StringName("upper_arm." + tag))).origin.x)
		_sit_leg(skeleton, tag, out)
		_reach(skeleton, tag, to, out)
	for hand: HandRig in _hands:
		hand.apply(skeleton, _closed)


## Thighs along the seat, a little to the other one; the shins down to the ground.
func _sit_leg(skeleton: Skeleton3D, tag: String, out: Vector3) -> void:
	var toward: Vector3 = Vector3.RIGHT * beside * 0.22
	_aim(skeleton, StringName("thigh." + tag), StringName("shin." + tag), (_forward + out * lerpf(-0.04, 0.16, knees_apart) + toward + Vector3.DOWN * 0.06).normalized(), 1.0)
	_aim(skeleton, StringName("shin." + tag), StringName("foot." + tag), (Vector3.DOWN + _forward * 0.06 + out * 0.03).normalized(), 1.0)


func _look(skeleton: Skeleton3D, side_axis: Vector3) -> void:
	var head: int = bone(&"head")
	var to: Vector3 = skeleton.global_transform.affine_inverse() * face - skeleton.get_bone_global_pose(head).origin
	var body_yaw: float = (TURN_SPINE + TURN_CHEST) * beside
	var yaw: float = clampf(_forward.signed_angle_to(Vector3(to.x, 0.0, to.z).normalized(), Vector3.UP) - body_yaw, -HEAD_LIMIT, HEAD_LIMIT)
	var tilt: float = clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -TILT_LIMIT, TILT_LIMIT)
	tilt += NOD * speaking * sin(clock * NOD_RATE) + 0.02 * sin(clock * 0.7 + phase)
	var axis: Vector3 = side_axis.rotated(Vector3.UP, body_yaw + yaw)
	for key: StringName in [&"neck", &"head"]:
		var share: float = NECK_SHARE if key == &"neck" else 1.0 - NECK_SHARE
		_turn(skeleton, key, Vector3.UP, yaw * share)
		_turn(skeleton, key, axis, tilt * share)


## Both hands to the clasp: the far arm comes over, the near one lies under it.
func _reach(skeleton: Skeleton3D, tag: String, to: Vector3, out: Vector3) -> void:
	var upper: int = bone(StringName("upper_arm." + tag))
	var fore: int = bone(StringName("forearm." + tag))
	var root: Vector3 = skeleton.get_bone_global_pose(upper).origin
	var elbow_now: Vector3 = skeleton.get_bone_global_pose(fore).origin
	var first: float = root.distance_to(elbow_now)
	var second: float = elbow_now.distance_to(skeleton.get_bone_global_pose(bone(StringName("hand." + tag))).origin)
	var is_far: bool = out.x * beside < 0.0
	var goal: Vector3 = to + Vector3.UP * HANDS_APART * (1.0 if is_far else -1.0)
	goal -= (goal - root).normalized() * PALM
	var elbow: Vector3 = GiantStride.solve(root, goal, (Vector3.DOWN + out * 0.45 - _forward * 0.3).normalized(), first, second)
	_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (elbow - root).normalized(), 1.0)
	_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (goal - skeleton.get_bone_global_pose(fore).origin).normalized(), 1.0)
