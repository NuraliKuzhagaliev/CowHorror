class_name TakenPose
extends KillPose
## The friend's body while the tentacle has him (TreeTaking), on top of whatever clip plays: the pose of the kill scene
## (a torn arm, the struggle) plus what being dragged by one leg needs. The held leg is pulled straight towards the limb,
## the free one kicks, the arm that is left claws at the ground ahead of him and the head is up, screaming.

const CLAW_RATE: float = 5.5
const KICK_RATE: float = 8.0

## 0 nothing, 1 lying on his belly with the arm reaching past his head.
var claw: float = 0.0
## 0 nothing, 1 the right leg points along `hold_toward` (a world direction).
var hold: float = 0.0
var hold_toward: Vector3 = Vector3.DOWN


func _process_modification_with_delta(delta: float) -> void:
	super(delta)
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or (claw <= 0.0 and hold <= 0.0):
		return
	var up: Vector3 = Vector3.UP
	var right: Vector3 = up.cross(_forward).normalized()
	if claw > 0.0:
		# The chest off the ground and the face up.
		_turn(skeleton, &"chest", right, -0.22 * claw)
		_turn(skeleton, &"neck", right, -0.55 * claw)
		_turn(skeleton, &"head", right, -0.45 * claw)
		for side: int in 2:
			if gone.has(arm_part(side)):
				continue
			var tag: String = "r" if side == 0 else "l"
			var out: Vector3 = _side_of(skeleton, StringName("upper_arm." + tag))
			var stroke: float = 0.5 + 0.5 * sin(clock * CLAW_RATE + phase + PI * float(side))
			var far: Vector3 = (up + out * 0.25 + _forward * 0.12).normalized()
			var near: Vector3 = (up * 0.25 + out + _forward * 0.15).normalized()
			_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), far.slerp(near, stroke * 0.7), claw)
			_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (up + _forward * 0.25 * stroke).normalized(), claw)
		var kick: float = sin(clock * KICK_RATE + phase)
		_turn(skeleton, &"thigh.l", right, 0.35 * kick * claw)
		_turn(skeleton, &"shin.l", right, (0.5 + 0.5 * kick) * claw)
	if hold > 0.0:
		var pull_way: Vector3 = (skeleton.global_basis.inverse() * hold_toward).normalized()
		_aim(skeleton, &"thigh.r", &"shin.r", pull_way, hold)
		_aim(skeleton, &"shin.r", &"foot.r", pull_way, hold)
	for index: int in skeleton.get_bone_count():
		_final[index] = skeleton.get_bone_global_pose(index)


func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	super(skeleton, faces_back)
	for index: int in skeleton.get_bone_count():
		var key: String = skeleton.get_bone_name(index).to_lower()
		if key in ["hand.r", "hand.l", "foot.r", "foot.l"]:
			_bones[StringName(key)] = index


## Where a joint is in the world, as last drawn.
func joint(key: StringName) -> Vector3:
	var skeleton: Skeleton3D = get_skeleton()
	return skeleton.global_transform * final_pose(skeleton, bone(key)).origin


## The outward side of a limb's root, in the skeleton's space.
func _side_of(skeleton: Skeleton3D, key: StringName) -> Vector3:
	return Vector3.RIGHT * signf(skeleton.get_bone_global_rest(bone(key)).origin.x)


## Turns `key` so that its `child` lies along `wanted` (skeleton space).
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
