class_name BikeBalance
extends RefCounted
## Riding with one hand off the bars (the torch is in it): the bike starts to fall to one side, turns that way, and the
## rider has to steer against it. Left alone it goes past the limit and they put a foot down. Pure numbers for the
## driver's own peer; the others see the heading, as with any steering.

## Slower than this the rider's feet catch it (m/s).
const MIN_SPEED: float = 1.2
## Uneven ground and an uneven push on the pedals, how fast a lean grows on its own, and how much full steering puts in
## (all in leans a second; a lean of 1 is the limit).
const GUST: float = 0.5
const TOPPLE: float = 0.5
const CATCH: float = 1.5
## How fast the bike turns towards its lean at the limit (radians a second).
const PULL: float = 0.5
## With both hands back it rights itself at this rate.
const RIGHTING: float = 2.5
## Shares of the top speed and of the steering that are left to one hand: just the pace of a friend who leads the way
## (VehicleRules.FRIEND_LEAD), so nobody is left behind for using the torch.
const PACE: float = 0.93
const STEER: float = 0.75
## A foot on the ground: no pedalling and the brake half on, for this long.
const FOOT_SECONDS: float = 0.9
const FOOT_BRAKE: float = 0.5

## -1 falls to the left, +1 to the right.
var lean: float = 0.0
## Seconds left with a foot on the ground.
var foot_left: float = 0.0

## Something took hold of the handlebar: how far it swings (leans), how quickly (radians a second) and for how long (s).
const SHAKE: float = 0.9
const SHAKE_RATE: float = 13.0
const SHAKE_SECONDS: float = 0.9

var _clock: float = 0.0
var _shake_left: float = 0.0


func _init(start: float = 0.0) -> void:
	_clock = start


## One tick; `steer` is -1 (left) to 1. Returns true on the tick the rider loses it and puts a foot down.
func step(one_handed: bool, speed: float, steer: float, delta: float) -> bool:
	foot_left = maxf(foot_left - delta, 0.0)
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
		lean = SHAKE * _shake_left / SHAKE_SECONDS * sin((SHAKE_SECONDS - _shake_left) * SHAKE_RATE)
		return false
	if not one_handed or speed < MIN_SPEED or foot_left > 0.0:
		lean = move_toward(lean, 0.0, RIGHTING * delta)
		return false
	_clock += delta
	lean += (gust(_clock) * GUST + lean * TOPPLE + steer * CATCH) * delta
	if absf(lean) < 1.0:
		return false
	lean = signf(lean)
	foot_left = FOOT_SECONDS
	return true


func shake() -> void:
	_shake_left = SHAKE_SECONDS


func is_shaking() -> bool:
	return _shake_left > 0.0


## The turn the lean gives the bike (radians a second about Y: positive is left).
func yaw_rate() -> float:
	return -lean * PULL


## -1 to 1, never the same for long.
static func gust(time: float) -> float:
	return (sin(time * 1.3) + 0.6 * sin(time * 2.9 + 1.0)) / 1.6
