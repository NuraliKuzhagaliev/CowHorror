class_name StepHints
extends RefCounted
## "A hint after N minutes on one step": the host tells it every tick which step the team is on (any string that changes
## when the team gets on) and how long that step may take; it says when the team has been on it so long that a hint is
## due. After a hint the clock starts again, and the same hint comes back only after `again` more seconds.
## Pure: a story asks it, and gives the hint itself (`Notebook.give_hint`).

## The usual wait on a step: about ten minutes, as the owner asked (docs/PICKUP_TRUCK.md).
const WAIT: float = 600.0
## After a hint, how long before the same step brings it again.
const AGAIN: float = 300.0

## Seconds on the current step since it began or since its last hint.
var waited: float = 0.0
## How many hints the current step has had.
var given: int = 0

var _step: String = ""


## True once when a hint is due. `step` "" means nothing to hint at now: the clock stands at zero.
func advance(delta: float, step: String, wait: float = WAIT, again: float = AGAIN) -> bool:
	if step != _step:
		_step = step
		waited = 0.0
		given = 0
	if step == "":
		return false
	waited += delta
	if waited < (wait if given == 0 else again):
		return false
	waited = 0.0
	given += 1
	return true


## A checkpoint reload or a new chapter: the clock starts again on whatever step comes next.
func reset() -> void:
	_step = ""
	waited = 0.0
	given = 0
