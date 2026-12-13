class_name CutsceneRunner
extends RefCounted
## Plays a CutsceneScript against a clock: `advance()` returns the steps whose time has come, each
## exactly once and in order; `skip()` ends the scene and returns only the steps that must still run.
## No nodes here, so the order, the skip and the end are easy to test.

var scene: CutsceneScript
var clock: float = 0.0
var skipped: bool = false

var _order: Array[CutsceneStep] = []
var _next: int = 0
var _done: bool = false


func _init(played: CutsceneScript) -> void:
	scene = played
	_order = played.steps.duplicate()
	# Stable by time: steps added in another order still fire by their time, ties keep the written order.
	var indexed: Array[Array] = []
	for index: int in _order.size():
		indexed.append([_order[index], index])
	indexed.sort_custom(func(a: Array, b: Array) -> bool:
		var step_a: CutsceneStep = a[0]
		var step_b: CutsceneStep = b[0]
		return step_a.at < step_b.at or (step_a.at == step_b.at and int(a[1]) < int(b[1])))
	_order.clear()
	for entry: Array in indexed:
		_order.append(entry[0] as CutsceneStep)


func advance(delta: float) -> Array[CutsceneStep]:
	var due: Array[CutsceneStep] = []
	if _done:
		return due
	clock += maxf(delta, 0.0)
	while _next < _order.size() and _order[_next].at <= clock:
		due.append(_order[_next])
		_next += 1
	if clock >= scene.duration() and _next >= _order.size():
		_done = true
	return due


## Ends the scene now: the steps not yet played that keep running on a skip, in order.
func skip() -> Array[CutsceneStep]:
	var rest: Array[CutsceneStep] = []
	if _done:
		return rest
	for index: int in range(_next, _order.size()):
		if _order[index].keep_on_skip:
			rest.append(_order[index])
	_next = _order.size()
	_done = true
	skipped = true
	return rest


func is_done() -> bool:
	return _done


## 0..1 of the scene played.
func progress() -> float:
	var total: float = scene.duration()
	return 1.0 if _done or total <= 0.0 else clampf(clock / total, 0.0, 1.0)
