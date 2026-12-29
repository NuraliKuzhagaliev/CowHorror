class_name DreamHorizon
extends RefCounted
## In the long corridors of a dream the horizon drifts aside and back, so slowly that one doubts it: a few degrees in ten or
## fifteen seconds, more when the place has rotted. Only the view leans, nobody slides. It obeys the slider of the camera
## shake (Settings.camera_shake): at 0 nothing leans.

const LEAST: float = deg_to_rad(2.0)
const MOST: float = deg_to_rad(6.0)
## From one side to the other (seconds), and how long it takes to begin and to end where a corridor begins and ends.
const SWING: float = 12.5
const SETTLES: float = 3.5

var angle: float = 0.0

var _share: float = 0.0
var _phase: float = 0.0


func advance(delta: float, is_in_corridor: bool, rot: float, shake: float) -> void:
	_share = move_toward(_share, 1.0 if is_in_corridor else 0.0, delta / SETTLES)
	if _share <= 0.0:
		_phase = 0.0
	_phase += delta / SWING * PI
	angle = sin(_phase) * lerpf(LEAST, MOST, clampf(rot, 0.0, 1.0)) * smoothstep(0.0, 1.0, _share) * clampf(shake, 0.0, 1.0)
