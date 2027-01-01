class_name ScareRhythm
extends RefCounted
## When a scare may come (docs/SCARES.md, sections 3 and 4): nothing but time and what has been. The host has one for the whole
## evening; it goes on over the change of a level. Every number is in `NUMBERS` and `AN_EVENING`.

enum Kind {
	## A hit that changes something.
	BIG,
	MEDIUM,
	## The signs of a scare, and none comes; or a fright with a harmless reason.
	FALSE,
	## Something silent that is wrong: no loud sound, no face.
	ODD,
}
## Where it comes from.
enum Way { NONE, AHEAD, BEHIND, LEFT, RIGHT, ABOVE, BELOW }

## So many of each kind in one evening. The scenes the story has anyway are counted and never refused; only the deck is.
const AN_EVENING: Dictionary[Kind, int] = {Kind.BIG: 5, Kind.MEDIUM: 7, Kind.FALSE: 4, Kind.ODD: 6}
## Seconds.
const NUMBERS: Dictionary[StringName, float] = {
	&"between_big": 480.0,
	# After any hit nothing at all, drawn between the two; then no medium one before `hit_to_medium`.
	&"quiet_least": 60.0,
	&"quiet_most": 120.0,
	&"hit_to_medium": 150.0,
	# After a false alarm or something odd.
	&"small_gap": 60.0,
	# No nearer than this to something of the story.
	&"story_gap": 25.0,
	# After so long without anything a sign may come though the evening has had its number of them.
	&"longest_calm": 600.0,
}
## This share of the hushes ends in nothing.
const EMPTY_SHARE: float = 0.34

var now: float = 0.0
var _calm_until: float = 0.0
var _story_until: float = 0.0
var _last_at: float = 0.0
var _last_big: float = -INF
var _last_hit: float = -INF
var _counts: Dictionary[Kind, int] = {}
var _last_way: Way = Way.NONE
var _last_sort: StringName = &""
var _hushes: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_number: int = 0) -> void:
	if seed_number != 0:
		_rng.seed = seed_number
	else:
		_rng.randomize()


static func is_hit(kind: Kind) -> bool:
	return kind == Kind.BIG or kind == Kind.MEDIUM


func advance(delta: float) -> void:
	now += delta


## One has come, of the deck or of the story. `sort` is what one would say it was ("a face", "a hand"); `uses_up`: it is one of
## the evening's number.
func note(kind: Kind, way: Way = Way.NONE, sort: StringName = &"", uses_up: bool = true) -> void:
	_counts[kind] = count(kind) + int(uses_up)
	_last_at = now
	if is_hit(kind):
		_last_hit = now
		_last_big = now if kind == Kind.BIG else _last_big
		_calm_until = maxf(_calm_until, now + _rng.randf_range(NUMBERS[&"quiet_least"], NUMBERS[&"quiet_most"]))
	else:
		_calm_until = maxf(_calm_until, now + NUMBERS[&"small_gap"])
	if way != Way.NONE:
		_last_way = way
	if sort != &"":
		_last_sort = sort


## Something of the story happens now.
func story_beat() -> void:
	_story_until = maxf(_story_until, now + NUMBERS[&"story_gap"])


func is_calm() -> bool:
	return now < _calm_until or now < _story_until


func count(kind: Kind) -> int:
	return _counts.get(kind, 0)


## Whether the deck may play one of this kind now.
func may(kind: Kind) -> bool:
	if is_calm() or kind == Kind.BIG and now - _last_big < NUMBERS[&"between_big"] \
			or kind == Kind.MEDIUM and now - _last_hit < NUMBERS[&"hit_to_medium"]:
		return false
	return count(kind) < AN_EVENING[kind] or not is_hit(kind) and now - _last_at >= NUMBERS[&"longest_calm"]


## Never twice running from the same side, nor the same sort of thing.
func is_new(way: Way, sort: StringName) -> bool:
	return (way == Way.NONE or way != _last_way) and (sort == &"" or sort != _last_sort)


## A hush is about to begin: true when this one has to stay empty.
func next_hush_is_empty() -> bool:
	_hushes += EMPTY_SHARE
	if _hushes < 1.0:
		return false
	_hushes -= 1.0
	return true


## Seconds since the last hit of any kind, the story's and a hunt too.
func since_hit() -> float:
	return now - _last_hit


func calm_left() -> float:
	return maxf(maxf(_calm_until, _story_until) - now, 0.0)


## A new evening (the main menu, a new game).
func start_anew() -> void:
	now = 0.0
	_calm_until = 0.0
	_story_until = 0.0
	_last_at = 0.0
	_last_big = -INF
	_last_hit = -INF
	_counts.clear()
	_last_way = Way.NONE
	_last_sort = &""
	_hushes = 0.0
