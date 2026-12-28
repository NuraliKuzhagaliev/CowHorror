class_name FieldClaws
extends SkeletonModifier3D
## Her body in the field (`FieldHunt`), on every peer: four claws that stand where they were put down while the body goes
## on over them, a body that folds down into the corn or hangs four metres up, and a head that comes down on its neck to
## somebody's face. The clip of the model knows none of it. Each step is worked out here from how she really moves, so the
## thud (`landed`) comes from the very place and moment a claw touches the ground.
##
## A child of the spider model's `Skeleton3D`, after `ZorkaLegGrowth` (which makes the legs thick) and before anything that
## grabs. Legs and neck are stretched along their bones in the skins (as `KillCowPose` does it): longer, not thicker. In a
## kill it lets go of everything.

## A claw has come down (the world): 0 to 3 as in `ZorkaLegGrowth.LEGS`; `force` 0 to 1, a blow is 1.
signal landed(index: int, at: Vector3, force: float)

const NODE_NAME: String = "FieldClaws"
const FRONT_LEFT: int = 0
const FRONT_RIGHT: int = 1
const REAR_LEFT: int = 2
const REAR_RIGHT: int = 3
## They step in pairs across, the second of a pair a moment after the first.
const PAIRS: Array[Vector2i] = [Vector2i(FRONT_LEFT, REAR_RIGHT), Vector2i(FRONT_RIGHT, REAR_LEFT)]
const SECOND_AFTER: float = 0.1
## Where a claw stands under a body at rest: to the side (standing high, folded low), before and behind its middle.
const ASIDE: Vector2 = Vector2(1.9, 2.5)
const AHEAD: float = 1.7
const BACK: float = 1.9
## A claw is lifted when it is so far from there (standing, going fast), and set down so far ahead of it.
const LETS_LAG: Vector2 = Vector2(0.75, 1.7)
const SETS_AHEAD: float = 0.45
const SETS_AHEAD_MOST: float = 1.7
const FAST: float = 3.0
const SWING: Vector2 = Vector2(0.44, 0.22)
const RUN: float = 7.0
const STEP_HIGH: float = 1.1
## Farther from its place than this she has been moved, not walked: the claws are simply there.
const MOVED: float = 11.0
## A claw that waits over its mark hangs so high, and comes down in so many seconds.
const HANGS: float = 2.6
const FALLS_FOR: float = 0.11
const PULLED_UP: float = 2.6
## How far the legs stretch along their bones, and the last piece of them.
const STRETCH_MOST: float = 6.0
const CLAW_STRETCH_MOST: float = 1.5
## A leg that reaches far is as thick as a trunk, not a thread.
const THICKER: float = 1.8
const THICK_FROM: Vector2 = Vector2(1.3, 3.0)
const NEARLY_STRAIGHT: float = 0.93
## Her body over the ground (metres): folded into the corn, and with her head at somebody's face. Standing it is as high as
## the legs make it. How fast it goes up and down.
const FOLDED: float = 0.12
const STOOPS: float = 1.95
const RISES: float = 3.4
const SINKS: float = 0.7
const FOLDS: float = 2.2
## The head: its tip stays so far from the eyes, first and after some seconds, and goes from face to face so fast.
const SNOUT: float = 0.72
const FROM_THE_FACE: Vector2 = Vector2(0.75, 0.32)
const COMES_CLOSER: float = 4.0
const OVER_THE_EYES: float = 0.2
const HEAD_SPEED: float = 1.7
const HEAD_TAKES: float = 2.6
const NECK_MOST: float = 6.0
## Her own four legs hang from her as dead things do: drawn up a little before somebody's face (radians).
const OWN_LEGS: Array[String] = ["leg_front_upper.L", "leg_front_upper.R", "leg_rear_upper.L", "leg_rear_upper.R"]
const DRAWN_UP: float = 0.75
## What the breath does to it.
const SWAY: Vector3 = Vector3(0.05, 0.035, 0.05)

enum Mode { PLANTED, SWING, RAISED, FALLS, STAYS, PULLED }


## One of the four.
class Claw:
	extends RefCounted
	var mode: Mode = Mode.PLANTED
	var tip: Vector3 = Vector3.INF
	var from: Vector3
	var to: Vector3
	var time: float = 0.0
	var takes: float = 0.4
	var stretch: float = 1.0
	var end_stretch: float = 1.0
	var thick: float = 1.0
	## RAISED: it comes down here by itself (INF: when it is told).
	var comes_down: Vector3 = Vector3.INF


var cow: Zorka
var growth: ZorkaLegGrowth
var claws: Array[Claw] = []
## 1: up on her long legs. 0: folded into the corn.
var stands: bool = true
## Whose face the head goes to: gives the eyes in the world, or INF. While it is valid she stoops.
var face_of: Callable = Callable()
## What the rays for the ground leave out (she and the bikes).
var passes_through: Callable = Callable()
## 0 to 1: how far the head is on its way down.
var look: float = 0.0
## Her breathing, 0 to 1 and back (FieldPresence moves it together with the sound): the head and the jaw follow it.
var breath: float = 0.0
## Her speed over the ground here.
var pace: float = 0.0

var _bones: Dictionary[String, int] = {}
var _was_at: Vector3 = Vector3.INF
var _velocity: Vector3 = Vector3.ZERO
var _lift: float = 2.0
var _turn: int = 0
var _clock: float = 0.0
var _head_at: Vector3 = Vector3.INF
var _eyes: Vector3 = Vector3.INF
var _neck_stretch: float = 1.0
var _stares_for: float = 0.0
var _jaw_sign: float = 1.0
## Mesh -> its own skin; and for each copy: the original, the copy, [bind, bone] of what is stretched.
var _skins: Dictionary[MeshInstance3D, Skin] = {}
var _copies: Dictionary[int, Array] = {}


## Puts them on her (idempotent). Null when her spider's body cannot be built.
static func take(of_cow: Zorka) -> FieldClaws:
	if of_cow.form == null:
		return null
	of_cow.form._ensure_spider()
	var model: Node3D = of_cow.form._models.get(ZorkaClips.Kind.SPIDER) as Node3D
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D if model != null else null
	if skeleton == null:
		return null
	var found: FieldClaws = skeleton.get_node_or_null(NODE_NAME) as FieldClaws
	if found != null:
		return found
	var made: FieldClaws = FieldClaws.new()
	made.name = NODE_NAME
	made.cow = of_cow
	made.growth = skeleton.get_node(^"LegGrowth") as ZorkaLegGrowth
	skeleton.add_child(made)
	skeleton.move_child(made, made.growth.get_index() + 1)
	made._read(skeleton)
	return made


## Off her again, everything as it was.
func leave() -> void:
	for mesh: MeshInstance3D in _skins:
		if is_instance_valid(mesh):
			mesh.skin = _skins[mesh]
	_skins.clear()
	_copies.clear()
	growth.held_lift = -1.0
	get_parent().remove_child(self)
	queue_free()


func _read(skeleton: Skeleton3D) -> void:
	for bone: String in ["neck", "head", "jaw"] + OWN_LEGS:
		_bones[bone] = skeleton.find_bone(bone)
	var stretched: Dictionary[int, bool] = {_bones["neck"]: true}
	for leg: Array in ZorkaLegGrowth.LEGS:
		claws.append(Claw.new())
		for bone: String in leg:
			_bones[bone] = skeleton.find_bone(bone)
			stretched[_bones[bone]] = true
	_jaw_sign = KillCowPose._open_sign(skeleton)
	for node: Node in skeleton.get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.skin == null:
			continue
		var original: Skin = mesh.skin
		var id: int = original.get_instance_id()
		if not _copies.has(id):
			var binds: Array[Vector2i] = []
			for bind: int in original.get_bind_count():
				var bone: int = original.get_bind_bone(bind)
				if bone < 0:
					bone = skeleton.find_bone(original.get_bind_name(bind))
				if stretched.has(bone):
					binds.append(Vector2i(bind, bone))
			_copies[id] = [original, original.duplicate() as Skin, binds]
		_skins[mesh] = original
		mesh.skin = _copies[id][1] as Skin


# ---- what the hunt asks of them ---------------------------------------------------------------------------------------

## The claw goes up over this place and hangs there.
func raise(index: int, over: Vector3, seconds: float = 0.4) -> void:
	var claw: Claw = claws[index]
	claw.mode = Mode.RAISED
	claw.from = claw.tip if claw.tip.is_finite() else over
	claw.to = over + Vector3.UP * HANGS
	claw.time = 0.0
	claw.takes = maxf(seconds, 0.05)
	claw.comes_down = Vector3.INF


## It goes up over this place, and comes down on it so long after.
func stamp(index: int, at: Vector3, hangs_for: float) -> void:
	raise(index, at, hangs_for)
	claws[index].comes_down = at


## It comes down there and stays, whatever she does.
func strike(index: int, at: Vector3) -> void:
	var claw: Claw = claws[index]
	claw.mode = Mode.FALLS
	claw.from = claw.tip if claw.tip.is_finite() and claw.tip.y > at.y + 0.6 else at + Vector3.UP * HANGS
	claw.to = at
	claw.time = 0.0
	claw.takes = FALLS_FOR


## Slowly out of the ground; then it is hers again.
func pull(index: int, seconds: float) -> void:
	var claw: Claw = claws[index]
	claw.mode = Mode.PULLED
	claw.from = claw.tip
	claw.to = claw.tip + Vector3.UP * PULLED_UP
	claw.time = 0.0
	claw.takes = maxf(seconds, 0.1)


## They walk again, all of them.
func let_go() -> void:
	for index: int in claws.size():
		free_claw(index)


## This one walks again.
func free_claw(index: int) -> void:
	if claws[index].mode in [Mode.RAISED, Mode.STAYS, Mode.PULLED]:
		claws[index].mode = Mode.PLANTED


## The one that strikes something on this side of her (the world).
func striker(at: Vector3) -> int:
	return FRONT_LEFT if (cow.global_transform.affine_inverse() * at).x < 0.0 else FRONT_RIGHT


func tip(index: int) -> Vector3:
	return claws[index].tip


## The own skins again for a moment: somebody else is about to copy them.
func relax() -> void:
	_neck_stretch = 1.0
	for claw: Claw in claws:
		claw.stretch = 1.0
		claw.end_stretch = 1.0
		claw.thick = 1.0
	_stretch_binds()


## The middle of her skull now, in the world.
func head() -> Vector3:
	return _head_at if _head_at.is_finite() and look > 0.5 else cow.global_transform * Vector3(0.0, 1.45 + _lift, -1.2)


## Under the middle of her body.
func belly() -> Vector3:
	return cow.global_position + Vector3.UP * (_lift + 0.75)


# ---- the walk -----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if cow == null or delta <= 0.0 or not cow.visible:
		_was_at = Vector3.INF
		for claw: Claw in claws:
			claw.tip = Vector3.INF
		return
	_clock += delta
	var here: Vector3 = cow.global_position
	var moved: Vector3 = (here - _was_at) * Vector3(1.0, 0.0, 1.0) if _was_at.is_finite() else Vector3.ZERO
	_was_at = here
	if moved.length() > 3.0:
		moved = Vector3.ZERO
	_velocity = _velocity.lerp(moved / delta, 1.0 - exp(-10.0 * delta))
	pace = _velocity.length()
	_rise(delta)
	for index: int in claws.size():
		_move(index, delta)
	_step_on()


func _rise(delta: float) -> void:
	var stoops: bool = face_of.is_valid()
	look = move_toward(look, 1.0 if stoops else 0.0, delta / (HEAD_TAKES if stoops else 1.1))
	var high: float = growth.high() if stands else FOLDED
	var wanted: float = lerpf(high, STOOPS, smoothstep(0.0, 1.0, look))
	_lift = move_toward(_lift, wanted, (RISES if wanted > _lift else FOLDS if look <= 0.0 else SINKS) * delta)
	growth.held_lift = _lift


## Where this claw stands when she stands still here.
func home(index: int) -> Vector3:
	var left: float = -1.0 if index in [FRONT_LEFT, REAR_LEFT] else 1.0
	var is_front: bool = index in [FRONT_LEFT, FRONT_RIGHT]
	var aside: float = lerpf(ASIDE.y, ASIDE.x, clampf(_lift / 2.0, 0.0, 1.0))
	return cow.global_transform * Vector3(left * aside, 0.0, -AHEAD if is_front else BACK)


func _move(index: int, delta: float) -> void:
	var claw: Claw = claws[index]
	if not claw.tip.is_finite() and claw.mode not in [Mode.PLANTED, Mode.SWING]:
		# She has only just come into this world, and it is wanted somewhere already.
		claw.tip = _ground(home(index))
	if not claw.tip.is_finite() or claw.mode in [Mode.PLANTED, Mode.SWING] and claw.tip.distance_to(home(index)) > MOVED:
		claw.tip = _ground(home(index))
		claw.mode = Mode.PLANTED
		return
	claw.time += delta
	var share: float = clampf(claw.time / claw.takes, 0.0, 1.0)
	match claw.mode:
		Mode.SWING:
			if claw.time < 0.0:
				return
			claw.tip = claw.from.lerp(claw.to, smoothstep(0.0, 1.0, share)) + Vector3.UP * sin(PI * pow(share, 0.8)) * STEP_HIGH
			if share >= 1.0:
				_land(index, clampf(remap(pace, 1.0, RUN, 0.35, 0.75), 0.35, 0.75), Mode.PLANTED)
		Mode.RAISED:
			claw.tip = claw.from.lerp(claw.to, smoothstep(0.0, 1.0, share)) + Vector3.UP * sin(PI * share) * 1.5
			if share >= 1.0 and claw.comes_down.is_finite():
				strike(index, claw.comes_down)
			elif share >= 1.0:
				# It trembles over them.
				claw.tip += Vector3(sin(_clock * 31.0), sin(_clock * 23.0), cos(_clock * 27.0)) * 0.025
		Mode.FALLS:
			claw.tip = claw.from.lerp(claw.to, share * share)
			if share >= 1.0:
				_land(index, 1.0, Mode.STAYS)
		Mode.PULLED:
			claw.tip = claw.from.lerp(claw.to, share * share)
			if share >= 1.0:
				claw.mode = Mode.PLANTED


func _land(index: int, force: float, then: Mode) -> void:
	var claw: Claw = claws[index]
	claw.tip = claw.to
	claw.mode = then
	landed.emit(index, claw.tip, force)


## The pair that lags most behind her takes its step when no other claw is in the air.
func _step_on() -> void:
	for claw: Claw in claws:
		if claw.mode == Mode.SWING:
			return
	var lag: float = lerpf(LETS_LAG.x, LETS_LAG.y, clampf(pace / FAST, 0.0, 1.0))
	for offset: int in PAIRS.size():
		var pair: Vector2i = PAIRS[(_turn + offset) % PAIRS.size()]
		if maxf(_lag(pair.x), _lag(pair.y)) < lag:
			continue
		_lift_claw(pair.x, 0.0)
		_lift_claw(pair.y, SECOND_AFTER)
		_turn = (_turn + offset + 1) % PAIRS.size()
		return


func _lag(index: int) -> float:
	if claws[index].mode != Mode.PLANTED:
		return 0.0
	return ((home(index) - claws[index].tip) * Vector3(1.0, 0.0, 1.0)).length()


func _lift_claw(index: int, after: float) -> void:
	var claw: Claw = claws[index]
	if claw.mode != Mode.PLANTED:
		return
	claw.takes = lerpf(SWING.x, SWING.y, clampf(pace / RUN, 0.0, 1.0))
	claw.mode = Mode.SWING
	claw.time = -after
	claw.from = claw.tip
	var on: Vector3 = _velocity * (claw.takes + after) + (_velocity * SETS_AHEAD).limit_length(SETS_AHEAD_MOST)
	claw.to = _ground(home(index) + on)


func _ground(at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(at.x, cow.global_position.y + 6.0, at.z), Vector3(at.x, cow.global_position.y - 6.0, at.z), 1)
	ray.exclude = passes_through.call() if passes_through.is_valid() else [cow.get_rid()]
	var hit: Dictionary = cow.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else Vector3(at.x, cow.global_position.y, at.z)


# ---- the pose -----------------------------------------------------------------------------------------------------------

func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or cow == null or growth.amount <= 0.0 or skeleton.has_node(^"KillCowPose"):
		_head_at = Vector3.INF
		return
	var to_local: Transform3D = skeleton.global_transform.affine_inverse()
	for index: int in claws.size():
		if claws[index].tip.is_finite():
			_plant(skeleton, index, to_local * claws[index].tip)
	_draw_up_her_legs(skeleton)
	_pose_head(skeleton, to_local, delta)
	_stretch_binds()


## The claw's tip there, the last piece of the leg nearly upright, the knee up and out; the leg as long as it takes.
func _plant(skeleton: Skeleton3D, index: int, at: Vector3) -> void:
	var claw: Claw = claws[index]
	var leg: Array = ZorkaLegGrowth.LEGS[index]
	var upper: int = _bones[str(leg[0])]
	var mid: int = _bones[str(leg[1])]
	var end: int = _bones[str(leg[2])]
	var root: Vector3 = skeleton.get_bone_global_pose(upper).origin
	skeleton.set_bone_pose_scale(upper, skeleton.get_bone_pose_scale(upper) * claw.thick)
	var thick: float = skeleton.get_bone_global_pose(upper).basis.get_scale().y
	var first: float = skeleton.get_bone_rest(mid).origin.length() * thick
	var second: float = skeleton.get_bone_rest(end).origin.length() * thick
	var side: float = signf(root.x)
	var entry: Vector3 = Vector3(-side * ZorkaLegGrowth.CLAW_IN, -1.0, clampf((at.z - root.z) * 0.06, -0.4, 0.4)).normalized()
	var last: float = ZorkaLegGrowth.CLAW_LENGTH * thick
	var ankle: Vector3 = at - entry * last * claw.end_stretch
	var wanted: float = clampf(root.distance_to(ankle) / ((first + second) * NEARLY_STRAIGHT), 1.0, STRETCH_MOST)
	claw.stretch = lerpf(claw.stretch, wanted, 0.5) if wanted < claw.stretch else wanted
	claw.end_stretch = clampf(lerpf(1.0, claw.stretch, 0.4), 1.0, CLAW_STRETCH_MOST)
	claw.thick = lerpf(claw.thick, lerpf(1.0, THICKER, smoothstep(THICK_FROM.x, THICK_FROM.y, root.distance_to(at) / maxf(growth.length, 1.0))), 0.4)
	ankle = at - entry * last * claw.end_stretch
	var far: float = smoothstep(1.4, 3.0, claw.stretch)
	var pole: Vector3 = Vector3(side * lerpf(1.0, 0.25, far), lerpf(0.8, 1.0, far), signf(at.z - root.z) * 0.3)
	var knee: Vector3 = KillCowPose._knee(root, ankle, first * claw.stretch, second * claw.stretch, pole)
	_aim(skeleton, upper, knee - root)
	skeleton.set_bone_pose_position(mid, skeleton.get_bone_rest(mid).origin * claw.stretch)
	_aim(skeleton, mid, ankle - knee)
	skeleton.set_bone_pose_position(end, skeleton.get_bone_rest(end).origin * claw.stretch)
	_aim(skeleton, end, entry)


## A bone lies along this way (the skeleton's space); it keeps its thickness.
static func _aim(skeleton: Skeleton3D, bone: int, way: Vector3) -> void:
	if way.length() < 0.001:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(pose.basis.y.normalized(), way.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _draw_up_her_legs(skeleton: Skeleton3D) -> void:
	var amount: float = smoothstep(0.0, 0.8, look) * DRAWN_UP
	if amount <= 0.0:
		return
	for index: int in OWN_LEGS.size():
		var bone: int = _bones[OWN_LEGS[index]]
		var pose: Transform3D = skeleton.get_bone_global_pose(bone)
		var swing: float = sin(_clock * 1.1 + index * 1.7) * 0.07
		# The front ones forwards, the hind ones back.
		pose.basis = Basis(Vector3.RIGHT, (amount + swing) * (-1.0 if index < 2 else 1.0)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)


## The head hangs down before somebody's face and looks into it. The neck grows as long as that needs.
func _pose_head(skeleton: Skeleton3D, to_local: Transform3D, delta: float) -> void:
	_neck_stretch = 1.0
	var neck: int = _bones["neck"]
	var skull: int = _bones["head"]
	var weight: float = smoothstep(0.05, 0.95, look)
	if face_of.is_valid():
		var eyes: Vector3 = face_of.call()
		if eyes.is_finite():
			_eyes = eyes
	if weight <= 0.0 or not _eyes.is_finite():
		_head_at = Vector3.INF
		return
	var ahead: Vector3 = -cow.global_basis.z
	_stares_for = _stares_for + delta if look >= 1.0 and _head_at.is_finite() and _head_at.distance_to(_eyes) < 2.2 else 0.0
	var tip_from: float = lerpf(FROM_THE_FACE.x, FROM_THE_FACE.y, smoothstep(0.0, COMES_CLOSER, _stares_for))
	var wanted: Vector3 = _eyes + ahead * (tip_from + SNOUT) + Vector3.UP * OVER_THE_EYES
	wanted += Vector3(sin(_clock * 0.83) * SWAY.x, sin(_clock * 0.61 + 1.0) * SWAY.y - breath * 0.03, 0.0) + ahead * (sin(_clock * 0.47) - breath) * SWAY.z
	_head_at = wanted if not _head_at.is_finite() else _head_at.move_toward(wanted, HEAD_SPEED * delta)
	var base: Vector3 = skeleton.get_bone_global_pose(neck).origin
	var joint: Vector3 = to_local * _head_at
	var rest: float = skeleton.get_bone_rest(skull).origin.length()
	var span: Vector3 = (skeleton.get_bone_global_pose(skull).origin - base).lerp(joint - base, weight)
	_neck_stretch = clampf(span.length() / rest, 1.0, NECK_MOST)
	_aim(skeleton, neck, span)
	for child: int in skeleton.get_bone_children(neck):
		var at: Vector3 = skeleton.get_bone_rest(child).origin
		skeleton.set_bone_pose_position(child, Vector3(at.x, at.y * _neck_stretch, at.z))
	# Snout to the face, the forehead up: she has turned it all the way round.
	var snout: Vector3 = (to_local * _eyes - skeleton.get_bone_global_pose(skull).origin).normalized()
	var under: Vector3 = -(Vector3.UP - snout * snout.y).normalized()
	var turned: Basis = Basis(snout.cross(under), snout, under)
	var pose: Transform3D = skeleton.get_bone_global_pose(skull)
	pose.basis = Basis(pose.basis.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), weight))
	skeleton.set_bone_global_pose(skull, pose)
	var jaw: int = _bones["jaw"]
	var hinge: Transform3D = skeleton.get_bone_global_pose(jaw)
	hinge.basis = Basis(hinge.basis.x.normalized(), _jaw_sign * (0.12 + 0.3 * breath) * weight) * hinge.basis
	skeleton.set_bone_global_pose(jaw, hinge)


func _stretch_binds() -> void:
	for id: int in _copies:
		var original: Skin = _copies[id][0] as Skin
		var own: Skin = _copies[id][1] as Skin
		for pair: Vector2i in _copies[id][2] as Array[Vector2i]:
			var long: float = _stretch_of(pair.y)
			var bind: Transform3D = Transform3D(Basis.from_scale(Vector3(1.0, long, 1.0)), Vector3.ZERO) * original.get_bind_pose(pair.x)
			if not own.get_bind_pose(pair.x).is_equal_approx(bind):
				own.set_bind_pose(pair.x, bind)


func _stretch_of(bone: int) -> float:
	if bone == _bones["neck"]:
		return _neck_stretch
	for index: int in claws.size():
		var leg: Array = ZorkaLegGrowth.LEGS[index]
		if bone == _bones[str(leg[2])]:
			return claws[index].end_stretch
		if bone == _bones[str(leg[0])] or bone == _bones[str(leg[1])]:
			return claws[index].stretch
	return 1.0
