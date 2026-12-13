class_name BreathNoise
extends RefCounted
## The heavy breathing of an exhausted player is a 4 m noise for 4 s (docs/MOVEMENT_CONTROLS.md
## section 3): one pulse a second from the moment the stamina runs out, for as long as the player
## is still out of breath, but never longer than 4 s in a row. Pure timing, no nodes.

const RADIUS: float = 4.0
const SECONDS: float = 4.0
const INTERVAL: float = 1.0

var _left: float = 0.0
var _until_pulse: float = 0.0
var _was_exhausted: bool = false


## Advances time. True when a pulse of noise is due now.
func tick(delta: float, exhausted: bool) -> bool:
	if not exhausted:
		_was_exhausted = false
		_left = 0.0
		return false
	if not _was_exhausted:
		_was_exhausted = true
		_left = SECONDS
		_until_pulse = 0.0
	if _left <= 0.0:
		return false
	_until_pulse -= delta
	_left -= delta
	if _until_pulse > 0.0:
		return false
	_until_pulse += INTERVAL
	return true
