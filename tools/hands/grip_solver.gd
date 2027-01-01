extends RefCounted
## Closes a hand on a thing, offline (tools/hands/bake_grips.tscn): the palm is laid against the thing's real triangles, then
## every finger bends joint by joint until it touches, the way grasp planners do it. A link that touches stops the
## joints before it; the ones after it go on closing. The thumb comes last and may rest on the fingers.
## Everything here is in the hand bone's own space.

enum Way { PALM, HOOK, PINCH, FLAT }

const STEP: float = deg_to_rad(5.0)
const FINE: float = deg_to_rad(0.7)
## How fast the three joints close against each other, how far they can, and where they start (opened back a little).
const PACE: Vector3 = Vector3(1.0, 1.15, 0.75)
const LIMIT: Vector3 = Vector3(88.0, 105.0, 68.0)
const OPEN: Vector3 = Vector3(-14.0, 0.0, 0.0)
const THUMB_OPEN: Vector3 = Vector3(-22.0, 0.0, 0.0)
## Every way a thumb can lie is tried: how far it swings sideways, how far its root turns over the palm, how much its
## two outer joints bend (degrees; the last joint bends a little more than the middle one).
const THUMB_SWINGS: Array[float] = [-60.0, -45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 42.0]
const THUMB_ROOTS: Array[float] = [-22.0, -10.0, 2.0, 14.0, 26.0, 38.0, 50.0, 62.0, 74.0]
const THUMB_BENDS: Array[float] = [0.0, 12.0, 24.0, 36.0, 48.0]
## The best few hands by their fingers get their thumbs tried.
const FINALISTS: int = 3
## Under a flat thing the fingers stay nearly straight, so its face is free to be looked at.
const FLAT_LIMIT: Vector3 = Vector3(14.0, 26.0, 18.0)
## Fingers that meet nothing stop about here in a pinch.
const IDLE_LIMIT: Vector3 = Vector3(52.0, 62.0, 34.0)
## The radii of the links at their joints (build_hands.py), a little less than drawn: skin gives.
## Four numbers a digit, from the thumb to the little finger. One flat array on purpose: packed arrays inside a constant
## dictionary stay plain arrays in GDScript and a typed read of them gives zeros.
const RADII: PackedFloat32Array = [
	0.0135, 0.0110, 0.0100, 0.0082, 0.0092, 0.0088, 0.0082, 0.0074, 0.0096, 0.0091, 0.0085, 0.0076,
	0.0092, 0.0087, 0.0080, 0.0072, 0.0080, 0.0076, 0.0071, 0.0064,
]
const TIP_LENGTHS: PackedFloat32Array = [0.028, 0.022, 0.023, 0.022, 0.020]
const TOUCH: float = 0.0018
## Round a can or a bottle the thumb goes across the near side, for its carrier to see that he holds it: so much worth is every metre its end is out
## before the palm, up to so many. Without it the thumb of a wide thing stood up beside it, and the hand lay behind the can.
const THUMB_ROUND: float = 45.0
const ROUND_ENOUGH: float = 0.05
## No thumb swings farther under the hand than this (degrees).
const THUMB_DOWN: float = -38.0

var rig: RigMeasure
var side: int
var hand: HandRig
var n: Vector3
var f: Vector3
var u: Vector3
var palm: Vector3
var _joints: Array[Transform3D] = []
var _faces: PackedVector3Array = PackedVector3Array()
var _whole: PackedVector3Array = PackedVector3Array()
var _box: AABB = AABB()
var _limit: Vector3 = LIMIT
var _goes_round: bool = false
var _blocks: Array[Array] = []


func _init(skeleton: Skeleton3D, measured: RigMeasure, which: int) -> void:
	rig = measured
	side = which
	hand = rig.digits[side]
	n = rig.palm_normal[side]
	f = rig.finger_dir[side]
	u = rig.thumb_side[side]
	palm = rig.palm_in_hand[side]
	for bone: int in hand.bones:
		_joints.append(skeleton.get_bone_rest(bone))


## Result: {"grip": HandGrip, "score": float, "touching": int, "thumb": bool, "gap": float}.
## `faces` are the thing's triangles in its own space, `at` the point it is held by.
func solve(faces: PackedVector3Array, at: Vector3, normal: Vector3, thumb: Vector3, way: Way, reach_along: Array = []) -> Dictionary:
	var turned: Basis = rig.hand_basis(side, normal, thumb)
	var tries: Array[Dictionary] = []
	var shifts: Array = reach_along
	if shifts.is_empty():
		shifts = [Vector3.ZERO, f * 0.012, -f * 0.012, f * 0.02, f * 0.03, f * 0.04] if way != Way.HOOK else []
		if way == Way.HOOK:
			for down: float in [0.022, 0.029, 0.036]:
				for out: float in [0.0, 0.008, 0.015, 0.022, 0.03]:
					shifts.append(f * down + n * out)
	# A handle lies across the roots of the fingers, a flat thing in the middle of the palm.
	var best_shift: Vector3 = f * 0.02 if way == Way.PALM else Vector3.ZERO
	_limit = FLAT_LIMIT if way == Way.FLAT else LIMIT
	_goes_round = way == Way.PALM
	for shift: Vector3 in shifts:
		# The thing's point `at` lies at the palm's middle plus the shift.
		var origin: Vector3 = at - turned * (palm + shift)
		_take_faces(faces, Transform3D(turned, origin))
		if way != Way.HOOK:
			var push: float = _to_the_palm()
			if not is_finite(push):
				continue
			origin += turned * (n * push)
			_take_faces(faces, Transform3D(turned, origin))
		elif _palm_depth() > 0.001:
			continue
		var made: Dictionary = _close()
		made["score"] = float(made["score"]) - (shift - best_shift).length() * 12.0
		made["origin"] = origin
		tries.append(made)
	return _with_thumb(tries, faces, turned)


## Tries the thumb on the best few hands and returns the best of them with its grip (empty when there were none).
func _with_thumb(tries: Array[Dictionary], faces: PackedVector3Array, turned: Basis, template: PackedFloat32Array = PackedFloat32Array()) -> Dictionary:
	tries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var best: Dictionary = {"score": -INF}
	for made: Dictionary in tries.slice(0, FINALISTS):
		var origin: Vector3 = made["origin"]
		_take_faces(faces, Transform3D(turned, origin))
		_blocks = made["blocks"]
		_place_thumb(made, template)
		if float(made["score"]) > float(best["score"]):
			var grip: HandGrip = HandGrip.new()
			grip.contact = origin + turned * palm
			grip.normal = turned * n
			grip.thumb = turned * u
			grip.shape = made["shape"]
			made["grip"] = grip
			best = made
	return best


## A small thing between the thumb and two fingertips, the hand turned as told (in the thing's space).
func pinch(faces: PackedVector3Array, at: Vector3, normal: Vector3, thumb: Vector3) -> Dictionary:
	_faces = PackedVector3Array()
	_whole = PackedVector3Array()
	_blocks = []
	_goes_round = false
	var shape: PackedFloat32Array = HandRig.shape(Vector3(50.0, 46.0, 24.0), Vector3(10.0, 20.0, 25.0))
	var best_gap: float = INF
	# The thumb turned over the palm until its pad faces the pads of the first two fingers, a small thing apart.
	for swing: float in range(-60, 45, 8):
		for first: float in range(0, 76, 5):
			for bend: float in [5.0, 18.0, 32.0]:
				var tried: PackedFloat32Array = shape.duplicate()
				tried[0] = deg_to_rad(first)
				tried[1] = deg_to_rad(bend)
				tried[2] = deg_to_rad(bend)
				tried[HandRig.THUMB_SWING] = deg_to_rad(swing)
				var apart: float = _pad(0, tried).distance_to((_pad(1, tried) + _pad(2, tried)) / 2.0)
				if absf(apart - 0.022) < best_gap:
					best_gap = absf(apart - 0.022)
					shape = tried
	var thumb_pad: Vector3 = _pad(0, shape)
	var finger_pad: Vector3 = (_pad(1, shape) + _pad(2, shape)) / 2.0
	var turned: Basis = rig.hand_basis(side, normal, thumb)
	var to: Vector3 = turned * f
	var tries: Array[Dictionary] = []
	for along: float in [0.0, 0.006, 0.012]:
		var origin: Vector3 = at - turned * ((thumb_pad + finger_pad) / 2.0 + (turned.inverse() * to) * along)
		_take_faces(faces, Transform3D(turned, origin))
		var made: Dictionary = _close(shape)
		made["origin"] = origin
		tries.append(made)
	return _with_thumb(tries, faces, turned, shape)


## The thing's triangles near the hand, in the hand's space.
func _take_faces(faces: PackedVector3Array, placed: Transform3D) -> void:
	_faces = PackedVector3Array()
	_whole = placed.affine_inverse() * faces
	_box = AABB(_whole[0], Vector3.ZERO)
	for corner: Vector3 in _whole:
		_box = _box.expand(corner)
	var back: Transform3D = placed.affine_inverse()
	var near: AABB = AABB(palm, Vector3.ZERO).grow(0.16)
	for i: int in range(0, faces.size() - 2, 3):
		var a: Vector3 = back * faces[i]
		var b: Vector3 = back * faces[i + 1]
		var c: Vector3 = back * faces[i + 2]
		if near.intersects(AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.0001)):
			_faces.append_array([a, b, c])


func _palm_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for across: float in [-0.028, -0.014, 0.0, 0.014, 0.026]:
		for along: float in [-0.035, -0.02, -0.005, 0.008, 0.018]:
			out.append(palm + u * across + f * along)
	return out


## How far the hand must move along the palm's way so that the skin just touches the thing (INF: nothing there).
func _to_the_palm() -> float:
	var least: float = INF
	for spot: Vector3 in _palm_spots():
		for i: int in range(0, _faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(spot - n * 0.12, n, _faces[i], _faces[i + 1], _faces[i + 2])
			if hit is Vector3:
				least = minf(least, ((hit as Vector3) - spot).dot(n))
	return least


## How deep the thing is in the palm's flesh.
func _palm_depth() -> float:
	var deepest: float = 0.0
	for spot: Vector3 in _palm_spots():
		for i: int in range(0, _faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(spot - n * 0.026, spot, _faces[i], _faces[i + 1], _faces[i + 2])
			if hit is Vector3:
				deepest = maxf(deepest, (spot - (hit as Vector3)).dot(n))
	return deepest


## The joints' points and the tip of one digit.
func _points(digit: int, shape: PackedFloat32Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var at: Transform3D = Transform3D.IDENTITY
	for joint: int in HandRig.JOINTS:
		var index: int = digit * HandRig.JOINTS + joint
		at = at * Transform3D(Basis(hand.joint_rotation(index, shape[index], shape[HandRig.THUMB_SWING])), _joints[index].origin)
		out.append(at.origin)
	var radius: float = RADII[digit * 4 + 3]
	out.append(at * Vector3(0.0, TIP_LENGTHS[digit] - radius, 0.0))
	return out


static func _radius(digit: int, link: int) -> float:
	return (RADII[digit * 4 + link] + RADII[digit * 4 + link + 1]) / 2.0


## The middle of a fingertip's pad.
func _pad(digit: int, shape: PackedFloat32Array) -> Vector3:
	var points: Array[Vector3] = _points(digit, shape)
	return points[2].lerp(points[3], 0.7)


## The distance from a link's skin to the thing (and to the links already placed, and to the own palm).
func _clearance(digit: int, link: int, points: Array[Vector3], with_fingers: bool, with_palm: bool = true) -> float:
	var radius: float = _radius(digit, link)
	var from: Vector3 = points[link]
	var to: Vector3 = points[link + 1]
	if link == 0:
		# The root of a digit lies in the palm's own flesh.
		from = from.lerp(to, 0.35)
	var least: float = INF
	for i: int in range(0, _faces.size(), 3):
		least = minf(least, _segment_to_triangle(from, to, _faces[i], _faces[i + 1], _faces[i + 2]) - radius)
		if least < -0.004:
			break
	if least < -0.004:
		return least
	if least > 0.0 and (_is_inside(to) or _is_inside(from.lerp(to, 0.5))):
		return -0.012
	if link > 0 and with_palm:
		for point: Vector3 in [from.lerp(to, 0.5), to]:
			var local: Vector3 = point - palm
			if local.dot(f) < 0.016 and local.dot(f) > -0.06 and absf(local.dot(u)) < 0.042:
				least = minf(least, local.dot(n) - radius)
	if with_fingers:
		for block: Array in _blocks:
			var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to, block[0], block[1])
			least = minf(least, near[0].distance_to(near[1]) - radius - float(block[2]))
	return least


## Whether a point is in the thing's solid: the thing's skin goes round it (the sum of the solid angles), which also
## holds for models put together from overlapping and open pieces.
func _is_inside(point: Vector3) -> bool:
	if not _box.has_point(point):
		return false
	var around: float = 0.0
	for i: int in range(0, _whole.size(), 3):
		var a: Vector3 = _whole[i] - point
		var b: Vector3 = _whole[i + 1] - point
		var c: Vector3 = _whole[i + 2] - point
		var la: float = a.length()
		var lb: float = b.length()
		var lc: float = c.length()
		around += 2.0 * atan2(a.dot(b.cross(c)), la * lb * lc + a.dot(b) * lc + b.dot(c) * la + c.dot(a) * lb)
	return absf(around) > TAU * 1.2


static func _segment_to_triangle(from: Vector3, to: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	if Geometry3D.segment_intersects_triangle(from, to, a, b, c) != null:
		return 0.0
	var least: float = INF
	for edge: Array in [[a, b], [b, c], [c, a]]:
		var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, to, edge[0], edge[1])
		least = minf(least, near[0].distance_to(near[1]))
	var across: Vector3 = (b - a).cross(c - a)
	if across.length_squared() < 1e-14:
		return least
	across = across.normalized()
	for point: Vector3 in [from, to]:
		var height: float = (point - a).dot(across)
		var foot: Vector3 = point - across * height
		if (b - a).cross(foot - a).dot(across) >= 0.0 and (c - b).cross(foot - b).dot(across) >= 0.0 \
				and (a - c).cross(foot - c).dot(across) >= 0.0:
			least = minf(least, absf(height))
	return least


## Closes the four fingers, then the thumb. With `template` (a pinch) only the thumb and two fingers look for the thing,
## starting from a little wider than the template; the others stop half closed.
func _close(template: PackedFloat32Array = PackedFloat32Array()) -> Dictionary:
	_blocks = []
	var shape: PackedFloat32Array = HandRig.shape(OPEN, THUMB_OPEN)
	var score: float = 0.0
	var touching: int = 0
	var worst: float = 0.0
	for digit: int in [1, 2, 3, 4]:
		var limit: Vector3 = _limit
		var pace: Vector3 = PACE
		if not template.is_empty():
			if digit <= 2:
				limit = Vector3(70.0, 75.0, 45.0)
				for joint: int in 3:
					shape[digit * 3 + joint] = template[digit * 3 + joint] - deg_to_rad(12.0)
			else:
				limit = IDLE_LIMIT
		var links: Array[bool]
		if _is_blocked(digit, shape):
			links = _fit(digit, shape, limit)
		else:
			links = _bend(digit, shape, pace, limit, false)
		score += (1.2 if links[2] else 0.0) + (0.8 if links[1] else 0.0) + (0.4 if links[0] else 0.0)
		touching += 1 if links.has(true) else 0
		var points: Array[Vector3] = _points(digit, shape)
		for link: int in 3:
			worst = minf(worst, _clearance(digit, link, points, false) if link > 0 or not _faces.is_empty() else 0.0)
			_blocks.append([points[link], points[link + 1], _radius(digit, link)])
	# Fingers that stay side by side look like a hand; one left straight among bent ones does not.
	for digit: int in range(2, 5 if template.is_empty() else 3):
		score -= absf(_bend_of(shape, digit) - _bend_of(shape, digit - 1)) * 1.2
	return {"shape": shape, "score": score + worst * 150.0, "touching": touching, "gap": worst, "thumb": false, "blocks": _blocks}


static func _bend_of(shape: PackedFloat32Array, digit: int) -> float:
	return shape[digit * 3] + shape[digit * 3 + 1] + shape[digit * 3 + 2]


## Lays the thumb where it holds best: its end on the thing, or on the fingers round it, without going through either.
func _place_thumb(made: Dictionary, template: PackedFloat32Array) -> void:
	var shape: PackedFloat32Array = made["shape"]
	var best: PackedFloat32Array = shape
	var best_value: float = -INF
	var centre: Vector3 = (_pad(1, shape) + _pad(2, shape)) / 2.0
	for swing: float in THUMB_SWINGS:
		for root: float in THUMB_ROOTS:
			for bend: float in THUMB_BENDS:
				var tried: PackedFloat32Array = shape.duplicate()
				tried[0] = deg_to_rad(root)
				tried[1] = deg_to_rad(bend)
				tried[2] = deg_to_rad(bend * 1.25)
				tried[HandRig.THUMB_SWING] = deg_to_rad(swing)
				var value: float = _thumb_value(tried, centre, not template.is_empty(), best_value)
				if value > best_value:
					best_value = value
					best = tried
	# Then a little round the best of them.
	for step: float in [5.0, 2.0]:
		for joint: int in [0, 1, 2, HandRig.THUMB_SWING]:
			for way: float in [-step, step]:
				var tried: PackedFloat32Array = best.duplicate()
				tried[joint] += deg_to_rad(way)
				if joint in [1, 2] and tried[joint] < 0.0:
					continue
				var value: float = _thumb_value(tried, centre, not template.is_empty(), best_value)
				if value > best_value:
					best_value = value
					best = tried
	var points: Array[Vector3] = _points(0, best)
	made["shape"] = best
	made["thumb"] = _clearance(0, 2, points, false, false) < TOUCH * 2.0
	made["score"] = float(made["score"]) + best_value


## How good a thumb is (-INF: it goes through something). `floor_value`: no use looking closer below this.
func _thumb_value(shape: PackedFloat32Array, opposite: Vector3, pinching: bool, floor_value: float) -> float:
	var points: Array[Vector3] = _points(0, shape)
	# Easy on the joints, and the end near the fingertips it presses against.
	var value: float = 2.5 - absf(shape[HandRig.THUMB_SWING]) * 0.35 - maxf(shape[0], 0.0) * 0.15 - (shape[1] + shape[2]) * 0.2
	value -= points[2].lerp(points[3], 0.7).distance_to(opposite) * (30.0 if pinching else 10.0)
	if _goes_round:
		if shape[HandRig.THUMB_SWING] < deg_to_rad(THUMB_DOWN):
			return -INF
		value += clampf((points[2].lerp(points[3], 0.7) - palm).dot(n), 0.0, ROUND_ENOUGH) * THUMB_ROUND
	if value <= floor_value:
		return -INF
	var apart: float = INF
	for link: int in [2, 1, 0]:
		var gap: float = _clearance(0, link, points, true)
		if gap < (-0.0008 if link > 0 else -0.004):
			return -INF
		# A thin edge shows through the thumb's skin sooner than a broad side.
		if link > 0 and _clearance(0, link, points, false, false) < 0.0012:
			return -INF
		if link == 2:
			apart = gap
			value -= clampf(apart - 0.002, 0.0, 0.04) * 60.0
			if value <= floor_value:
				return -INF
	return value


func _is_blocked(digit: int, shape: PackedFloat32Array) -> bool:
	var points: Array[Vector3] = _points(digit, shape)
	for link: int in 3:
		if _clearance(digit, link, points, false) < 0.0:
			return true
	return false


## A finger that cannot come from outside (there is no room under a can's handle for a straight one): of all the ways it
## can be bent, the one that lies closest round the thing without going into it.
func _fit(digit: int, shape: PackedFloat32Array, limit: Vector3) -> Array[bool]:
	var first: int = digit * HandRig.JOINTS
	var best_value: float = INF
	var best: Vector3 = Vector3(limit.x, limit.y, limit.z) * 0.8
	for knuckle: float in range(-10, int(limit.x) + 1, 7):
		for middle: float in range(0, int(limit.y) + 1, 8):
			for last: float in [middle * 0.4, middle * 0.65]:
				var bend: Vector3 = Vector3(knuckle, middle, minf(last, limit.z))
				for joint: int in 3:
					shape[first + joint] = deg_to_rad(bend[joint])
				var points: Array[Vector3] = _points(digit, shape)
				var value: float = 0.0
				for link: int in 3:
					var gap: float = _clearance(digit, link, points, false)
					value += gap if gap >= -0.001 else 1.0 - gap * 100.0
				if value < best_value:
					best_value = value
					best = bend
	for joint: int in 3:
		shape[first + joint] = deg_to_rad(best[joint])
	return _touches(digit, shape)


## Which links of a digit are on the thing itself.
func _touches(digit: int, shape: PackedFloat32Array) -> Array[bool]:
	var points: Array[Vector3] = _points(digit, shape)
	var out: Array[bool] = [false, false, false]
	for link: int in 3:
		out[link] = _clearance(digit, link, points, false, false) < TOUCH
	return out


## Bends one digit until it is stopped. Returns which of its links touch something.
func _bend(digit: int, shape: PackedFloat32Array, pace: Vector3, limit: Vector3, with_fingers: bool) -> Array[bool]:
	var first: int = digit * HandRig.JOINTS
	var free: Array[bool] = [true, true, true]
	var step: float = STEP
	while free.has(true):
		var before: PackedFloat32Array = shape.slice(first, first + 3)
		var moved: bool = false
		for joint: int in 3:
			if free[joint]:
				var to: float = minf(shape[first + joint] + step * pace[joint], deg_to_rad(limit[joint]))
				if to <= shape[first + joint] + 0.0001:
					free[joint] = false
				else:
					shape[first + joint] = to
					moved = true
		if not moved:
			break
		var points: Array[Vector3] = _points(digit, shape)
		var stopped: int = -1
		for link: int in 3:
			if _clearance(digit, link, points, with_fingers) < 0.0:
				stopped = link
				break
		if stopped < 0:
			continue
		if step > FINE:
			for joint: int in 3:
				shape[first + joint] = before[joint]
			step = FINE
			continue
		# This link has arrived: what moves it stays, what comes after it goes on.
		for joint: int in stopped + 1:
			shape[first + joint] = before[joint]
			free[joint] = false
		points = _points(digit, shape)
		for link: int in range(stopped + 1, 3):
			if _clearance(digit, link, points, with_fingers) < 0.0:
				for joint: int in 3:
					shape[first + joint] = before[joint]
				free = [false, false, false]
				break
		step = STEP
	return _touches(digit, shape)
