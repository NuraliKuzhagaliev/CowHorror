class_name DreamScale
extends RefCounted
## The two scales of one dream (the artist's sheet of 2026-12-29), without a scene. The sleeper never sees a number.
##   value       -100 to +100, from 0: right marks lift it, false ones and scares lower it, and it sinks with the rot.
##               +100: the way out is walked. -100: the next scare kills, there is no way back.
##   known_for   seconds since they understood that it is a dream: the place rots with them, whole after three minutes.

const OUT: float = 100.0
const DEAD: float = -100.0
## The whole way: eight marks, or five doors (a room lies between two doors).
const MARK: float = 12.5
const DOOR: float = 20.0
const FALSE_MARK: float = 20.0
## A common scare or a fall into a hole; one fright is never counted twice.
const SCARE: float = 10.0
const SCARE_EVERY: float = 6.0
## After a right mark it does not sink for so long.
const HOLDS: float = 15.0
const MINUTE: float = 60.0
const ROT_SECONDS: float = 3.0 * MINUTE
## What it loses a second: in the first, the second and the third minute, and when all is rotten.
const SINKS: Array[float] = [0.0, 0.5, 1.0, 6.0]
## Seconds between two scares: at nought and above, and at -100.
const SCARE_PERIOD: Vector2 = Vector2(20.0, 6.0)

var value: float = 0.0
var known_for: float = 0.0

var _holds: float = 0.0
var _since_scare: float = SCARE_EVERY


func advance(delta: float) -> void:
	known_for += delta
	_since_scare += delta
	if is_over():
		return
	var sinking: float = maxf(delta - _holds, 0.0) if not is_rotten() else delta
	_holds = maxf(_holds - delta, 0.0)
	_change(-SINKS[mini(int(known_for / MINUTE), SINKS.size() - 1)] * sinking)


## A right mark. When all is rotten it helps nobody any more.
func reach(gain: float) -> void:
	if is_over() or is_rotten():
		return
	_change(gain)
	_holds = HOLDS


## A false mark. The scare that comes with it costs nothing more.
func fall_for_it() -> void:
	if not is_over():
		_change(-FALSE_MARK)
		_since_scare = 0.0


## A common scare caught them, or a hole. True when it counted.
func be_scared() -> bool:
	if is_over() or _since_scare < SCARE_EVERY:
		return false
	_since_scare = 0.0
	_change(-SCARE)
	return true


func _change(by: float) -> void:
	value = clampf(value + by, DEAD, OUT)


## The way out is walked.
func is_out() -> bool:
	return value >= OUT - 0.01


## The next scare kills.
func is_doomed() -> bool:
	return value <= DEAD


func is_over() -> bool:
	return is_out() or is_doomed()


## All of the place is rotten: it is too late for the way out.
func is_rotten() -> bool:
	return known_for >= ROT_SECONDS


## How much of the place has rotted (0 to 1): hardly anything in the first minute, half in the second, all in the third.
func rot() -> float:
	var minutes: float = known_for / MINUTE
	if minutes < 1.0:
		return 0.05 * minutes
	return minf(0.05 + 0.45 * (minutes - 1.0) if minutes < 2.0 else 0.5 + 0.5 * (minutes - 2.0), 1.0)


## How bad it stands (0 at nought and above, 1 at -100).
func dread() -> float:
	return clampf(value / DEAD, 0.0, 1.0)


## Seconds between two scares when it stands so bad (0..1), or when they are woken so hard.
static func scare_period(at: float) -> float:
	return lerpf(SCARE_PERIOD.x, SCARE_PERIOD.y, clampf(at, 0.0, 1.0))
