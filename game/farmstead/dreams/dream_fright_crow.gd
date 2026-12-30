class_name DreamFrightCrow
extends DreamFright
## In the corn: a scarecrow stands on the path behind them, where they have just walked. It creaks. Every time they have looked
## at it and away again it is nearer. The fourth time its sack is torn open. Who never looks round has it at their back all
## the same, and in the end it comes round to them.

const PLACES: Array[float] = [8.5, 5.6, 3.4, 1.9]
const LOOKED: float = 0.3
const AWAY: float = 0.1
## Not looked at for so long it creaks again, nearer; and after so many times it waits no longer.
const CREAKS: float = 3.6
const PATIENCE: int = 3
const GIVES_UP: int = 6
const HOLDS: float = 0.6

var _stage: int = 0
var _seen: float = 0.0
var _unseen: float = 0.0
var _creaked: int = 0
var _crow: DreamCrow
## He who was in the sackcloth.
var _face: DreamFigure
var _lunge: DreamLunge
var _moon: OmniLight3D


func prepare() -> void:
	_crow = hide_away(DreamCrow.new()) as DreamCrow
	_face = hide_away(DreamFigure.hollow(-1, "cr_sack")) as DreamFigure
	_lunge = DreamLunge.create(world, _face, DreamLunge.PERSON)
	add_child(_lunge)
	_moon = world.scenery.lamp(_crow, Vector3(0.25, 3.1, -1.7), Color(0.72, 0.8, 1.0), 1.9, 6.0)


## Where they were when they had this way still to go: there the path is free.
func _on_the_trail(metres: float) -> Vector3:
	for index: int in range(trail.size() - 1, -1, -1):
		if gap(trail[index]) >= metres:
			return trail[index]
	return Vector3.INF


func may_begin() -> bool:
	trail = (get_parent() as DreamFrights).trail
	var at: Vector3 = _on_the_trail(PLACES[0])
	return at.is_finite() and gap(at) < PLACES[0] + 2.0 and facing(at) < AWAY and world.is_clear(eyes(), at + Vector3.UP * 1.6)


func begin() -> void:
	_stage = 0
	_creaked = 0
	_put_it()


func _put_it() -> void:
	var at: Vector3 = _on_the_trail(PLACES[_stage])
	if not at.is_finite():
		at = feet() - world.walker.forward() * PLACES[_stage]
	show_at(_crow, at, world.walker.position - at)
	_crow.tilt_head(0.22 * (1.0 if _stage % 2 == 0 else -1.0))
	_seen = 0.0
	_unseen = 0.0
	ears.silence(3.0)
	ears.play(&"creak", at + Vector3.UP * 1.8)


func advance(delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	var is_seen: bool = sees(_crow.position, 0.62)
	_seen += delta if is_seen else 0.0
	_unseen = 0.0 if is_seen else _unseen + delta
	if _stage == PLACES.size() - 1:
		if is_seen and _seen > 0.18 and DreamLunge.has_room(world):
			put_away(_crow)
			strike(_lunge, _crow.position + Vector3.UP * 2.0, HOLDS, 0.22, Hit.IRON)
	elif _seen >= LOOKED and facing(_crow.position) < AWAY:
		_stage += 1
		_creaked = 0
		_put_it()
	if _unseen > CREAKS:
		_unseen = 0.0
		_creaked += 1
		if _creaked >= PATIENCE and DreamLunge.has_room(world):
			put_away(_crow)
			strike(_lunge, eyes() - world.walker.forward() * 0.4 + world.walker.basis.x * 0.8, HOLDS, 0.22, Hit.IRON)
			return false
		if _creaked >= GIVES_UP:
			return true
		if facing(_crow.position) < AWAY:
			_stage = mini(_stage + 1, PLACES.size() - 2)
			_put_it()
	return false


func leave() -> void:
	_lunge.stop()
	put_away(_crow)
