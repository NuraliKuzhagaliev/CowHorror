class_name TyreFeel
extends RefCounted
## Looking for thorns in a flat tyre with the palm and the ear: how the wheel turns under the hand, how the leak hisses
## nearer and louder and higher, and when the fingers have found it. Only numbers, no nodes (`BikeTyres` plays them).
## An angle of the tyre is measured from its top towards the front of the bike (radians); the wheel's turn takes it on.

## Two thorns sit in a wheel, so far from each other, and none so near to where the palm begins.
const THORNS: int = 2
const APART: float = deg_to_rad(100.0)
const NOT_AT_FIRST: float = deg_to_rad(60.0)
## The wheel follows the keys at this speed (radians a second), and gets to it and stops in so long (seconds).
const TURN_SPEED: float = 2.2
const TURN_EASE: float = 0.15
## The leak far from the palm and beside it: the loudness (dB) and the pitch.
const FAR_DB: float = -26.0
const FAR_PITCH: float = 0.85
const NEAR_PITCH: float = 1.3
## The palm lies on it: choked, and heard through the hand.
const CHOKED_DB: float = -8.0
const PALM: float = deg_to_rad(13.0)
## Kept there for so long the fingers close on it (seconds).
const CLOSES: float = 0.45
## Whoever has looked so long without finding it feels it from further off: not everybody can hear it.
const HELP_AFTER: float = 12.0
const PALM_WITH_HELP: float = deg_to_rad(30.0)

## The turn of the wheel now, and how fast it turns (radians, radians a second).
var angle: float = 0.0
var speed: float = 0.0
## Where the thorns are (angles of the tyre), and which of them are out.
var holes: Array[float] = []
var is_out: Array[bool] = []
## The palm (an angle that does not turn with the wheel).
var palm: float = 0.0

var _under_for: float = 0.0
var _looked_for: float = 0.0


func _init(at_seed: int, palm_at: float = 0.0) -> void:
	palm = palm_at
	holes = holes_for(at_seed, palm_at)
	is_out.resize(holes.size())


## Two places on the tyre, the same on every peer for the same number.
static func holes_for(at_seed: int, palm_at: float = 0.0) -> Array[float]:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = at_seed
	var first: float = dice.randf_range(NOT_AT_FIRST, TAU - NOT_AT_FIRST - APART)
	var second: float = dice.randf_range(first + APART, minf(first + TAU - APART, TAU - NOT_AT_FIRST))
	return [wrapf(palm_at + first, -PI, PI), wrapf(palm_at + second, -PI, PI)]


## How far a place of the tyre is from the palm at this turn of the wheel (0..PI).
func gap(hole: float, at: float = angle) -> float:
	return absf(wrapf(hole + at - palm, -PI, PI))


## The thorn nearest to the palm that is still in; -1 when none is.
func nearest(at: float = angle) -> int:
	var best: int = -1
	for index: int in holes.size():
		if not is_out[index] and (best < 0 or gap(holes[index], at) < gap(holes[best], at)):
			best = index
	return best


func left() -> int:
	return is_out.count(false)


static func hiss_db(of_gap: float) -> float:
	return lerpf(FAR_DB, 0.0, pow(1.0 - clampf(of_gap / PI, 0.0, 1.0), 3.0))


static func hiss_pitch(of_gap: float) -> float:
	return lerpf(FAR_PITCH, NEAR_PITCH, 1.0 - clampf(of_gap / PI, 0.0, 1.0))


## How wide the palm feels (radians, to each side) after so many seconds without a find.
static func palm_width(looked: float) -> float:
	return PALM if looked < HELP_AFTER else PALM_WITH_HELP


func is_under_palm(at: float = angle) -> bool:
	var index: int = nearest(at)
	return index >= 0 and gap(holes[index], at) < palm_width(_looked_for)


## The wheel turned by the keys for `delta` seconds (`axis` -1..1, + brings the front of the tyre nearer to the palm).
func turn(axis: float, delta: float) -> void:
	speed = move_toward(speed, clampf(axis, -1.0, 1.0) * TURN_SPEED, TURN_SPEED / TURN_EASE * delta)
	angle = wrapf(angle + speed * delta, -PI, PI)


## The host: a hand feels it for `delta` seconds. Returns the thorn that has come out now, -1 for none.
func feel(delta: float) -> int:
	_looked_for += delta
	if not is_under_palm() or absf(speed) > TURN_SPEED * 0.5:
		_under_for = 0.0
		return -1
	_under_for += delta
	if _under_for < CLOSES:
		return -1
	var found: int = nearest()
	pull(found)
	return found


## This thorn is out.
func pull(index: int) -> void:
	if index >= 0 and index < is_out.size():
		is_out[index] = true
		_under_for = 0.0
		_looked_for = 0.0


## The hand has let go of the wheel.
func rest() -> void:
	speed = 0.0
	_under_for = 0.0


## 0..1: how nearly the fingers have closed.
func grasp() -> float:
	return clampf(_under_for / CLOSES, 0.0, 1.0)
