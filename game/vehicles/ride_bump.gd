class_name RideBump
extends RefCounted
## What happens when a bike runs into somebody (the owner's request of 2026-12-21: "as physics would have it"). A short
## hit of two bodies that bounce a little: each one's speed changes by the other's share of the momentum, so a bike that
## runs into a walker sends them off faster than it slows itself, and two bikes share it evenly. A change of speed this
## big knocks a walker off their feet, or a rider off the saddle. Pure numbers: `Vehicle` and `Player` act on them.

## A bike with its rider, and somebody on foot (kilograms).
const RIDER_MASS: float = 85.0
const WALKER_MASS: float = 70.0
## How much the bodies bounce off each other (0 sticks together, 1 a billiard ball).
const BOUNCE: float = 0.3
## Bodies that come together slower than this only touch (m/s).
const MIN_CLOSING: float = 1.2
## A change of speed this big puts a walker on the ground, and throws a rider off the saddle (m/s).
const FALL_CHANGE: float = 2.5
const THROW_CHANGE: float = 3.0
## How long somebody knocked down stays down: this, and this much more for each m/s above the threshold (seconds).
const DOWN_SECONDS: float = 1.4
const DOWN_PER_SPEED: float = 0.35
const DOWN_MAX: float = 3.0
## The host believes a closing speed only up to the speeds it sees, and this much more for the time a pose takes to
## arrive (m/s).
const CLOSING_SLACK: float = 1.5
## A push is never more than this (m/s), whatever a peer claims.
const MAX_CHANGE: float = 12.0


## How much `own_mass`'s speed changes when it meets `other_mass` coming together at `closing` m/s.
static func change(closing: float, own_mass: float, other_mass: float) -> float:
	if closing <= 0.0 or own_mass <= 0.0 or other_mass <= 0.0:
		return 0.0
	return minf((1.0 + BOUNCE) * other_mass / (own_mass + other_mass) * closing, MAX_CHANGE)


## Seconds on the ground after a change of speed, 0 when it is too small to fall from.
static func down_for(speed_change: float, threshold: float = FALL_CHANGE) -> float:
	if speed_change < threshold:
		return 0.0
	return minf(DOWN_SECONDS + (speed_change - threshold) * DOWN_PER_SPEED, DOWN_MAX)


## True when the bodies really hit rather than brushed.
static func is_hit(closing: float) -> bool:
	return closing >= MIN_CLOSING


## The way somebody is pushed: away from the bike and along where it was going (flat, unit length).
static func push_way(from: Vector3, to: Vector3, heading: Vector3) -> Vector3:
	var away: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var along: Vector3 = Vector3(heading.x, 0.0, heading.z)
	var way: Vector3 = (away.normalized() if away.length() > 0.01 else Vector3.ZERO) + (along.normalized() if along.length() > 0.01 else Vector3.ZERO)
	return way.normalized() if way.length() > 0.01 else Vector3.FORWARD
