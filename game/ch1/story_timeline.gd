class_name StoryTimeline
extends RefCounted
## A list of timed steps played by a clock. `advance()` returns the steps whose time has come, in order, each
## exactly once; `skip_to()` jumps ahead without losing a step. Pure data: the story decides what a step does.

var clock: float = 0.0

var _times: Array[float] = []
var _ids: Array[StringName] = []
var _next: int = 0


## Adds a step; steps must be added in time order.
func add(at: float, id: StringName) -> StoryTimeline:
	assert(_times.is_empty() or at >= _times[_times.size() - 1], "timeline steps must be in order")
	_times.append(at)
	_ids.append(id)
	return self


func advance(delta: float) -> Array[StringName]:
	return skip_to(clock + maxf(delta, 0.0))


## Moves the clock to `time` (never back) and returns every step passed on the way.
func skip_to(time: float) -> Array[StringName]:
	clock = maxf(clock, time)
	var fired: Array[StringName] = []
	while _next < _times.size() and _times[_next] <= clock:
		fired.append(_ids[_next])
		_next += 1
	return fired


func is_finished() -> bool:
	return _next >= _times.size()


func duration() -> float:
	return _times[_times.size() - 1] if not _times.is_empty() else 0.0


## The time of a step, or -1 if there is none with that id.
func time_of(id: StringName) -> float:
	var index: int = _ids.find(id)
	return _times[index] if index >= 0 else -1.0


## Puts the clock at `time` without firing anything (a restored save).
func set_clock(time: float) -> void:
	clock = time
	_next = 0
	while _next < _times.size() and _times[_next] <= clock:
		_next += 1


func reset() -> void:
	clock = 0.0
	_next = 0
