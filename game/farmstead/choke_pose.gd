class_name ChokePose
extends CarriedPose
## Somebody who hangs by the neck from the farmer's hand (`FarmChoke`), on both rigs: both hands pull at his wrist and
## the legs kick, weaker and weaker; then the neck breaks and everything hangs.

const HEAD_BACK: float = 0.3
const SNAP_ROLL: float = 0.95
const SNAP_TURN: float = 0.55
const KNEE: float = 0.35

## 0 to 1: how hard the legs kick.
var struggle: float = 0.0
## 0 to 1: the hands are at `grip_at` (the world).
var grip: float = 0.0
var grip_at: Vector3 = Vector3.ZERO
## 0 to 1: the chin is pushed up by his hand.
var chin: float = 0.0
## 0 to 1: the neck is broken; a little over 1 in the jerk itself.
var snapped_neck: float = 0.0
## 0 to 1: every limb hangs straight down.
var hang: float = 0.0


func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	super(skeleton, faces_back)
	for index: int in skeleton.get_bone_count():
		var key: String = skeleton.get_bone_name(index).to_lower()
		if key in ["foot.r", "foot.l"]:
			_bones[StringName(key)] = index


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	clock += delta
	var side_axis: Vector3 = Vector3.UP.cross(_forward).normalized()
	_turn(skeleton, &"chest", side_axis, (-0.12 + 0.05 * sin(clock * 9.0)) * struggle)
	_pose_head(skeleton, side_axis)
	var to: Vector3 = skeleton.global_transform.affine_inverse() * grip_at
	for side: int in 2:
		var tag: String = "r" if side == 0 else "l"
		var upper: int = bone(StringName("upper_arm." + tag))
		var out: Vector3 = Vector3.RIGHT * signf(skeleton.get_bone_global_rest(upper).origin.x)
		_pose_leg(skeleton, side, tag, out, side_axis)
		_hang_arm(skeleton, tag, out)
		if grip > 0.0:
			_grab(skeleton, tag, upper, to + out * 0.05, out)


func _pose_head(skeleton: Skeleton3D, side_axis: Vector3) -> void:
	var has_neck: bool = bone(&"neck") >= 0
	for key: StringName in [&"neck", &"head"]:
		var share: float = 0.5 if has_neck else 1.0
		_turn(skeleton, key, side_axis, (-HEAD_BACK * chin * (1.0 - snapped_neck) + 0.3 * snapped_neck) * share)
		_turn(skeleton, key, Vector3.UP, (SNAP_TURN * snapped_neck + 0.06 * sin(clock * 13.0) * struggle) * share)
		_turn(skeleton, key, _forward, SNAP_ROLL * snapped_neck * share)


## Out of step with each other, with a pause now and then: somebody who looks for the ground.
func _pose_leg(skeleton: Skeleton3D, side: int, tag: String, out: Vector3, side_axis: Vector3) -> void:
	var late: float = 0.0 if side == 0 else 2.4
	var beat: float = sin(clock * 8.3 + phase + late) * (0.7 + 0.3 * sin(clock * 2.1 + late))
	var thigh: StringName = StringName("thigh." + tag)
	var straight: float = maxf(hang, 0.35 * struggle)
	_aim(skeleton, thigh, StringName("shin." + tag), (Vector3.DOWN + out * 0.07 + _forward * 0.06).normalized(), straight)
	_aim(skeleton, StringName("shin." + tag), StringName("foot." + tag), (Vector3.DOWN + out * 0.03 - _forward * 0.1).normalized(), hang)
	_turn(skeleton, thigh, side_axis, -0.55 * beat * struggle)
	_turn(skeleton, StringName("shin." + tag), side_axis, (KNEE + 0.55 * maxf(-beat, 0.0)) * struggle)
	_turn(skeleton, StringName("foot." + tag), side_axis, 0.65 * maxf(hang, struggle))


func _hang_arm(skeleton: Skeleton3D, tag: String, out: Vector3) -> void:
	if hang <= 0.0:
		return
	_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (Vector3.DOWN + out * 0.12).normalized(), hang)
	_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (Vector3.DOWN + out * 0.04 + _forward * 0.1).normalized(), hang)


## A hand at his wrist, the elbow out and down.
func _grab(skeleton: Skeleton3D, tag: String, upper: int, to: Vector3, out: Vector3) -> void:
	var fore: int = bone(StringName("forearm." + tag))
	var hand: int = bone(StringName("hand." + tag))
	if fore < 0 or hand < 0:
		return
	var root: Vector3 = skeleton.get_bone_global_pose(upper).origin
	var elbow_now: Vector3 = skeleton.get_bone_global_pose(fore).origin
	var first: float = root.distance_to(elbow_now)
	var second: float = elbow_now.distance_to(skeleton.get_bone_global_pose(hand).origin)
	var elbow: Vector3 = GiantStride.solve(root, to, (out * 0.9 + Vector3.DOWN + _forward * 0.3).normalized(), first, second)
	_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (elbow - root).normalized(), grip)
	_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (to - skeleton.get_bone_global_pose(fore).origin).normalized(), grip)
