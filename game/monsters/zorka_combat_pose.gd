class_name ZorkaCombatPose
extends SkeletonModifier3D
## The cow's own body in the combat form, on top of whatever clip plays: the legs fold up under the belly (the tentacles
## carry her) and the jaw hangs open. A child of the quadruped's `Skeleton3D`; it runs after the `AnimationPlayer`, so it
## bends the clip's pose instead of fighting it. `ZorkaForm` sets the two amounts from `ZorkaCombat`.

const FRONT_UPPER: Array[String] = ["leg_front_upper.L", "leg_front_upper.R"]
const FRONT_LOWER: Array[String] = ["leg_front_lower.L", "leg_front_lower.R"]
const REAR_UPPER: Array[String] = ["leg_rear_upper.L", "leg_rear_upper.R"]
const REAR_LOWER: Array[String] = ["leg_rear_lower.L", "leg_rear_lower.R"]
const JAW: String = "jaw"

## 0 = the legs of the clip, 1 = folded.
var fold: float = 0.0
## Radians the jaw drops.
var jaw_open: float = 0.0

var _bones: Dictionary[String, int] = {}


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	if fold > 0.0:
		# Front legs swing back at the shoulder and fold forward at the knee; the hind legs the other way round.
		for bone_name: String in FRONT_UPPER:
			_turn(skeleton, bone_name, ZorkaCombat.HIP_FOLD * fold)
		for bone_name: String in FRONT_LOWER:
			_turn(skeleton, bone_name, -ZorkaCombat.KNEE_FOLD * fold)
		for bone_name: String in REAR_UPPER:
			_turn(skeleton, bone_name, -ZorkaCombat.HIP_FOLD * fold)
		for bone_name: String in REAR_LOWER:
			_turn(skeleton, bone_name, ZorkaCombat.KNEE_FOLD * fold)
	if jaw_open > 0.0:
		_turn(skeleton, JAW, jaw_open)


## Turns a bone about the model's side axis (X), round its own joint. Children follow.
func _turn(skeleton: Skeleton3D, bone_name: String, angle: float) -> void:
	if not _bones.has(bone_name):
		_bones[bone_name] = skeleton.find_bone(bone_name)
	var bone: int = _bones[bone_name]
	if bone < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Vector3.RIGHT, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
