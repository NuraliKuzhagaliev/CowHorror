@abstract
class_name DreamWay
extends Node3D
## The way out of a dream (the artist's sheet of 2026-12-29). At every fork stand two or three marks, one of them right, and
## chance says which. Who reaches the right one is a step nearer (DreamScale.reach); at a false one something leaps out from the
## side. Whoever makes mistakes finds more forks: they go on until the scale is full.
## On the sleeper's machine only, like the dream.

## A mark was reached. `from`: where the scare of a false one comes from (Vector3.INF: from the side).
signal reached(is_right: bool, from: Vector3)

## Further from the nearest mark than this for a while: the fork is made anew round the sleeper.
const TOO_FAR: float = 25.0
const LOST_SECONDS: float = 3.0
## The first fork, so long after they know that it is a dream; the next one after a right mark, and after a false one.
const FIRST_AFTER: float = 3.0
const NEXT_AFTER: float = 0.4
const AFTER_FALSE: float = 4.0

var world: DreamWorld
var is_over: bool = false
## Marks reached so far.
var right_marks: int = 0
var false_marks: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(in_world: DreamWorld) -> DreamWay:
	var way: DreamWay
	match in_world.scenery.theme:
		&"house":
			way = DreamWayHouse.new()
		&"field":
			way = DreamWayField.new()
		_:
			way = DreamWayOpen.new()
	way.name = "Way"
	way.world = in_world
	# Not from the seed of the world: nobody can learn the way.
	way._rng.randomize()
	return way


## The sleeper knows that it is a dream: the first fork is looked for.
@abstract func begin() -> void


@abstract func _tick(delta: float) -> void


## What one right mark lifts the scale by.
func gain() -> float:
	return DreamScale.MARK


## Where the right one stands now, or INF (for tests and pictures).
@abstract func right_place() -> Vector3


## The first fork is there and nobody has chosen yet: Arman shows it (DreamLesson).
func is_first_fork() -> bool:
	return right_marks + false_marks == 0 and right_place().is_finite()


## Where the right one points, level and of length 1.
@abstract func right_way() -> Vector3


## By which places somebody goes to the right mark who keeps to the paths (none: straight on).
func path_there() -> PackedVector3Array:
	return PackedVector3Array()


## So long nothing of it moves on: a trap has them (DreamTrap).
var is_waiting: bool = false
## Arman stands at the right mark and shows it (DreamLesson): the fork stays where it is.
var is_shown: bool = false


## A trap takes the sleeper: the marks go out.
func pause() -> void:
	is_waiting = true


## They are out of it, somewhere else: another fork is looked for.
func resume() -> void:
	is_waiting = false


func _physics_process(delta: float) -> void:
	if is_over or is_waiting or world.walker == null or world.walker.frozen:
		return
	_tick(delta)


func _tell(is_right: bool, from: Vector3 = Vector3.INF) -> void:
	if is_right:
		right_marks += 1
	else:
		false_marks += 1
	reached.emit(is_right, from)


static func flat(to: Vector3) -> Vector3:
	return Vector3(to.x, 0.0, to.z)
