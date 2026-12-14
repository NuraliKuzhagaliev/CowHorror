class_name Stamina
extends Node
## Stamina pool with the exhausted state (docs/MOVEMENT_CONTROLS.md section 3).

## Emitted once when stamina hits zero. The noise system will listen to it.
signal exhausted

const MAXIMUM: float = 100.0

@export var drain_per_second: float = 14.0
@export var regeneration_per_second: float = 20.0
@export var regeneration_delay: float = 1.2
## Stamina needed before sprinting is allowed again after running out.
@export var recovery_threshold: float = 35.0

var value: float = MAXIMUM
var is_exhausted: bool = false

var _since_last_use: float = 0.0


## Advances time by delta seconds. is_draining is true while the player sprints.
func tick(delta: float, is_draining: bool) -> void:
	if is_draining and not is_exhausted:
		spend(drain_per_second * delta)
		return
	_since_last_use += delta
	if _since_last_use < regeneration_delay:
		return
	value = minf(value + regeneration_per_second * delta, MAXIMUM)
	if value >= recovery_threshold:
		is_exhausted = false


## Gives stamina back at once (a hot coffee). Lifts the exhausted state when the pool is above the recovery bar.
func add(amount: float) -> void:
	if amount <= 0.0 or not is_finite(amount):
		return
	value = minf(value + amount, MAXIMUM)
	if value >= recovery_threshold:
		is_exhausted = false


## Takes a one-off cost, such as a jump.
func spend(amount: float) -> void:
	_since_last_use = 0.0
	value = maxf(value - amount, 0.0)
	if value <= 0.0 and not is_exhausted:
		is_exhausted = true
		exhausted.emit()
