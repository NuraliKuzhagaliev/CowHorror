class_name DreamFrights
extends Node3D
## The great fright of a dream (DreamFright). Each dream has two that could come, by chance and by what the sleeper does; when
## one has struck, the other stays away (more would only make them used to it, docs/SCARES.md) and has its turn when they dream
## the same dream again. About every third time it falls silent nothing comes at all.

signal struck

## So long after Arman has gone; so long between the parts of one that comes in several; and after a silence for nothing.
const FIRST_AFTER: float = 7.0
const REST: Vector2 = Vector2(11.0, 19.0)
const AFTER_NOTHING: Vector2 = Vector2(5.0, 9.0)
const NOTHING: float = 0.33
const NOTHING_LASTS: float = 2.6
const STEP: float = 0.5
const REMEMBERS: int = 60

## Nothing begins, and what has not struck yet is broken off: a trap, the lesson, the end, a friend who shakes them.
var is_held: bool = false
var current: DreamFright
var trail: PackedVector3Array = PackedVector3Array()

## What struck last in each dream, by theme, as long as the game runs.
static var _last: Dictionary[StringName, StringName] = {}

var _world: DreamWorld
var _ears: DreamEars
var _waiting: Array[DreamFright] = []
var _rest: float = FIRST_AFTER
var _look_in: float = 0.0
var _was_nothing: bool = true
var _prepared: int = 0
var _prepares_in: float = 1.2


static func create(world: DreamWorld, ears: DreamEars, way: DreamWay, characters: Array[int], own: int, screen: ShaderMaterial) -> DreamFrights:
	var frights: DreamFrights = DreamFrights.new()
	frights.name = "Frights"
	frights._world = world
	frights._ears = ears
	for fright: DreamFright in of(world.scenery.theme):
		if _kind(fright) == _last.get(world.scenery.theme, &""):
			fright.free()
			continue
		fright.world = world
		fright.ears = ears
		fright.way = way
		fright.screen = screen
		fright.characters = characters
		fright.own = own
		fright.struck.connect(func() -> void: frights.struck.emit())
		frights._waiting.append(fright)
		frights.add_child(fright)
	frights._waiting.shuffle()
	way.reached.connect(frights._on_reached)
	return frights


static func of(theme: StringName) -> Array[DreamFright]:
	match theme:
		&"bridge":
			return [DreamFrightFire.new(), DreamFrightPillar.new()]
		&"house":
			return [DreamFrightDoor.new(), DreamFrightLamps.new()]
		&"field":
			return [DreamFrightCrow.new(), DreamFrightPost.new()]
	return [DreamFrightFilm.new(), DreamFrightHanging.new()]


static func _kind(fright: DreamFright) -> StringName:
	return (fright.get_script() as Script).get_global_name()


static func forget() -> void:
	_last.clear()


## Nothing small may happen meanwhile.
func is_busy() -> bool:
	return current != null


## These could still come.
func left() -> int:
	return _waiting.size()


## What is there now goes; `for_good`: nothing comes any more.
func stop(for_good: bool = true) -> void:
	if current != null:
		_end()
	if for_good:
		is_held = true


## While the friends walk ahead nobody notices that somebody is made.
func _process(delta: float) -> void:
	if _prepared >= _waiting.size():
		set_process(false)
		return
	_prepares_in -= delta
	if _prepares_in <= 0.0:
		_prepares_in = 0.9
		_waiting[_prepared].prepare()
		_prepared += 1


## All that is not made yet, at once (they were woken before the friends had gone).
func prepare_all() -> void:
	while _prepared < _waiting.size():
		_waiting[_prepared].prepare()
		_prepared += 1


func _physics_process(delta: float) -> void:
	if _world.walker == null:
		return
	_remember()
	if current != null:
		current.clock += delta
		if (is_held and not current.has_struck) or current.advance(delta):
			_end()
		return
	if is_held or _prepared < _waiting.size():
		return
	_rest -= delta
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.1
	for fright: DreamFright in _waiting:
		if (_rest <= 0.0 or fright.is_urgent()) and fright.may_begin():
			_begin(fright)
			return


func _begin(fright: DreamFright) -> void:
	if not fright.is_urgent() and not _was_nothing and randf() < NOTHING:
		_was_nothing = true
		_rest = randf_range(AFTER_NOTHING.x, AFTER_NOTHING.y)
		_ears.silence(NOTHING_LASTS)
		return
	_was_nothing = false
	current = fright
	fright.clock = 0.0
	fright.has_struck = false
	fright.trail = trail
	fright.begin()


func _end() -> void:
	var over: DreamFright = current
	current = null
	over.leave()
	_ears.end_silence()
	_rest = maxf(_rest, randf_range(REST.x, REST.y)) if over.has_struck else maxf(_rest, AFTER_NOTHING.y)
	# What was broken off before its blow may come another time.
	if over.has_struck and over.is_done():
		_last[_world.scenery.theme] = _kind(over)
		_waiting.clear()


func _on_reached(is_right: bool, _from: Vector3) -> void:
	for fright: DreamFright in _waiting:
		fright.on_reached(is_right)


func _remember() -> void:
	var feet: Vector3 = DreamWay.flat(_world.walker.position)
	if not trail.is_empty() and trail[-1].distance_to(feet) < STEP:
		return
	if not trail.is_empty() and trail[-1].distance_to(feet) > 4.0:
		# They were put somewhere else.
		trail.clear()
	trail.append(feet)
	if trail.size() > REMEMBERS:
		trail.remove_at(0)
	if current != null:
		current.trail = trail
