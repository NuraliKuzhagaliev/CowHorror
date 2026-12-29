class_name FieldHunt
extends RefCounted
## How the cow hunts them through the field: one hunt with a shape, in four acts (docs/story/STORY_BIBLE.md, 5.6). She
## hears, she hardly sees: whoever rides quietly loses her, whoever is loud has her beside them, and after one warning in
## their back wheel's track she takes them. Then she stands over them all in the dark until a whistle calls her away; and
## when they think that she is gone, only speed helps.
##
## It only thinks: told where she and the riders are (metres along the track and to its right, `FieldRoute`), it says where
## she goes, how high she stands, whom she looks at and what happens (`events`). `FieldRide` moves her and tells the other
## peers; the tests play whole rides without a world.
##
## Fair: quiet riding is never punished before the last act, standing still in the dark is always safe under her, and full
## speed with a swerve always gets away in the end.

## SILENCE: nothing at all. LISTEN: she walks in the corn beside or behind them. WARNING: her claw stands in the track
## before the noisiest. TAKE: she comes for one. GATE: a claw bars the track until the last is here. HUSH: the corn goes
## silent. RING: four claws come down round them. OVER: she stands over them. WHISTLE: somebody far off whistles. GOES: she
## leaves. LULL: nobody hunts them. BEEP: a second of nothing. CHASE: speed. DONE: another one has her.
enum Act { SILENCE, LISTEN, WARNING, TAKE, GATE, HUSH, RING, OVER, WHISTLE, GOES, LULL, BEEP, CHASE, DONE }

## What happens at a moment, told to every peer by `FieldRide`. `at` is a place on the track, `peer` whom it concerns.
## CRACK: the first heavy step. RAISE and STAB: a claw over the track, and in it. HALT: the bike stands. PULL: the claw
## comes out. BAR and UNBAR: the claw across the track. CLAW: one of the four round them (`index`). OVER_THEM: her body
## slides over. NOTE and NOTE_AGAIN: the whistle. GONE: she is out of the world. BEEP: Arman's camera. BURST: she breaks out
## of the corn. MARK: the ground cracks where a claw will come down. DOWN: it hit somebody. NEAR: she is right behind.
enum Kind { CRACK, RAISE, STAB, HALT, PULL, BAR, UNBAR, CLAW, OVER_THEM, NOTE, NOTE_AGAIN, GONE, BEEP, BURST, MARK, DOWN, NEAR, SAY }

## The lines of the scene (SAY, `index`). WAIT: a claw bars the track and not everybody is here. RIDE_ON: she has gone, and
## they still stand there.
enum Line { SLOW, HEARD, LIGHTS, WHISTLE, RELIEF, GO, WAIT, RIDE_ON }

## Why she has taken the last one: they were heard, their light was seen, they moved under her, or they were run down.
enum Cause { HEARD, LIGHT, MOVED, CHASED }


## A rider as the hunt sees one.
class Rider:
	extends RefCounted
	var peer: int = 0
	## Metres along the track and to its right.
	var place: Vector2
	## Metres a second along the track (negative: back), and whichever way.
	var pace: float = 0.0
	var speed: float = 0.0
	## Any light of theirs burns; a light of theirs is on her.
	var is_lit: bool = false
	var finds_her: bool = false
	var is_on_foot: bool = false

	func _init(of_peer: int, at: Vector2, along: float, any_way: float = -1.0) -> void:
		peer = of_peer
		place = at
		pace = along
		speed = absf(along) if any_way < 0.0 else any_way


class Event:
	extends RefCounted
	var kind: Kind
	var at: Vector2
	var peer: int
	var index: int

	func _init(what: Kind, where: Vector2 = Vector2.ZERO, whom: int = 0, number: int = 0) -> void:
		kind = what
		at = where
		peer = whom
		index = number


## The bike of a rider who does what they can.
const FULL: float = 6.45

# ---- act 1 ---------------------------------------------------------------------------------------------------------
## Nothing is heard of her for so long; the second time they ride here, they know it.
const SILENT_FOR: float = 8.0
const SILENT_AGAIN: float = 3.0
## Where the first crack comes from: so far behind the last of them, and so far beside the track.
const FIRST_BEHIND: float = 15.0
const FIRST_BESIDE: float = 9.0
## The rule is whispered so long after the crack.
const RULE_AFTER: float = 1.3

# ---- act 2 ---------------------------------------------------------------------------------------------------------
## Slower than this a bike is quiet, on foot a walk is.
const QUIET: float = 3.2
const QUIET_ON_FOOT: float = 4.3
## How fast a rider at full speed draws her, how fast a light that finds her does, how fast she loses the quiet (a second).
const LOUD_RATE: float = 0.2
const LIGHT_RATE: float = 0.3
const LOSES: float = 0.13
const SOLO_SHARE: float = 0.85
## Before they can have understood the whisper she comes no nearer than this.
const LEARN_FOR: float = 5.0
const LEARN_CAP: float = 0.6
const FIRST_CLOSENESS: float = 0.18
const AFTER_WARNING: float = 0.45
const SOLO_AFTER_WARNING: float = 0.2
## Where she walks: far off behind them and beside them at closeness 0, right beside them at 1. Never on the track.
const BEHIND: Vector2 = Vector2(21.0, -1.0)
const BESIDE: Vector2 = Vector2(12.5, 5.6)
const FASTEST_WALK: float = 9.0
## They fall silent: she stands and listens for so long. They stop, or ride on: she does the same one step later.
const LISTENS_FOR: float = 1.7
const STEP_LATER: Vector2 = Vector2(0.55, 0.8)
const MOVES_FROM: float = 0.8
## Once, from this metre on, she comes to listen though they are quiet: so near, for so long. Then she loses them, and
## walks on over the track behind them and along the other side.
const COMES_TO_LISTEN: float = 92.0
const LISTENS_AT: float = 0.72
const VISIT_FOR: float = 7.5
const VISIT_RATE: float = 0.22
## The warning: the claw hangs over the track for so long, comes down so far before the middle of the bike (the front wheel
## and a metre and a half), stands there, is pulled out, and she listens again.
const RAISED_FOR: float = 0.55
const STAB_BEFORE: float = 2.2
const STANDS_FOR: float = 1.8
const PULLS_FOR: float = 1.5
const LISTENS_AFTER: float = 1.4
## The second time: silence, then she comes; she has somebody within this reach.
const TELLS_FOR: float = 0.9
const TAKES_AT: float = 9.5
const REACH: float = 2.6
## After so long she gives up on whoever is not at least this near.
const TAKE_LIMIT: float = 6.0
const NEARLY: float = 4.0
## Whoever runs away from under her: so much faster than they are she is after them.
const RUNS_AFTER: float = 13.0
const FASTER: float = 6.0

# ---- act 3 ---------------------------------------------------------------------------------------------------------
## From this metre on, when the first and the last are no farther apart than this.
const FREEZE_FROM: float = 165.0
const TOGETHER: float = 8.0
## Else a claw comes down across the track so far before the first of them, and they wait so long for the others. Whoever
## has not moved for so long and is so far back is not waited for.
const BAR_BEFORE: float = 5.0
const WAIT_LIMIT: float = 25.0
const IDLE_FOR: float = 12.0
const HUSH_FOR: float = 2.0
const CLAW_EVERY: float = 0.65
## The two behind them and the two before them, in view of whoever looks along the track.
const RING_BEHIND: float = 2.6
const RING_BEFORE: float = 3.3
const RING_BESIDE: Vector2 = Vector2(2.5, 1.75)
## From the last claw on they have so long to stand still and put the lights out.
const GRACE: float = 2.6
## Moving faster than this or shining for so long is enough for her.
const STILL: float = 0.7
const NOTICED_AFTER: float = 0.25
## She is above everybody this near to the middle of them, and has whoever is this near to her without a step.
const UNDER_HER: float = 11.0
## The line about the lights is not said again for somebody new sooner than this after the last time.
const TOLD_JUST_NOW: float = 2.5
const SNATCHES: float = 7.0
## Her head comes down after so long, visits everybody, and stays longest with the noisiest.
const HEAD_AFTER: float = 1.5
const HEAD_TAKES: float = 2.8
## Her body hangs so far before the one she looks at (metres), so that the head comes down before the face.
const BODY_BEFORE: float = 1.15
const VISIT: float = 1.25
const OVER_FOR: float = 8.2
const OVER_MORE: float = 0.75
## After she has had one of them her claws come down again round whoever is still there, one this soon after the other, and
## they lie under her for so long.
const CLAW_AGAIN: float = 0.22
const OVER_AGAIN: float = 5.0
## Nothing, not even a heart, before the whistle; the head goes up, she turns, she goes.
const NOTE_AFTER: float = 1.2
const HEAD_UP_AFTER: float = 2.1
const LEAVES_AFTER: float = 4.0
const NOTES_AGAIN: float = 4.6
const WHISTLE_LINE: float = 1.8
const GOES_AT: float = 7.2
const GOES_BESIDE: float = 7.0
## So far off, or after so long, she folds down into the corn, and a moment later she is gone.
const GONE_FROM: float = 40.0
const GOES_LIMIT: float = 11.0
const FOLDS_FOR: float = 1.6

# ---- act 4 ---------------------------------------------------------------------------------------------------------
## The tall corn ends here; the last of them is so far past it when she breaks out of it.
const CORN_ENDS: float = 250.0
const PAST_THE_CORN: float = 9.0
## Somebody lets the breath go from this metre on; so long after that the camera beeps at the earliest, and so long after
## the beep nothing happens. Whoever dawdles in the lull is not waited for longer than this.
const RELIEF_FROM: float = 236.0
const LULL_AFTER_LINE: float = 2.6
const BEEP_FOR: float = 1.6
const LULL_LIMIT: float = 34.0
## Nobody moves although she has gone: so long after, somebody says it once; then the whistle again, every so often.
const STAYS_PUT: float = 15.0
const WHISTLES_EVERY: float = 22.0
## The ones who ride together: nobody farther behind the first than this is hunted with them.
const PACK: float = 40.0
## She breaks out so far behind the last, and at full speed stays this far behind; she gains on whoever is slower than
## her own pace.
const BURST_BEHIND: float = 21.0
const GAP: float = 14.0
const GAIN: float = 0.55
const OWN_PACE: float = 5.75
const SOLO_PACE: float = 5.35
const CHASE_TOP: float = 13.5
const NEAR_AT: float = 7.5
const NEAR_FOR: float = 1.1
const GRABS_AT: float = 2.6
## What she does so many metres after the burst, so that the run never goes flat. STAB: a claw before one of them, to swerve
## from. SURGE: she comes up right behind the last with a roar, and falls back. BESIDE: a claw beside the track, which hits
## nobody. Alone only the first two can cost anything.
enum Beat { STAB, SURGE, BESIDE }
const BEATS_AT: Array[float] = [36.0, 82.0, 126.0, 168.0, 206.0]
const BEATS: Array[Beat] = [Beat.STAB, Beat.STAB, Beat.STAB, Beat.STAB, Beat.SURGE]
const SOLO_BEATS: Array[Beat] = [Beat.STAB, Beat.STAB, Beat.SURGE, Beat.BESIDE, Beat.SURGE]
## A surge: how long, how near, how fast she closes up, and from when on it is heard and felt.
const SURGE_FOR: float = 2.6
const SURGE_TO: float = 8.0
const SURGE_GAIN: float = 1.2
const SURGE_NEAR: float = 10.0
## The claw comes down so long after the ground has cracked.
const CRACKS_FOR: float = 0.85
const SOLO_CRACKS_FOR: float = 1.0
## So far beside the line of the one it is meant for, towards the side with less room; within this reach it hits.
const STAB_ASIDE: float = 0.85
const BESIDE_ASIDE: float = 2.7
## Her claws reach nobody farther before her than this (after a kill she is far behind at first).
const CLAWS_REACH: float = 30.0
const STAB_HALF: Vector2 = Vector2(1.7, 1.35)
## It comes down so far before the bike, where one sees it.
const STAB_AHEAD: float = 1.4
const HITS_TO_DIE: int = 2

var act: Act = Act.SILENCE
## Seconds in this act.
var clock: float = 0.0
## 0: she has lost them. 1: she is beside them. Never shown as a number: heard and seen.
var closeness: float = 0.0
## Where she goes (metres along, to the right) and how fast; read after `step`.
var goal: Vector2 = Vector2.ZERO
var speed: float = 0.0
## 0: folded low into the corn. 1: up on her long legs.
var stands: float = 0.0
## 0 to 1: how far the head has come down to whom she looks at (0: nobody).
var head_down: float = 0.0
var watches: int = 0
## Set in the step in which they happen.
var events: Array[Event] = []
## The peer she has now (0: nobody): `FieldRide` plays the rest and calls `go_on`.
var taken: int = 0
## Why (the last one).
var cause: Cause = Cause.HEARD
## They have had their warning.
var is_warned: bool = false
## She is out of the world.
var is_away: bool = false
## The farm's level is there: the last act may begin.
var may_end: bool = false
## Where a claw bars the track (metres; INF: nowhere).
var bar: float = INF
## The side of the track she walks on: 1 right, -1 left.
var side: float = 1.0
## The four claws round them (metres along, to the right).
var ring: Array[Vector2] = []
## Metres of the track the tests and the tools look at: where the burst was.
var burst_at: float = INF

var _is_short: bool = false
var _is_lull_short: bool = false
var _visit: float = -1.0
var _solo: bool = false
var _step: float = 0.0
var _score: Dictionary[int, float] = {}
var _loud_now: Dictionary[int, float] = {}
var _still_for: Dictionary[int, float] = {}
var _seen_for: Dictionary[int, float] = {}
var _under_for: Dictionary[int, float] = {}
var _hits: Dictionary[int, int] = {}
## The ones the four claws came down round: running away does not help them.
var _caged: Array[int] = []
var _runs_after: bool = false
## She has had one from under her, and comes back to whoever is still there.
var _is_back: bool = false
var _since_told: float = INF
var _is_ring_again: bool = false
var _was_loud: bool = false
var _listens: float = 0.0
var _quiet_for: float = 0.0
var _moved_for: float = 0.0
var _stood_for: float = 0.0
var _learnt: float = 0.0
var _rule_in: float = -1.0
var _target: int = 0
var _mark: Vector2 = Vector2.ZERO
var _stage: int = 0
var _over_until: float = 0.0
var _middle: float = 0.0
var _visits: Array[int] = []
var _relief_at: float = -1.0
var _lull_on_farm: float = 0.0
var _put_for: float = 0.0
var _is_told_to_ride: bool = false
var _near_for: float = 0.0
var _beats_done: int = 0
var _is_beside: bool = false
var _surge_left: float = 0.0
var _surge_told: bool = false
var _stab_in: float = -1.0
var _doomed: int = 0


## `again`: they have died here before and know the silence.
func _init(on_side: float = 1.0, again: bool = false) -> void:
	side = signf(on_side) if on_side != 0.0 else 1.0
	_is_short = again


## Host: something of theirs was loud: a bell, a voice, a thing thrown (0 to 1).
func hear(peer: int, amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	_loud_now[peer] = minf(_loud_now.get(peer, 0.0) + amount, 1.0)


## Host: one step. `cow` is where she is.
func step(delta: float, cow: Vector2, riders: Array[Rider]) -> void:
	events.clear()
	taken = 0
	_step = delta
	if riders.is_empty():
		speed = 0.0
		return
	_solo = riders.size() == 1
	clock += delta
	_since_told += delta
	_keep_the_score(riders)
	match act:
		Act.SILENCE:
			_silence(cow, riders)
		Act.LISTEN:
			_listen(cow, riders)
		Act.WARNING:
			_warn(cow, riders)
		Act.TAKE:
			_take(cow, riders)
		Act.GATE:
			_wait_at_the_bar(cow, riders)
		Act.HUSH:
			_hush(cow, riders)
		Act.RING:
			_ring(cow, riders)
		Act.OVER:
			_stand_over(cow, riders)
		Act.WHISTLE:
			_hear_the_whistle(cow, riders)
		Act.GOES:
			_go(cow, riders)
		Act.LULL:
			_lull(riders)
		Act.BEEP:
			_beep(cow, riders)
		Act.CHASE:
			_chase(cow, riders)
		Act.DONE:
			speed = 0.0
	_loud_now.clear()


## She hunts nobody now, and nothing of her is heard: the level may change.
func is_quiet() -> bool:
	return act == Act.LULL and is_away


## Whoever stands still in the dark is safe, whoever does not is hers.
func is_over_them() -> bool:
	return act in [Act.RING, Act.OVER]


## Speed is right again.
func is_chase() -> bool:
	return act == Act.CHASE


## Host: she has had the one she took, and the others live.
func go_on() -> void:
	taken = 0
	_target = 0
	_doomed = 0
	_near_for = 0.0
	match act:
		Act.OVER, Act.RING:
			_is_back = true
			_enter(Act.RING)
		Act.CHASE:
			_stab_in = -1.0
			_surge_left = 0.0
		Act.TAKE when _runs_after:
			# She has left the others for the one who ran: there is nothing left but the whistle.
			_runs_after = false
			_enter(Act.WHISTLE)
		_:
			closeness = FIRST_CLOSENESS
			is_warned = false
			_learnt = 0.0
			_enter(Act.LISTEN)
			_listens = 3.0


## Host: the farm's level goes on where the steppe's left off.
func cross() -> void:
	may_end = true
	if act != Act.LULL:
		_enter(Act.LULL)
	is_away = true
	speed = 0.0
	watches = 0
	head_down = 0.0
	bar = INF


## Host: straight into the last lull (a retry on the farm's side).
func begin_in_the_lull() -> void:
	cross()
	_is_lull_short = true


## Host: another one runs her from here.
func finish() -> void:
	_enter(Act.DONE)
	speed = 0.0


# ---- act 1: silence -------------------------------------------------------------------------------------------------

## The roar behind them is cut off, and she folds down into the corn. Nobody hears where she goes.
func _silence(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 0.0
	var last: Rider = _last(riders)
	_walk_to(cow, Vector2(last.place.x - FIRST_BEHIND, side * FIRST_BESIDE), maxf(last.pace, 0.0), FASTEST_WALK)
	if clock < (SILENT_AGAIN if _is_short else SILENT_FOR):
		return
	_tell(Kind.CRACK, cow)
	_rule_in = RULE_AFTER
	closeness = FIRST_CLOSENESS
	_enter(Act.LISTEN)


# ---- act 2: she listens ---------------------------------------------------------------------------------------------

func _listen(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 0.0
	_whisper_the_rule()
	_learnt += _step
	_come_nearer(riders)
	var one: Rider = _noisiest(riders)
	_walk_beside(cow, one, riders)
	if closeness >= 1.0:
		_target = one.peer
		cause = Cause.LIGHT if one.finds_her else Cause.HEARD
		_enter(Act.TAKE if is_warned else Act.WARNING)
		return
	_mind_the_freeze(cow, riders)


## The one number: up with whatever is loud, down with the quiet.
func _come_nearer(riders: Array[Rider]) -> void:
	var rate: float = 0.0
	var sudden: float = 0.0
	for rider: Rider in riders:
		rate = maxf(rate, _loudness(rider) * LOUD_RATE + (LIGHT_RATE if rider.finds_her else 0.0))
		sudden += _loud_now.get(rider.peer, 0.0)
	var share: float = SOLO_SHARE if _solo else 1.0
	if rate > 0.0 or sudden > 0.0:
		closeness += (rate * _step + sudden) * share
		_quiet_for = 0.0
	else:
		_quiet_for += _step
		closeness -= LOSES * _step
	# They fall silent: she loses them and stands still to listen. That is how the ear learns the rule.
	if _was_loud and _quiet_for > 0.25 and closeness > FIRST_CLOSENESS * 0.5:
		_was_loud = false
		_listens = LISTENS_FOR
	elif rate > LOUD_RATE * 0.3:
		_was_loud = true
		_listens = 0.0
	_come_to_listen(riders)
	closeness = clampf(closeness, 0.0, LEARN_CAP if _learnt < LEARN_FOR else 1.0)


## The one time she comes near by herself: only whoever is loud then is found.
func _come_to_listen(riders: Array[Rider]) -> void:
	if _visit < 0.0:
		if _first(riders).place.x >= COMES_TO_LISTEN and closeness < LISTENS_AT:
			_visit = 0.0
		return
	if _visit >= VISIT_FOR:
		return
	_visit += _step
	_listens = 0.0
	if closeness < LISTENS_AT:
		closeness = minf(closeness + (VISIT_RATE + LOSES) * _step, LISTENS_AT)
	if _visit >= VISIT_FOR:
		side = -side
		_listens = LISTENS_FOR


## 0: quiet. 1: as loud as a bike gets.
static func _loudness(rider: Rider) -> float:
	var from: float = QUIET_ON_FOOT if rider.is_on_foot else QUIET
	return clampf((rider.speed - from) / (FULL - from), 0.0, 1.0)


func _keep_the_score(riders: Array[Rider]) -> void:
	for rider: Rider in riders:
		var peer: int = rider.peer
		_score[peer] = _score.get(peer, 0.0) + (_loudness(rider) + (1.0 if rider.finds_her else 0.0)) * _step + _loud_now.get(peer, 0.0) * 3.0
		_still_for[peer] = _still_for.get(peer, 0.0) + _step if rider.speed < STILL else 0.0


## The one who has made the most noise till now.
func _noisiest(riders: Array[Rider]) -> Rider:
	return riders.reduce(func(best: Rider, rider: Rider) -> Rider:
		return rider if _score.get(rider.peer, 0.0) > _score.get(best.peer, 0.0) + 0.01 else best)


## Beside or behind that one, in the corn. She stops one step after they have stopped and sets out one step after them.
func _walk_beside(cow: Vector2, one: Rider, riders: Array[Rider]) -> void:
	var anybody_moves: bool = riders.any(func(rider: Rider) -> bool: return rider.speed > MOVES_FROM)
	_moved_for = _moved_for + _step if anybody_moves else 0.0
	_stood_for = 0.0 if anybody_moves else _stood_for + _step
	_listens = maxf(_listens - _step, 0.0)
	var near: float = smoothstep(0.0, 1.0, closeness)
	var wanted: Vector2 = Vector2(one.place.x - lerpf(BEHIND.x, BEHIND.y, near), side * lerpf(BESIDE.x, BESIDE.y, near))
	if _listens > 0.0 or anybody_moves and _moved_for < STEP_LATER.y or not anybody_moves and _stood_for > STEP_LATER.x:
		goal = Vector2(cow.x + 4.0, wanted.y)
		speed = 0.0
		return
	_walk_to(cow, wanted, maxf(one.pace, 0.0), FASTEST_WALK)


func _whisper_the_rule() -> void:
	if _rule_in < 0.0:
		return
	_rule_in -= _step
	if _rule_in < 0.0:
		_say(Line.SLOW)


## A claw out of the dark, with all her weight behind it, into the track before the noisiest of them.
func _warn(cow: Vector2, riders: Array[Rider]) -> void:
	var one: Rider = _of(_target, riders)
	if one == null:
		one = _noisiest(riders)
	stands = 1.0
	goal = Vector2(cow.x + 4.0, cow.y)
	speed = 0.0
	if _stage == 0:
		# Beside them, the claw already up.
		_mark = Vector2(one.place.x + maxf(one.pace, 0.0) * maxf(RAISED_FOR - clock, 0.0) + STAB_BEFORE + maxf(one.pace, 0.0) * 0.1, one.place.y)
		_walk_to(cow, Vector2(_mark.x - 1.5, side * BESIDE.y), maxf(one.pace, 0.0), CHASE_TOP)
		if clock - _step <= 0.0:
			_tell(Kind.RAISE, _mark, one.peer)
		if clock >= RAISED_FOR:
			_stage = 1
			bar = _mark.x
			_tell(Kind.STAB, _mark, one.peer)
			for rider: Rider in riders:
				if rider.place.x < _mark.x and _mark.x - rider.place.x < 7.0 and absf(rider.place.y - _mark.y) < 2.5:
					_tell(Kind.HALT, rider.place, rider.peer)
	elif _stage == 1 and clock >= RAISED_FOR + STANDS_FOR:
		_stage = 2
		_tell(Kind.PULL, _mark, one.peer)
	elif _stage == 2 and clock >= RAISED_FOR + STANDS_FOR + PULLS_FOR:
		_stage = 3
		bar = INF
		_tell(Kind.UNBAR)
		_say(Line.HEARD, one.peer)
	elif _stage == 3 and clock >= RAISED_FOR + STANDS_FOR + PULLS_FOR + LISTENS_AFTER:
		is_warned = true
		closeness = SOLO_AFTER_WARNING if _solo else AFTER_WARNING
		# They have been told how to be quiet once more: the same time to do it.
		_learnt = 0.0
		_was_loud = false
		_enter(Act.LISTEN)


## The second time: a breath of silence, and she comes for the noisiest.
func _take(cow: Vector2, riders: Array[Rider]) -> void:
	var one: Rider = _of(_target, riders)
	if one == null:
		_enter(Act.LISTEN)
		closeness = AFTER_WARNING
		return
	stands = 1.0 if _runs_after or clock > TELLS_FOR * 0.5 else 0.0
	if clock < TELLS_FOR and not _runs_after:
		_walk_to(cow, Vector2(one.place.x, side * BESIDE.y), maxf(one.pace, 0.0), FASTEST_WALK)
		return
	goal = one.place
	speed = maxf(RUNS_AFTER if _runs_after else TAKES_AT, one.pace + (FASTER if _runs_after else 4.0))
	var off: float = cow.distance_to(one.place)
	if off < REACH or clock > TAKE_LIMIT and off < NEARLY:
		taken = one.peer
	elif clock > TAKE_LIMIT and _runs_after:
		_runs_after = false
		_enter(Act.WHISTLE)
	elif clock > TAKE_LIMIT:
		# Lost in the corn: they are still where she hunts by ear.
		closeness = AFTER_WARNING
		_enter(Act.LISTEN)


# ---- act 3: she stands over them ------------------------------------------------------------------------------------

## She has them where she wants them as soon as the last is with the first; whoever is ahead alone is stopped by a claw.
func _mind_the_freeze(cow: Vector2, riders: Array[Rider]) -> void:
	var first: Rider = _first(riders)
	if first.place.x < FREEZE_FROM - BAR_BEFORE:
		return
	if first.place.x - _last_awaited(riders).place.x <= TOGETHER:
		if first.place.x >= FREEZE_FROM:
			_enter(Act.HUSH)
		return
	bar = first.place.x + BAR_BEFORE + maxf(first.pace, 0.0) * 0.25
	_tell(Kind.BAR, Vector2(bar, first.place.y * 0.5))
	_tell(Kind.HALT, first.place, first.peer)
	_say(Line.WAIT, first.peer)
	goal = Vector2(cow.x + 4.0, cow.y)
	_enter(Act.GATE)


## The last of those who are still on their way.
func _last_awaited(riders: Array[Rider]) -> Rider:
	var first: Rider = _first(riders)
	var awake: Array[Rider] = riders.filter(func(rider: Rider) -> bool:
		return first.place.x - rider.place.x <= TOGETHER * 2.0 or _still_for.get(rider.peer, 0.0) < IDLE_FOR)
	return _last(awake)


func _wait_at_the_bar(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 0.0
	_whisper_the_rule()
	var first: Rider = _first(riders)
	_walk_to(cow, Vector2(bar - 0.5, side * 5.0), 0.0, FASTEST_WALK)
	if first.place.x - _last_awaited(riders).place.x <= TOGETHER or clock >= WAIT_LIMIT:
		_enter(Act.HUSH)


## Two seconds in which nothing is heard at all. She gets up behind them.
func _hush(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	var under: Array[Rider] = _together(riders)
	_walk_to(cow, Vector2(_last(under).place.x - RING_BEHIND - 2.0, side * 1.2), maxf(_last(under).pace, 0.0), CHASE_TOP)
	if clock >= HUSH_FOR:
		ring.clear()
		_enter(Act.RING)


## The ones near the first: those she stands over.
func _together(riders: Array[Rider]) -> Array[Rider]:
	var first: Rider = _first(riders)
	return riders.filter(func(rider: Rider) -> bool: return first.place.x - rider.place.x <= TOGETHER + 1.5)


## She has had one. Whoever has ridden off meanwhile has got away; whoever is still there is told again.
func _come_back(riders: Array[Rider]) -> void:
	_is_back = false
	_is_ring_again = true
	ring.clear()
	_caged.clear()
	for rider: Rider in _near(riders, _middle, UNDER_HER):
		_caged.append(rider.peer)
		_tell(Kind.HALT, rider.place, rider.peer)
	if not _caged.is_empty():
		_say(Line.LIGHTS)


## Thud, thud, thud, thud. Two behind them, two before them. After a kill the same again, fast, with the whole grace after it.
func _ring(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	if _is_back:
		_come_back(riders)
	var under: Array[Rider] = _together(riders)
	if _is_ring_again:
		under = riders.filter(func(rider: Rider) -> bool: return _caged.has(rider.peer))
	if under.is_empty():
		# Nobody is left there: she stands alone in the dark, and the whistle calls her.
		_enter(Act.WHISTLE)
		return
	var first: Rider = _first(under)
	var last: Rider = _last(under)
	_middle = (first.place.x + last.place.x) / 2.0
	_walk_to(cow, Vector2(_middle - 2.5, 0.0), 0.0, 3.0)
	if clock < (CLAW_AGAIN if _is_ring_again else CLAW_EVERY) * _stage:
		return
	var out: Array[float] = [-side, side, side, -side]
	var place: Vector2
	if _stage < 2:
		place = Vector2(last.place.x - RING_BEHIND, out[_stage] * RING_BESIDE.x)
	else:
		place = Vector2(first.place.x + RING_BEFORE + maxf(first.pace, 0.0) * 0.2, out[_stage] * RING_BESIDE.y)
	if _stage == 2:
		bar = INF
		_tell(Kind.UNBAR)
		for rider: Rider in under:
			_tell(Kind.HALT, rider.place, rider.peer)
		if not _is_ring_again:
			_say(Line.LIGHTS)
	ring.append(place)
	_tell(Kind.CLAW, place, 0, _stage)
	_stage += 1
	if _stage == 4:
		_visits = _visiting_order(under)
		_over_until = OVER_AGAIN if _is_ring_again else OVER_FOR + OVER_MORE * (under.size() - 1)
		_under_for.clear()
		_seen_for.clear()
		_caged.assign(under.map(func(rider: Rider) -> int: return rider.peer))
		_tell(Kind.OVER_THEM)
		_enter(Act.OVER)


## From bike to bike, the noisiest last and longest.
func _visiting_order(under: Array[Rider]) -> Array[int]:
	var order: Array[Rider] = under.duplicate()
	order.sort_custom(func(a: Rider, b: Rider) -> bool: return a.place.x < b.place.x)
	var loudest: int = _noisiest(under).peer
	var peers: Array[int] = []
	for rider: Rider in order:
		if rider.peer != loudest:
			peers.append(rider.peer)
	peers.append(loudest)
	return peers


## Four metres over them, dripping. The head comes down, along the bikes, to the face of the noisiest.
func _stand_over(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	var face: Rider = _of(watches, riders)
	goal = Vector2(_middle + 0.6, 0.0) if face == null else Vector2(face.place.x + BODY_BEFORE, face.place.y * 0.8)
	speed = 2.2
	if _visits.is_empty():
		_visits = _visiting_order(_near(riders, _middle, UNDER_HER) if not _near(riders, _middle, UNDER_HER).is_empty() else riders)
	head_down = clampf((clock - HEAD_AFTER) / HEAD_TAKES, 0.0, 1.0)
	var at: int = clampi(int((clock - HEAD_AFTER - HEAD_TAKES * 0.6) / VISIT), 0, _visits.size() - 1)
	watches = _visits[at] if clock >= HEAD_AFTER else 0
	if _of(watches, riders) == null and watches != 0:
		_visits.erase(watches)
		watches = 0
	_judge(cow, riders)
	if act != Act.OVER:
		return
	if taken == 0 and clock >= _over_until:
		_enter(Act.WHISTLE)


## Whoever moves, shines or is heard. Never whoever stands still in the dark; and whoever has only come under her has as
## long as the others had.
func _judge(cow: Vector2, riders: Array[Rider]) -> void:
	for rider: Rider in riders:
		var peer: int = rider.peer
		if absf(rider.place.x - _middle) > UNDER_HER and not _caged.has(peer):
			_under_for[peer] = 0.0
			continue
		if _under_for.get(peer, 0.0) <= 0.0 and not _caged.has(peer):
			_stop_the_late(rider)
		_under_for[peer] = _under_for.get(peer, 0.0) + _step
		if _under_for[peer] < GRACE or clock < GRACE:
			continue
		var gives_away: bool = rider.speed > STILL or rider.is_lit
		_seen_for[peer] = _seen_for.get(peer, 0.0) + _step if gives_away else 0.0
		if _seen_for[peer] < NOTICED_AFTER and _loud_now.get(peer, 0.0) <= 0.0:
			continue
		cause = Cause.HEARD if _seen_for[peer] < NOTICED_AFTER else Cause.MOVED if rider.speed > STILL else Cause.LIGHT
		if cow.distance_to(rider.place) <= SNATCHES:
			taken = peer
		else:
			_target = peer
			_runs_after = true
			_enter(Act.TAKE)
		return


## Somebody who was far behind has only now come under her: stopped and told as the others were.
func _stop_the_late(rider: Rider) -> void:
	_tell(Kind.HALT, rider.place, rider.peer)
	if _since_told >= TOLD_JUST_NOW:
		_say(Line.LIGHTS)


## From the farm, far off, a man whistles. She stops breathing, the head goes up, she turns to it.
func _hear_the_whistle(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	goal = Vector2(cow.x + 4.0, cow.y)
	speed = 0.0
	if clock >= HEAD_UP_AFTER:
		head_down = 0.0
		watches = 0
	if _stage == 0 and clock >= NOTE_AFTER:
		_stage = 1
		_tell(Kind.NOTE, Vector2(_first(riders).place.x, 0.0))
	if clock >= LEAVES_AFTER:
		bar = INF
		_enter(Act.GOES)


## Over the corn towards the farm, claw by claw.
func _go(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	var first: Rider = _first(riders)
	goal = Vector2(cow.x + 9.0, side * GOES_BESIDE)
	speed = maxf(GOES_AT, first.pace + 3.0)
	if _stage == 0 and clock >= WHISTLE_LINE:
		_stage = 1
		_say(Line.WHISTLE)
	if _stage == 1 and clock >= NOTES_AGAIN:
		_stage = 2
		_tell(Kind.NOTE_AGAIN, first.place)
	if _stage == 2 and (cow.x - first.place.x > GONE_FROM or clock >= GOES_LIMIT):
		_stage = 3
		_over_until = clock + FOLDS_FOR
	stands = 0.0 if _stage == 3 else 1.0
	if _stage == 3 and clock >= _over_until:
		is_away = true
		speed = 0.0
		_tell(Kind.GONE)
		_enter(Act.LULL)


# ---- act 4: "I think she's gone" ------------------------------------------------------------------------------------

## They ride on quietly, nobody hunts. The level changes under them, and somebody lets the breath go.
func _lull(riders: Array[Rider]) -> void:
	closeness = 0.0
	stands = 0.0
	speed = 0.0
	_mind_who_stays_put(riders)
	if not may_end:
		return
	_lull_on_farm += _step
	var pack: Array[Rider] = pack_of(riders)
	var last: Rider = _last(pack)
	if _relief_at < 0.0:
		if _first(pack).place.x >= RELIEF_FROM and _lull_on_farm >= (0.8 if _is_lull_short else 2.0) or _lull_on_farm > LULL_LIMIT * 0.8:
			_relief_at = _lull_on_farm
			if not _is_lull_short:
				_say(Line.RELIEF)
		return
	var since: float = _lull_on_farm - _relief_at
	var is_out: bool = last.place.x + maxf(last.pace, 0.0) * BEEP_FOR >= CORN_ENDS + PAST_THE_CORN
	if since >= (0.8 if _is_lull_short else LULL_AFTER_LINE) and is_out or _lull_on_farm > LULL_LIMIT:
		_tell(Kind.BEEP)
		_enter(Act.BEEP)


## The silence has an end for whoever does not dare to ride on, too.
func _mind_who_stays_put(riders: Array[Rider]) -> void:
	if riders.any(func(rider: Rider) -> bool: return rider.speed > MOVES_FROM):
		_put_for = 0.0
		return
	_put_for += _step
	if _put_for < (WHISTLES_EVERY if _is_told_to_ride else STAYS_PUT):
		return
	_put_for = 0.0
	if _is_told_to_ride:
		_tell(Kind.NOTE_AGAIN, _first(riders).place)
	else:
		_is_told_to_ride = true
		_say(Line.RIDE_ON)


## The ones who ride together with the first: whoever sits at home before the screen, far back, is left alone.
static func pack_of(riders: Array[Rider]) -> Array[Rider]:
	var first: Rider = _first(riders)
	return riders.filter(func(rider: Rider) -> bool: return first.place.x - rider.place.x <= PACK)


func _beep(_cow: Vector2, riders: Array[Rider]) -> void:
	if clock < BEEP_FOR:
		return
	var last: Rider = _last(pack_of(riders))
	burst_at = last.place.x
	is_away = false
	stands = 1.0
	_beats_done = 0
	_tell(Kind.BURST, Vector2(last.place.x - BURST_BEHIND, side * 1.0))
	_enter(Act.CHASE)


func _chase(cow: Vector2, riders: Array[Rider]) -> void:
	stands = 1.0
	if _stage == 0 and clock >= 0.7:
		_stage = 1
		_say(Line.GO)
	var before: Array[Rider] = riders.filter(func(rider: Rider) -> bool: return rider.place.x > cow.x - 2.0)
	if before.is_empty():
		# Nobody is left before her: she runs on to where they are going.
		goal = Vector2(cow.x + 10.0, 0.0)
		speed = OWN_PACE
		return
	var one: Rider = _of(_doomed, before)
	if one == null:
		_doomed = 0
		one = _last(before)
	var gap: float = one.place.x - cow.x
	goal = Vector2(cow.x + 9.0, one.place.y * 0.6) if gap > 9.0 else one.place
	speed = chase_pace(one.pace, gap, _solo)
	if _surge_left > 0.0:
		speed = maxf(speed, _surge(one, gap))
	if _doomed != 0:
		speed = CHASE_TOP
	if gap < NEAR_AT:
		if _near_for <= 0.0:
			_tell(Kind.NEAR, one.place, one.peer)
		_near_for += _step
	elif gap > NEAR_AT + 1.5:
		_near_for = 0.0
	if cow.distance_to(one.place) < GRABS_AT:
		if _near_for >= NEAR_FOR or _doomed != 0:
			cause = Cause.CHASED
			taken = one.peer
			return
		speed = minf(speed, maxf(one.pace, 0.0))
	_next_beat(cow, before)


## Up behind the last of them, never nearer than SURGE_TO by it. The roar when she is there.
func _surge(one: Rider, gap: float) -> float:
	_surge_left -= _step
	if not _surge_told and (gap < SURGE_NEAR or _surge_left <= 0.0):
		_surge_told = true
		_tell(Kind.NEAR, one.place, one.peer)
	return clampf(maxf(one.pace, 0.0) + (gap - SURGE_TO) * SURGE_GAIN, 0.0, CHASE_TOP)


## How fast she comes with the last of them so far ahead: at full speed she stays where she is.
static func chase_pace(pace: float, gap: float, alone: bool) -> float:
	return clampf(maxf(pace, 0.0) + (gap - GAP) * GAIN, SOLO_PACE if alone else OWN_PACE, CHASE_TOP)


## The ground cracks before one of them, on one side of the track: whoever swerves to the other gets by. Or she surges.
func _next_beat(cow: Vector2, before: Array[Rider]) -> void:
	if _stab_in >= 0.0:
		_stab_in -= _step
		if _stab_in < 0.0:
			_come_down(before)
		return
	if _beats_done >= BEATS_AT.size() or _doomed != 0:
		return
	var order: Array[Rider] = before.filter(func(rider: Rider) -> bool: return rider.place.x - cow.x < CLAWS_REACH)
	if order.is_empty():
		# What was due while she was far behind does not come all at once when she is back.
		if _last(before).place.x >= burst_at + BEATS_AT[_beats_done]:
			_beats_done += 1
		return
	order.sort_custom(func(a: Rider, b: Rider) -> bool: return a.peer < b.peer)
	var one: Rider = order[_beats_done % order.size()]
	if one.place.x < burst_at + BEATS_AT[_beats_done] or one.place.x - cow.x < 4.0:
		return
	var beat: Beat = SOLO_BEATS[_beats_done] if _solo else BEATS[_beats_done]
	_beats_done += 1
	if beat == Beat.SURGE:
		_surge_left = SURGE_FOR
		_surge_told = false
		return
	_is_beside = beat == Beat.BESIDE
	var warning: float = SOLO_CRACKS_FOR if _solo else CRACKS_FOR
	# Towards the side they ride on, so that the middle of the track and beyond it stay free.
	var towards: float = signf(one.place.y) if absf(one.place.y) > 0.3 else side * (1.0 if _beats_done % 2 == 1 else -1.0)
	_mark = Vector2(one.place.x + maxf(one.pace, 0.0) * warning + STAB_AHEAD, one.place.y + towards * (BESIDE_ASIDE if _is_beside else STAB_ASIDE))
	_target = one.peer
	_stab_in = warning
	_tell(Kind.MARK, _mark, one.peer)


func _come_down(before: Array[Rider]) -> void:
	_tell(Kind.STAB, _mark, _target)
	if _is_beside:
		return
	for rider: Rider in before:
		var off: Vector2 = (rider.place + Vector2(STAB_AHEAD, 0.0) - _mark).abs()
		if off.x >= STAB_HALF.x or off.y >= STAB_HALF.y:
			continue
		_hits[rider.peer] = _hits.get(rider.peer, 0) + 1
		_tell(Kind.DOWN, rider.place, rider.peer)
		if _hits[rider.peer] >= HITS_TO_DIE:
			_doomed = rider.peer


# ---- helpers --------------------------------------------------------------------------------------------------------

## Her way to a place beside people who go at `their_pace`: she closes up and never turns round for it, she waits.
func _walk_to(cow: Vector2, wanted: Vector2, their_pace: float, fastest: float) -> void:
	var ahead: float = wanted.x - cow.x
	var aside: float = wanted.y - cow.y
	goal = Vector2(cow.x + maxf(ahead, 3.0), wanted.y)
	speed = clampf(their_pace + ahead * 0.9, 0.0, fastest)
	if absf(aside) > 0.6:
		speed = maxf(speed, minf(absf(aside), 2.5))


func _enter(next: Act) -> void:
	act = next
	clock = 0.0
	_stage = 0
	if next not in [Act.OVER, Act.WHISTLE]:
		head_down = 0.0
		watches = 0


func _tell(kind: Kind, at: Vector2 = Vector2.ZERO, peer: int = 0, index: int = 0) -> void:
	events.append(Event.new(kind, at, peer, index))


func _say(line: Line, peer: int = 0) -> void:
	if line == Line.LIGHTS:
		_since_told = 0.0
	_tell(Kind.SAY, Vector2.ZERO, peer, line)


static func _of(peer: int, riders: Array[Rider]) -> Rider:
	for rider: Rider in riders:
		if rider.peer == peer:
			return rider
	return null


static func _near(riders: Array[Rider], metre: float, reach: float) -> Array[Rider]:
	return riders.filter(func(rider: Rider) -> bool: return absf(rider.place.x - metre) <= reach)


static func _first(riders: Array[Rider]) -> Rider:
	return riders.reduce(func(best: Rider, rider: Rider) -> Rider: return rider if rider.place.x > best.place.x else best)


static func _last(riders: Array[Rider]) -> Rider:
	return riders.reduce(func(best: Rider, rider: Rider) -> Rider: return rider if rider.place.x < best.place.x else best)
