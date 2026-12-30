class_name DreamScares
extends Node3D
## The small frights of a dream once the sleeper knows it is one: a black figure with a light behind it that is gone when looked
## at, one behind their back that they catch a glimpse of, a friend with his back turned who has no face, the lamps, black ones
## in the flash of the sky, somebody running up. It kills only while the dream may (`lethal`); before that the runner is gone
## after half a second with his face before theirs.

signal caught
## A sound or a shake of the picture: one of the names in `NOISES`, or "peek", "behind", "friend", "dark", "runner", "flash",
## "lean", "jump".
signal happened(what: StringName, at: Vector3)

enum Kind { PEEK, BEHIND, FRIEND, RUNNER, GLIMPSE }

## Out of the corn, from behind a pillar, out of the dark of a room: so fast, and from so near at the side.
const LEAP_SPEED: float = 10.5
const LEAP_FROM: float = 4.2

const NOISES: Array[StringName] = [&"whisper", &"steps", &"bell", &"whistle", &"scream", &"slam", &"breath"]
const FAKE_SPEED: float = 6.5
## The last step of a runner: from so near, and his face stays before theirs for so long.
const LUNGES_AT: float = 1.7
const FACE_HOLDS: float = 0.45
## Turned round to, the one behind is seen for so long; so long the friend shows what he has for a face.
const CAUGHT_SIGHT: float = 0.24
const FACELESS: float = 0.5
## Who stands there when the lamps come back or the sky flashes: gone after so long.
const AFTER_DARK: float = 0.5
const IN_FLASH: float = 0.32
## The first scare comes a little later.
const BREATHING_SPACE: float = -4.0

var world: DreamWorld
var pressure: float = 0.0
var lethal: bool = false
## How bad the scale of the dream stands (0..1, DreamScale.dread): the worse, the more often something happens.
var dread: float = 0.0
## Nothing new comes: the dream is at its end, one way or the other.
var is_quiet: bool = false
## Nor while something else is going on: Arman shows the way, or a great fright has its turn (DreamFrights).
var is_waiting: bool = false
## How wide the eyes of the black ones are open (0..1): blind until nearly all has rotted.
var open_eyes: float = 0.0
var characters: Array[int] = [-1]

var _clock: float = BREATHING_SPACE
var _leaps: int = 0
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
	var lamp: OmniLight3D
	var lunge: DreamLunge


static func create(in_world: DreamWorld, friends: Array[int]) -> DreamScares:
	var scares: DreamScares = DreamScares.new()
	scares.name = "Scares"
	scares.world = in_world
	scares.characters = friends
	return scares


## From now on it is quiet again for as long as it lasts.
func rest() -> void:
	_clock = minf(_clock, 0.0)


func ghost_count() -> int:
	return _ghosts.size()


func _physics_process(delta: float) -> void:
	if world.walker == null:
		return
	if not is_waiting:
		_clock += delta
	if not is_quiet and not is_waiting and _clock >= DreamScale.scare_period(maxf(pressure, dread)):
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
		var at: Vector3 = _spot(7.5, 13.0, 0.5)
		if at.is_finite():
			var ghost: Ghost = _ghost(DreamFigure.shadow(), Kind.PEEK, at, 7.0)
			ghost.figure.face(here - at)
			_light_from_behind(ghost, (at - here).normalized())
			happened.emit(&"peek", at)
	elif dice < 0.36:
		var at: Vector3 = here - world.walker.forward() * 3.2
		_ghost(DreamFigure.shadow(), Kind.BEHIND, at, 6.0).figure.face(here - at)
		happened.emit(&"behind", at)
	elif dice < 0.52:
		# Out once, and once on again: then somebody stands there.
		var seconds: float = _rng.randf_range(1.2, 2.2)
		world.go_dark(seconds)
		var at: Vector3 = _spot(2.6, 4.0, 0.3)
		if at.is_finite():
			var ghost: Ghost = _ghost(DreamFigure.shadow(), Kind.GLIMPSE, at, seconds + AFTER_DARK)
			ghost.figure.face(here - at)
			ghost.figure.visible = false
		happened.emit(&"dark", here)
	elif dice < 0.62:
		var at: Vector3 = _spot(7.0, 12.0, 0.6)
		if at.is_finite():
			_ghost(DreamFigure.hollow(characters[_rng.randi() % characters.size()]), Kind.FRIEND, at, 12.0).figure.face(at - here)
			happened.emit(&"friend", at)
	elif dice < 0.74:
		_run(false)
	elif dice < 0.82:
		for count: int in 3:
			var at: Vector3 = _spot(6.0, 13.0, 0.6)
			if at.is_finite():
				_ghost(DreamFigure.shadow(), Kind.GLIMPSE, at, IN_FLASH).figure.face(here - at)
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


## A weak light on the other side of it: or it would be black before black.
func _light_from_behind(ghost: Ghost, away: Vector3) -> void:
	ghost.lamp = world.scenery.lamp(self, ghost.figure.position + away * 1.3 + Vector3.UP * 1.1, Color(0.62, 0.7, 0.8), 1.1, 4.5)


## At a false mark something leaps out: from `at`, or (INF) from the side. The first time it is one of those they
## know, the second time a black one, and so on.
func leap(at: Vector3) -> void:
	if not at.is_finite():
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		at = world.walker.position + world.walker.forward().rotated(Vector3.UP, side * _rng.randf_range(0.75, 1.0)) * LEAP_FROM
	_leaps += 1
	var who: DreamFigure = DreamFigure.shadow() if _leaps % 2 == 0 else DreamFigure.hollow(characters[_rng.randi() % characters.size()])
	var ghost: Ghost = _ghost(who, Kind.RUNNER, at, 3.0)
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
	if ghost.lunge != null:
		if not ghost.lunge.is_there():
			_dismiss(ghost)
		return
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
			gone = gone or ghost.looked_at > 0.5 or gap < 5.0
		Kind.BEHIND:
			if facing > 0.45:
				ghost.looked_at += delta
				ghost.figure.face(to)
				ghost.figure.open_eyes(1.0)
			gone = gone or ghost.looked_at > CAUGHT_SIGHT
		Kind.FRIEND:
			gone = _turn_round(ghost, to, gap, delta) or gone
		Kind.GLIMPSE:
			# Nobody was there before the dark.
			ghost.figure.visible = ghost.life < AFTER_DARK + 0.2
		Kind.RUNNER:
			gone = _run_up(ghost, to, gap, delta) or gone
	if gone:
		_dismiss(ghost)


func _dismiss(ghost: Ghost) -> void:
	_ghosts.erase(ghost)
	ghost.figure.queue_free()
	if ghost.lamp != null:
		ghost.lamp.queue_free()
	if ghost.lunge != null:
		ghost.lunge.queue_free()


## Come near him, and he turns round: there is no face. True when he is gone.
func _turn_round(ghost: Ghost, to: Vector3, gap: float, delta: float) -> bool:
	if gap > 3.5 and ghost.looked_at <= 0.0:
		return false
	if ghost.looked_at <= 0.0:
		happened.emit(&"faceless", ghost.figure.position + Vector3.UP * 1.6)
	ghost.looked_at += delta
	ghost.figure.face(to, delta * 16.0)
	ghost.figure.gape(clampf(ghost.looked_at * 4.0, 0.0, 1.0), 0.5)
	return ghost.looked_at > FACELESS


## One tick of a runner. True when there is an end to him.
func _run_up(ghost: Ghost, to: Vector3, gap: float, delta: float) -> bool:
	ghost.figure.position += to.normalized() * minf(ghost.speed * delta, gap)
	ghost.figure.face(to)
	ghost.figure.pace(ghost.speed)
	if ghost.kills and lethal:
		if gap < 0.8:
			caught.emit()
			return true
		return false
	if gap > LUNGES_AT:
		return false
	happened.emit(&"jump", ghost.figure.position)
	if not DreamLunge.has_room(world):
		return true
	ghost.lunge = DreamLunge.create(world, ghost.figure, DreamLunge.BLACK)
	add_child(ghost.lunge)
	ghost.lunge.strike(DreamLunge.face_of(ghost.figure) - global_position, FACE_HOLDS, 0.35)
	return false
