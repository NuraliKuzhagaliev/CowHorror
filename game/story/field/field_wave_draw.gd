class_name FieldWaveDraw
extends RefCounted
## Draws the waves of the field ride (docs/story/SCRIPT_2026-12-25_V23.md): another order in every game, never the same
## kind twice running, each of the four kinds among any four from the first on.
## She cannot come head-on at once: the first wave finds her behind them. The same seed draws the same ride.

const KINDS: Array[FieldWave.Kind] = [FieldWave.Kind.FLANK, FieldWave.Kind.FEINT, FieldWave.Kind.CHARGE, FieldWave.Kind.RUN]
## Silence between two waves, and before the first (s).
const PAUSE: Vector2 = Vector2(5.0, 8.0)
const FIRST_PAUSE: Vector2 = Vector2(1.5, 3.0)
const DISTANCE: Vector2 = Vector2(12.5, 17.0)
const SPEED: Vector2 = Vector2(13.0, 16.0)
const FEINT_DISTANCE: Vector2 = Vector2(16.0, 19.0)
const FEINT_SPEED: Vector2 = Vector2(12.5, 14.5)
const CHARGE_SPEED: Vector2 = Vector2(10.5, 13.5)
const ANGLE: float = deg_to_rad(28.0)
const WEAVE: Vector2 = Vector2(1.2, 2.6)
const WEAVE_RATE: Vector2 = Vector2(2.2, 4.4)
const WARNING: Vector2 = Vector2(1.0, 1.5)
const BESIDE: Vector2 = Vector2(2.4, 4.2)
const ROOM: Vector2 = Vector2(3.2, 4.6)
## Alone one gets so much more of a warning (s) and of room (m).
const SOLO_WARNING: float = 0.4
const SOLO_ROOM: float = 1.0

var is_solo: bool = false

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _bag: Array[FieldWave.Kind] = []
var _last: int = -1
var _drawn: int = 0


func _init(seed_of_ride: int = 0) -> void:
	_dice.seed = seed_of_ride


func next() -> FieldWave:
	var wave: FieldWave = FieldWave.new()
	wave.kind = _next_kind()
	wave.pause = _roll(FIRST_PAUSE if _drawn == 0 else PAUSE)
	_drawn += 1
	wave.side = 1.0 if _dice.randf() < 0.5 else -1.0
	var is_feint: bool = wave.kind == FieldWave.Kind.FEINT
	wave.distance = _roll(FEINT_DISTANCE if is_feint else DISTANCE)
	wave.speed = _roll(CHARGE_SPEED if wave.kind == FieldWave.Kind.CHARGE else FEINT_SPEED if is_feint else SPEED)
	wave.angle = _dice.randf_range(-ANGLE, ANGLE)
	wave.weave = _roll(WEAVE)
	wave.weave_rate = _roll(WEAVE_RATE)
	wave.phase = _dice.randf() * TAU
	wave.warning = _roll(WARNING) + (SOLO_WARNING if is_solo else 0.0)
	wave.beside = _roll(BESIDE)
	wave.room = _roll(ROOM) + (SOLO_ROOM if is_solo else 0.0)
	return wave


## All four in a shuffled order, then again; the first of a new round is not the last of the old one.
func _next_kind() -> FieldWave.Kind:
	if _bag.is_empty():
		_bag = KINDS.duplicate()
		for index: int in range(_bag.size() - 1, 0, -1):
			var other: int = _dice.randi_range(0, index)
			var kind: FieldWave.Kind = _bag[index]
			_bag[index] = _bag[other]
			_bag[other] = kind
		if _bag[0] == _last or _drawn == 0 and _bag[0] == FieldWave.Kind.CHARGE:
			_bag.push_back(_bag.pop_front())
	_last = _bag.pop_front()
	return _last as FieldWave.Kind


func _roll(between: Vector2) -> float:
	return _dice.randf_range(between.x, between.y)
