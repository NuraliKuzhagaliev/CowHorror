class_name Flashlight
extends SpotLight3D
## Battery flashlight (docs/MOVEMENT_CONTROLS.md section 5).

## Seconds of light from a full battery.
const BATTERY_SECONDS: float = 480.0
const LOW_CHARGE: float = 0.15
const FULL_ENERGY: float = 4.0
const LOW_ENERGY: float = 2.2
const EMPTY_ENERGY: float = 1.2
const FULL_RANGE: float = 18.0
const EMPTY_RANGE: float = 4.0
const MONSTER_WARNING_DISTANCE: float = 10.0
const FLICKERS_PER_SECOND: float = 14.0
## Anything in this group makes the beam flicker when close.
const MONSTER_GROUP: StringName = &"monsters"

var is_on: bool = false
## True while hiding: the light cannot be switched on.
var locked_off: bool = false
## 1.0 is a full battery.
var charge: float = 1.0

var _flicker_time: float = 0.0


func _ready() -> void:
	visible = false
	_follow_quality()
	Settings.applied.connect(_follow_quality)
	# A teammate's flashlight never runs _process(), so it needs its brightness now.
	light_energy = FULL_ENERGY


func _follow_quality() -> void:
	shadow_enabled = Settings.flashlight_shadows()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flashlight"):
		set_on(not is_on)
		if not locked_off:
			Sfx.play_flat(self, "switch", -8.0)


func _process(delta: float) -> void:
	if not is_on:
		return
	drain(delta)
	_flicker_time += delta
	var is_empty: bool = is_zero_approx(charge)
	spot_range = EMPTY_RANGE if is_empty else FULL_RANGE
	var energy: float = FULL_ENERGY
	if is_empty:
		energy = EMPTY_ENERGY
	elif charge < LOW_CHARGE:
		energy = LOW_ENERGY
	if charge < LOW_CHARGE or is_monster_near():
		energy *= _flicker()
	light_energy = energy


func set_on(on: bool) -> void:
	is_on = on and not locked_off
	visible = is_on


func drain(seconds: float) -> void:
	charge = maxf(charge - seconds / BATTERY_SECONDS, 0.0)


func is_monster_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(MONSTER_GROUP):
		var monster: Node3D = node as Node3D
		if monster != null and global_position.distance_to(monster.global_position) <= MONSTER_WARNING_DISTANCE:
			return true
	return false


## An uneven on/off pattern that changes several times a second.
func _flicker() -> float:
	var step: int = int(_flicker_time * FLICKERS_PER_SECOND)
	return 0.25 if hash(step) % 3 == 0 else 1.0
