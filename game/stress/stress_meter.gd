class_name StressMeter
extends RefCounted
## One player's stress (fear), 0 to 100: the owner's spec of 2026-12-21. Frightening events add to it at once, sitting
## in the dark and being chased add to it every second, and it slowly ebbs by itself. Held at 100 for HEART_SECONDS the
## heart gives out. Pure numbers, no nodes: `StressDirector` keeps one per player on the host.
##   below 30   nothing
##   30 to 70   a light shake of the view and a haze in the eyes
##   above 70   the player reels: sway, double vision, a pulse at the edges of the screen

enum Band { CALM, UNEASY, PANIC }

const MAXIMUM: float = 100.0
const UNEASY_FROM: float = 30.0
const PANIC_FROM: float = 70.0
## How fast it ebbs (per second) while nothing frightens the player, and how long after a fright it starts to ebb.
const CALM_PER_SECOND: float = 1.2
const CALM_DELAY: float = 4.0
## Seconds at the very top before the heart gives out.
const HEART_SECONDS: float = 12.0

var value: float = 0.0
## Seconds held at the top so far.
var at_top: float = 0.0
## True once the heart gave out (stays until `reset`).
var failed: bool = false

var _since_fright: float = CALM_DELAY


## Which band a value is in.
static func band_of(amount: float) -> Band:
	if amount > PANIC_FROM:
		return Band.PANIC
	if amount >= UNEASY_FROM:
		return Band.UNEASY
	return Band.CALM


func band() -> Band:
	return band_of(value)


## A fright (positive) or relief (negative). Not a number, or nothing at all, changes nothing.
func add(amount: float) -> void:
	if not is_finite(amount) or is_zero_approx(amount) or failed:
		return
	value = clampf(value + amount, 0.0, MAXIMUM)
	if amount > 0.0:
		_since_fright = 0.0


## Advances time by `delta` seconds. `pressure` is the steady fear per second from the dark and from being hunted
## (0 when there is none). True on the one tick when the heart gives out.
func tick(delta: float, pressure: float) -> bool:
	if failed or delta <= 0.0:
		return false
	if pressure > 0.0 and is_finite(pressure):
		value = minf(value + pressure * delta, MAXIMUM)
		_since_fright = 0.0
	else:
		_since_fright += delta
		if _since_fright >= CALM_DELAY:
			value = maxf(value - CALM_PER_SECOND * delta, 0.0)
	if value >= MAXIMUM - 0.001:
		at_top += delta
	else:
		at_top = maxf(at_top - delta * 2.0, 0.0)
	if at_top >= HEART_SECONDS:
		failed = true
		return true
	return false


## Back to calm (a new life, a checkpoint).
func reset() -> void:
	value = 0.0
	at_top = 0.0
	failed = false
	_since_fright = CALM_DELAY
