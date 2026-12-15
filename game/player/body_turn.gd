class_name BodyTurn
extends RefCounted
## The head leads and the body follows: where a model's body faces, given where its owner looks.

## Standing still, the head turns this far on its own before the body starts to follow.
const START_ANGLE: float = deg_to_rad(50.0)
## The neck never twists further than this.
const MAX_TWIST: float = deg_to_rad(75.0)
## A following body stops this close to the look direction.
const DONE_ANGLE: float = deg_to_rad(2.0)
## Radians per second, standing and moving.
const STANDING_SPEED: float = 4.0
const MOVING_SPEED: float = 8.0

var yaw: float = 0.0

var _following: bool = false


## Faces the body straight at once, for a new or moved player.
func reset(look_yaw: float) -> void:
	yaw = look_yaw
	_following = false


## Returns the head's twist: look direction minus body direction. `start` is how far the head turns alone before
## the body follows (less while something is held up in front, so the arm never reaches across the chest).
func step(look_yaw: float, moving: bool, delta: float, start: float = START_ANGLE) -> float:
	var twist: float = angle_difference(yaw, look_yaw)
	if moving or absf(twist) > start:
		_following = true
	if _following:
		var speed: float = MOVING_SPEED if moving else STANDING_SPEED
		yaw = rotate_toward(yaw, look_yaw, speed * delta)
		twist = angle_difference(yaw, look_yaw)
		_following = absf(twist) > DONE_ANGLE
	if absf(twist) > MAX_TWIST:
		twist = clampf(twist, -MAX_TWIST, MAX_TWIST)
		yaw = look_yaw - twist
	return twist
