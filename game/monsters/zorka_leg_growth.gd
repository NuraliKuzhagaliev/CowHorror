class_name ZorkaLegGrowth
extends SkeletonModifier3D
## Stage 3.5 (owner, 2026-12-22 and 2026-12-25): her four red flesh legs are huge, `length` metres from the root to the tip
## of the claw, and she STANDS on them: her body hangs high over the ground (`lift`, which ZorkaForm gives to the model) and
## her own hooves in the air. Each leg is scaled at its root bone; then its claw is put on the ground where the clip has it,
## with longer strides, so she walks and runs with the clip. The grab (`ZorkaLegReach`) comes after this in the skeleton.
## A child of the spider model's `Skeleton3D`, before `LegReach`. 0 = her own legs. In a kill she comes down to her prey.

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
## The roots of the legs are this share of the legs' length over the ground: nearly straight, still bent at the knee.
const ROOT_HEIGHT: float = 0.8
## The claws stand and stride so many times wider than with her own legs, and step so much higher.
const STRIDE: float = 1.45
const STEP_HEIGHT: float = 1.6
## Seconds to come down to somebody she has caught, and to stand up again.
const STOOP_SECONDS: float = 0.35
## The claw segment points down and a little inwards.
const CLAW_IN: float = 0.18

## Metres from the root of a leg to the tip of its claw; 0 = her own length.
var length: float = 0.0
## Seconds it takes to grow (GROW_SECONDS, or slower when they are meant to watch it).
var seconds: float = GROW_SECONDS
## 0 = her own legs, 1 = at `length`: grows in and out over `seconds`.
var amount: float = 0.0
## 0 = on her own hooves, 1 = up on the flesh legs.
var stand: float = 0.0
## A story holds her body so high over the ground instead (metres; below 0: as high as the legs are long), `FieldClaws`.
var held_lift: float = -1.0

var _bones: Array[int] = []
var _own_lengths: Array[float] = []
var _chains: Array[PackedInt32Array] = []
## Over the ground in the rest pose, the mean of the four roots.
var _root_height: float = 0.0
var _lifted: float = 0.0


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
	var is_down: bool = length <= 0.0 or get_skeleton() == null or get_skeleton().has_node(^"KillCowPose")
	stand = move_toward(stand, 0.0 if is_down else 1.0, delta / STOOP_SECONDS)


## How far her body is over its place (metres): the roots of the legs rise as the legs grow.
func lift() -> float:
	if length <= 0.0 and amount <= 0.0 or not _find_bones():
		return 0.0
	_lifted = high() if length > 0.0 else _lifted
	return (_lifted if held_lift < 0.0 else held_lift) * smoothstep(0.0, 1.0, amount) * smoothstep(0.0, 1.0, stand)


## The same with her legs nearly straight (metres).
func high() -> float:
	return maxf(length * ROOT_HEIGHT - _root_height, 0.0) if _find_bones() else 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or amount <= 0.0 or not _find_bones():
		return
	var up: float = lift() / maxf(skeleton.global_basis.get_scale().y, 0.01)
	for index: int in _bones.size():
		var own_tip: Vector3 = _tip(skeleton, index, 1.0)
		var root: int = _bones[index]
		var grown: float = lerpf(1.0, factor_for(_own_lengths[index], length), amount)
		# The skeleton restores the clip's pose before every frame, so this multiplies the clip's scale once.
		skeleton.set_bone_pose_scale(root, skeleton.get_bone_pose_scale(root) * grown)
		if up > 0.0:
			_plant(skeleton, index, own_tip, grown, up)


## Puts the claw of a grown leg on the ground, `up` under where the model has it: where her own claw is in the clip, with a
## longer stride and a higher step. The knee goes up and out to the leg's own side.
func _plant(skeleton: Skeleton3D, index: int, own_tip: Vector3, grown: float, up: float) -> void:
	var chain: PackedInt32Array = _chains[index]
	var root: Vector3 = skeleton.get_bone_global_pose(chain[0]).origin
	var middle: Vector3 = skeleton.get_bone_global_pose(chain[1]).origin
	var claw: Vector3 = skeleton.get_bone_global_pose(chain[2]).origin
	var share: float = smoothstep(0.0, 1.0, amount) * smoothstep(0.0, 1.0, stand)
	var stride: float = lerpf(1.0, STRIDE, share)
	var tip: Vector3 = Vector3(root.x + (own_tip.x - root.x) * stride, own_tip.y * lerpf(1.0, STEP_HEIGHT, share) - up, root.z + (own_tip.z - root.z) * stride)
	var side: float = signf(root.x)
	var entry: Vector3 = Vector3(-side * CLAW_IN, -1.0, 0.0).normalized()
	var ankle: Vector3 = tip - entry * CLAW_LENGTH * grown
	var knee: Vector3 = KillCowPose._knee(root, ankle, root.distance_to(middle), middle.distance_to(claw), Vector3(side, 0.8, signf(own_tip.z - root.z) * 0.3))
	_turn(skeleton, chain[0], middle - root, knee - root)
	_turn(skeleton, chain[1], skeleton.get_bone_global_pose(chain[2]).origin - skeleton.get_bone_global_pose(chain[1]).origin, ankle - knee)
	_turn(skeleton, chain[2], skeleton.get_bone_global_pose(chain[2]).basis.y, entry)


static func _turn(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.01 or to.length() < 0.01:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


## The tip of a claw as the bones are now (the skeleton's space).
func _tip(skeleton: Skeleton3D, index: int, grown: float) -> Vector3:
	var claw: Transform3D = skeleton.get_bone_global_pose(_chains[index][2])
	return claw.origin + claw.basis.y.normalized() * CLAW_LENGTH * grown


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
			_chains.clear()
			_root_height = 0.0
			return false
		var at_root: Vector3 = skeleton.get_bone_global_rest(root).origin
		var at_middle: Vector3 = skeleton.get_bone_global_rest(middle).origin
		var at_claw: Vector3 = skeleton.get_bone_global_rest(claw).origin
		_bones.append(root)
		_chains.append(PackedInt32Array([root, middle, claw]))
		_root_height += at_root.y / LEGS.size()
		_own_lengths.append(at_root.distance_to(at_middle) + at_middle.distance_to(at_claw) + CLAW_LENGTH)
	return true
