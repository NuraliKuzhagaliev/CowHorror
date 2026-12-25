class_name FieldHunt
extends RefCounted
## How the cow runs through the field: silence with her low in the corn, then a wave, then she dives into the corn again. It
## only thinks: told where she and the riders are (metres along the track and to its right, `FieldRoute`), it says where she
## runs now and how fast. `FieldRide` moves her body; the tests play whole rides without one.
##
## Fair to who rides on: whatever is drawn, one who keeps to the track at the speed of a bike is never touched. She crosses
## the track where they are not yet, passes beside them, or falls behind them; who stops, turns or dawdles is hers.

## STALK: low in the corn beside them. TELL: she rises and roars. STRIKE: she comes. DIVE: back into the corn. FOLLOW: the
## waves are over, she gets behind the last of them.
enum State { STALK, TELL, STRIKE, DIVE, FOLLOW }


## A rider as the hunt sees one.
class Rider:
	extends RefCounted
	var peer: int = 0
	## Metres along the track and to its right.
	var place: Vector2
	## Metres a second along the track (negative: back).
	var pace: float = 0.0

	func _init(of_peer: int, at: Vector2, speed: float) -> void:
		peer = of_peer
		place = at
		pace = speed


## As fast as a bike gets anywhere in the field: nobody is ever nearer than she reckons.
const TOP: float = 7.2
## The bike of a rider who does what they can.
const FULL: float = 6.5
const REACH: float = 1.9
const SOLO_REACH: float = 1.6
## She takes nobody before the roar has been out for so long.
const FAIR_WARNING: float = 1.0
## Between the waves she keeps so far from the track: in the corn, and where the field is low, out in the dark.
const STALK_SIDE: float = 17.0
const STALK_SIDE_OPEN: float = 28.0
## From this share of it on she is out of sight.
const HIDDEN: float = 0.75
## She runs no faster than this to get where she wants.
const FASTEST: float = 17.0
## She changes sides so far ahead of the first: a shadow over the track.
const CROSSES_AHEAD: float = 34.0
const CHANGES_SIDES: float = 3.5
## No wave begins from farther behind the last of them than this.
const CATCHES_UP: float = 35.0
## CHARGE: she comes onto the track so far ahead; nearer than that it is no charge.
const CHARGE_FROM: float = 56.0
const CHARGE_LEAST: float = 40.0
## So near she chooses the side she passes them on, or the one who is too slow to be passed.
const CHOOSES_AT: float = 27.0
const DAWDLES: float = 3.4
const PASSES_BY: float = 3.4
## RUN: beside the last of them, then a little out before she throws herself across.
const BESIDE: float = 6.4
const WINDS_UP: float = 8.2
const LUNGE_SPEED: float = 14.5
const LUNGE_BEHIND: float = 0.6
## After a wave she is out of it so far on the other side.
const THROUGH: float = 12.0
const WAVE_LIMIT: float = 9.0
const DIVE_LIMIT: float = 2.5
## A rider slower than this for so long (alone: longer) is a straggler. She sets out for one from so far behind.
const SLOW: float = 4.2
const SLOW_FOR: float = 3.0
const SOLO_SLOW_FOR: float = 4.5
const STRAGGLER_FROM: float = 18.0
const STRAGGLER_SPEED: float = 7.4
const SOLO_STRAGGLER_SPEED: float = 6.9
const STOPPED: float = 1.2
const STANDING_SPEED: float = 10.0
const STRAGGLER_WARNING: float = 1.6
const STRAGGLER_LIMIT: float = 13.0
const RIDES_ON: float = 5.6
const RIDES_ON_FOR: float = 2.0
const FOLLOW_BEHIND: float = 16.0

## Where she runs now (metres along, to the right) and how fast; read after `step`.
var goal: Vector2 = Vector2.ZERO
var speed: float = 0.0
## Up on her long legs, to be seen; else low in the corn.
var is_up: bool = false
## Set by the step in which she roars, and the place where the corn is heard breaking (INF: nowhere).
var roars: bool = false
var noise: Vector2 = Vector2.INF
var state: State = State.STALK
var wave: FieldWave
var draw: FieldWaveDraw
## No drawn wave begins any more (the level is about to change, or the fence is near); one who stops is still hers.
var holds_back: bool = false
## Where they are now the field is low: she keeps farther out.
var is_open: bool = false
## The kinds that came so far.
var past: Array[FieldWave.Kind] = []
var pauses: Array[float] = []

var _clock: float = 0.0
var _roared: float = -1.0
var _silent: float = 0.0
var _solo: bool = false
var _passes_right: bool = false
var _mark: float = 0.0
var _chosen: bool = false
var _wound_up: float = -1.0
var _lunges: bool = false
var _slow_for: Dictionary[int, float] = {}
var _straggler: int = 0
var _fast_for: float = 0.0


func _init(with: FieldWaveDraw) -> void:
	draw = with
	wave = draw.next()


## Host: one step. `cow` is where she is.
func step(delta: float, cow: Vector2, riders: Array[Rider]) -> void:
	roars = false
	noise = Vector2.INF
	if riders.is_empty():
		speed = 0.0
		return
	_solo = riders.size() == 1
	draw.is_solo = _solo
	_clock += delta
	if _roared >= 0.0:
		_roared += delta
	_mind_the_slow(delta, riders)
	match state:
		State.STALK:
			_stalk(delta, cow, riders)
		State.TELL:
			_tell(cow, riders)
		State.STRIKE:
			_strike(delta, cow, riders)
		State.DIVE:
			_dive(cow, riders)
		State.FOLLOW:
			_run_to(cow, Vector2(_last(riders).place.x - FOLLOW_BEHIND, 0.0), FASTEST)


## Whom she has now: nobody before the roar has been out long enough, nobody while she is low in the corn.
func taken(cow: Vector2, riders: Array[Rider]) -> int:
	var fair: float = STRAGGLER_WARNING if wave.kind == FieldWave.Kind.STRAGGLER else FAIR_WARNING
	if state != State.STRIKE or _roared < fair:
		return 0
	for rider: Rider in riders:
		if rider.place.distance_to(cow) < (SOLO_REACH if _solo else REACH):
			return rider.peer
	return 0


## Between two waves: nothing is lost by changing the level now.
func is_quiet() -> bool:
	return state == State.STALK


func follow() -> void:
	_enter(State.FOLLOW)
	is_up = true
	_roar()


func is_behind(cow: Vector2, riders: Array[Rider]) -> bool:
	return state == State.FOLLOW and (riders.is_empty() or absf(cow.y) < 5.0 and cow.x < _last(riders).place.x - FOLLOW_BEHIND * 0.7)


## She has had one of them, or was somewhere else: from the corn again.
func begin_again() -> void:
	is_up = false
	_silent = 0.0
	_slow_for.clear()
	wave = draw.next()
	_enter(State.STALK)


# ---- the silence ----------------------------------------------------------------------------------------

func _stalk(delta: float, cow: Vector2, riders: Array[Rider]) -> void:
	is_up = false
	_silent += delta
	if _silent > wave.pause - CHANGES_SIDES and absf(cow.y) >= 8.0:
		# Too late to get round them: from where she is.
		wave.side = signf(cow.y)
	var start: Vector2 = _start_of(wave, riders)
	_creep_to(cow, start, riders)
	if _straggler != 0:
		_go_for_the_straggler(riders)
	elif holds_back:
		return
	elif _silent >= wave.pause and cow.x > _last(riders).place.x - CATCHES_UP:
		if absf(cow.y) < 8.0:
			# In the middle of changing sides: out of the corn first.
			return
		wave.side = signf(cow.y)
		pauses.append(_silent)
		_begin(riders)


## Where she wants to be when a wave begins.
func _start_of(of_wave: FieldWave, riders: Array[Rider]) -> Vector2:
	var first: float = _first(riders).place.x
	match of_wave.kind:
		FieldWave.Kind.CHARGE:
			return Vector2(first + CHARGE_FROM, of_wave.side * _stalk_side() * 0.85)
		FieldWave.Kind.RUN, FieldWave.Kind.STRAGGLER:
			return Vector2(_last(riders).place.x - 8.0, of_wave.side * _stalk_side())
	# Before the roar she keeps ahead by all of the warning; after it she lets them come nearer.
	var warning: float = maxf(of_wave.warning - _clock, 0.0) if state == State.TELL else of_wave.warning
	var time: float = warning + of_wave.distance / of_wave.speed
	return Vector2(first + TOP * time + of_wave.room - of_wave.distance * tan(of_wave.angle), of_wave.side * of_wave.distance)


## Low through the corn, weaving. To the other side she goes round the first of them, well ahead.
func _creep_to(cow: Vector2, to: Vector2, riders: Array[Rider]) -> void:
	var at: Vector2 = to
	if signf(cow.y) != signf(to.y) and absf(cow.y) > 1.0:
		var ahead: float = _first(riders).place.x + CROSSES_AHEAD
		at = Vector2(ahead + 6.0, to.y) if cow.x > ahead - 4.0 else Vector2(ahead + 4.0, signf(cow.y) * _stalk_side())
	at.y += wave.swing(_clock) * 0.8
	_run_to(cow, at, FASTEST)


## Quick when she is far from it; when she is there, as quick as the place itself moves along (`pace`).
func _run_to(cow: Vector2, to: Vector2, most: float, pace: float = FULL) -> void:
	var apart: float = cow.distance_to(to)
	# A little beyond, so that she runs on instead of turning on the spot.
	goal = to + Vector2(5.0, 0.0)
	speed = clampf(pace + (to.x - cow.x) * 0.9 + maxf(absf(to.y - cow.y) - 2.0, 0.0), 0.5, most) if apart < 14.0 else most


# ---- a wave ---------------------------------------------------------------------------------------------

## A roar out of the corn; for a feint the corn breaks on the other side, and she says nothing yet.
func _begin(riders: Array[Rider]) -> void:
	past.append(wave.kind)
	_chosen = false
	_lunges = false
	_wound_up = -1.0
	_roared = -1.0
	if wave.kind == FieldWave.Kind.FEINT:
		noise = Vector2(_first(riders).place.x + 9.0, -wave.side * 7.0)
	else:
		_roar()
	_enter(State.TELL)


func _roar() -> void:
	roars = true
	if _roared < 0.0:
		_roared = 0.0


## She rises on her legs, still in the corn, and gets to where she sets out from; for a feint she stays low.
func _tell(cow: Vector2, riders: Array[Rider]) -> void:
	var is_feint: bool = wave.kind == FieldWave.Kind.FEINT
	is_up = not is_feint
	match wave.kind:
		FieldWave.Kind.CHARGE:
			_run_to(cow, Vector2(_first(riders).place.x + CHARGE_FROM, wave.side * 2.0), FASTEST)
		FieldWave.Kind.RUN, FieldWave.Kind.STRAGGLER:
			var back: float = STRAGGLER_FROM if wave.kind == FieldWave.Kind.STRAGGLER else 3.0
			_run_to(cow, Vector2(_target(riders).place.x - back, wave.side * (BESIDE + 3.0)), FASTEST)
		_:
			# The place stays where it is: they come to it.
			_run_to(cow, _start_of(wave, riders), FASTEST, 0.0)
	if _clock < wave.warning:
		return
	if wave.kind == FieldWave.Kind.CHARGE and cow.x - _first(riders).place.x < CHARGE_LEAST:
		if _clock < wave.warning + 2.5:
			return
		# She did not get far enough ahead: across it is.
		wave.kind = FieldWave.Kind.FLANK
		past[-1] = FieldWave.Kind.FLANK
	if is_feint:
		_roar()
	_enter(State.STRIKE)


func _strike(delta: float, cow: Vector2, riders: Array[Rider]) -> void:
	is_up = true
	match wave.kind:
		FieldWave.Kind.CHARGE:
			_come_head_on(cow, riders)
		FieldWave.Kind.RUN:
			_run_beside(cow, riders)
		FieldWave.Kind.STRAGGLER:
			_run_down(delta, cow, riders)
		_:
			_cross(cow, riders)
	if _clock >= (STRAGGLER_LIMIT if wave.kind == FieldWave.Kind.STRAGGLER else WAVE_LIMIT):
		_enter(State.DIVE)


## Out of the corn and over the track before the first of them, where they cannot be yet however fast they ride.
func _cross(cow: Vector2, riders: Array[Rider]) -> void:
	speed = wave.speed
	var has_crossed: bool = signf(cow.y) != wave.side
	# Weaving in the corn, straight over the track.
	var loose: float = wave.swing(_clock) * smoothstep(3.0, 9.0, absf(cow.y))
	if has_crossed:
		goal = Vector2(_mark + 6.0 + loose * 2.0, -wave.side * (THROUGH + 8.0))
	else:
		# The line from her to the place where she is to cross, and on.
		_mark = maxf(_crossing(cow, _first(riders).place.x), cow.x + absf(cow.y) * tan(wave.angle))
		var over: Vector2 = Vector2(_mark, 0.0)
		goal = over + (over - cow).normalized() * 8.0 + Vector2(loose, 0.0)
	if has_crossed and absf(cow.y) >= THROUGH:
		_enter(State.DIVE)


## The metre at which she meets the track so that the first of them is still short of it.
func _crossing(cow: Vector2, first: float) -> float:
	var over: float = first
	for turn: int in 8:
		over = first + TOP * Vector2(over - cow.x, cow.y).length() / wave.speed + wave.room
	return over


## Down the track at them, from side to side. Near them she takes the free side; one too slow to be passed she takes.
func _come_head_on(cow: Vector2, riders: Array[Rider]) -> void:
	speed = wave.speed
	var first: Rider = _first(riders)
	if not _chosen and cow.x - first.place.x < CHOOSES_AT:
		_chosen = true
		_passes_right = _is_right_nearer(cow, riders)
	if not _chosen:
		goal = Vector2(cow.x - 9.0, wave.swing(_clock) * 1.7)
		return
	var slow: Array[Rider] = riders.filter(func(rider: Rider) -> bool: return rider.pace < DAWDLES and rider.place.x < cow.x)
	if not slow.is_empty():
		goal = slow[0].place
	else:
		goal = Vector2(cow.x - 6.0, _line_past(riders, _passes_right))
	if cow.x < _last(riders).place.x - 7.0:
		_enter(State.DIVE)


func _is_right_nearer(cow: Vector2, riders: Array[Rider]) -> bool:
	return absf(_line_past(riders, true) - cow.y) < absf(_line_past(riders, false) - cow.y)


## How far to the side of the track she passes all of them.
func _line_past(riders: Array[Rider], on_the_right: bool) -> float:
	var way: float = 1.0 if on_the_right else -1.0
	return way * riders.reduce(func(most: float, rider: Rider) -> float: return maxf(most, rider.place.y * way + PASSES_BY), -INF)


## Beside the last of them, nearer and farther; a roar, a step out, and across where that one was a moment ago.
func _run_beside(cow: Vector2, riders: Array[Rider]) -> void:
	var last: Rider = _last(riders)
	if _lunges:
		speed = LUNGE_SPEED
		goal = Vector2(_mark, -wave.side * (THROUGH + 8.0))
		if signf(cow.y) != wave.side and absf(cow.y) >= THROUGH:
			_enter(State.DIVE)
		return
	if _wound_up < 0.0 and _clock >= wave.beside:
		_wound_up = _clock
		_roar()
	var out: float = BESIDE + wave.swing(_clock) * 0.5
	if _wound_up >= 0.0:
		out = WINDS_UP
		if _clock - _wound_up >= FAIR_WARNING + (0.3 if _solo else 0.0):
			_lunges = true
			_mark = minf(last.place.x, cow.x + 2.0) - LUNGE_BEHIND
	_run_to(cow, Vector2(last.place.x + wave.swing(_clock * 0.7) * 0.6 - LUNGE_BEHIND, wave.side * out), FASTEST)


# ---- one who does not ride on ------------------------------------------------------------------------------

func _mind_the_slow(delta: float, riders: Array[Rider]) -> void:
	_straggler = 0
	for rider: Rider in riders:
		_slow_for[rider.peer] = _slow_for.get(rider.peer, 0.0) + delta if rider.pace < SLOW else 0.0
		if _slow_for[rider.peer] >= (SOLO_SLOW_FOR if _solo else SLOW_FOR) and _straggler == 0:
			_straggler = rider.peer


func _go_for_the_straggler(riders: Array[Rider]) -> void:
	var one: FieldWave = FieldWave.new()
	one.kind = FieldWave.Kind.STRAGGLER
	one.side = wave.side
	one.warning = 0.6
	one.pause = _silent
	one.phase = wave.phase
	wave = one
	_fast_for = 0.0
	_begin(riders)


## After the one behind: she gains on whoever is slower than a bike can go, and lets go of one who rides on.
func _run_down(delta: float, cow: Vector2, riders: Array[Rider]) -> void:
	var prey: Rider = _target(riders)
	_fast_for = _fast_for + delta if prey.pace >= RIDES_ON else 0.0
	if _fast_for >= RIDES_ON_FOR or _slow_for.is_empty():
		_enter(State.DIVE)
		return
	goal = prey.place + Vector2(0.0, wave.swing(_clock) * smoothstep(6.0, 14.0, cow.distance_to(prey.place)))
	speed = SOLO_STRAGGLER_SPEED if _solo else STRAGGLER_SPEED
	if prey.pace < STOPPED:
		speed = STANDING_SPEED
	if _roared < STRAGGLER_WARNING and cow.distance_to(prey.place) < REACH + 3.0:
		speed = minf(speed, maxf(prey.pace, 0.5))


## The straggler, or the last of them.
func _target(riders: Array[Rider]) -> Rider:
	var slowest: Rider = _last(riders)
	if wave.kind == FieldWave.Kind.STRAGGLER:
		for rider: Rider in riders:
			if _slow_for.get(rider.peer, 0.0) > _slow_for.get(slowest.peer, 0.0):
				slowest = rider
	return slowest


# ---- out of it --------------------------------------------------------------------------------------------

## Down into the corn, away from all of them; there it is silent again.
func _dive(cow: Vector2, riders: Array[Rider]) -> void:
	var out: float = signf(cow.y) if absf(cow.y) > 0.5 else -wave.side
	var is_among_them: bool = riders.any(func(rider: Rider) -> bool: return absf(rider.place.x - cow.x) < 12.0) and absf(cow.y) < 5.0
	var hidden: float = _stalk_side() * HIDDEN
	is_up = is_up and absf(cow.y) < hidden
	goal = Vector2(cow.x + (-4.0 if is_among_them else 7.0), out * _stalk_side() * 1.1)
	speed = wave.speed
	if absf(cow.y) >= hidden or _clock >= DIVE_LIMIT and absf(cow.y) >= THROUGH * 0.8:
		is_up = false
		_silent = 0.0
		wave = draw.next()
		_enter(State.STALK)


func _stalk_side() -> float:
	return STALK_SIDE_OPEN if is_open else STALK_SIDE


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


static func _first(riders: Array[Rider]) -> Rider:
	return riders.reduce(func(best: Rider, rider: Rider) -> Rider: return rider if rider.place.x > best.place.x else best)


static func _last(riders: Array[Rider]) -> Rider:
	return riders.reduce(func(best: Rider, rider: Rider) -> Rider: return rider if rider.place.x < best.place.x else best)
