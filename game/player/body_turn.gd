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
const FRONT_SPEED: float = 10.0

var yaw: float = 0.0

var _following: bool = false
var _fronted: bool = false


## Faces the body straight at once, for a new or moved player.
func reset(look_yaw: float) -> void:
	yaw = look_yaw
	_following = false


## Something in front of the body turns with the look (a bike walked by its bars): the body goes round with it, quickly the
## first time and then without any lag, so that the arms are never left behind.
func hold_front(look_yaw: float, delta: float) -> void:
	if not _fronted:
		yaw = rotate_toward(yaw, look_yaw, FRONT_SPEED * delta)
		_fronted = absf(angle_difference(yaw, look_yaw)) < 0.01
	if _fronted:
		yaw = look_yaw
	_following = false


## Returns the head's twist: look direction minus body direction. `start` is how far the head turns alone before
## the body follows (less while something is held up in front, so the arm never reaches across the chest).
func step(look_yaw: float, moving: bool, delta: float, start: float = START_ANGLE) -> float:
	_fronted = false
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
