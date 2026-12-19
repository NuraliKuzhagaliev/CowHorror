class_name CarriedPose
extends KillPose
## The body of somebody the farmer has in his hands (`CarrySeat`), on both rigs: folded over his shoulder with the arms
## hanging down his back and the legs kicking on his chest, or held up by the neck, clutching at his hand.

const FOLD: float = 2.05
const KICK_RATE: float = 7.0

## 0 upright, 1 folded over the shoulder.
var fold: float = 0.0
## 0 to 1: hanging from his hand.
var held_up: float = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or (fold <= 0.0 and held_up <= 0.0):
		return
	clock += delta
	var side_axis: Vector3 = Vector3.UP.cross(_forward).normalized()
	var kick: float = sin(clock * KICK_RATE + phase)
	var kick_late: float = sin(clock * KICK_RATE * 0.87 + phase + 2.1)
	if fold > 0.0:
		var has_chest: bool = bone(&"chest") >= 0
		_turn(skeleton, &"spine", side_axis, FOLD * fold * (0.65 if has_chest else 1.0))
		_turn(skeleton, &"chest", side_axis, FOLD * fold * 0.35)
		_turn(skeleton, &"neck", side_axis, (-0.35 + 0.08 * kick_late) * fold)
	for side: int in 2:
		var tag: String = "r" if side == 0 else "l"
		var out: Vector3 = Vector3.RIGHT * signf(skeleton.get_bone_global_rest(bone(StringName("upper_arm." + tag))).origin.x)
		var beat: float = kick if side == 0 else kick_late
		if fold > 0.0:
			_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (Vector3.DOWN + out * 0.25 + _forward * (0.15 + 0.2 * beat)).normalized(), fold)
			_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (Vector3.DOWN + out * 0.1 + _forward * 0.15 * beat).normalized(), fold)
			_aim(skeleton, StringName("thigh." + tag), StringName("shin." + tag), (Vector3.DOWN - _forward * (0.5 + 0.2 * beat)).normalized(), fold)
			_turn(skeleton, StringName("shin." + tag), side_axis, (0.35 + 0.35 * beat) * fold)
		if held_up > 0.0:
			_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (Vector3.DOWN * 0.35 + out * 0.45 + _forward).normalized(), held_up)
			_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (Vector3.UP * 1.2 - out * 0.45 + _forward * 0.35).normalized(), held_up)
			_turn(skeleton, StringName("thigh." + tag), side_axis, -0.3 * beat * held_up)
			_turn(skeleton, StringName("shin." + tag), side_axis, (0.45 + 0.4 * beat) * held_up)
	if held_up > 0.0:
		_turn(skeleton, &"neck" if bone(&"neck") >= 0 else &"head", side_axis, -0.3 * held_up)


func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	super(skeleton, faces_back)
	for index: int in skeleton.get_bone_count():
		var key: String = skeleton.get_bone_name(index).to_lower()
		if key in ["hand.r", "hand.l"]:
			_bones[StringName(key)] = index


func _aim(skeleton: Skeleton3D, key: StringName, child: StringName, wanted: Vector3, weight: float) -> void:
	var index: int = bone(key)
	if index < 0 or bone(child) < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(index)
	var now: Vector3 = skeleton.get_bone_global_pose(bone(child)).origin - pose.origin
	if now.length() < 0.001:
		return
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now.normalized(), wanted), clampf(weight, 0.0, 1.0))) * pose.basis
	skeleton.set_bone_global_pose(index, pose)
