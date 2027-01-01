class_name MenuHaunt
extends RefCounted
## What is wrong in the picture behind the menu, and when: a figure in the depth that is there, nearer or gone each time the
## light comes back; now and then a drop that runs down the camcorder; a tear in the tape; and, once in a long time,
## something that crawls past right before the lens. Only time and dice: `MenuStage` draws it and tells everybody else.
## The light never changes more than twice in a second. With soft scares, and where the friends meet, there is only the
## figure and the blood.

## A drop has come off the lower edge of the camcorder.
signal drop_fell
## The light of the place fails for so long (seconds), and is back.
signal light_failed(seconds: float)
signal light_returned
## The figure stands somewhere else, or nowhere.
signal figure_moved(to: Figure)
## Something goes by before the lens, for so long.
signal something_passed(seconds: float)
## The picture of the tape tears for so long.
signal tape_tore(seconds: float)

enum Figure { AWAY, FAR, NEAR }

## Between two of them (seconds, from and to).
const DROPS: Vector2 = Vector2(7.0, 17.0)
const TEARS: Vector2 = Vector2(17.0, 38.0)
## How long the figure stays as it is.
const STAYS: Dictionary[Figure, Vector2] = {
	Figure.AWAY: Vector2(14.0, 30.0), Figure.FAR: Vector2(18.0, 34.0), Figure.NEAR: Vector2(7.0, 13.0),
}
const DARK_FOR: Vector2 = Vector2(1.5, 2.8)
const TEAR_SECONDS: float = 0.34
## It does not come before somebody has sat here for so long, and not again for so long; it is the near figure that is gone first.
const PASS_AFTER: float = 55.0
const PASS_AGAIN: float = 150.0
const PASS_WAITS: float = 2.6
const PASS_SECONDS: float = 1.3
const PASS_PICTURES: int = 16
## A drop: it clings, it slides, it falls (seconds).
const DROP_RUNS: float = 3.4
const DROP_FALLS: float = 0.3

var figure: Figure = Figure.FAR
var is_dark: bool = false
## Nothing of it that frightens suddenly.
var is_gentle: bool = false

var _dice: RandomNumberGenerator
var _sat: float = 0.0
var _until_drop: float
var _until_tear: float
var _until_moves: float
var _light_back: float = 0.0
var _next: Figure = Figure.NEAR
## Under 0: no drop is on its way.
var _drop: float = -1.0
var _pass: float = -1.0
var _until_pass: float = -1.0
var _last_pass: float = -PASS_AGAIN


func _init(dice: RandomNumberGenerator = null) -> void:
	_dice = dice if dice != null else RandomNumberGenerator.new()
	if dice == null:
		_dice.randomize()
	_until_drop = _between(DROPS) * 0.4
	_until_tear = _between(TEARS)
	_until_moves = _between(STAYS[figure])


func _between(span: Vector2) -> float:
	return _dice.randf_range(span.x, span.y)


## True while something moves that wants more pictures a second than grass does.
func is_lively() -> bool:
	return _drop >= 0.0 or _pass >= 0.0


## 0 to 1 down the camcorder, over 1 while it falls (2: it is on the ground); under 0: there is none.
func drop() -> float:
	if _drop < 0.0:
		return -1.0
	if _drop >= DROP_RUNS:
		return 1.0 + (_drop - DROP_RUNS) / DROP_FALLS
	# It gathers, gives way, clings again and then goes all at once.
	var share: float = _drop / DROP_RUNS
	return 0.22 * smoothstep(0.0, 0.3, share) + 0.2 * smoothstep(0.42, 0.55, share) + 0.58 * pow(smoothstep(0.68, 1.0, share), 1.6)


## Which picture of it is before the lens (-1: none).
func passing() -> int:
	return -1 if _pass < 0.0 else mini(int(_pass / PASS_SECONDS * PASS_PICTURES), PASS_PICTURES - 1)


func advance(delta: float) -> void:
	_sat += delta
	_run_drop(delta)
	if is_dark:
		_light_back -= delta
		if _light_back <= 0.0:
			is_dark = false
			_move(_next)
			light_returned.emit()
		return
	_run_pass(delta)
	if _pass >= 0.0 or _until_pass >= 0.0:
		return
	_until_moves -= delta
	if _until_moves <= 0.0:
		_change()
	if not is_gentle:
		_until_tear -= delta
		if _until_tear <= 0.0:
			_tear()


func _run_drop(delta: float) -> void:
	if _drop >= 0.0:
		_drop += delta
		if _drop >= DROP_RUNS + DROP_FALLS:
			_drop = -1.0
			_until_drop = _between(DROPS)
			drop_fell.emit()
		return
	_until_drop -= delta
	if _until_drop <= 0.0:
		_drop = 0.0


func _run_pass(delta: float) -> void:
	if _pass >= 0.0:
		_pass += delta
		if _pass >= PASS_SECONDS:
			_pass = -1.0
			# It was too near for the tape.
			_tear()
		return
	if _until_pass < 0.0:
		return
	_until_pass -= delta
	if _until_pass < 0.0:
		_pass = 0.0
		_last_pass = _sat
		something_passed.emit(PASS_SECONDS)


func _tear() -> void:
	_until_tear = _between(TEARS)
	tape_tore.emit(TEAR_SECONDS)


## Far: nearer after a dark moment, or simply gone. Near: gone, and then it may be very near. Gone: far off again, unseen.
func _change() -> void:
	match figure:
		Figure.AWAY:
			_move(Figure.FAR)
		Figure.FAR:
			if is_gentle or _dice.randf() < 0.3:
				_move(Figure.AWAY)
			else:
				_go_dark(Figure.NEAR)
		Figure.NEAR:
			if is_gentle:
				_move(Figure.AWAY)
			else:
				_go_dark(Figure.AWAY)


func _go_dark(then: Figure) -> void:
	_next = then
	is_dark = true
	_light_back = _between(DARK_FOR)
	light_failed.emit(_light_back)


func _move(to: Figure) -> void:
	var was: Figure = figure
	figure = to
	_until_moves = _between(STAYS[to])
	if was == Figure.NEAR and not is_gentle and _sat >= PASS_AFTER and _sat - _last_pass >= PASS_AGAIN:
		_until_pass = PASS_WAITS
	figure_moved.emit(to)
