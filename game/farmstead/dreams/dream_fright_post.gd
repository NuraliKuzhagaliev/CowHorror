class_name DreamFrightPost
extends DreamFright
## In the corn: a scarecrow they have looked at (a false one) has come down from its post while they looked elsewhere. Only the
## cross is left. The corn rustles on the other side.

const NEAR: Vector2 = Vector2(2.6, 15.0)
const LOOKED: float = 0.5
## On a mark: how long they have looked at it (seconds).
const LOOKED_AT: StringName = &"looked_at"
const SEES_IT: float = 0.45
const RUSTLES: float = 0.9
const STRIKES: float = 1.9
const WAITS: float = 11.0
const HOLDS: float = 0.6

var _mark: DreamMark
var _seen: float = 0.0
var _found_at: float = -1.0
var _side: float = 1.0
## He who was in the sackcloth.
var _face: DreamFigure
var _lunge: DreamLunge


func prepare() -> void:
	_face = hide_away(DreamFigure.hollow(-1, "cr_sack")) as DreamFigure
	_lunge = DreamLunge.create(world, _face, DreamLunge.PERSON)
	add_child(_lunge)


func _physics_process(delta: float) -> void:
	if way == null or not way.is_physics_processing():
		return
	for mark: DreamMark in (way as DreamWayOpen).marks:
		if not mark.is_right and gap(mark.position) < NEAR.y and sees(mark.position):
			mark.set_meta(LOOKED_AT, float(mark.get_meta(LOOKED_AT, 0.0)) + delta)


func may_begin() -> bool:
	for mark: DreamMark in (way as DreamWayOpen).marks:
		var far: float = gap(mark.position)
		if float(mark.get_meta(LOOKED_AT, 0.0)) >= LOOKED and far > NEAR.x and far < NEAR.y and facing(mark.position) < 0.3:
			_mark = mark
			return true
	return false


func begin() -> void:
	_mark.is_kept = true
	_mark.is_lit = true
	_mark.crow.undress()
	_seen = 0.0
	_found_at = -1.0
	ears.play(&"creak", _mark.position + Vector3.UP * 1.8)


func advance(delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	if not is_instance_valid(_mark):
		return true
	if _found_at < 0.0:
		_seen += delta if sees(_mark.position, 0.8) else 0.0
		if _seen >= SEES_IT:
			_found_at = clock
			_side = -1.0 if world.walker.basis.x.dot(_mark.position - feet()) > 0.0 else 1.0
			ears.silence(STRIKES + 2.0)
		return clock > WAITS
	var since: float = clock - _found_at
	if since >= RUSTLES and since - delta < RUSTLES:
		ears.play(&"corn", eyes() + world.walker.basis.x * _side * 2.2)
	if since >= STRIKES and DreamLunge.has_room(world):
		strike(_lunge, eyes() + world.walker.basis.x * _side * 1.6 + world.walker.forward() * 0.7, HOLDS, 0.22, Hit.IRON)
	return since > STRIKES + 3.0 and not has_struck


func leave() -> void:
	_lunge.stop()
	if is_instance_valid(_mark):
		_mark.is_kept = false
		_mark.is_lit = false
		if not has_struck:
			_mark.crow.undress(false)
