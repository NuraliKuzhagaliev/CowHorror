class_name ZorkaLegReach
extends SkeletonModifier3D
## The front pair of the spider's flesh legs (`spider_leg_1_*`) reaching for a target, on top of whatever clip plays:
## the hook for the kill scene (`Zorka.reach_for` / `retract`). Each leg turns at its root so that its claw points at
## the target's chest; the rest of the leg follows the clip. A child of the spider model's `Skeleton3D`.

const LEGS: Array[Array] = [["spider_leg_1_upper.L", "spider_leg_1_claw.L"], ["spider_leg_1_upper.R", "spider_leg_1_claw.R"]]
## Seconds to reach out or let go, and the height of the grab above the target's feet.
const REACH_SECONDS: float = 0.25
const CHEST_HEIGHT: float = 1.1

var target: Node3D
## 0 = the clip's legs, 1 = the claws at the target.
var amount: float = 0.0

var _bones: Dictionary[String, int] = {}


func is_reaching() -> bool:
	return target != null and is_instance_valid(target)


func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if is_reaching() else 0.0, delta / REACH_SECONDS)
	active = amount > 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or not is_reaching():
		return
	var aim: Vector3 = skeleton.global_transform.affine_inverse() * (target.global_position + Vector3.UP * CHEST_HEIGHT)
	for leg: Array in LEGS:
		var root: int = _bone(skeleton, str(leg[0]))
		var claw: int = _bone(skeleton, str(leg[1]))
		if root < 0 or claw < 0:
			continue
		var pose: Transform3D = skeleton.get_bone_global_pose(root)
		var now: Vector3 = skeleton.get_bone_global_pose(claw).origin - pose.origin
		var wanted: Vector3 = aim - pose.origin
		if now.length() < 0.01 or wanted.length() < 0.01:
			continue
		var turn: Quaternion = Quaternion(now.normalized(), wanted.normalized())
		turn = Quaternion.IDENTITY.slerp(turn, amount)
		pose.basis = Basis(turn) * pose.basis
		skeleton.set_bone_global_pose(root, pose)


func _bone(skeleton: Skeleton3D, bone_name: String) -> int:
	if not _bones.has(bone_name):
		_bones[bone_name] = skeleton.find_bone(bone_name)
	return _bones[bone_name]
