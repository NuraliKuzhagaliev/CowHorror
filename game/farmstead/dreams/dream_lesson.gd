class_name DreamLesson
extends Node3D
## How a dream tells its one rule without a word: at the first fork Arman, the last of the friends, comes past the sleeper with
## a torch, goes to the right mark, looks at it, looks where it points, goes there and is gone. He goes on only while the
## sleeper watches, and waits a few seconds if not. Whoever has seen it in a dream before finds him standing by the mark
## already (`is_short`): he looks that way and is gone. On the sleeper's machine only, like the dream.

## He is gone. `was_seen`: the sleeper has watched him look where the mark points.
signal over(was_seen: bool)

enum Stage { WAIT, COME, READ, LOOK_BACK, GO, DONE }

const COMES_AFTER: float = 0.7
## Beside the sleeper and behind them: the places he can come from (to the side, back).
const COMES_FROM: Array[Vector2] = [Vector2(0.85, 2.6), Vector2(-0.85, 2.6), Vector2(0.7, 1.5), Vector2(-0.7, 1.5), Vector2(0.0, 1.2)]
const SPEED: float = 2.9
const HURRY: float = 1.9
## Nobody walks through the sleeper.
const PASSES_AT: float = 0.8
## He stops so far beside the mark, or before a door.
const BESIDE: float = 1.35
const BEFORE_A_DOOR: float = 0.72
## He looks at the mark, then along with it, then back at whoever sleeps.
const READS_IT: float = 1.1
const READS_THE_WAY: float = 1.4
const LOOKS_BACK: float = 0.9
## He goes so far that way, then his light goes out and he is gone.
const GOES: float = 7.0
const GOES_IN: float = 2.4
## Not watched he waits so long at each stage.
const PATIENCE: float = 5.0
const SEEN_AHEAD: float = 0.6
## At the mark he waits as long for them to come so near that they see what he looks at.
const NEAR: float = 9.0
const SEEN_WITHIN: float = 28.0
## Standing by the mark already he is gone when he has been watched so long, or they are so near, or nobody has looked.
const SHORT_WATCHED: float = 1.8
const SHORT_NEAR: float = 4.5
const SHORT_WAITS: float = 14.0
const STEP: float = 0.78
const TORCH: Vector3 = Vector3(0.24, 1.22, -0.25)

var stage: Stage = Stage.WAIT
var arman: DreamFigure

var _world: DreamWorld
var _way: DreamWay
var _is_short: bool = false
var _was_seen: bool = false
## The search for the way on, and the points of it.
var _path: DreamPath
var _points: PackedVector3Array = PackedVector3Array()
var _leg: int = 1
var _stops_at: Vector3 = Vector3.INF
var _for: float = 0.0
var _waited: float = 0.0
var _gone: float = 0.0
var _stepped: float = 0.0
var _mark_at: Vector3 = Vector3.INF
var _onward: Vector3 = Vector3.ZERO
var _torch: Node3D
var _feet: AudioStreamPlayer3D


static func create(world: DreamWorld, way: DreamWay, is_short: bool) -> DreamLesson:
	var lesson: DreamLesson = DreamLesson.new()
	lesson.name = "Lesson"
	lesson._world = world
	lesson._way = way
	lesson._is_short = is_short
	way.reached.connect(lesson._on_reached)
	return lesson


## The mark the sleeper is shown (null: a door, or none).
func mark() -> DreamMark:
	var open: DreamWayOpen = _way as DreamWayOpen
	return open.right_mark() if open != null else null


func is_over() -> bool:
	return stage == Stage.DONE


## He is gone at once.
func stop() -> void:
	if stage == Stage.DONE:
		return
	stage = Stage.DONE
	_way.is_shown = false
	if arman != null:
		arman.queue_free()
		arman = null
	over.emit(_was_seen)


func _on_reached(is_right: bool, _from: Vector3) -> void:
	if stage == Stage.DONE:
		return
	if not is_right or arman == null or stage == Stage.WAIT:
		stop()
	elif stage < Stage.GO and _way is DreamWayOpen:
		# They were there first: he looks that way and goes on.
		_was_seen = true
		_go()


func _physics_process(delta: float) -> void:
	if stage == Stage.DONE or _world.walker == null:
		return
	# A hitch must not carry him through a wall.
	var tick: float = minf(delta, 0.05)
	_for += tick
	match stage:
		Stage.WAIT:
			_wait_for_the_fork()
		Stage.COME:
			_come(tick)
		Stage.READ:
			_read(tick)
		Stage.LOOK_BACK:
			_look_back(tick)
		Stage.GO:
			_walk_off(tick)


func _enter(next: Stage) -> void:
	stage = next
	_for = 0.0
	_waited = 0.0


# ---- the stages --------------------------------------------------------------------------------------------------

func _wait_for_the_fork() -> void:
	if not _way.is_first_fork():
		_for = 0.0
		return
	if _for < COMES_AFTER:
		return
	_mark_at = DreamWay.flat(_way.right_place())
	_onward = _way.right_way()
	_stops_at = _place_beside()
	_appear(_stops_at if _is_short else _behind_them())
	_way.is_shown = true
	if _is_short:
		arman.face(_onward)
		_set_the_door_ajar()
		_enter(Stage.READ)
	else:
		arman.face(_world.walker.forward())
		_enter(Stage.COME)


## Beside the mark, where he does not stand between it and the sleeper, and looks over it along its way.
func _place_beside() -> Vector3:
	if _way is DreamWayHouse:
		return (_way as DreamWayHouse).before_right_door(BEFORE_A_DOOR)
	var from: Vector3 = (_mark_at - DreamWay.flat(_world.walker.position)).normalized()
	var side: Vector3 = from.cross(Vector3.UP)
	side *= -1.0 if side.dot(_onward) > 0.0 else 1.0
	if not _way.path_there().is_empty():
		# On the path, not in the corn.
		return _mark_at - from * BESIDE + side * 0.5
	var places: Array[Vector3] = [side * BESIDE, (side - from).normalized() * BESIDE, -side * BESIDE]
	for place: Vector3 in places:
		if _world.is_ground(_mark_at + place, 0.35) and _world.is_clear(_mark_at + Vector3.UP * 1.2, _mark_at + place + Vector3.UP * 1.2):
			return _mark_at + place
	return _mark_at - from * BESIDE


## Behind their back, where nobody sees him come.
func _behind_them() -> Vector3:
	var feet: Vector3 = DreamWay.flat(_world.walker.position)
	var right: Vector3 = _world.walker.basis.x
	var back: Vector3 = _world.walker.basis.z
	for off: Vector2 in COMES_FROM:
		var at: Vector3 = feet + right * off.x + back * off.y
		if _world.is_ground(at, 0.3) and _world.is_clear(feet + Vector3.UP * 1.2, at + Vector3.UP * 1.2):
			return at
	return feet


func _appear(at: Vector3) -> void:
	arman = DreamFigure.friend(-1)
	arman.position = DreamWay.flat(at)
	add_child(arman)
	_torch = Node3D.new()
	_torch.position = TORCH
	arman.add_child(_torch)
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = Color(1.0, 0.93, 0.78)
	beam.light_energy = 3.2
	beam.spot_range = 13.0
	beam.spot_angle = 21.0
	beam.rotation.x = -0.1
	# He himself is seen by what falls back from it.
	var own: OmniLight3D = OmniLight3D.new()
	own.light_color = beam.light_color
	own.light_energy = 0.7
	own.omni_range = 2.6
	own.position = Vector3(-0.1, 0.35, -0.75)
	for light: Light3D in [beam, own] as Array[Light3D]:
		light.light_cull_mask = DreamBuilder.LAYER
		light.layers = DreamBuilder.LAYER
		light.shadow_enabled = false
		_torch.add_child(light)
	_feet = AudioStreamPlayer3D.new()
	_feet.unit_size = 3.5
	_feet.max_distance = 26.0
	_feet.bus = AudioMix.SFX
	arman.add_child(_feet)


func _come(tick: float) -> void:
	if _walk(tick, _stops_at):
		_enter(Stage.READ)


## At the mark; where it points; and to see whether they have understood.
func _read(tick: float) -> void:
	if _is_short:
		_stand_there(tick)
		return
	if not _is_patient(tick):
		return
	var is_reading_it: bool = _for < READS_IT
	_turn(_mark_at - arman.position if is_reading_it and _way is DreamWayOpen else _onward, tick)
	if _for - tick < READS_IT and not is_reading_it:
		_was_seen = true
		if mark() != null:
			mark().answer(false)
		_set_the_door_ajar()
	if _for >= READS_IT + READS_THE_WAY:
		_enter(Stage.LOOK_BACK)


func _set_the_door_ajar() -> void:
	if _way is DreamWayHouse:
		(_way as DreamWayHouse).answer_for_somebody()


func _look_back(tick: float) -> void:
	if not _is_patient(tick):
		return
	_turn(_world.walker.position - arman.position, tick)
	if _for >= LOOKS_BACK:
		_go()


func _go() -> void:
	_points.clear()
	_path = null
	_gone = 0.0
	_enter(Stage.GO)
	if _way is DreamWayHouse:
		(_way as DreamWayHouse).open_for_somebody()


func _walk_off(tick: float) -> void:
	var before: Vector3 = arman.position
	var goal: Vector3 = _stops_at + _onward * (GOES_IN if _way is DreamWayHouse else GOES + 2.0)
	var is_there: bool = _walk(tick, goal, SPEED + 0.5)
	_gone += arman.position.distance_to(before)
	if is_there or _gone >= (GOES_IN if _way is DreamWayHouse else GOES) or _for > 6.0:
		if _way is DreamWayHouse:
			(_way as DreamWayHouse).shut_after_somebody()
		_world.sound.emit(&"torch_out", arman.position + Vector3.UP)
		stop()


## In a later dream: he is there already, his light on the way, and waits to be seen once.
func _stand_there(tick: float) -> void:
	_waited += tick
	var gap: float = DreamWay.flat(arman.position - _world.walker.position).length()
	if _is_watched():
		_gone += tick
	_was_seen = _was_seen or _gone >= SHORT_WATCHED
	if _was_seen or gap < SHORT_NEAR or _waited > SHORT_WAITS:
		_go()


# ---- his body ----------------------------------------------------------------------------------------------------

## One tick on the way to a place. True when he is there.
func _walk(tick: float, goal: Vector3, speed: float = SPEED) -> bool:
	if _points.is_empty():
		_look_for_the_way(goal)
		_stand()
		return false
	if stage == Stage.COME and not _is_patient(tick):
		return false
	var gap: float = DreamWay.flat(arman.position - _world.walker.position).length()
	speed += HURRY * clampf((5.0 - gap) / 5.0, 0.0, 1.0)
	var left: float = speed * tick
	while left > 0.0 and _leg < _points.size():
		var to: Vector3 = _points[_leg] - arman.position
		if to.length() <= left:
			arman.position = _points[_leg]
			left -= to.length()
			_leg += 1
		else:
			arman.position += to.normalized() * left
			arman.face(to, tick * 9.0)
			left = 0.0
	_step_round_them()
	arman.pace(speed)
	_be_heard(speed * tick)
	return _leg >= _points.size()


func _look_for_the_way(goal: Vector3) -> void:
	_leg = 1
	if stage == Stage.COME and not _way.path_there().is_empty():
		_points = PackedVector3Array([arman.position])
		_points.append_array(_way.path_there())
		_points.append(goal)
		return
	if _path == null:
		_path = DreamPath.to(_world, arman.position, goal, DreamPath.FINE if _way is DreamWayHouse else DreamPath.CELL)
	if not _path.advance():
		return
	# What cannot be walked to he goes to straight: into the dark.
	_points = _path.way() if _path.is_there else PackedVector3Array([arman.position, goal])
	_points[0] = arman.position
	_points.append(goal)
	_path = null


func _step_round_them() -> void:
	var off: Vector3 = DreamWay.flat(arman.position - _world.walker.position)
	if off.length() < PASSES_AT:
		var aside: Vector3 = _world.walker.basis.x * (1.0 if off.dot(_world.walker.basis.x) >= 0.0 else -1.0)
		var at: Vector3 = arman.position + aside * (PASSES_AT - off.length())
		if _world.is_clear(arman.position + Vector3.UP, at + Vector3.UP):
			arman.position = at


## The light goes ahead of the body.
func _turn(to: Vector3, tick: float) -> void:
	_stand()
	arman.face(to, tick * 5.0)
	var wanted: float = wrapf(atan2(-to.x, -to.z) - arman.rotation.y, -PI, PI)
	_torch.rotation.y = lerp_angle(_torch.rotation.y, clampf(wanted, -1.1, 1.1), minf(tick * 9.0, 1.0))


func _stand() -> void:
	arman.pace(0.0)


func _be_heard(went: float) -> void:
	_torch.rotation.y = lerp_angle(_torch.rotation.y, 0.0, 0.2)
	_stepped += went
	if _stepped < STEP:
		return
	_stepped = 0.0
	_feet.stream = FootstepBank.stream(_world.walker.surface, FootstepBank.pick(FootstepBank.VARIANTS, 0, randf()))
	_feet.pitch_scale = randf_range(0.92, 1.0)
	_feet.volume_db = -3.0
	_feet.play()


## He goes on while they look, and also when they have not looked for too long. Before he has come past them nobody can.
func _is_patient(tick: float) -> bool:
	var is_near: bool = stage != Stage.READ or DreamWay.flat(arman.position - _world.walker.position).length() < NEAR
	if (_is_watched() and is_near) or (stage == Stage.COME and _is_behind_them()):
		return true
	_waited += tick
	if _waited >= PATIENCE:
		return true
	_for -= tick
	_turn(_world.walker.position - arman.position, tick)
	return false


func _is_behind_them() -> bool:
	var off: Vector3 = DreamWay.flat(arman.position - _world.walker.position)
	return off.length() < 3.4 and off.dot(_world.walker.forward()) < 1.2


func _is_watched() -> bool:
	var to: Vector3 = DreamWay.flat(arman.position - _world.walker.position)
	if to.length() > SEEN_WITHIN or _world.walker.forward().dot(to.normalized()) < SEEN_AHEAD:
		return false
	return _world.is_clear(_world.walker.position + Vector3.UP * DreamWalker.EYE, arman.position + Vector3.UP * 1.5)
