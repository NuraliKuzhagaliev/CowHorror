class_name HairSway
extends SkeletonModifier3D
## Long hair as two strands hanging one from the other (the bones `hair_01` and `hair_02` of the fourth character): they hang
## down, stream back gently with speed, swing on when the head stops or turns, and lie on the back instead of going
## through it. Only the directions of the bones are moved, so hair never stretches or tears off. It replaces the hair
## keys of the clips, which knew neither the lean of the trunk nor the look: added to both, they stood it up behind her.
## Worked out on every peer from how the head is seen to move. The swing is solved exactly for the time of the frame, so it
## looks the same at any frame rate.

const BONES: Array[StringName] = [&"hair_01", &"hair_02"]
## The wind lifts hair by at most this angle (radians); at WIND_HALF (m/s) it is half of it.
const WIND_LIFT: float = deg_to_rad(38.0)
const WIND_HALF: float = 6.5
## The ends are lighter than the roots.
const LIFT_SHARE: Array[float] = [0.75, 1.25]
const WIND_RAISE: Array[float] = [deg_to_rad(1.0), deg_to_rad(14.0)]
## How fast a strand swings (radians a second) and how soon it comes to rest (1: without swinging over).
const SWING: Array[float] = [9.0, 7.0]
const DAMPING: float = 0.6
## The head's speed is smoothed over this long (seconds); its change pushes the hair the other way, at most so much (g).
const SPEED_SECONDS: float = 0.12
const MAX_PUSH: float = 0.45
const GRAVITY: float = 9.8
## The flutter in the wind: radians at full lift, and two rates (radians a second) that never meet.
const FLUTTER: float = deg_to_rad(3.0)
const FLUTTER_RATES: Array[float] = [7.3, 11.9]
## Hair lies on the back: seen from the chest it stays this far behind (share of its length), no further to a side than
## this, and lifts off the back by no more than this (radians).
const OFF_BACK: float = 0.16
const MAX_ASIDE: float = 0.20
const MAX_LIFT: float = deg_to_rad(42.0)
## A bent back is round: the upper strand goes over the shoulder blades (the chest's own lean), the lower one down along
## the whole back.
const HUMP_SHARE: Array[float] = [0.8, 0.2]
## Upright it never points higher than this (the height of its direction: -1 is straight down).
const HIGHEST: float = -0.45
## How much of the head's own turn the strands follow; the rest is the chest's.
const HEAD_SHARE: Array[float] = [0.45, 0.15]
## Faster than this the head was put somewhere (m/s): the hair hangs still again.
const TELEPORT: float = 25.0

var _bones: Array[int] = [-1, -1]
var _rest: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _head: int = -1
var _chest: int = -1
var _neck: int = -1
var _hips: int = -1
var _direction: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _swing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _head_at: Vector3 = Vector3.INF
var _speed: Vector3 = Vector3.ZERO
var _change: Vector3 = Vector3.ZERO
var _clock: float = 0.0


## Adds it to a skeleton that has long hair (after everything else that moves the head); null for the others.
static func add_to(skeleton: Skeleton3D) -> HairSway:
	for bone: StringName in BONES:
		if skeleton.find_bone(bone) < 0:
			return null
	var hair: HairSway = HairSway.new()
	hair.name = "HairSway"
	skeleton.add_child(hair)
	return hair


## Which way a strand hangs now (world).
func direction(strand: int) -> Vector3:
	return _direction[strand]


func _find_bones(skeleton: Skeleton3D) -> void:
	_head = skeleton.find_bone(&"head")
	_chest = skeleton.find_bone(&"chest")
	_neck = skeleton.find_bone(&"neck")
	_hips = skeleton.find_bone(&"hips")
	for strand: int in 2:
		_bones[strand] = skeleton.find_bone(BONES[strand])
	# A strand's way at rest: to the next joint; the last goes on along its own bone.
	var root: Transform3D = skeleton.get_bone_global_rest(_bones[0])
	var middle: Transform3D = skeleton.get_bone_global_rest(_bones[1])
	_rest = [(middle.origin - root.origin).normalized(), middle.basis.y.normalized()]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _head < 0:
		_find_bones(skeleton)
	var shown: Transform3D = RigMeasure.shown(skeleton)
	var to_world: Basis = shown.basis.orthonormalized()
	var chest: Basis = _turned(skeleton, _chest)
	var head: Basis = _turned(skeleton, _head)
	var back: Basis = _back(skeleton, chest)
	_measure(shown * skeleton.get_bone_global_pose(_head).origin, delta)
	for strand: int in 2:
		var goal: Vector3 = hanging(_speed, _push(), LIFT_SHARE[strand], _flutter(strand))
		var solved: Array[Vector3] = swing_to(_direction[strand], _swing[strand], goal, SWING[strand], delta)
		_swing[strand] = solved[1]
		var free: Vector3 = solved[0].normalized() if solved[0].length() > 0.05 else goal
		var kept: Vector3 = on_the_back(free, to_world * back.slerp(chest, HUMP_SHARE[strand]), _raised(strand))
		if not kept.is_equal_approx(free):
			# It has come to lie on the back: what swung it there is spent.
			_swing[strand] = _swing[strand].slide((free - kept).normalized())
		_direction[strand] = kept
		_turn_strand(skeleton, strand, to_world.inverse() * kept, chest.slerp(head, HEAD_SHARE[strand]))


## A bone's turn away from its rest, in skeleton space.
static func _turned(skeleton: Skeleton3D, bone: int) -> Basis:
	return skeleton.get_bone_global_pose(bone).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()


## How the back lies: the chest's turn, tipped along the line from the hips to the neck. A rider's chest bone leans much
## further than the whole back, and hair laid along it alone would stand off the body like a board.
func _back(skeleton: Skeleton3D, chest: Basis) -> Basis:
	var rest: Vector3 = skeleton.get_bone_global_rest(_neck).origin - skeleton.get_bone_global_rest(_hips).origin
	var now: Vector3 = skeleton.get_bone_global_pose(_neck).origin - skeleton.get_bone_global_pose(_hips).origin
	return Basis(Quaternion((chest * rest).normalized(), now.normalized())) * chest


## The head's smoothed speed and how it changes.
func _measure(at: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	var now: Vector3 = (at - _head_at) / delta if _head_at.is_finite() else Vector3.ZERO
	_head_at = at
	if now.length() > TELEPORT:
		_speed = Vector3.ZERO
		_change = Vector3.ZERO
		return
	var before: Vector3 = _speed
	_speed = now + (_speed - now) * exp(-delta / SPEED_SECONDS)
	# Smoothed once more: one frame's bump of the ground is not a tug.
	_change = _change.lerp((_speed - before) / delta, 1.0 - exp(-delta / SPEED_SECONDS))


func _push() -> Vector3:
	return (-_change / GRAVITY).limit_length(MAX_PUSH)


## A rider leans so far that the hair would only lie on the back: the wind gets under it, the ends most.
func _raised(strand: int) -> float:
	return (WIND_RAISE[strand] + _flutter(strand).x * 1.5) * wind_share(Vector2(_speed.x, _speed.z).length())


func _flutter(strand: int) -> Vector2:
	var late: float = strand * 0.9
	return Vector2(sin(_clock * FLUTTER_RATES[0] - late), sin(_clock * FLUTTER_RATES[1] - late)) * FLUTTER


## Where a strand comes to hang (a unit direction in the world) at a speed, pushed by `push` (g), in the wind's flutter.
static func hanging(speed: Vector3, push: Vector3, share: float, flutter: Vector2) -> Vector3:
	var flat: Vector3 = Vector3(speed.x, 0.0, speed.z)
	var pace: float = flat.length()
	var down: Vector3 = Vector3.DOWN + Vector3(push.x, push.y * 0.5, push.z)
	if pace < 0.05:
		return down.normalized()
	var blown: float = wind_share(pace)
	var back: Vector3 = -flat / pace
	var lift: float = (WIND_LIFT * share + flutter.x) * blown
	var aside: Vector3 = back.cross(Vector3.UP) * tan(flutter.y * blown)
	return (down + back * tan(lift) + aside).normalized()


## 0 standing, 0.5 at WIND_HALF, towards 1 beyond.
static func wind_share(pace: float) -> float:
	return pace * pace / (pace * pace + WIND_HALF * WIND_HALF)


## One damped swing towards `goal` for `delta` seconds, exact: [where it is, how fast it moves].
static func swing_to(from: Vector3, moving: Vector3, goal: Vector3, rate: float, delta: float) -> Array[Vector3]:
	var off: Vector3 = from - goal
	var fade: float = DAMPING * rate
	var beat: float = rate * sqrt(1.0 - DAMPING * DAMPING)
	var b: Vector3 = (moving + off * fade) / beat
	var decay: float = exp(-fade * delta)
	var c: float = cos(beat * delta)
	var s: float = sin(beat * delta)
	var at: Vector3 = (off * c + b * s) * decay
	return [goal + at, (b * c - off * s) * beat * decay - at * fade]


## The nearest direction in which hair does not go into the back, over a shoulder or up. `back` is the back's turn in the
## world; the model faces +Z. The wind holds it `raised` off the back (radians).
static func on_the_back(direction: Vector3, back: Basis, raised: float = 0.0) -> Vector3:
	# Not standing up, as long as the body is upright.
	var out: Vector3 = direction
	if back.y.y > 0.5 and out.y > HIGHEST:
		var flat: Vector3 = Vector3(out.x, 0.0, out.z)
		flat = flat.normalized() if flat.length() > 0.01 else -back.z
		out = flat * sqrt(1.0 - HIGHEST * HIGHEST) + Vector3.UP * HIGHEST
	var seen: Vector3 = back.inverse() * out
	var aside: float = clampf(seen.x, -MAX_ASIDE, MAX_ASIDE)
	var lift: float = clampf(atan2(-seen.z, -seen.y), asin(OFF_BACK) + raised, MAX_LIFT)
	var rest: float = sqrt(1.0 - aside * aside)
	return (back * Vector3(aside, -cos(lift) * rest, -sin(lift) * rest)).normalized()


## Turns one bone so that its strand points along `direction` (skeleton space), its breadth across the back as `carried`.
func _turn_strand(skeleton: Skeleton3D, strand: int, direction: Vector3, carried: Basis) -> void:
	var bone: int = _bones[strand]
	var has: Vector3 = (carried * _rest[strand]).normalized()
	var arc: Quaternion = Quaternion(has, direction) if has.dot(direction) > -0.999 else Quaternion.IDENTITY
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(arc) * carried * skeleton.get_bone_global_rest(bone).basis.orthonormalized()
	skeleton.set_bone_global_pose(bone, pose)
