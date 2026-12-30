class_name DreamFrightPillar
extends DreamFright
## Under the bridge: one of the friends who went behind the pillars and never came out. They pass close by one, and he leans
## out of its far side into their face, and back again.

## A pillar is to be so far ahead, and so far to the side of their way.
const AHEAD: Vector2 = Vector2(2.0, 5.5)
const ASIDE: Vector2 = Vector2(0.95, 2.3)
const PASSING: float = 0.35
const WAITS: float = 4.2
const LEAST: float = 0.7
const HOLDS: float = 0.5

var _at: Vector3
var _half: float
var _one: DreamFigure
var _lunge: DreamLunge


func prepare() -> void:
	_one = hide_away(DreamFigure.hollow(a_friend())) as DreamFigure
	_lunge = DreamLunge.create(world, _one, DreamLunge.PERSON)
	add_child(_lunge)


func may_begin() -> bool:
	var speed: Vector3 = DreamWay.flat(world.walker.velocity)
	if speed.length() < 1.5:
		return false
	var on: Vector3 = speed.normalized()
	if on.dot(world.walker.forward()) < 0.8:
		return false
	var pillars: Dictionary[Vector2i, float] = (world.scenery as DreamBridge).pillars
	for place: Vector2i in pillars:
		var to: Vector3 = Vector3(place.x, 0.0, place.y) - feet()
		var ahead: float = to.dot(on)
		var aside: float = (to - on * ahead).length()
		if ahead > AHEAD.x and ahead < AHEAD.y and aside > ASIDE.x and aside < ASIDE.y and world.is_ground(feet() + on * ahead, 0.2):
			_at = Vector3(place.x, 0.0, place.y)
			_half = pillars[place]
			return true
	return false


func begin() -> void:
	ears.silence(WAITS)


func advance(_delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	var to: Vector3 = _at - feet()
	var look: Vector3 = world.walker.forward()
	var ahead: float = to.dot(look)
	if clock > LEAST and ahead < _half + PASSING and ahead > -_half and (to - look * ahead).length() < ASIDE.y + 0.4 and DreamLunge.has_room(world):
		# Out of the far corner of it, on their side.
		var side: Vector3 = (feet() + look * ahead - _at).normalized()
		strike(_lunge, _at + side * (_half + 0.1) + look * (_half + 0.2) + Vector3.UP * 1.6, HOLDS, 0.5, Hit.VOICE)
	# They have gone another way: the silence was for nothing.
	return clock > WAITS and not has_struck


func leave() -> void:
	_lunge.stop()
