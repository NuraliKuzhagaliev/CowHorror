class_name LoadFeel
extends RefCounted
## A heavy thing in the hands, in the view of whoever carries it: the knees give as it comes off the ground, and each step
## goes a little deeper and to the side. CameraFeel adds it on top of its own. As calm as the settings ask for.

## The knees' spring: about 0.4 s to go down and be back.
const KNEES: float = 15.0
const KNEES_DAMPING: float = 0.55
## So much faster than its depth times the spring the first push has to be, to get that deep.
const PUSH: float = 2.0
const LONGEST_STEP: float = 1.0 / 120.0
## The steps under a load: deeper by this (metres either way), and rolling (radians), at a full walk.
const STEP_DEEPER: float = 0.0075
const STEP_ROLL: float = deg_to_rad(0.4)
const FULL_WALK: float = 2.4
const COMES_IN: float = 5.0

## Metres the view is lower, and radians it rolls.
var dip: float = 0.0
var roll: float = 0.0

var _down: float = 0.0
var _speed: float = 0.0
var _walks: float = 0.0
var _last_phase: float = 0.0
var _side: float = 1.0


func nod(metres: float) -> void:
	_speed -= metres * KNEES * PUSH


## One drawn frame; `phase` is the one of the head bob (0 to TAU for a step), so that both go with the same foot.
func step(player: Player, phase: float, delta: float) -> void:
	var steps: int = maxi(ceili(delta / LONGEST_STEP), 1)
	var part: float = delta / steps
	for i: int in steps:
		_speed -= (_down * KNEES * KNEES + _speed * 2.0 * KNEES_DAMPING * KNEES) * part
		_down += _speed * part
	var held: WorldItem = player.inventory.held_item() if player.inventory != null else null
	var bears: bool = held != null and held.helper_id == 0 and ItemMatter.is_a_lift(held.data)
	var pace: float = Vector2(player.velocity.x, player.velocity.z).length() if player.is_on_floor() and player.vehicle == null else 0.0
	_walks = lerpf(_walks, clampf(pace / FULL_WALK, 0.0, 1.0) if bears and Settings.head_bob else 0.0, 1.0 - exp(-COMES_IN * delta))
	dip = _down * Settings.camera_shake + sin(phase) * STEP_DEEPER * _walks
	if absf(phase - _last_phase) > PI:
		_side = -_side
	_last_phase = phase
	roll = sin(phase * 0.5) * STEP_ROLL * _side * _walks
