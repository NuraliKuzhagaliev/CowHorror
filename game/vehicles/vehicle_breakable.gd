class_name VehicleBreakable
extends StaticBody3D
## A chained gate or a fence that a vehicle can smash (docs/story/NEW_MECHANICS.md M10.9). It breaks when something hits
## it at `min_speed` or more; the vehicle loses `damage` and keeps most of its speed. Stateful: a broken gate stays
## broken after a reload. The vehicle reports the hit (`Vehicle._on_gate_hit`), the host decides (`try_break`).

## The gate broke (on every peer).
signal broken

const FALL_SECONDS: float = 0.6
const BANG_RADIUS: float = 30.0
## A vehicle that smashes through keeps this share of its speed.
const SPEED_KEPT: float = 0.7

@export var min_speed: float = 5.0
@export var damage: float = 10.0

var is_broken: bool = false


func _ready() -> void:
	add_to_group(&"stateful")
	add_to_group(&"breakables")


## The speed a vehicle goes on with after a hit of `min_speed` or more.
func speed_after(speed: float) -> float:
	return speed * SPEED_KEPT


## Host only: a vehicle hits this at `speed` m/s. Returns true when the hit broke it.
func try_break(speed: float) -> bool:
	if not multiplayer.is_server() or is_broken or speed < min_speed:
		return false
	_apply_broken.rpc(true)
	NoiseSystem.report(global_position, BANG_RADIUS, NoiseSystem.Kind.ENGINE)
	return true


func get_state() -> Dictionary:
	return {"broken": is_broken}


## Host only (a checkpoint reload).
func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_broken.rpc(str(state.get("broken", false)) == "true")


@rpc("authority", "call_local", "reliable")
func _apply_broken(value: bool) -> void:
	if value == is_broken:
		return
	is_broken = value
	collision_layer = 0 if value else 1
	if not value:
		visible = true
		rotation.x = 0.0
		return
	broken.emit()
	Sfx.play_at(self, "slam_metal", global_position, 3.0, 0.8, BANG_RADIUS)
	if not is_inside_tree() or not visible:
		visible = false
		return
	# The leaves fall forward over 0.6 s, then the wreck is hidden.
	var tween: Tween = create_tween()
	tween.tween_property(self, "rotation:x", deg_to_rad(80.0), FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: visible = not is_broken)
