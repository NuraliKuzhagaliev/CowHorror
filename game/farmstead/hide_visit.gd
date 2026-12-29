class_name HideVisit
extends RefCounted
## He stands before a place where somebody hides, and listens. He lets his breath out, long and wet: now they may breathe
## too. Then he stops breathing: whoever breathes into his silence is heard, more with every moment. Three times; then a
## hand on the door, a grunt, and he goes. Whom he SAW go in he does not listen for: he opens at once. Only the rules and
## the clock, no scene: `FarmsteadFarmer` walks him and catches, `VisitShow` shows it on every peer.

## Host: he does something else now, for so many seconds.
signal stepped(step: Step, seconds: float)

enum Step { NONE, COME, STOP, OUT, LISTEN, HAND, OPEN, LEAVE }

## He stands there and nothing happens yet.
const STOP_SECONDS: float = 0.8
const OUT_SECONDS: float = 1.7
## How long he can hold his own breath, for 1 to 4 players.
const LISTEN_SECONDS: Array[float] = [2.2, 2.5, 2.7, 3.0]
const ROUNDS: int = 3
## The first moment of his silence does not count: a hand needs its time, and so does the way to a guest and back.
const GRACE: float = 0.35
const DOUBT_PER_SECOND: float = 0.9
## Out of breath one is twice as loud.
const PANTING: float = 2.0
## In a silence that stays silent he believes himself a little less.
const CALMS_PER_SECOND: float = 0.08
## From this much on his face comes down to the gap.
const LEANS_FROM: float = 0.5
## In the first silence he only grows sure that he should look closer: the face at the gap is the warning.
const FIRST_MOST: float = 0.8
const HAND_SECONDS: float = 1.7
const OPEN_SECONDS: float = 0.3
const LEAVE_SECONDS: float = 1.1
## Something stands in his way for so long: he lets it be.
const COME_LIMIT: float = 14.0
## From far off he has half as long again as the bare way takes him, and a little for the doors.
const WAY_SLACK: float = 1.5
const WAY_EXTRA: float = 4.0
## A word or a thing that falls in there, this near to him.
const HEARS_WITHIN: float = 3.0

var spot: HideSpot
## He saw them go in.
var knows: bool = false
var step: Step = Step.COME
var round_number: int = 0
## 0 to 1: how sure he is that somebody breathes in there.
var doubt: float = 0.0
var left: float = COME_LIMIT

var _listens_for: float
var _silent_for: float = 0.0


## So long he may be on his way, so many metres at his pace (m/s).
static func comes_within(metres: float, speed: float) -> float:
	return maxf(COME_LIMIT, metres / maxf(speed, 0.5) * WAY_SLACK + WAY_EXTRA)


func _init(place: HideSpot, team: int, saw_them: bool) -> void:
	spot = place
	knows = saw_them
	_listens_for = LISTEN_SECONDS[clampi(team, 1, LISTEN_SECONDS.size()) - 1]


## How sure he is after `delta` more seconds of his silence.
static func doubt_after(now: float, delta: float, holds: bool, pants: bool, breath: float) -> float:
	if holds:
		return maxf(now - CALMS_PER_SECOND * delta, 0.0)
	return now + DOUBT_PER_SECOND * (PANTING if pants else 1.0) * breath * delta


## One step of the clock. `breath` is how loud the one in there breathes (`Stamina.breath_factor`).
func tick(delta: float, is_there: bool, holds: bool, pants: bool, breath: float) -> void:
	left -= delta
	match step:
		Step.COME:
			if is_there:
				_go(Step.OPEN if knows else Step.STOP)
			elif left <= 0.0:
				_go(Step.LEAVE)
		Step.STOP:
			if left <= 0.0:
				_go(Step.OUT)
		Step.OUT:
			if left <= 0.0:
				_go(Step.LISTEN)
		Step.LISTEN:
			_listen(delta, holds, pants, breath)
		Step.HAND:
			if left <= 0.0:
				_go(Step.LEAVE)


func _listen(delta: float, holds: bool, pants: bool, breath: float) -> void:
	_silent_for += delta
	if _silent_for > GRACE:
		doubt = doubt_after(doubt, delta, holds, pants, breath)
	if round_number == 0:
		doubt = minf(doubt, FIRST_MOST)
	if doubt >= 1.0:
		_go(Step.OPEN)
	elif left <= 0.0:
		round_number += 1
		_go(Step.HAND if round_number >= ROUNDS else Step.OUT)


## A gasp, a word, something dropped in there: there is nothing left to listen for.
func hear() -> void:
	if step == Step.COME:
		doubt = FIRST_MOST
	elif step in [Step.STOP, Step.OUT, Step.LISTEN, Step.HAND]:
		doubt = 1.0
		_go(Step.OPEN)


## He stands before the place with all his mind on it.
func is_listening() -> bool:
	return step in [Step.STOP, Step.OUT, Step.LISTEN, Step.HAND]


func has_opened() -> bool:
	return step == Step.OPEN and left <= 0.0


func is_over() -> bool:
	return step == Step.LEAVE and left <= 0.0


func seconds_of(which: Step) -> float:
	match which:
		Step.STOP:
			return STOP_SECONDS
		Step.OUT:
			return OUT_SECONDS
		Step.LISTEN:
			return _listens_for
		Step.HAND:
			return HAND_SECONDS
		Step.OPEN:
			return OPEN_SECONDS
		Step.LEAVE:
			return LEAVE_SECONDS
	return COME_LIMIT


func _go(next: Step) -> void:
	step = next
	left = seconds_of(next)
	_silent_for = 0.0
	stepped.emit(next, left)
