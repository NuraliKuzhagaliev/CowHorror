class_name DreamFrightFire
extends DreamFright
## Under the bridge: the fire they look at goes out. In the dark behind the barrel a face stays that was there all the time;
## then that is gone too, and then it is before their eyes.

const NEAR: Vector2 = Vector2(3.4, 9.0)
const BEHIND: float = 0.95
const GOES_OUT: float = 1.1
const SEEN: Vector2 = Vector2(1.35, 2.35)
const STRIKES: float = 3.1
## No room for a face for so long: then nothing comes.
const GIVES_UP: float = 5.5
const HOLDS: float = 0.55

var _mark: DreamMark
var _one: DreamFigure
var _lunge: DreamLunge


func prepare() -> void:
	_one = hide_away(DreamFigure.hollow(a_friend())) as DreamFigure
	_lunge = DreamLunge.create(world, _one, DreamLunge.PERSON)
	add_child(_lunge)


func may_begin() -> bool:
	for mark: DreamMark in (way as DreamWayOpen).marks:
		if not mark.is_burning() or mark.is_answering() or mark.is_greeting():
			continue
		var far: float = gap(mark.position)
		if far > NEAR.x and far < NEAR.y and sees(mark.position, 0.9) and _is_room_behind(mark):
			_mark = mark
			return true
	return false


func _place_behind(mark: DreamMark) -> Vector3:
	return mark.position + (mark.position - feet()).normalized() * BEHIND


func _is_room_behind(mark: DreamMark) -> bool:
	var at: Vector3 = _place_behind(mark)
	return world.is_ground(at, 0.3) and world.is_clear(mark.position + Vector3.UP * 1.2, at + Vector3.UP * 1.2)


func begin() -> void:
	_mark.is_kept = true
	ears.silence(GOES_OUT + STRIKES)


func advance(delta: float) -> bool:
	if not is_instance_valid(_mark) or (_mark.is_spent and not has_struck):
		return true
	var before: float = clock - delta
	if before < GOES_OUT and clock >= GOES_OUT:
		_mark.choke(true)
		ears.play(&"fire_out", _mark.position + Vector3.UP * 0.8)
	if clock >= SEEN.x and before < SEEN.x:
		show_at(_one, _place_behind(_mark), world.walker.position - _mark.position)
	if _one.visible and not has_struck:
		_one.gape(0.25, 0.55)
		if clock >= SEEN.y:
			put_away(_one)
	if clock >= STRIKES and not has_struck:
		if DreamLunge.has_room(world):
			strike(_lunge, Vector3.INF, HOLDS, 0.5, Hit.VOICE)
		return clock > GIVES_UP
	return has_struck and not _lunge.is_there()


func leave() -> void:
	_lunge.stop()
	if is_instance_valid(_mark):
		_mark.choke(false)
		_mark.is_kept = false
