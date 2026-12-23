class_name HairSway
extends SkeletonModifier3D
## Long hair (the fourth character's) as a chain of bones (HairStrands): it lies along the neck and the back however they
## are bent, falls away over the hips, streams back gently with speed, flutters at the ends and swings on when the head
## stops or turns. Only the directions of the bones are moved, so hair never stretches or tears off. It replaces the hair
## keys of the clips, which knew neither the lean of the trunk nor the look: added to both, they stood it up behind her.
## Worked out on every peer from how the head is seen to move. The swing is solved exactly for the time of the frame, so it
## looks the same at any frame rate.

## The wind lifts hair by at most this angle (radians); at WIND_HALF (m/s) it is half of it.
const WIND_LIFT: float = deg_to_rad(38.0)
const WIND_HALF: float = 6.5
## By row, from the roots to the ends, which are lighter: the share of the wind's lift, and how far the wind raises a row
## off a back it would lie on (radians).
const LIFT_SHARE: Array[float] = [0.7, 0.8, 0.95, 1.1, 1.3]
const WIND_RAISE: Array[float] = [0.0, 0.0, 0.0, deg_to_rad(5.0), deg_to_rad(24.0)]
## How fast a strand swings (radians a second) and how soon it comes to rest (1: without swinging over).
const SWING: Array[float] = [9.5, 9.0, 8.0, 7.0, 6.0]
const DAMPING: float = 0.6
## The head's speed is smoothed over this long (seconds); its change pushes the hair the other way, at most so much (g).
const SPEED_SECONDS: float = 0.12
const MAX_PUSH: float = 0.45
const GRAVITY: float = 9.8
## The flutter in the wind: radians by row at full wind, two rates (radians a second) that never meet, and how much later
## each row and each strand flutters (radians), so that it runs down the hair as a wave.
const FLUTTER: Array[float] = [0.0, deg_to_rad(1.5), deg_to_rad(4.0), deg_to_rad(8.0), deg_to_rad(13.0)]
const FLUTTER_RATES: Array[float] = [7.3, 11.9]
const LATER_ROW: float = 0.8
const LATER_STRAND: float = 1.3
## The outer strands drift this far outwards and hang so much lower or higher than the middle one (radians at full wind).
const FAN: float = deg_to_rad(9.0)
const UNEVEN: float = deg_to_rad(6.0)
## Seen from the back hair goes no further to a side than this (share of its length); it lies off the line of the back
## by this where nothing else is known, and by no more than the last (radians).
const MAX_ASIDE: float = 0.22
const OFF_BACK: float = deg_to_rad(3.0)
const MAX_LIFT: float = deg_to_rad(50.0)
## A joint bends by no more than this against the one above it (radians): hair curves, it does not fold.
const MAX_BEND: float = deg_to_rad(24.0)
## The back it lies on: this many points down the hair's own line at rest, each carried by the trunk bones beside it.
const GUIDES: int = 18
const TRUNK: Array[StringName] = [&"neck", &"chest", &"spine", &"hips"]
## Upright it never points higher than this (the height of its direction: -1 is straight down).
const HIGHEST: float = -0.45
## How much of the head's own turn the strands follow; the rest is the chest's.
const HEAD_SHARE: Array[float] = [0.45, 0.3, 0.15, 0.08, 0.0]
## Faster than this the head was put somewhere (m/s): the hair hangs still again.
const TELEPORT: float = 25.0

var _joints: Array[HairStrands.Joint] = []
var _trunk: Array[int] = []
var _head: int = -1
var _direction: Array[Vector3] = []
var _swing: Array[Vector3] = []
## The guides at rest, and for each the trunk bone above it with the share of the next one below.
var _guides: PackedVector3Array = []
var _guide_on: PackedFloat32Array = []
var _head_at: Vector3 = Vector3.INF
var _speed: Vector3 = Vector3.ZERO
var _change: Vector3 = Vector3.ZERO
var _clock: float = 0.0


## Adds it to a skeleton that has long hair (after everything else that moves the head); null for the others.
static func add_to(skeleton: Skeleton3D) -> HairSway:
	for bone: StringName in HairStrands.OLD + TRUNK:
		if skeleton.find_bone(bone) < 0:
			return null
	var hair: HairSway = HairSway.new()
	hair.name = "HairSway"
	hair._set_up(skeleton)
	skeleton.add_child(hair)
	return hair


## The chain, each joint after the one it hangs from.
func joints() -> Array[HairStrands.Joint]:
	return _joints


## Which way the middle strand goes in a row (0 the roots, 4 the ends), in the world.
func direction(row: int) -> Vector3:
	for index: int in _joints.size():
		if _joints[index].row == row and _joints[index].side == 0:
			return _direction[index]
	return Vector3.DOWN


func _set_up(skeleton: Skeleton3D) -> void:
	_head = skeleton.find_bone(&"head")
	for bone: StringName in TRUNK:
		_trunk.append(skeleton.find_bone(bone))
	_joints = HairStrands.grow(skeleton)
	for joint: HairStrands.Joint in _joints:
		_direction.append(joint.along)
		_swing.append(Vector3.ZERO)
	_lay_guides(skeleton)


func _lay_guides(skeleton: Skeleton3D) -> void:
	var line: PackedVector3Array = HairStrands.line(skeleton)
	var heights: PackedFloat32Array = []
	for bone: int in _trunk:
		heights.append(skeleton.get_bone_global_rest(bone).origin.y)
	for index: int in GUIDES:
		var along: float = float(index) / (GUIDES - 1) * (line.size() - 1)
		var from: int = mini(int(along), line.size() - 2)
		var point: Vector3 = line[from].lerp(line[from + 1], along - from)
		_guides.append(point)
		var on: float = _trunk.size() - 1.0
		for bone: int in _trunk.size() - 1:
			if point.y > heights[bone + 1]:
				on = bone + clampf((heights[bone] - point.y) / (heights[bone] - heights[bone + 1]), 0.0, 1.0)
				break
		_guide_on.append(on)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var shown: Transform3D = RigMeasure.shown(skeleton)
	var to_world: Basis = shown.basis.orthonormalized()
	var chest: Basis = _turned(skeleton, _trunk[1])
	var head: Basis = _turned(skeleton, _head)
	var back: Basis = _back(skeleton, chest)
	var lain: PackedVector3Array = _guides_now(skeleton)
	_measure(shown * skeleton.get_bone_global_pose(_head).origin, delta)
	for index: int in _joints.size():
		var joint: HairStrands.Joint = _joints[index]
		var goal: Vector3 = hanging(_speed, _push(), LIFT_SHARE[joint.row], _flutter(joint))
		if joint.above >= 0:
			goal = bent(_direction[joint.above], goal)
		var solved: Array[Vector3] = swing_to(_direction[index], _swing[index], goal, SWING[joint.row], delta)
		_swing[index] = solved[1]
		var free: Vector3 = solved[0].normalized() if solved[0].length() > 0.05 else goal
		var at: Vector3 = skeleton.get_bone_global_pose(joint.bone).origin
		var least: float = lies_at(at, joint.length, lain, back) + _raised(joint)
		var kept: Vector3 = on_the_back(free, to_world * back, least)
		if not kept.is_equal_approx(free):
			# It has come to lie on the back: what swung it there is spent.
			_swing[index] = _swing[index].slide((free - kept).normalized())
		_direction[index] = kept
		_turn(skeleton, joint, to_world.inverse() * kept, back.slerp(chest, 0.5).slerp(head, HEAD_SHARE[joint.row]))


## The guides where the trunk has carried them (skeleton space).
func _guides_now(skeleton: Skeleton3D) -> PackedVector3Array:
	var moved: Array[Transform3D] = []
	for bone: int in _trunk:
		moved.append(skeleton.get_bone_global_pose(bone) * skeleton.get_bone_global_rest(bone).affine_inverse())
	var out: PackedVector3Array = []
	for index: int in _guides.size():
		var upper: int = mini(int(_guide_on[index]), _trunk.size() - 2)
		out.append((moved[upper] * _guides[index]).lerp(moved[upper + 1] * _guides[index], _guide_on[index] - upper))
	return out


## A bone's turn away from its rest, in skeleton space.
static func _turned(skeleton: Skeleton3D, bone: int) -> Basis:
	return skeleton.get_bone_global_pose(bone).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()


## How the back lies: the chest's turn, tipped along the line from the hips to the neck. A rider's chest bone leans much
## further than the whole back, and hair laid along it alone would stand off the body like a board.
func _back(skeleton: Skeleton3D, chest: Basis) -> Basis:
	var rest: Vector3 = skeleton.get_bone_global_rest(_trunk[0]).origin - skeleton.get_bone_global_rest(_trunk[3]).origin
	var now: Vector3 = skeleton.get_bone_global_pose(_trunk[0]).origin - skeleton.get_bone_global_pose(_trunk[3]).origin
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
func _raised(joint: HairStrands.Joint) -> float:
	var wind: float = wind_share(Vector2(_speed.x, _speed.z).length())
	return maxf(WIND_RAISE[joint.row] + _flutter(joint).x, 0.0) * wind


## How a joint flutters at full wind (radians): x lifts it, y takes it aside, an outer strand outwards.
func _flutter(joint: HairStrands.Joint) -> Vector2:
	var late: float = joint.row * LATER_ROW + joint.side * LATER_STRAND
	var wave: Vector2 = Vector2(sin(_clock * FLUTTER_RATES[0] - late), sin(_clock * FLUTTER_RATES[1] - late) * 0.6)
	var out: Vector2 = wave * FLUTTER[joint.row]
	if joint.row < HairStrands.TRUNK:
		return out
	return out + Vector2(UNEVEN * (absf(joint.side - 0.4) - 0.7), FAN * joint.side)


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


## `goal`, bent no further than a joint can against the direction above it (unit vectors).
static func bent(above: Vector3, goal: Vector3) -> Vector3:
	var angle: float = above.angle_to(goal)
	if angle <= MAX_BEND or angle > PI - 0.01:
		return goal
	return above.slerp(goal, MAX_BEND / angle)


## How far a bone that begins `at` is lifted from the line of the back (radians, may be negative) when its end lies on the
## guides: each bone starts where the last one came to lie, so the hair takes the curve of the back. `back` is the
## back's turn, all in one space.
static func lies_at(at: Vector3, length: float, lain: PackedVector3Array, back: Basis) -> float:
	var seen: Basis = back.inverse()
	var before: Vector2 = Vector2.INF
	# From the ends up: the last place where the guides leave the reach of the bone.
	for index: int in range(lain.size() - 1, -1, -1):
		var way: Vector3 = seen * (lain[index] - at)
		var point: Vector2 = Vector2(-way.z, -way.y)
		if point.length() <= length or index == 0:
			var crosses: float = -1.0
			if before.is_finite():
				crosses = Geometry2D.segment_intersects_circle(point, before, Vector2.ZERO, length)
			if crosses >= 0.0:
				point = point.lerp(before, crosses)
			return clampf(atan2(point.x, point.y), -MAX_LIFT, MAX_LIFT)
		before = point
	return -MAX_LIFT


## The nearest direction in which hair does not go into the back, over a shoulder or up. `back` is the back's turn in the
## world; the model faces +Z. It is lifted off the line of the back by at least `least` (radians).
static func on_the_back(direction: Vector3, back: Basis, least: float = OFF_BACK) -> Vector3:
	# Not standing up, as long as the body is upright.
	var out: Vector3 = direction
	if back.y.y > 0.5 and out.y > HIGHEST:
		var flat: Vector3 = Vector3(out.x, 0.0, out.z)
		flat = flat.normalized() if flat.length() > 0.01 else -back.z
		out = flat * sqrt(1.0 - HIGHEST * HIGHEST) + Vector3.UP * HIGHEST
	var seen: Vector3 = back.inverse() * out
	var aside: float = clampf(seen.x, -MAX_ASIDE, MAX_ASIDE)
	var lift: float = clampf(atan2(-seen.z, -seen.y), minf(least, MAX_LIFT), MAX_LIFT)
	var rest: float = sqrt(1.0 - aside * aside)
	return (back * Vector3(aside, -cos(lift) * rest, -sin(lift) * rest)).normalized()


## Turns one bone so that it points along `direction` (skeleton space), its breadth across the back as `carried`.
func _turn(skeleton: Skeleton3D, joint: HairStrands.Joint, direction: Vector3, carried: Basis) -> void:
	var has: Vector3 = (carried * joint.along).normalized()
	var arc: Quaternion = Quaternion(has, direction) if has.dot(direction) > -0.999 else Quaternion.IDENTITY
	var pose: Transform3D = skeleton.get_bone_global_pose(joint.bone)
	pose.basis = Basis(arc) * carried * skeleton.get_bone_global_rest(joint.bone).basis.orthonormalized()
	skeleton.set_bone_global_pose(joint.bone, pose)
