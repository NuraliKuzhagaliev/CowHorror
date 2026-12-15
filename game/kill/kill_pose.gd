class_name KillPose
extends SkeletonModifier3D
## The victim's body in the kill scene, on top of whatever clip plays (docs/KILL_SCENE.md): the torn arm stretched toward
## the claw, the body doubled over the stab, the head thrown back on the way to her mouth, struggling, and the limp lie of
## the corpse. A bone that is gone (an arm, the head) is shrunk to nothing at its joint, which takes its children with it.
## Works on both rigs (`rig_human` faces +Z, Timur's old rig faces -Z) through their canonical bone names.

## Scale of a bone that is gone: tiny rather than zero, so no matrix is degenerate.
const GONE: Vector3 = Vector3.ONE * 0.0001
const ARM_RIGHT: StringName = &"arm_r"
const ARM_LEFT: StringName = &"arm_l"
const HEAD: StringName = &"head"
## How far each pose bends (radians at 1.0).
const CURL_SPINE: float = 0.55
const CURL_CHEST: float = 0.35
const ARCH_NECK: float = 0.7
const FLAIL_ARM: float = 0.75
const FLAIL_LEG: float = 0.45
const FLAIL_RATE: float = 11.0
const LIMP_ARM_OUT: float = 1.15
const LIMP_THIGH: float = 0.5
const LIMP_SHIN: float = 0.9

## 1.0 pulls the upper arm of `pull_side` (0 right, 1 left) along `pull_toward` (a world direction).
var pull: float = 0.0
var pull_side: int = 0
var pull_toward: Vector3 = Vector3.UP
## Doubled over (the stab), thrown back (the lift to her mouth), struggling, and lying dead.
var curl: float = 0.0
var arch: float = 0.0
var flail: float = 0.0
var limp: float = 0.0
## Seconds that drive the struggle (the scene's clock, so every peer flails alike), and a phase per body.
var clock: float = 0.0
var phase: float = 0.0
## Parts that are gone: `ARM_RIGHT`, `ARM_LEFT`, `HEAD`.
var gone: Array[StringName] = []

var _forward: Vector3 = Vector3.BACK
var _bones: Dictionary[StringName, int] = {}


## Reads the rig: which way it faces in its own space and where its named bones are.
func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	_forward = Vector3.BACK if faces_back else Vector3.FORWARD
	_bones.clear()
	var names: Dictionary[String, int] = {}
	for index: int in skeleton.get_bone_count():
		names[skeleton.get_bone_name(index).to_lower()] = index
	for key: String in ["spine", "chest", "neck", "head", "upper_arm.r", "upper_arm.l", "forearm.r", "forearm.l", "thigh.r", "thigh.l", "shin.r", "shin.l"]:
		if names.has(key):
			_bones[StringName(key)] = names[key]


## The skeleton's bone for a canonical name ("upper_arm.r", "head", ...), or -1.
func bone(key: StringName) -> int:
	return _bones.get(key, -1)


## The bone that carries a part (`ARM_RIGHT`, `ARM_LEFT`, `HEAD`).
func part_bone(part: StringName) -> int:
	match part:
		ARM_RIGHT:
			return bone(&"upper_arm.r")
		ARM_LEFT:
			return bone(&"upper_arm.l")
		HEAD:
			return bone(&"head")
	return -1


static func arm_part(side: int) -> StringName:
	return ARM_LEFT if side == 1 else ARM_RIGHT


func remove_part(part: StringName) -> void:
	if not gone.has(part):
		gone.append(part)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	for part: StringName in gone:
		var index: int = part_bone(part)
		if index >= 0:
			skeleton.set_bone_pose_scale(index, GONE)
	var up: Vector3 = Vector3.UP
	var bend_axis: Vector3 = up.cross(_forward).normalized()
	var lean: float = curl - arch * 0.4
	_turn(skeleton, &"spine", bend_axis, lean * CURL_SPINE)
	_turn(skeleton, &"chest", bend_axis, lean * CURL_CHEST)
	_turn(skeleton, &"neck", bend_axis, -arch * ARCH_NECK + curl * 0.3)
	var wave: float = sin(clock * FLAIL_RATE + phase)
	var wave_b: float = sin(clock * FLAIL_RATE * 0.83 + phase + 1.7)
	for side: int in 2:
		var tag: String = "r" if side == 0 else "l"
		var outward: float = -1.0 if side == 0 else 1.0
		var arm: float = flail * FLAIL_ARM * (wave if side == 0 else wave_b) + limp * LIMP_ARM_OUT * outward
		_turn(skeleton, StringName("upper_arm." + tag), _forward, arm)
		var leg: float = flail * FLAIL_LEG * (wave_b if side == 0 else wave) + limp * LIMP_THIGH * (1.0 if side == 0 else 0.6)
		_turn(skeleton, StringName("thigh." + tag), bend_axis, -leg)
		_turn(skeleton, StringName("shin." + tag), bend_axis, limp * LIMP_SHIN * (1.0 if side == 0 else 0.5))
	if pull > 0.0:
		_aim_arm(skeleton, pull_side)


func _turn(skeleton: Skeleton3D, key: StringName, axis: Vector3, angle: float) -> void:
	var index: int = bone(key)
	if index < 0 or absf(angle) < 0.0001:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(index)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(index, pose)


## The upper arm swings toward `pull_toward` and the forearm straightens along it.
func _aim_arm(skeleton: Skeleton3D, side: int) -> void:
	var tag: String = "r" if side == 0 else "l"
	var upper: int = bone(StringName("upper_arm." + tag))
	var lower: int = bone(StringName("forearm." + tag))
	if upper < 0 or lower < 0:
		return
	var wanted: Vector3 = (skeleton.global_basis.inverse() * pull_toward).normalized()
	if wanted.length() < 0.01:
		return
	for index: int in [upper, lower]:
		var pose: Transform3D = skeleton.get_bone_global_pose(index)
		var child: int = lower if index == upper else -1
		var along: Vector3 = (skeleton.get_bone_global_pose(child).origin - pose.origin) if child >= 0 else pose.basis.y
		if along.length() < 0.001:
			continue
		var turn: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(along.normalized(), wanted), clampf(pull, 0.0, 1.0))
		pose.basis = Basis(turn) * pose.basis
		skeleton.set_bone_global_pose(index, pose)
