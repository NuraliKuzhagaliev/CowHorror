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
## The torn arm's own pose (`bent_arm`): the elbow bent forward (the rigs have no hand bones). The pulled arm takes it
## before the rip and the torn piece is cut in it, so the arm that flies off is the arm that was on the body.
const ELBOW_BEND: float = 1.1
## Hung up: how far the back rounds, the chin goes down and the head falls away from the arm, and each leg bends (radians;
## the right one, the left one).
const HANG_SPINE: float = 0.16
const HANG_CHIN: float = 0.62
const HANG_HEAD_ASIDE: float = 0.42
const HANG_THIGH: Vector2 = Vector2(0.16, 0.3)
const HANG_SHIN: Vector2 = Vector2(0.34, 0.62)
const HANG_FOOT: float = 0.75

## 1.0 pulls the upper arm of `pull_side` (0 right, 1 left) along `pull_toward` (a world direction).
var pull: float = 0.0
var pull_side: int = 0
var pull_toward: Vector3 = Vector3.UP
## Doubled over (the stab), thrown back (the lift to her mouth), struggling, and lying dead.
var curl: float = 0.0
var arch: float = 0.0
var flail: float = 0.0
var limp: float = 0.0
## Dead and hung up by the right wrist (0 or 1): the whole weight on that arm, the head and the legs as they fall.
var hung: float = 0.0
## That arm is drawn so far out to the side (radians from upright; 0: he hangs straight under his wrist).
var hung_aside: float = 0.0
## Seconds that drive the struggle (the scene's clock, so every peer flails alike), and a phase per body.
var clock: float = 0.0
var phase: float = 0.0
## Parts that are gone: `ARM_RIGHT`, `ARM_LEFT`, `HEAD`.
var gone: Array[StringName] = []

var _forward: Vector3 = Vector3.BACK
var _bones: Dictionary[StringName, int] = {}
## Side -> bone -> skeleton-space transform of the arm in its bent pose, its upper arm at rest (`bent_arm`).
var _bent: Dictionary[int, Dictionary] = {}
## The bones' poses after this pose was applied (the skeleton's own getters return them before the modifiers).
var _final: Dictionary[int, Transform3D] = {}


## Reads the rig: which way it faces in its own space and where its named bones are.
func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	_forward = Vector3.BACK if faces_back else Vector3.FORWARD
	_bones.clear()
	_bent.clear()
	var names: Dictionary[String, int] = {}
	for index: int in skeleton.get_bone_count():
		names[skeleton.get_bone_name(index).to_lower()] = index
	for key: String in ["spine", "chest", "neck", "head", "upper_arm.r", "upper_arm.l", "forearm.r", "forearm.l", "thigh.r", "thigh.l", "shin.r", "shin.l", "hand.r", "foot.r", "foot.l"]:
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


## The bones of the arm on `side` below its upper arm, in the arm's bent pose: bone -> skeleton-space transform, with
## the upper arm itself at rest. The same numbers on every peer (only the rig's rest pose goes in).
func bent_arm(skeleton: Skeleton3D, side: int) -> Dictionary:
	if _bent.has(side):
		return _bent[side]
	var made: Dictionary = {}
	var upper: int = part_bone(arm_part(side))
	if upper >= 0:
		var tag: String = "r" if side == 0 else "l"
		var bends: Dictionary[int, float] = {}
		if bone(StringName("forearm." + tag)) >= 0:
			bends[bone(StringName("forearm." + tag))] = ELBOW_BEND
		made[upper] = skeleton.get_bone_global_rest(upper)
		var queue: Array[int] = [upper]
		while not queue.is_empty():
			var parent: int = queue.pop_front()
			for child: int in skeleton.get_bone_children(parent):
				var placed: Transform3D = (made[parent] as Transform3D) * skeleton.get_bone_rest(child)
				if bends.has(child):
					# Bent about the line across the bone and the body's forward: the far end swings forward.
					var along: Vector3 = (made[parent] as Transform3D).basis * skeleton.get_bone_rest(child).basis * Vector3.UP
					var axis: Vector3 = along.normalized().cross(_forward)
					if axis.length() > 0.01:
						placed.basis = Basis(axis.normalized(), bends[child]) * placed.basis
				made[child] = placed
				queue.append(child)
		made.erase(upper)
	_bent[side] = made
	return made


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
	if hung > 0.0:
		_hang_limp(skeleton, bend_axis)
	for index: int in skeleton.get_bone_count():
		_final[index] = skeleton.get_bone_global_pose(index)


## From the wrist down everything only follows its weight: the arm in one line with the chain, the rest let go.
func _hang_limp(skeleton: Skeleton3D, bend_axis: Vector3) -> void:
	_turn(skeleton, &"spine", bend_axis, HANG_SPINE * hung)
	_turn(skeleton, &"neck", bend_axis, HANG_CHIN * 0.5 * hung)
	_turn(skeleton, &"head", bend_axis, HANG_CHIN * 0.5 * hung)
	_turn(skeleton, &"neck", _forward, -HANG_HEAD_ASIDE * hung)
	for side: int in 2:
		var tag: String = "r" if side == 0 else "l"
		_turn(skeleton, StringName("thigh." + tag), bend_axis, -HANG_THIGH[side] * hung)
		_turn(skeleton, StringName("shin." + tag), bend_axis, HANG_SHIN[side] * hung)
		_turn(skeleton, StringName("foot." + tag), bend_axis, HANG_FOOT * hung)
	var up: Vector3 = (skeleton.global_basis.inverse() * Vector3.UP).normalized().rotated(_forward, hung_aside)
	_point(skeleton, &"upper_arm.r", &"forearm.r", up)
	_point(skeleton, &"forearm.r", &"hand.r", up)


## Turns a bone the short way, so that the next joint lies in this direction from it (the skeleton's space).
func _point(skeleton: Skeleton3D, key: StringName, next: StringName, way: Vector3) -> void:
	if bone(key) < 0 or bone(next) < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone(key))
	var along: Vector3 = skeleton.get_bone_global_pose(bone(next)).origin - pose.origin
	if along.length() < 0.001:
		return
	pose.basis = Basis(Quaternion(along.normalized(), way)) * pose.basis
	skeleton.set_bone_global_pose(bone(key), pose)


## A bone's skeleton-space pose as last drawn, with this pose on it (before the first frame: the skeleton's own).
func final_pose(skeleton: Skeleton3D, index: int) -> Transform3D:
	if _final.has(index):
		return _final[index]
	return skeleton.get_bone_global_pose(index)


func _turn(skeleton: Skeleton3D, key: StringName, axis: Vector3, angle: float) -> void:
	var index: int = bone(key)
	if index < 0 or absf(angle) < 0.0001:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(index)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(index, pose)


## The upper arm swings toward `pull_toward` and the rest of the arm takes its bent pose (`bent_arm`).
func _aim_arm(skeleton: Skeleton3D, side: int) -> void:
	var tag: String = "r" if side == 0 else "l"
	var upper: int = bone(StringName("upper_arm." + tag))
	var lower: int = bone(StringName("forearm." + tag))
	if upper < 0 or lower < 0:
		return
	var weight: float = clampf(pull, 0.0, 1.0)
	var wanted: Vector3 = (skeleton.global_basis.inverse() * pull_toward).normalized()
	if wanted.length() < 0.01:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(upper)
	var along: Vector3 = skeleton.get_bone_global_pose(lower).origin - pose.origin
	if along.length() > 0.001:
		pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(along.normalized(), wanted), weight)) * pose.basis
		skeleton.set_bone_global_pose(upper, pose)
	# The arm below follows the upper arm as the bent pose has it, so at full pull it is exactly the torn piece.
	var moved: Transform3D = pose * skeleton.get_bone_global_rest(upper).affine_inverse()
	var bent: Dictionary = bent_arm(skeleton, side)
	var order: Array[int] = []
	var queue: Array[int] = [upper]
	while not queue.is_empty():
		var parent: int = queue.pop_front()
		for child: int in skeleton.get_bone_children(parent):
			order.append(child)
			queue.append(child)
	for child: int in order:
		if not bent.has(child):
			continue
		var target: Transform3D = moved * (bent[child] as Transform3D)
		var now: Transform3D = skeleton.get_bone_global_pose(child)
		skeleton.set_bone_global_pose(child, now.interpolate_with(target, weight))
