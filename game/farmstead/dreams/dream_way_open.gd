class_name DreamWayOpen
extends DreamWay
## The forks under the bridge and by the trees (DreamMark). Each right place is looked for from the one before, two ahead: so
## what a right mark points to is there. Every place has been walked to before it is shown (DreamPath).

const STEP: float = 11.5
const REACHED: float = 2.3
## The next right place lies so far aside of the way so far (radians): never straight on, or one would not see which way a flame
## leans. The false ones lie so far aside of the right one.
const TURN: Vector2 = Vector2(0.6, 1.05)
const ASIDE: Vector2 = Vector2(0.8, 1.25)
## At the first fork the right one points so clearly sideways, as one comes to it; found ground may bend that so far.
const FIRST_TURN: Vector2 = Vector2(1.2, 1.55)
const SIDEWAYS: Vector2 = Vector2(0.85, 2.1)
## Directions looked at for that, on each side; and so many first places are tried until one has an open one.
const LOOKS: int = 24
const FIRST_PLACES: int = 10
## Of these the first ones must have one that is open almost square to the side: whoever follows Arman there does not walk over the
## first fire.
const PLACES_SQUARE: int = 8
const SQUARE: float = 1.15
## A first place that takes the place of one given up lies no further aside of the way ahead (radians).
const FIRST_ASIDE: float = 0.8
## The same for the later ones: never straight on, never back.
const LATER_ASIDE: Vector2 = Vector2(0.45, 2.0)
## Seconds: one exact place is walked to no longer than this, and the first fork is choosy no longer than that.
const WALK_FOR: float = 0.35
const CHOOSY_FOR: float = 2.8
## A first fork of one mark only teaches nothing: so long another place is looked for that has room for a false one.
const NOT_ALONE_FOR: float = 6.0
## Marks stand so far from each other, and from the sleeper when they appear.
const APART: float = 6.0
const NOT_NEARER: float = 6.0
const TRIES: int = 8
## So far to each side of its middle a right one is to be seen from the one before.
const SEEN_WIDE: float = 0.4
## Who walks round a fire stands so far behind it.
const ROUND_IT: float = 1.2
## The right one has been out of sight for so long, behind walls: the fork is made anew where they are, and its right one shows
## itself. Whoever has seen through the false ones would else look for it in vain.
const UNSEEN_SECONDS: float = 10.0
## No place is looked for further from the sleeper: the ground is not there yet.
const KNOWN_GROUND: float = 30.0

## The marks of the fork now; empty while it is looked for.
var marks: Array[DreamMark] = []
## The right one they came to last.
var last_right: DreamMark
## Seconds the coming fork has been looked for.
var looked_for: float = 0.0

## The right places to come, the nearest first.
var _ahead: Array[Vector3] = []
## The ways to them, each from the one before.
var _ways: Array[PackedVector3Array] = []
## The false places of the coming fork, and how many it is to have.
var _false_places: Array[Vector3] = []
var _wanted: int = 2
var _tries: int = 0
## First places given up because nothing beside them could be seen.
var _given_up: int = 0
var _from: Vector3 = Vector3.ZERO
var _heading: Vector3 = Vector3.FORWARD
var _search: DreamPath
var _searched_for: float = 0.0
var _is_for_right: bool = false
var _wait: float = 0.0
var _lost_for: float = 0.0
var _unseen_for: float = 0.0
var _spent: Array[DreamMark] = []
## The coming fork follows a right mark: its right one shows itself.
var _greets: bool = false


func begin() -> void:
	# The start of every dream leads to -Z.
	_start_from(world.walker.position, Vector3.FORWARD, FIRST_AFTER)


func pause() -> void:
	super()
	_start_from(world.walker.position, Vector3.FORWARD, 0.0)
	for mark: DreamMark in _spent:
		mark.queue_free()
	_spent.clear()


func resume() -> void:
	super()
	_start_from(world.walker.position, world.walker.forward(), FIRST_AFTER)


func right_mark() -> DreamMark:
	for mark: DreamMark in marks:
		if mark.is_right:
			return mark
	return null


func right_place() -> Vector3:
	var right: DreamMark = right_mark()
	return right.position if right != null else Vector3.INF


func right_way() -> Vector3:
	var right: DreamMark = right_mark()
	return right.onward if right != null else Vector3.ZERO


func _start_from(at: Vector3, heading: Vector3, wait: float) -> void:
	for mark: DreamMark in marks:
		mark.spend()
	_spent.append_array(marks)
	marks.clear()
	_ahead.clear()
	_ways.clear()
	_from = flat(at)
	_heading = heading
	_wait = wait
	_greets = false
	_new_fork()


func _new_fork() -> void:
	_false_places.clear()
	_search = null
	_tries = 0
	_wanted = 2 if _rng.randf() < 0.6 or right_marks + false_marks == 0 else 1
	looked_for = 0.0
	_lost_for = 0.0
	_unseen_for = 0.0


func _tick(delta: float) -> void:
	_wait -= delta
	_sweep()
	if looked_for > CHOOSY_FOR or not _is_choosy():
		_given_up = FIRST_PLACES
	if _search != null:
		_searched_for += delta
		if _search.advance() or (_is_choosy() and _search.is_for_one_place() and _searched_for > WALK_FOR):
			_take(_search)
			_search = null
	else:
		_look_for_more()
	if marks.is_empty():
		looked_for += delta
		if _wait <= 0.0 and _ahead.size() >= 2 and _false_places.size() >= _wanted:
			_show_fork()
		return
	_watch(delta)


# ---- places ----------------------------------------------------------------------------------------------------

func _look_for_more() -> void:
	_searched_for = 0.0
	if _ahead.size() < 2 or (_ahead.size() < 3 and flat(_ahead[-1] - world.walker.position).length() < KNOWN_GROUND):
		_is_for_right = true
		var from: Vector3 = _ahead[-1] if not _ahead.is_empty() else _from
		_search = _path_to_right(from, _way_to(_ahead.size() - 1))
	elif marks.is_empty() and _false_places.size() < _wanted:
		_is_for_right = false
		_search = _path_to_false(_from, flat(_ahead[0] - _from).normalized())


## Which way the leg to this right place goes (-1: the way so far).
func _way_to(index: int) -> Vector3:
	if index < 0:
		return _heading
	return flat(_ahead[index] - (_ahead[index - 1] if index > 0 else _from)).normalized()


func _path_to_right(from: Vector3, heading: Vector3) -> DreamPath:
	var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
	var bend: Vector2 = FIRST_TURN if _is_first_leg() else TURN
	var turn: float = side * _rng.randf_range(bend.x, bend.y) if not _ahead.is_empty() else _rng.randf_range(-0.3, 0.3)
	if _ahead.is_empty() and _given_up > 0:
		# Another first place than those before: any that is seen from the feet.
		var seen: Array[float] = _open_turns(from, from, heading, 0.0, FIRST_ASIDE)
		if not seen.is_empty():
			return DreamPath.to(world, from, from + heading.rotated(Vector3.UP, seen[_rng.randi() % seen.size()]) * STEP)
	if _is_first_leg():
		var least: float = SQUARE if _given_up < PLACES_SQUARE else SIDEWAYS.x + 0.05
		var open: Array[float] = _open_turns(_stand_before(from), from, heading, least, SIDEWAYS.y - 0.05)
		if open.is_empty() and _given_up < FIRST_PLACES:
			_tries = _most_tries()
			return DreamPath.create(world, from, heading.rotated(Vector3.UP, turn), STEP, DreamPath.CELL)
		if not open.is_empty() and _tries < TRIES:
			return DreamPath.to(world, from, from + heading.rotated(Vector3.UP, open[_rng.randi() % open.size()]) * STEP)
	@warning_ignore("integer_division")
	if _is_choosy() and not _ahead.is_empty() and _tries >= TRIES / 2:
		# Chance has found nothing that can be seen: now only where nothing is in between.
		var clear: Array[float] = _open_turns(_stand_before(from), from, heading, LATER_ASIDE.x, LATER_ASIDE.y)
		if not clear.is_empty():
			return DreamPath.to(world, from, from + heading.rotated(Vector3.UP, clear[_rng.randi() % clear.size()]) * STEP)
	return DreamPath.create(world, from, heading.rotated(Vector3.UP, turn + 0.9 * _tries), STEP, DreamPath.CELL)


## The turns from `heading`, so far to either side, where a place a step from `from` is seen by who stands at `stand`.
func _open_turns(stand: Vector3, from: Vector3, heading: Vector3, least: float, most: float) -> Array[float]:
	var open: Array[float] = []
	for look: int in LOOKS:
		var turn: float = lerpf(least, most, look / (LOOKS - 1.0))
		for side: float in [-1.0, 1.0]:
			var at: Vector3 = from + heading.rotated(Vector3.UP, side * turn) * STEP
			if world.is_ground(at, 0.5) and _is_seen_from(stand, at) and _is_pointed_at(from, at):
				open.append(side * turn)
	return open


## A right mark that nobody can see is the last resort: for those after the first one it is tried longer.
func _most_tries() -> int:
	return TRIES * 3 if _is_choosy() and _is_for_right and not _ahead.is_empty() else TRIES


## In the open there is a choice of places for the first fork. Where paths lead to them (the corn) the paths decide.
func _is_choosy() -> bool:
	return true


## From the first right place to the second: what the first mark of the dream points along.
func _is_first_leg() -> bool:
	return right_marks + false_marks == 0 and marks.is_empty() and _ahead.size() == 1


func _path_to_false(from: Vector3, right_way: Vector3) -> DreamPath:
	var side: float = 1.0 if (_tries + _false_places.size()) % 2 == 0 else -1.0
	return DreamPath.create(world, from, right_way.rotated(Vector3.UP, side * (_rng.randf_range(ASIDE.x, ASIDE.y) + 0.25 * floorf(_tries / 2.0))), STEP, DreamPath.CELL)


## A place that was found, or another try. What cannot be had is done without: first the false ones.
func _take(search: DreamPath) -> void:
	var at: Vector3 = search.way()[-1]
	_tries += 1
	if _is_good(at, search):
		if _is_for_right:
			_ahead.append(at)
			_ways.append(search.way())
		else:
			_false_places.append(at)
		_tries = 0
	elif _tries > _most_tries():
		_tries = 0
		var is_alone: bool = _is_choosy() and not _is_for_right and _false_places.is_empty() and right_marks + false_marks == 0 and looked_for < NOT_ALONE_FOR
		if is_alone or (_is_for_right and _is_first_leg() and _given_up < FIRST_PLACES):
			_given_up += 1
			_ahead.clear()
			_ways.clear()
			_false_places.clear()
		elif _is_for_right:
			_give_up_right()
		else:
			_wanted = _false_places.size()


func _is_good(at: Vector3, search: DreamPath) -> bool:
	if _is_choosy() and not search.is_roomy():
		return false
	if world.scenery.is_trap_piece(DreamWorld.piece_of(at)):
		return false
	if _is_for_right:
		var from: Vector3 = _ahead[-1] if not _ahead.is_empty() else _from
		var is_first_choice: bool = _tries < TRIES or (_is_first_leg() and _given_up < FIRST_PLACES)
		if (is_first_choice or _tries < _most_tries()) and not (_is_seen_from(_stand_before(from), at) and _is_pointed_at(from, at)):
			return false
		if _is_first_leg() and is_first_choice:
			var bent: float = absf(flat(at - from).signed_angle_to(flat(from - _from), Vector3.UP))
			if bent < SIDEWAYS.x or bent > SIDEWAYS.y:
				return false
		var before: Vector3 = _from if _ahead.size() == 1 else (_ahead[-2] if _ahead.size() > 1 else Vector3.INF)
		return at.distance_to(from) > STEP * 0.6 and (not before.is_finite() or at.distance_to(before) > APART)
	if at.distance_to(flat(world.walker.position)) < NOT_NEARER or at.distance_to(_from) < STEP * 0.6:
		return false
	# But one false one there must be.
	@warning_ignore("integer_division")
	var seen_tries: int = TRIES - 1 if not _is_choosy() or not _false_places.is_empty() else TRIES / 2
	# The false ones stand in the open too: whoever comes round a pillar upon one has reached it before they could read it.
	if _is_in_the_way(at) or (_tries < seen_tries and not _is_seen_from(flat(world.walker.position), at)):
		return false
	return not _ahead.slice(0, 2).any(func(other: Vector3) -> bool: return other.distance_to(at) < APART) and not _false_places.any(func(other: Vector3) -> bool: return other.distance_to(at) < APART)


## Where they stand when they look for a right one: before the one that comes ahead of it, on the way by which they came.
func _stand_before(from: Vector3) -> Vector3:
	if _ahead.is_empty():
		return flat(world.walker.position)
	var way: PackedVector3Array = _ways[-1]
	return from.move_toward(way[-2], REACHED) if way.size() > 1 else from


## A right one is to be seen from there, the whole width of its fire: neither behind a pillar nor behind the trunk. An answer
## that points at a wall tells nobody anything.
func _is_seen_from(stand: Vector3, at: Vector3) -> bool:
	var eye: Vector3 = stand + Vector3.UP * DreamWalker.EYE
	var aside: Vector3 = flat(at - stand).normalized().cross(Vector3.UP) * SEEN_WIDE
	return world.is_clear(eye, at + aside + Vector3.UP * 1.3) and world.is_clear(eye, at - aside + Vector3.UP * 1.3)


## Whoever has walked round the fire and looks along the way it points sees the next one too.
func _is_pointed_at(from: Vector3, at: Vector3) -> bool:
	return _ahead.is_empty() or not _is_choosy() or _is_seen_from(from.move_toward(at, -ROUND_IT), at)


## Nobody is to walk into a false one on the way to the right one.
func _is_in_the_way(at: Vector3) -> bool:
	var way: PackedVector3Array = _ways[0].duplicate()
	way.append(_ahead[0])
	way.insert(0, flat(world.walker.position))
	for leg: int in way.size() - 1:
		if Geometry3D.get_closest_point_to_segment(at, way[leg], way[leg + 1]).distance_to(at) < REACHED * 2.0:
			return true
	return false


## There is no way on from there: everything is looked for again from the feet, in another direction.
func _give_up_right() -> void:
	if marks.is_empty():
		_start_from(world.walker.position, _heading.rotated(Vector3.UP, 1.9), _wait)


# ---- the fork --------------------------------------------------------------------------------------------------

func _show_fork() -> void:
	# They have moved since the places were looked for.
	var kept: Array[Vector3] = _false_places.filter(func(place: Vector3) -> bool: return not _is_in_the_way(place) and place.distance_to(flat(world.walker.position)) > NOT_NEARER)
	if kept.size() < _false_places.size() and looked_for < 6.0:
		_false_places = kept
		return
	var phase: float = _rng.randf() * DreamMark.LIT_EVERY
	_add_mark(_ahead[0], true, _ahead[1] - _ahead[0], phase)
	for place: Vector3 in _false_places:
		phase += 1.9
		_add_mark(place, false, Vector3.ZERO, phase)
	if _greets:
		marks[0].greet()
	# Nothing in the order of the nodes gives it away either.
	marks.shuffle()
	_tries = 0


func _add_mark(at: Vector3, is_right: bool, to_next: Vector3, phase: float) -> void:
	for old: DreamMark in _spent.duplicate():
		if old.position.distance_to(at) < 3.0:
			_spent.erase(old)
			old.queue_free()
	var mark: DreamMark = DreamMark.create(world, at, is_right, to_next, phase, right_marks + false_marks == 0)
	add_child(mark)
	marks.append(mark)


## While the right one has its moment the false ones are dark; afterwards they come one after the other as ever.
func _let_it_greet() -> void:
	var right: DreamMark = right_mark()
	if right == null or not right.is_greeting():
		return
	var turn: int = 0
	for mark: DreamMark in marks:
		if not mark.is_right:
			mark.rest(0.6 + 1.9 * turn)
			turn += 1


func _watch(delta: float) -> void:
	_let_it_greet()
	var feet: Vector3 = flat(world.walker.position)
	var nearest: DreamMark = marks[0]
	for mark: DreamMark in marks:
		if mark.position.distance_to(feet) < nearest.position.distance_to(feet):
			nearest = mark
	var gap: float = nearest.position.distance_to(feet)
	if gap < REACHED:
		if nearest.is_right:
			last_right = nearest
			nearest.answer()
			_go_on_from_right()
		else:
			_start_from(feet, Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU), AFTER_FALSE)
		_tell(nearest.is_right)
		return
	_lost_for = _lost_for + delta if gap > _too_far() else 0.0
	if _lost_for > LOST_SECONDS:
		_start_from(feet, world.walker.forward(), NEXT_AFTER)
		return
	var is_to_stay: bool = is_shown or marks.any(func(mark: DreamMark) -> bool: return mark.is_kept)
	_unseen_for = 0.0 if is_to_stay or _is_seen_from(feet, right_place()) else _unseen_for + delta
	if _unseen_for > UNSEEN_SECONDS:
		_start_from(feet, world.walker.forward(), NEXT_AFTER)
		_greets = true


func _too_far() -> float:
	return TOO_FAR


func _go_on_from_right() -> void:
	for mark: DreamMark in marks:
		mark.spend()
	_spent.append_array(marks)
	marks.clear()
	_heading = _way_to(0)
	_from = _ahead.pop_front()
	_ways.pop_front()
	_wait = NEXT_AFTER
	_greets = true
	var known: DreamPath = _search if _is_for_right else null
	_new_fork()
	_search = known


## Marks whose fork is over are gone as soon as nobody looks.
func _sweep() -> void:
	for mark: DreamMark in _spent.duplicate():
		if mark.is_kept:
			continue
		var to: Vector3 = flat(mark.position - world.walker.position)
		if to.length() > 30.0 or (to.length() > 4.0 and world.walker.forward().dot(to.normalized()) < 0.1):
			_spent.erase(mark)
			mark.queue_free()
