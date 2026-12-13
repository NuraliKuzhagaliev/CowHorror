class_name FlickerPattern
extends RefCounted
## The schedule of one flickering lamp: a loop of a few seconds made of steady spells and short
## bursts of stutter (dim, bright, sometimes a full drop-out). It is a pure function of the seed
## and of the time, so it is cheap, repeatable and testable; nothing is stored per frame.
##
## The reduced form is for players who asked for less motion (the Clean preset): no drop-outs,
## no step faster than about 1.5 per second, and never darker than 60 % of full.

## Below this a lamp counts as out.
const OUT_LEVEL: float = 0.05
const CYCLE_SECONDS: float = 18.0

var cycle_length: float = 0.0
var _ends: PackedFloat32Array = PackedFloat32Array()
var _levels: PackedFloat32Array = PackedFloat32Array()


func _init(seed_value: int, reduced: bool = false) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var clock: float = 0.0
	while clock < CYCLE_SECONDS:
		clock = _add(clock, rng.randf_range(4.0, 8.0) if reduced else rng.randf_range(2.0, 5.0), 1.0)
		clock = _burst(rng, clock, reduced)
	# The loop ends on a steady spell, so the wrap-around is not a jump.
	clock = _add(clock, 1.5, 1.0)
	cycle_length = clock


## How lit the lamp is at this time, 0 to 1.
func level_at(time: float) -> float:
	var wrapped: float = fposmod(time, cycle_length)
	for index: int in _ends.size():
		if wrapped < _ends[index]:
			return _levels[index]
	return 1.0


func is_out(time: float) -> bool:
	return level_at(time) < OUT_LEVEL


## How many segments the loop has (for tests).
func segment_count() -> int:
	return _ends.size()


## The shortest segment of the loop, in seconds (for tests).
func shortest_segment() -> float:
	var shortest: float = INF
	var start: float = 0.0
	for end: float in _ends:
		shortest = minf(shortest, end - start)
		start = end
	return shortest


func _burst(rng: RandomNumberGenerator, from: float, reduced: bool) -> float:
	var clock: float = from
	var steps: int = rng.randi_range(2, 3) if reduced else rng.randi_range(4, 8)
	var drop_at: int = -1 if reduced or rng.randf() > 0.6 else rng.randi_range(1, steps - 1)
	for step: int in steps:
		if step == drop_at:
			clock = _add(clock, rng.randf_range(0.15, 0.45), 0.0)
		elif reduced:
			clock = _add(clock, rng.randf_range(0.45, 0.9), rng.randf_range(0.6, 0.85) if step % 2 == 0 else 1.0)
		elif step % 2 == 0:
			clock = _add(clock, rng.randf_range(0.03, 0.11), rng.randf_range(0.08, 0.4))
		else:
			clock = _add(clock, rng.randf_range(0.04, 0.16), rng.randf_range(0.7, 1.0))
	return clock


func _add(from: float, length: float, level: float) -> float:
	var end: float = from + length
	_ends.append(end)
	_levels.append(level)
	return end
