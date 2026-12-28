class_name JobMotion
extends Node
## What somebody works at moves while they work: a hold (`Interactable`) drives the thing itself, smoothly on every peer,
## and each beat of the work is heard when it is seen. Who hunts by ear hears exactly those beats, nothing else: whatever
## gives a player away, the player hears.
##   JobMotion.add_to(point.interactable(), func(share: float) -> void: bolt.position.x = 0.1 * share, [JobMotion.beat(0.5, "bolt_scrape")])

## A sound at a share of the work.
class Beat:
	extends RefCounted
	var at: float
	var sound: String
	var volume_db: float
	var pitch: float

## The host tells the share in steps; the picture goes there no slower than the work itself, and faster when it is behind.
const PACE: float = 1.25
const CATCH_UP: float = 7.0
const LEAST_REACH: float = 14.0

## 0 nothing done, 1 done: as it is shown now.
var share: float = 0.0
var beats: Array[Beat] = []

var _target: Interactable
var _pose: Callable


static func beat(at: float, sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> Beat:
	var made: Beat = Beat.new()
	made.at = at
	made.sound = sound
	made.volume_db = volume_db
	made.pitch = pitch
	return made


## So many beats of one sound, evenly over the work from `from` to `to`.
static func rhythm(sound: String, count: int, from: float = 0.05, to: float = 0.95, volume_db: float = 0.0) -> Array[Beat]:
	var made: Array[Beat] = []
	for index: int in count:
		made.append(beat(lerpf(from, to, float(index) / maxf(count - 1.0, 1.0)), sound, volume_db))
	return made


## `pose` is called with the share whenever it changes (may be invalid: then the work is only heard).
static func add_to(target: Interactable, pose: Callable, with_beats: Array[Beat] = []) -> JobMotion:
	var motion: JobMotion = JobMotion.new()
	motion.name = "JobMotion"
	motion._target = target
	motion._pose = pose
	motion.beats = with_beats
	target.get_parent().add_child(motion)
	target.finished.connect(motion._on_finished)
	return motion


## Other work on the same place from now on.
func change(pose: Callable, with_beats: Array[Beat]) -> void:
	_pose = pose
	beats = with_beats
	share = 0.0


## Nothing of it is done: the thing stands where it stood.
func rest() -> void:
	share = 0.0
	if _pose.is_valid():
		_pose.call(0.0)


func _process(delta: float) -> void:
	var goal: float = _target.progress
	if is_equal_approx(share, goal):
		return
	_go_to(move_toward(share, goal, delta * maxf(PACE / maxf(_target.hold_seconds, 0.05), absf(goal - share) * CATCH_UP)))


func _go_to(next: float) -> void:
	for one: Beat in beats:
		if share < one.at and next >= one.at:
			_hear(one)
	share = next
	if _pose.is_valid():
		_pose.call(share)


## The end of it is shown whole; what is done stays as whoever owns the thing shows it now.
func _on_finished() -> void:
	_go_to(1.0)
	share = 0.0


func _hear(one: Beat) -> void:
	var body: Node3D = _target.get_parent() as Node3D
	WorldSfx.play_at(self, one.sound, body.global_position, one.volume_db, one.pitch, maxf(_target.loudness * 2.0, LEAST_REACH))
	if multiplayer.is_server() and _target.loudness > 0.0:
		NoiseSystem.report(body.global_position, _target.loudness, NoiseSystem.Kind.ITEM)
