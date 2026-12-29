class_name DreamScares
extends Node3D
## What frightens in a dream once the sleeper knows it is one: a black figure far off that is gone when looked at, a breath
## behind, a friend who stands with his back turned, the lamps, somebody running up. It kills only while the dream may
## (`lethal`); before that the runner dissolves a step away.

signal caught
## A sound or a shake of the picture: one of the names in `NOISES`, or "peek", "behind", "friend", "dark", "runner", "flash",
## "lean", "jump".
signal happened(what: StringName, at: Vector3)

enum Kind { PEEK, BEHIND, FRIEND, RUNNER }

## Out of the corn, from behind a pillar, out of the dark of a room: so fast, and from so near at the side.
const LEAP_SPEED: float = 10.5
const LEAP_FROM: float = 4.2

const NOISES: Array[StringName] = [&"whisper", &"steps", &"bell", &"whistle", &"scream", &"slam", &"breath"]
const FAKE_SPEED: float = 6.5
## The first scare comes a little later.
const BREATHING_SPACE: float = -4.0

var world: DreamWorld
var pressure: float = 0.0
var lethal: bool = false
## How bad the scale of the dream stands (0..1, DreamScale.dread): the worse, the more often something happens.
var dread: float = 0.0
## Nothing new comes: the dream is at its end, one way or the other.
var is_quiet: bool = false
## How wide the eyes of the black ones are open (0..1): blind until nearly all has rotted.
var open_eyes: float = 0.0
var characters: Array[int] = [-1]

var _clock: float = BREATHING_SPACE
var _ghosts: Array[Ghost] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


class Ghost:
	extends RefCounted
	var figure: DreamFigure
	var kind: Kind
	var life: float = 6.0
	var looked_at: float = 0.0
	var speed: float = 0.0
	var kills: bool = false


static func create(in_world: DreamWorld, friends: Array[int]) -> DreamScares:
	var scares: DreamScares = DreamScares.new()
	scares.name = "Scares"
	scares.world = in_world
	scares.characters = friends
	return scares


func ghost_count() -> int:
	return _ghosts.size()


func _physics_process(delta: float) -> void:
	if world.walker == null:
		return
	_clock += delta
	if not is_quiet and _clock >= DreamScale.scare_period(maxf(pressure, dread)):
		_clock = _rng.randf_range(-3.0, 0.0)
		scare(_rng.randf())
	for ghost: Ghost in _ghosts.duplicate():
		_haunt(ghost, delta)


## One scare, picked by a number from 0 to 1.
func scare(dice: float) -> void:
	var here: Vector3 = world.walker.position
	if lethal and dice < 0.55:
		_run(true)
	elif dice < 0.22:
		var at: Vector3 = _spot(10.0, 22.0, 0.5)
		if at.is_finite():
			_ghost(DreamFigure.shadow(), Kind.PEEK, at, 7.0).figure.face(here - at)
			happened.emit(&"peek", at)
	elif dice < 0.36:
		var at: Vector3 = here - world.walker.forward() * 3.2
		_ghost(DreamFigure.shadow(), Kind.BEHIND, at, 6.0).figure.face(here - at)
		happened.emit(&"behind", at)
	elif dice < 0.52:
		world.go_dark(_rng.randf_range(1.2, 2.5))
		happened.emit(&"dark", here)
	elif dice < 0.62:
		var at: Vector3 = _spot(7.0, 12.0, 0.6)
		if at.is_finite():
			_ghost(DreamFigure.friend(characters[_rng.randi() % characters.size()]), Kind.FRIEND, at, 12.0).figure.face(at - here)
			happened.emit(&"friend", at)
	elif dice < 0.74:
		_run(false)
	elif dice < 0.82:
		happened.emit(&"flash", here)
	elif dice < 0.9:
		happened.emit(&"lean", here)
	else:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(4.0, 12.0)
		happened.emit(NOISES[_rng.randi() % NOISES.size()], here + way + Vector3.UP)


func _run(kills: bool) -> void:
	var at: Vector3 = _spot(14.0, 24.0, 1.0)
	if not at.is_finite():
		# Nowhere in view: out of the dark behind the back.
		at = world.walker.position - world.walker.forward() * 15.0
	var ghost: Ghost = _ghost(DreamFigure.shadow(), Kind.RUNNER, at, 14.0)
	ghost.kills = kills
	ghost.speed = lerpf(4.0, 8.5, pressure) if kills else FAKE_SPEED
	happened.emit(&"runner", at)


## At a false mark something leaps out: from `at`, or (INF) from the side. It dissolves a step away.
func leap(at: Vector3) -> void:
	if not at.is_finite():
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		at = world.walker.position + world.walker.forward().rotated(Vector3.UP, side * _rng.randf_range(0.75, 1.0)) * LEAP_FROM
	var ghost: Ghost = _ghost(DreamFigure.shadow(), Kind.RUNNER, at, 3.0)
	ghost.speed = LEAP_SPEED
	happened.emit(&"leap", at + Vector3.UP)
	# No second one on its heels.
	_clock = minf(_clock, 0.0)


## A place on solid ground before the sleeper with nothing in between, or INF.
func _spot(near: float, far: float, spread: float) -> Vector3:
	var here: Vector3 = world.walker.position
	for attempt: int in 10:
		var way: Vector3 = world.walker.forward().rotated(Vector3.UP, _rng.randf_range(-spread, spread))
		var at: Vector3 = (here + way * _rng.randf_range(near, far)) * Vector3(1.0, 0.0, 1.0)
		if world.is_clear(here + Vector3.UP * DreamWalker.EYE, at + Vector3.UP * 1.2) and world.has_ground(at):
			return at
	return Vector3.INF


func _ghost(figure: DreamFigure, kind: Kind, at: Vector3, life: float) -> Ghost:
	var ghost: Ghost = Ghost.new()
	ghost.figure = figure
	ghost.kind = kind
	ghost.life = life
	figure.position = at * Vector3(1.0, 0.0, 1.0)
	add_child(figure)
	figure.pace(0.0)
	_ghosts.append(ghost)
	return ghost


func _haunt(ghost: Ghost, delta: float) -> void:
	ghost.figure.open_eyes(open_eyes)
	ghost.life -= delta
	var to: Vector3 = (world.walker.position - ghost.figure.position) * Vector3(1.0, 0.0, 1.0)
	var gap: float = to.length()
	# 1 when the sleeper looks straight at it, -1 with their back to it.
	var facing: float = world.walker.forward().dot(-to.normalized()) if gap > 0.01 else 1.0
	var gone: bool = ghost.life <= 0.0
	match ghost.kind:
		Kind.PEEK:
			if facing > 0.93:
				ghost.looked_at += delta
			gone = gone or ghost.looked_at > 0.5 or gap < 7.0
		Kind.BEHIND:
			gone = gone or facing > 0.2
		Kind.FRIEND:
			gone = gone or gap < 3.5
		Kind.RUNNER:
			ghost.figure.position += to.normalized() * minf(ghost.speed * delta, gap)
			ghost.figure.face(to)
			ghost.figure.pace(ghost.speed)
			var kills: bool = ghost.kills and lethal
			if gap < (0.8 if kills else 1.6):
				gone = true
				if kills:
					caught.emit()
				else:
					happened.emit(&"jump", ghost.figure.position)
	if gone:
		_ghosts.erase(ghost)
		ghost.figure.queue_free()
