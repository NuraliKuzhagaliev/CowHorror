class_name ScareRhythm
extends RefCounted
## When a scare may come (docs/SCARES.md, rules 1, 2, 7 and 10): nothing but time and what has been. The host has one for the
## whole evening; it goes on over the change of a level.

enum Kind {
	## A hit one jumps at, and that changes something.
	BIG,
	## Something small that is wrong.
	SMALL,
	## The signs of a scare, and none comes.
	FALSE,
}
enum Way { NONE, AHEAD, BEHIND, LEFT, RIGHT, ABOVE, BELOW }

## After one of a kind the next of any kind comes no sooner than this (seconds, drawn between the two).
const CALM: Dictionary[Kind, Vector2] = {
	Kind.BIG: Vector2(180.0, 360.0), Kind.SMALL: Vector2(50.0, 130.0), Kind.FALSE: Vector2(40.0, 100.0),
}
## So many of a kind in an hour at the most.
const AN_HOUR: Dictionary[Kind, int] = {Kind.BIG: 6, Kind.SMALL: 12, Kind.FALSE: 5}
const HOUR: float = 3600.0
## No nearer than this to something of the story (seconds).
const STORY_GAP: float = 25.0
## Every third hush ends in nothing.
const EMPTY_EVERY: int = 3

var now: float = 0.0
var _calm_until: float = 0.0
var _story_until: float = 0.0
## What has been: [when, kind].
var _past: Array[Array] = []
var _last_side: Way = Way.NONE
var _hushes: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_number: int = 0) -> void:
	if seed_number != 0:
		_rng.seed = seed_number
	else:
		_rng.randomize()


func advance(delta: float) -> void:
	now += delta


## One has come (also one of the story's own).
func note(kind: Kind, side: Way = Way.NONE) -> void:
	_past.append([now, kind])
	while not _past.is_empty() and now - float(_past[0][0]) > HOUR:
		_past.pop_front()
	_calm_until = maxf(_calm_until, now + _rng.randf_range(CALM[kind].x, CALM[kind].y))
	if side != Way.NONE:
		_last_side = side


## Something of the story happens now.
func story_beat() -> void:
	_story_until = maxf(_story_until, now + STORY_GAP)


func is_calm() -> bool:
	return now < _calm_until or now < _story_until


func count(kind: Kind) -> int:
	return _past.filter(func(one: Array) -> bool: return one[1] == kind and now - float(one[0]) <= HOUR).size()


func may(kind: Kind) -> bool:
	return not is_calm() and count(kind) < AN_HOUR[kind]


## Never twice running from the same side.
func may_from(side: Way) -> bool:
	return side == Way.NONE or side != _last_side


## A hush is about to begin: true when this one has to stay empty.
func next_hush_is_empty() -> bool:
	_hushes += 1
	return _hushes % EMPTY_EVERY == 0


func calm_left() -> float:
	return maxf(maxf(_calm_until, _story_until) - now, 0.0)


## The evening is over (the main menu, a new game).
func start_anew() -> void:
	now = 0.0
	_calm_until = 0.0
	_story_until = 0.0
	_past.clear()
	_last_side = Way.NONE
	_hushes = 0
