class_name StressMeter
extends RefCounted
## One player's stress (fear), 0 to 100: the owner's spec of 2026-12-21. Frightening events add to it at once, sitting
## in the dark and being chased add to it every second, and it slowly ebbs by itself. Held at 100 for HEART_SECONDS the
## heart gives out. Something sweet can shield it for a while: every fright then adds a share less (`shield`).
## Pure numbers, no nodes: `StressDirector` keeps one per player on the host.
##   below 30   nothing
##   30 to 70   a light shake of the view and a haze in the eyes
##   above 70   the player reels: sway, double vision, a pulse at the edges of the screen

enum Band { CALM, UNEASY, PANIC }

const MAXIMUM: float = 100.0
const UNEASY_FROM: float = 30.0
const PANIC_FROM: float = 70.0
## How fast it ebbs (per second) while nothing frightens the player, and how long after a fright it starts to ebb
## (twice the first 1.2 since the owner's note of 2026-12-22).
const CALM_PER_SECOND: float = 2.4
const CALM_DELAY: float = 4.0
## Seconds at the very top before the heart gives out.
const HEART_SECONDS: float = 4.0
## A fright that ends at the very top lets go after this long, unless something still holds it there: one scare alone
## never kills.
const TOP_DELAY: float = 1.5
## The strongest shield there can be (a share of every fright taken away), and the longest.
const SHIELD_MAX: float = 0.5
const SHIELD_MAX_SECONDS: float = 300.0

var value: float = 0.0
## Seconds held at the top so far.
var at_top: float = 0.0
## True once the heart gave out (stays until `reset`).
var failed: bool = false

## The share of every fright taken away (0 to SHIELD_MAX) and for how many seconds more.
var shield_share: float = 0.0
var shield_left: float = 0.0

## The heart pounds after a death in a dream: for so many seconds more nothing brings it below this.
var pounding_at: float = 0.0
var pounding_left: float = 0.0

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


## A fright (positive; less of it under a shield) or relief (negative). Not a number, or nothing, changes nothing.
func add(amount: float) -> void:
	if not is_finite(amount) or is_zero_approx(amount) or failed:
		return
	if amount > 0.0:
		amount *= 1.0 - shield_share
	value = clampf(value + amount, minf(pounding_at, value), MAXIMUM)
	if amount > 0.0:
		_since_fright = 0.0


## Advances time by `delta` seconds. `pressure` is the steady fear per second from the dark and from being hunted
## (0 when there is none), and it raises the fear no higher than `ceiling`. True on the one tick when the heart gives
## out.
func tick(delta: float, pressure: float, ceiling: float = MAXIMUM) -> bool:
	if failed or delta <= 0.0:
		return false
	# Only the part of the tick the shield still covers counts less.
	var covered: float = minf(delta, shield_left)
	var felt_seconds: float = delta - covered * shield_share
	shield_left = maxf(shield_left - delta, 0.0)
	if shield_left <= 0.0:
		shield_share = 0.0
	pounding_left = maxf(pounding_left - delta, 0.0)
	if pounding_left <= 0.0:
		pounding_at = 0.0
	if pressure > 0.0 and is_finite(pressure) and (value < ceiling or ceiling >= MAXIMUM):
		value = minf(value + pressure * felt_seconds, ceiling)
		_since_fright = 0.0
	else:
		_since_fright += delta
		if _since_fright >= (TOP_DELAY if value >= MAXIMUM - 0.001 else CALM_DELAY):
			value = maxf(value - CALM_PER_SECOND * delta, minf(pounding_at, value))
	if value >= MAXIMUM - 0.001:
		at_top += delta
	else:
		at_top = maxf(at_top - delta * 2.0, 0.0)
	if at_top >= HEART_SECONDS:
		failed = true
		return true
	return false


## For `seconds`, every fright adds `share` (0 to 1) less. Shields do not add up and never mix: a stronger one
## replaces the one in force, one as strong renews its time, a weaker one does nothing while a stronger one lasts
## (cheap seeds cannot stretch an energy drink's shield).
func shield(share: float, seconds: float) -> void:
	if not is_finite(share) or not is_finite(seconds) or share <= 0.0 or seconds <= 0.0 or failed:
		return
	var new_share: float = minf(share, SHIELD_MAX)
	var new_left: float = minf(seconds, SHIELD_MAX_SECONDS)
	if not is_shielded() or new_share > shield_share + 0.0001:
		shield_share = new_share
		shield_left = new_left
	elif new_share >= shield_share - 0.0001:
		shield_left = maxf(shield_left, new_left)


func is_shielded() -> bool:
	return shield_share > 0.0 and shield_left > 0.0


## The heart starts to pound: at once at least `floor_at`, and not below it for `seconds`.
func pound(floor_at: float, seconds: float) -> void:
	if failed or not is_finite(floor_at) or not is_finite(seconds) or seconds <= 0.0:
		return
	pounding_at = clampf(floor_at, 0.0, PANIC_FROM)
	pounding_left = seconds
	value = maxf(value, pounding_at)


func is_pounding() -> bool:
	return pounding_left > 0.0


## Back to calm (a new life, a checkpoint).
func reset() -> void:
	value = 0.0
	at_top = 0.0
	failed = false
	shield_share = 0.0
	shield_left = 0.0
	pounding_at = 0.0
	pounding_left = 0.0
	_since_fright = CALM_DELAY
