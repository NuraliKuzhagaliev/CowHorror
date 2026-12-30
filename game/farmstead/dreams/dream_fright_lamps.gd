class_name DreamFrightLamps
extends DreamFright
## In the long corridors: it grows dark by blows, from the far end on. Each time a lamp goes out somebody black stands nearer,
## where nobody was. At last nothing burns any more, and he is there.

const REACH: Vector2 = Vector2(5.0, 42.0)
const LEAST_LAMPS: int = 1
## He stands so far off after each blow, and so dark it is then.
const STANDS: Array[float] = [21.0, 12.0, 6.5, 3.2]
const DARKER: Array[float] = [0.2, 0.36, 0.5, 0.62]
const FIRST: float = 1.5
## Between two lamps: no more than two changes of light a second.
const EVERY: float = 0.8
const DARK: float = 1.25
const GIVES_UP: float = 3.0
const HOLDS: float = 0.6

var _lamps: Array[OmniLight3D] = []
var _out: Array[OmniLight3D] = []
var _gone: int = 0
var _dark_since: float = -1.0
var _black: DreamFigure
var _skull: DreamCreature
var _lunge: DreamLunge


func prepare() -> void:
	_black = hide_away(DreamFigure.shadow()) as DreamFigure
	_skull = hide_away(DreamCreature.new()) as DreamCreature
	_lunge = DreamLunge.create(world, _skull, DreamLunge.CREATURE)
	add_child(_lunge)


func _burning_ahead() -> Array[OmniLight3D]:
	var found: Array[OmniLight3D] = []
	var house: DreamHouse = world.scenery as DreamHouse
	if not house.is_in_corridor(world.walker.position) or absf(world.walker.forward().x) < 0.85:
		return found
	var row: float = DreamHouse.row_of(world.walker.position.z) * DreamScenery.PIECE
	for lamp: OmniLight3D in world.scenery.lamps:
		if not is_instance_valid(lamp) or lamp.is_queued_for_deletion() or float(lamp.get_meta(&"energy")) <= 0.0:
			continue
		var at: Vector3 = world.to_local(lamp.global_position)
		if absf(at.z - row) < 0.3 and at.y > 1.5 and facing(at) > 0.9 and gap(at) > REACH.x and gap(at) < REACH.y:
			found.append(lamp)
	found.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.global_position.distance_squared_to(world.walker.global_position) > b.global_position.distance_squared_to(world.walker.global_position))
	return found


func may_begin() -> bool:
	_lamps = _burning_ahead()
	if _lamps.size() < LEAST_LAMPS:
		return false
	var far: Vector3 = _stand(0)
	return (world.scenery as DreamHouse).is_in_corridor(far) and world.is_clear(eyes(), far + Vector3.UP * 1.5)


## In the middle of the corridor, so far ahead.
func _stand(step: int) -> Vector3:
	var along: float = signf(world.walker.forward().x)
	return Vector3(world.walker.position.x + along * STANDS[step], 0.0, DreamHouse.row_of(world.walker.position.z) * DreamScenery.PIECE)


func begin() -> void:
	_gone = 0
	_dark_since = -1.0
	ears.silence(FIRST + EVERY * STANDS.size() + DARK + 1.0)


func advance(_delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	if _dark_since < 0.0:
		if clock >= FIRST + EVERY * _gone:
			_put_out_the_next()
		return false
	if clock > _dark_since + DARK and DreamLunge.has_room(world):
		strike(_lunge, Vector3.INF, HOLDS, 1.7, Hit.BEAST)
	return clock > _dark_since + DARK + GIVES_UP and not has_struck


func _put_out_the_next() -> void:
	ears.play(&"relay", _stand(mini(_gone, STANDS.size() - 1)) + Vector3.UP * 2.4)
	if _gone < STANDS.size():
		# As many lamps each time as it takes for the last one to be the last blow, the farthest first.
		for count: int in ceili(_lamps.size() / float(STANDS.size() - _gone)):
			var lamp: OmniLight3D = _lamps.pop_front()
			world.put_out(lamp, true)
			_out.append(lamp)
		world.least_gloom = DARKER[_gone]
		show_at(_black, _stand(_gone), world.walker.position - _stand(_gone))
		_gone += 1
		return
	put_away(_black)
	world.is_black = true
	_dark_since = clock


func leave() -> void:
	_lunge.stop()
	put_away(_black)
	world.is_black = false
	world.least_gloom = 0.0
	for lamp: OmniLight3D in _out:
		if is_instance_valid(lamp):
			world.put_out(lamp, false)
	_lamps.clear()
	_out.clear()
