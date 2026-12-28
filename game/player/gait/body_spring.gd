class_name BodySpring
extends RefCounted
## Something of a body that gives and comes back: a landing in the eyes, a knee, a thing in the hand. One kick, one dip,
## at rest again; the same at any frame rate.

const STEP: float = 1.0 / 240.0

var value: float = 0.0
var _speed: float = 0.0
## How quick it is (radians a second: the dip is deepest after 1 / pace seconds) and how much it swings over (1 not at all).
var _pace: float = 10.0
var _calm: float = 1.0


func _init(pace: float, calm: float = 1.0) -> void:
	_pace = pace
	_calm = calm


## Pushes it so that it goes `peak` far from rest. A second push before it is back does not pile up past `most`.
func kick(peak: float, most: float = INF) -> void:
	var share: float = exp(-1.0)
	if _calm < 1.0:
		share = exp(-_calm / sqrt(1.0 - _calm * _calm) * acos(_calm))
	var room: float = maxf(most - absf(value), 0.0)
	_speed = signf(peak) * minf(absf(peak), room) * _pace / share


func step(delta: float) -> float:
	var left: float = minf(delta, 0.25)
	while left > 0.0:
		var part: float = minf(left, STEP)
		_speed += (-_pace * _pace * value - 2.0 * _calm * _pace * _speed) * part
		value += _speed * part
		left -= part
	return value


func is_still() -> bool:
	return absf(value) < 0.0001 and absf(_speed) < 0.001


func rest() -> void:
	value = 0.0
	_speed = 0.0
