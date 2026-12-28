class_name KillCowPose
extends SkeletonModifier3D
## Her side of the kill scene (docs/KILL_SCENE.md), on the spider model's skeleton, on top of whatever clip plays: the
## front pair of flesh legs (`spider_leg_1_*`) grown longer and bent so their claws go where the scene says, and her
## neck stretched out so her open jaw closes on the victim's head. Every peer runs its own copy from the scene's clock.
##
## Longer, not thicker: a bone is stretched along its own length by scaling its skin bind pose (bone space Y), never the
## bone itself, so its children do not inherit a squashed scale. The joints are then placed at the stretched lengths.
## `attach` gives the model's meshes their own copies of the skin, `detach` puts the originals back.
##
## Each leg is solved as a chain: the claw segment lies along the entry direction it is given with its tip at the
## target, and the two bones before it bend so the knee goes up and out to its own side. That keeps the left and right
## legs apart and off her body; the claws only meet inside the victim.

const LEGS: Array[Array] = [["spider_leg_1_upper.L", "spider_leg_1_mid.L", "spider_leg_1_claw.L"], ["spider_leg_1_upper.R", "spider_leg_1_mid.R", "spider_leg_1_claw.R"]]
const NECK: String = "neck"
const HEAD: String = "head"
const JAW: String = "jaw"
## The claw segment's length in its own bone space (the farthest skinned point of `spider_leg_1_claw`, measured).
const CLAW_LENGTH: float = 1.09
## How far the neck may stretch (times its rest length) to reach a head.
const NECK_STRETCH_MAX: float = 3.2
## The victim's head sits this far along her snout (head bone space Y): between the skull and the open jaw.
const BITE_DEPTH: float = 0.42
## How far the jaw opens (radians).
const JAW_OPEN: float = 0.75

## Per leg (0 = .L, 1 = .R): 0 = the clip's leg, 1 = the leg on its target.
var reach: Array[float] = [0.0, 0.0]
## Per leg, world: where the claw's tip goes, and the direction the claw segment points along into it.
var tips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var entries: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
## How long the grabbing legs are (times their own length).
var stretch: float = 1.0
## 0 = her head plays its clip, 1 = her mouth is on `head_target` (world).
var bite: float = 0.0
var head_target: Vector3 = Vector3.ZERO
## The way her snout points as it closes on `head_target` (world): from above and in front, so the open jaw comes down
## over the head rather than up into the chest.
var snout: Vector3 = Vector3.FORWARD
## 0 shut, 1 wide open.
var jaw: float = 0.0

var _skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}
## Mesh instance id -> [the mesh, its original skin] (to put back).
var _skins: Dictionary[int, Array] = {}
## Original skin id -> [the original, its one copy, [bind index, bone] for each stretched bind].
var _copies: Dictionary[int, Array] = {}
var _leg_length: float = 1.0
var _neck_now: float = 1.0
var _jaw_sign: float = 1.0
## The bones' poses after this pose (the skeleton's own getters return them before the modifiers).
var _final: Dictionary[int, Transform3D] = {}


## Meta on a skin copy this pose made (tests and a second pose can tell it from her own).
const COPY_META: StringName = &"kill_cow_pose_copy"


## Puts a fresh pose on `skeleton`, first taking off one an earlier scene may have left there (a peer still finishing
## the last kill when she catches the next victim), so the original skins are always the ones put back.
static func take(skeleton: Skeleton3D) -> KillCowPose:
	for child: Node in skeleton.get_children():
		if child is KillCowPose:
			(child as KillCowPose).detach()
		elif child is FieldClaws:
			(child as FieldClaws).relax()
	var pose: KillCowPose = KillCowPose.new()
	pose.attach(skeleton)
	return pose


## Puts the pose on `skeleton` (the spider model's) and gives its skinned meshes copies of their skins to stretch: one
## copy per skin they share, with the stretched binds found once here.
func attach(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	name = "KillCowPose"
	skeleton.add_child(self)
	for bone_name: String in [NECK, HEAD, JAW]:
		_bones[bone_name] = skeleton.find_bone(bone_name)
	for leg: Array in LEGS:
		for bone_name: String in leg:
			_bones[bone_name] = skeleton.find_bone(bone_name)
	var stretched: Dictionary[int, bool] = {}
	for bone_name: String in [NECK, str(LEGS[0][0]), str(LEGS[0][1]), str(LEGS[0][2]), str(LEGS[1][0]), str(LEGS[1][1]), str(LEGS[1][2])]:
		if bone(bone_name) >= 0:
			stretched[bone(bone_name)] = true
	var model: Node = skeleton.get_parent()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.skin == null:
			continue
		var original: Skin = mesh.skin
		if not _copies.has(original.get_instance_id()):
			var own: Skin = original.duplicate() as Skin
			own.set_meta(COPY_META, true)
			var binds: Array[Array] = []
			for bind: int in original.get_bind_count():
				var bone_index: int = original.get_bind_bone(bind)
				if bone_index < 0:
					bone_index = skeleton.find_bone(original.get_bind_name(bind))
				if stretched.has(bone_index):
					binds.append([bind, bone_index])
			_copies[original.get_instance_id()] = [original, own, binds]
		_skins[mesh.get_instance_id()] = [mesh, original]
		mesh.skin = _copies[original.get_instance_id()][1] as Skin
	_jaw_sign = _open_sign(skeleton)


## Back to her own legs and neck: the original skins, and this pose gone. Safe to call twice.
func detach() -> void:
	for id: int in _skins:
		var mesh: MeshInstance3D = instance_from_id(id) as MeshInstance3D
		if mesh != null and is_instance_valid(mesh):
			mesh.skin = _skins[id][1] as Skin
	_skins.clear()
	_copies.clear()
	if get_parent() != null:
		get_parent().remove_child(self)
	if not is_queued_for_deletion():
		queue_free()


func bone(bone_name: String) -> int:
	return _bones.get(bone_name, -1)


## Where her bite closes in the world now: `BITE_DEPTH` along the snout.
func mouth() -> Vector3:
	if _skeleton == null or bone(HEAD) < 0:
		return global_position
	var pose: Transform3D = final_pose(bone(HEAD))
	return _skeleton.global_transform * (pose.origin + pose.basis.y.normalized() * BITE_DEPTH)


## A bone's skeleton-space pose as last drawn, with this pose on it.
func final_pose(index: int) -> Transform3D:
	if _final.has(index):
		return _final[index]
	return _skeleton.get_bone_global_pose(index) if _skeleton != null else Transform3D.IDENTITY


## The neck's stretch this frame (tests read it).
func neck_stretch() -> float:
	return _neck_now


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	var to_local: Transform3D = skeleton.global_transform.affine_inverse()
	_leg_length = lerpf(1.0, stretch, maxf(reach[0], reach[1]))
	for index: int in LEGS.size():
		_pose_leg(skeleton, index, to_local)
	_neck_now = 1.0
	_pose_head(skeleton, to_local)
	_stretch_binds()
	for index: int in skeleton.get_bone_count():
		_final[index] = skeleton.get_bone_global_pose(index)


# ---- the legs ---------------------------------------------------------------------------------------------------

func _pose_leg(skeleton: Skeleton3D, index: int, to_local: Transform3D) -> void:
	var leg: Array = LEGS[index]
	var upper: int = bone(str(leg[0]))
	var mid: int = bone(str(leg[1]))
	var claw: int = bone(str(leg[2]))
	var weight: float = clampf(reach[index], 0.0, 1.0)
	if upper < 0 or mid < 0 or claw < 0:
		return
	var a: float = skeleton.get_bone_rest(mid).origin.length() * _leg_length
	var b: float = skeleton.get_bone_rest(claw).origin.length() * _leg_length
	var c: float = CLAW_LENGTH * _leg_length
	var root: Vector3 = skeleton.get_bone_global_pose(upper).origin
	var entry: Vector3 = (to_local.basis * entries[index]).normalized()
	if entry.length() < 0.5:
		entry = Vector3.DOWN
	var tip: Vector3 = to_local * tips[index]
	var knee_goal: Vector3 = tip - entry * c
	# The knee bends out to the leg's own side and a little up (+X is .L in the model's space), never across her body.
	var side: float = signf(root.x) if absf(root.x) > 0.01 else (1.0 if index == 0 else -1.0)
	var pole: Vector3 = Vector3(side * 1.0, 0.45, 0.2)
	var knee: Vector3 = _knee(root, knee_goal, a, b, pole)
	# Full weight goes to the solved chain; less blends each bone's turn from the clip's pose toward it.
	_aim(skeleton, upper, knee - root, weight)
	_place(skeleton, mid, a)
	_aim(skeleton, mid, knee_goal - knee, weight)
	_place(skeleton, claw, b)
	_aim(skeleton, claw, entry, weight)


## Two-bone solve: the knee for a chain from `root` with lengths `a` and `b` reaching for `goal`, bent toward `pole`.
static func _knee(root: Vector3, goal: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var span: Vector3 = goal - root
	var distance: float = clampf(span.length(), absf(a - b) + 0.01, a + b - 0.01)
	var along: Vector3 = span.normalized() if span.length() > 0.001 else Vector3.FORWARD
	var cos_root: float = clampf((a * a + distance * distance - b * b) / (2.0 * a * distance), -1.0, 1.0)
	var bend: Vector3 = pole - along * pole.dot(along)
	if bend.length() < 0.001:
		bend = Vector3.UP - along * along.y
	return root + along * a * cos_root + bend.normalized() * a * sqrt(1.0 - cos_root * cos_root)


## Turns a bone so its length (bone space Y) points along `direction` (skeleton space), by `weight` of that turn.
func _aim(skeleton: Skeleton3D, index: int, direction: Vector3, weight: float) -> void:
	if direction.length() < 0.001 or weight <= 0.0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(index)
	var now: Vector3 = pose.basis.y.normalized()
	var turn: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(now, direction.normalized()), weight)
	pose.basis = Basis(turn) * pose.basis.orthonormalized()
	skeleton.set_bone_global_pose(index, pose)


## Puts a bone's joint at the stretched end of its parent (the parent's bone space Y times `length`).
func _place(skeleton: Skeleton3D, index: int, length: float) -> void:
	var rest: Vector3 = skeleton.get_bone_rest(index).origin
	if rest.length() > 0.0001:
		skeleton.set_bone_pose_position(index, rest.normalized() * length)


# ---- the head ---------------------------------------------------------------------------------------------------

func _pose_head(skeleton: Skeleton3D, to_local: Transform3D) -> void:
	var neck: int = bone(NECK)
	var head: int = bone(HEAD)
	if neck < 0 or head < 0:
		return
	var weight: float = clampf(bite, 0.0, 1.0)
	if weight > 0.0:
		var rest_length: float = skeleton.get_bone_rest(head).origin.length()
		var base: Vector3 = skeleton.get_bone_global_pose(neck).origin
		var target: Vector3 = to_local * head_target
		var along: Vector3 = (to_local.basis * snout).normalized()
		if along.length() < 0.5:
			along = (target - base).normalized()
		# The head joint sits behind the target along the snout, so the target ends up in her mouth.
		var span: Vector3 = (target - along * BITE_DEPTH) - base
		var wanted: float = clampf(span.length() / maxf(rest_length, 0.001), 1.0, NECK_STRETCH_MAX)
		_neck_now = lerpf(1.0, wanted, weight)
		_aim(skeleton, neck, span, weight)
		skeleton.set_bone_pose_position(head, skeleton.get_bone_rest(head).origin.normalized() * rest_length * _neck_now)
		# Anything else on the neck (the flap) rides along the stretched neck too.
		for child: int in skeleton.get_bone_children(neck):
			if child != head:
				var offset: Vector3 = skeleton.get_bone_rest(child).origin
				skeleton.set_bone_pose_position(child, Vector3(offset.x, offset.y * _neck_now, offset.z))
		# When the neck cannot reach all the way, the snout still points at the target from where the head got to.
		var head_now: Vector3 = skeleton.get_bone_global_pose(head).origin
		var aim: Vector3 = target - head_now if (target - head_now).length() > 0.05 else along
		_aim(skeleton, head, aim, weight)
	var jaw_bone: int = bone(JAW)
	if jaw_bone >= 0 and jaw > 0.0:
		var pose: Transform3D = skeleton.get_bone_global_pose(jaw_bone)
		pose.basis = Basis(pose.basis.x.normalized(), _jaw_sign * JAW_OPEN * clampf(jaw, 0.0, 1.2)) * pose.basis
		skeleton.set_bone_global_pose(jaw_bone, pose)


## Which way round the jaw's own X axis opens it: the way that drops its tip, in the rest pose (skeleton space +Y is up).
static func _open_sign(skeleton: Skeleton3D) -> float:
	var jaw_bone: int = skeleton.find_bone(JAW)
	if jaw_bone < 0:
		return 1.0
	var rest: Basis = skeleton.get_bone_global_rest(jaw_bone).basis
	var one_way: Vector3 = Basis(rest.x.normalized(), 0.5) * rest.y
	var other_way: Vector3 = Basis(rest.x.normalized(), -0.5) * rest.y
	return 1.0 if one_way.y < other_way.y else -1.0


# ---- stretching along the bones (skin binds) ----------------------------------------------------------------------

## Each frame: the grabbing legs' binds stretched by the leg length, the neck's by its stretch, the rest untouched.
func _stretch_binds() -> void:
	for key: int in _copies:
		var original: Skin = _copies[key][0] as Skin
		var own: Skin = _copies[key][1] as Skin
		for pair: Array in _copies[key][2]:
			var bind: int = int(pair[0])
			var factor: float = _neck_now if int(pair[1]) == bone(NECK) else _leg_length
			var stretched: Transform3D = Transform3D(Basis.from_scale(Vector3(1.0, factor, 1.0)), Vector3.ZERO) * original.get_bind_pose(bind)
			if not own.get_bind_pose(bind).is_equal_approx(stretched):
				own.set_bind_pose(bind, stretched)
