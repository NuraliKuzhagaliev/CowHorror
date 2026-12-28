class_name MouthPose
extends RefCounted
## Eating and drinking: where a thing is at the mouth, and how the seconds go. What stands (a bottle, a can, a bag) comes
## with its top to the lips and is tipped up; what is long (a bar) comes with its end. Pure: the same on every peer.

enum Way { EAT, DRINK }

## The lips, seen from the eyes (metres): just under the picture of whoever eats.
const LIPS: Vector3 = Vector3(0.0, -0.085, -0.085)
## The way from the thing to the lips, seen from the eyes, before a bite and at the deepest of it.
const LEVEL: Vector3 = Vector3(-0.25, 0.35, 1.0)
const TIPPED: Vector3 = Vector3(0.0, -0.28, 1.0)
## Seconds to the mouth, the bites or gulps on the way, when it is eaten, and when the hand is down again.
const UP: Dictionary[Way, float] = {Way.EAT: 0.26, Way.DRINK: 0.32}
const BITES: Dictionary[Way, Array] = {Way.EAT: [0.32, 0.72], Way.DRINK: [0.42, 0.76, 1.08]}
const DONE: Dictionary[Way, float] = {Way.EAT: 0.95, Way.DRINK: 1.32}
const DOWN: float = 0.24
const GULP_SECONDS: float = 0.3


## Which way a thing goes in: anything taller than wide is drunk.
static func way_of(size: Vector3) -> Way:
	return Way.DRINK if size.y > maxf(size.x, size.z) * 1.6 else Way.EAT


## How far it is to the mouth at this second of the meal (0 to 1).
static func amount(way: Way, seconds: float) -> float:
	return smoothstep(0.0, UP[way], seconds) * (1.0 - smoothstep(DONE[way], DONE[way] + DOWN, seconds))


## How far it is tipped then (0 to 1): once for every bite.
static func gulp(way: Way, seconds: float) -> float:
	var most: float = 0.0
	for at: float in BITES[way]:
		most = maxf(most, 1.0 - clampf(absf(seconds - at - GULP_SECONDS * 0.4) / GULP_SECONDS, 0.0, 1.0))
	return smoothstep(0.0, 1.0, most)


static func place(eyes: Transform3D, in_hand: Transform3D, box: AABB, share: float, tip: float) -> Transform3D:
	var stands: bool = box.size.y >= maxf(box.size.x, box.size.z)
	var end: Vector3 = box.get_center() + (Vector3.UP * box.size.y if stands else Vector3.LEFT * box.size.x) * 0.5
	var way: Vector3 = (end - box.get_center()).normalized()
	var towards: Vector3 = LEVEL.lerp(TIPPED, tip).normalized()
	var turned: Basis = Basis(Quaternion(way, towards))
	var there: Transform3D = eyes * Transform3D(turned, LIPS - turned * end)
	return in_hand.interpolate_with(there, smoothstep(0.0, 1.0, share))
