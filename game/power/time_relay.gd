class_name TimeRelay
extends RefCounted
## The countdown of a panel's time relay (docs/story/NEW_MECHANICS.md M15.1): 10-240 s in steps of 5, then it throws the switch.

const MIN_SECONDS: float = 10.0
const MAX_SECONDS: float = 240.0
const STEP_SECONDS: float = 5.0


## What is left of a relay after `delta` seconds; never below 0.
static func step(left: float, delta: float) -> float:
	return maxf(left - delta, 0.0)
