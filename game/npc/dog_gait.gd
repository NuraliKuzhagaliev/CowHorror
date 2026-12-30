class_name DogGait
extends RefCounted
## The four feet of the dog on the ground. A foot that is down stays where it was put, in the world, and its leg swings
## over it; then it is lifted and put down ahead. The order of the feet comes from the pace (a walk one after another, a
## trot in crossed pairs, a gallop hind feet and front feet), how often from the ground really covered. Standing it sets
## its feet round one by one when it has turned, and closes them up when it has stopped. Every peer works it out from
## what it sees of the dog.

enum { FRONT_LEFT, FRONT_RIGHT, BACK_LEFT, BACK_RIGHT }

const LEGS: Array[StringName] = [&"LegFL", &"LegFR", &"LegBL", &"LegBR"]
## When in the cycle each foot comes down, by the gait.
const WALK_ORDER: Array[float] = [0.25, 0.75, 0.0, 0.5]
const TROT_ORDER: Array[float] = [0.0, 0.5, 0.5, 0.0]
const GALLOP_ORDER: Array[float] = [0.5, 0.64, 0.0, 0.12]
const TROTS_FROM: float = 1.9
const GALLOPS_FROM: float = 5.0
## The share of the cycle a foot is down: standing pace, trot, full gallop.
const DOWN_WALK: float = 0.64
const DOWN_TROT: float = 0.46
const DOWN_GALLOP: float = 0.2
const FULL_PACE: float = 10.0
## The way the body goes over a foot that is down (metres): short legs, so faster means longer in the air.
const REACH_WALK: float = 0.3
const REACH_RUN: float = 0.52
const LIFT_WALK: float = 0.06
const LIFT_RUN: float = 0.13
## Slower than this it stands (m/s); a foot further from its place than this is set round, in so long.
const STANDS: float = 0.15
const OUT_OF_PLACE: float = 0.075
const SET_SECONDS: float = 0.17
## Further than this in a tick it was put somewhere.
const PLACED: float = 1.0
## A leg turns no further than this to its foot (radians).
const FURTHEST: float = 1.15

var speed: float = 0.0
var phase: float = 0.0
## Where each foot is (world), whether it is down, and the leg's angles: ahead (above 0) and out to the left (radians).
var feet: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var is_down: Array[bool] = [true, true, true, true]
var ahead: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var aside: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
## How much shorter each leg is drawn, for a foot that is lifted or stands higher (metres).
var drawn_up: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
## Steps set so far (tests, sounds).
var steps: int = 0

var _hips: PackedVector3Array = []
## How far ahead of its joint each foot of the model stands (a hind foot stands behind it), and how long the leg is.
var _stands: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var _from: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _air: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var _last: Vector3 = Vector3.INF


## `hips` are the joints of the legs in the dog's own space, in the order of LEGS; `stands` how far ahead of them the feet of
## the model are.
func _init(hips: PackedVector3Array, stands: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	_hips = hips
	_stands = stands


## All four under it, where it stands now.
func stand(at: Transform3D) -> void:
	_last = at.origin
	speed = 0.0
	for leg: int in 4:
		feet[leg] = _place(at, leg)
		_from[leg] = feet[leg]
		is_down[leg] = true
		_air[leg] = 0.0
	_aim(at)


## One tick: the body is at `at` now.
func advance(at: Transform3D, delta: float) -> void:
	var moved: Vector3 = (at.origin - _last) * Vector3(1.0, 0.0, 1.0) if _last.is_finite() else Vector3.INF
	if not moved.is_finite() or moved.length() > PLACED:
		stand(at)
		return
	_last = at.origin
	speed = lerpf(speed, moved.length() / delta, 1.0 - exp(-14.0 * delta))
	if speed > STANDS:
		_go(at, moved, delta)
	else:
		_set_round(at, delta)
	_aim(at)


## 0 a trot or slower, 1 a full gallop.
func run_share() -> float:
	return smoothstep(TROTS_FROM, FULL_PACE, speed)


func down_share() -> float:
	if speed < TROTS_FROM:
		return lerpf(DOWN_WALK, DOWN_TROT, speed / TROTS_FROM)
	return lerpf(DOWN_TROT, DOWN_GALLOP, clampf((speed - TROTS_FROM) / (FULL_PACE - TROTS_FROM), 0.0, 1.0))


func reach() -> float:
	return lerpf(REACH_WALK, REACH_RUN, clampf(speed / GALLOPS_FROM, 0.0, 1.0))


## The way of a full cycle (metres).
func stride() -> float:
	return reach() / down_share()


func _order() -> Array[float]:
	if speed >= GALLOPS_FROM:
		return GALLOP_ORDER
	return TROT_ORDER if speed >= TROTS_FROM else WALK_ORDER


func _go(at: Transform3D, moved: Vector3, delta: float) -> void:
	var way: float = moved.length()
	var heading: Vector3 = moved / way if way > 0.0001 else at.basis.z
	phase = fposmod(phase + way / stride(), 1.0)
	var share: float = down_share()
	var order: Array[float] = _order()
	for leg: int in 4:
		var part: float = fposmod(phase - order[leg], 1.0)
		if part < share:
			if not is_down[leg]:
				_put_down(leg, _place(at, leg) + heading * reach() * (0.5 - part / share))
			elif _off(at, leg) > reach() * 0.75:
				# The order of the feet has changed under it: this one goes ahead now and not in its turn.
				_lift(leg)
		elif is_down[leg]:
			_lift(leg)
		if not is_down[leg]:
			# It comes down where the body will need it.
			var left: float = (1.0 - part) if part >= share else 0.0
			var goal: Vector3 = _place(at, leg) + heading * (reach() * 0.5 + left * stride())
			_air[leg] = maxf(move_toward(_air[leg], 1.0, delta * 4.0), (part - share) / (1.0 - share) if part >= share else 0.0)
			feet[leg] = _from[leg].lerp(goal, smoothstep(0.0, 1.0, _air[leg]))
			feet[leg].y += sin(PI * _air[leg]) * lerpf(LIFT_WALK, LIFT_RUN, run_share())


## Standing: the foot furthest out of its place goes there, one at a time.
func _set_round(at: Transform3D, delta: float) -> void:
	var furthest: int = -1
	var most: float = OUT_OF_PLACE
	for leg: int in 4:
		if not is_down[leg]:
			_air[leg] += delta / SET_SECONDS
			var goal: Vector3 = _place(at, leg)
			if _air[leg] >= 1.0:
				_put_down(leg, goal)
			else:
				feet[leg] = _from[leg].lerp(goal, _air[leg]) + Vector3.UP * sin(PI * _air[leg]) * LIFT_WALK * 0.7
	if is_down.count(false) > 0:
		return
	for leg: int in 4:
		if _off(at, leg) > most:
			most = _off(at, leg)
			furthest = leg
	if furthest >= 0:
		_lift(furthest)


func _lift(leg: int) -> void:
	is_down[leg] = false
	_from[leg] = feet[leg]
	_air[leg] = 0.0


func _put_down(leg: int, where: Vector3) -> void:
	is_down[leg] = true
	feet[leg] = where
	steps += 1


## On the ground the dog stands on: standing as the model does, going right under the joint, so that it swings as far ahead
## as behind.
func _place(at: Transform3D, leg: int) -> Vector3:
	return at * Vector3(_hips[leg].x, 0.0, _hips[leg].z + _stands[leg] * (1.0 - clampf(speed, 0.0, 1.0)))


func _off(at: Transform3D, leg: int) -> float:
	return ((feet[leg] - _place(at, leg)) * Vector3(1.0, 0.0, 1.0)).length()


func _aim(at: Transform3D) -> void:
	var back: Transform3D = at.affine_inverse()
	for leg: int in 4:
		var to: Vector3 = back * feet[leg] - _hips[leg]
		var down: float = maxf(-to.y, 0.05)
		ahead[leg] = clampf(atan2(to.z, down) - atan2(_stands[leg], _hips[leg].y), -FURTHEST, FURTHEST)
		aside[leg] = clampf(atan2(to.x, down), -0.6, 0.6)
		drawn_up[leg] = maxf(Vector2(_hips[leg].y, _stands[leg]).length() - Vector2(down, Vector2(to.x, to.z).length()).length(), 0.0)
