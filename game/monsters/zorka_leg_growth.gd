class_name ZorkaLegGrowth
extends SkeletonModifier3D
## Stage 3.5 (owner, 2026-12-22): the spider body as it is, only her four red flesh legs are huge, `length` metres from
## the root to the tip of the claw. Each leg is scaled at its root bone, on top of whatever clip plays, so the clip, the
## unfolding and the grab (`ZorkaLegReach`, which comes after this in the skeleton) all work on the long legs. A child of
## the spider model's `Skeleton3D`, before `LegReach`. 0 = her own legs.

## Root, middle and claw bone of each of the four flesh legs.
const LEGS: Array[Array] = [
	["spider_leg_1_upper.L", "spider_leg_1_mid.L", "spider_leg_1_claw.L"],
	["spider_leg_1_upper.R", "spider_leg_1_mid.R", "spider_leg_1_claw.R"],
	["spider_leg_2_upper.L", "spider_leg_2_mid.L", "spider_leg_2_claw.L"],
	["spider_leg_2_upper.R", "spider_leg_2_mid.R", "spider_leg_2_claw.R"],
]
## The claw piece from its joint to its tip (FleshTentacle measured it on the model).
const CLAW_LENGTH: float = FleshTentacle.CLAW_LENGTH
## Seconds the legs take to grow to their length (and back).
const GROW_SECONDS: float = 1.2

## Metres from the root of a leg to the tip of its claw; 0 = her own length.
var length: float = 0.0
## Seconds it takes to grow (GROW_SECONDS, or slower when they are meant to watch it).
var seconds: float = GROW_SECONDS
## 0 = her own legs, 1 = at `length`: grows in and out over `seconds`.
var amount: float = 0.0

var _bones: Array[int] = []
var _own_lengths: Array[float] = []


## The factor a leg of this own length is scaled by to reach `wanted` metres.
static func factor_for(own_length: float, wanted: float) -> float:
	return wanted / own_length if own_length > 0.01 and wanted > 0.0 else 1.0


## How long a leg of the model is at rest (root to the tip of the claw), for every leg in LEGS order.
func own_lengths() -> Array[float]:
	_find_bones()
	return _own_lengths


func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if length > 0.0 else 0.0, delta / maxf(seconds, 0.05))
	active = amount > 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or amount <= 0.0 or not _find_bones():
		return
	for index: int in _bones.size():
		var root: int = _bones[index]
		var grown: float = lerpf(1.0, factor_for(_own_lengths[index], length), amount)
		# The skeleton restores the clip's pose before every frame, so this multiplies the clip's scale once.
		skeleton.set_bone_pose_scale(root, skeleton.get_bone_pose_scale(root) * grown)


## The root bones and the rest lengths, the first time they are asked for. False when the skeleton is not the spider's.
func _find_bones() -> bool:
	if not _bones.is_empty():
		return true
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return false
	for leg: Array in LEGS:
		var root: int = skeleton.find_bone(str(leg[0]))
		var middle: int = skeleton.find_bone(str(leg[1]))
		var claw: int = skeleton.find_bone(str(leg[2]))
		if root < 0 or middle < 0 or claw < 0:
			_bones.clear()
			_own_lengths.clear()
			return false
		var at_root: Vector3 = skeleton.get_bone_global_rest(root).origin
		var at_middle: Vector3 = skeleton.get_bone_global_rest(middle).origin
		var at_claw: Vector3 = skeleton.get_bone_global_rest(claw).origin
		_bones.append(root)
		_own_lengths.append(at_root.distance_to(at_middle) + at_middle.distance_to(at_claw) + CLAW_LENGTH)
	return true
