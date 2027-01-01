class_name Stamina
extends Node
## Stamina pool with the exhausted state (docs/MOVEMENT_CONTROLS.md section 3).

## Emitted once when stamina hits zero. The noise system will listen to it.
signal exhausted

const MAXIMUM: float = 100.0
## Standing on the pedals (BikeDash) is paid for by the legs, not by the breath: nobody pants for it, and whoever gets off has
## all their breath for running. It lasts as long as a run on foot does, and comes back as the breath does (`legs_last`; the
## owner, 2027-01-01: 22 seconds were too long, "the same as when you run").

@export var drain_per_second: float = 14.0
@export var regeneration_per_second: float = 20.0
@export var regeneration_delay: float = 1.2
## Stamina needed before sprinting is allowed again after running out.
@export var recovery_threshold: float = 35.0
## Heavy breathing (`winded`) starts only after this many seconds of sprinting without a break (the owner, 2026-12-21).
@export var winded_after: float = 7.0
## Being winded ends once stamina is back above this share of the pool.
@export var winded_until: float = 0.7

var value: float = MAXIMUM
var is_exhausted: bool = false
## Out of breath: after `winded_after` s of non-stop sprinting, or after holding the breath until it ran out. The
## breathing sound and its gasps follow this, not the bare stamina number.
var is_winded: bool = false
## Seconds of the sprint going on now (0 when not sprinting).
var run_seconds: float = 0.0
## How rested the legs are (0 to 1), and whether they are spent for the moment.
var legs: float = 1.0
var are_legs_spent: bool = false
var _legs_idle: float = 0.0

## A snack's work (ItemData.haste, ItemData.thrift): how much and for how many seconds more.
var _haste: float = 0.0
var _haste_left: float = 0.0
var _thrift: float = 0.0
var _thrift_left: float = 0.0
## Kurt keeps the mouth dry and shut (ItemData.hush). The host keeps it too, on its copy of the player: it decides how
## far a gasp is heard.
var _hush: float = 0.0
var _hush_left: float = 0.0
var _since_last_use: float = 0.0
var _running: bool = false


func _process(delta: float) -> void:
	_hush_left = maxf(_hush_left - delta, 0.0)


## Advances time by delta seconds. is_draining is true while the player sprints.
func tick(delta: float, is_draining: bool) -> void:
	_haste_left = maxf(_haste_left - delta, 0.0)
	_thrift_left = maxf(_thrift_left - delta, 0.0)
	if is_draining and not is_exhausted:
		_running = true
		run_seconds += delta
		if run_seconds >= winded_after:
			is_winded = true
		spend(drain_per_second * thrift_factor() * delta)
		return
	_running = false
	run_seconds = 0.0
	if is_winded and value >= MAXIMUM * winded_until:
		is_winded = false
	_since_last_use += delta
	if _since_last_use < regeneration_delay:
		return
	value = minf(value + regeneration_per_second * delta, MAXIMUM)
	if value >= recovery_threshold:
		is_exhausted = false


## In the saddle, by delta seconds: `is_dashing` while they stand on the pedals.
func tick_legs(delta: float, is_dashing: bool) -> void:
	if is_dashing:
		_legs_idle = 0.0
		legs = maxf(legs - delta * thrift_factor() / legs_last(), 0.0)
		are_legs_spent = are_legs_spent or legs <= 0.0
		return
	_legs_idle += delta
	if _legs_idle >= regeneration_delay:
		legs = minf(legs + delta * regeneration_per_second / MAXIMUM, 1.0)
	if legs >= recovery_threshold / MAXIMUM:
		are_legs_spent = false


## How long rested legs stand on the pedals: the seconds of a run from a full breath.
func legs_last() -> float:
	return MAXIMUM / drain_per_second


## Gives stamina back at once (a hot coffee). Lifts the exhausted state when the pool is above the recovery bar.
func add(amount: float) -> void:
	if amount <= 0.0 or not is_finite(amount):
		return
	value = minf(value + amount, MAXIMUM)
	if value >= recovery_threshold:
		is_exhausted = false
	if value >= MAXIMUM * winded_until:
		is_winded = false


## Something eaten: this much faster on foot, and the sprint this much cheaper, each for its own time. The same snack
## again starts the time anew; it never adds up.
func feed(haste: float, haste_seconds: float, thrift: float, thrift_seconds: float) -> void:
	if haste > 0.0 and haste_seconds > 0.0:
		_haste = haste
		_haste_left = haste_seconds
	if thrift > 0.0 and thrift_seconds > 0.0:
		_thrift = minf(thrift, 1.0)
		_thrift_left = thrift_seconds


func forget_snacks() -> void:
	_haste_left = 0.0
	_thrift_left = 0.0
	_hush_left = 0.0


## The breath is this share quieter for so many seconds. The same again starts the time anew.
func quieten(share: float, seconds: float) -> void:
	if share > 0.0 and seconds > 0.0 and is_finite(share) and is_finite(seconds):
		_hush = minf(share, 1.0)
		_hush_left = seconds


## How loud the breathing is, and how far it is heard, against the usual (1).
func breath_factor() -> float:
	return 1.0 - _hush if _hush_left > 0.0 else 1.0


func haste_factor() -> float:
	return 1.0 + _haste if _haste_left > 0.0 else 1.0


func thrift_factor() -> float:
	return 1.0 - _thrift if _thrift_left > 0.0 else 1.0


## Takes a one-off cost, such as a jump.
func spend(amount: float) -> void:
	_since_last_use = 0.0
	value = maxf(value - amount, 0.0)
	if value <= 0.0 and not is_exhausted:
		is_exhausted = true
		# Run dry by a short dash and jumps is no reason to pant; held breath that ran out is.
		if not _running:
			is_winded = true
		exhausted.emit()
