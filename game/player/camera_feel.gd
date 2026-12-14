extends Camera3D
## Field of view, head bob, camera shake and the exhausted sway (MOVEMENT_CONTROLS section 4).

const BOB_HEIGHT: float = 0.035
## Radians of bob phase per metre walked: about one step every 0.8 m.
const BOB_PER_METRE: float = 4.0
const SHAKE_OFFSET: float = 0.12
const SHAKE_DECAY: float = 1.5
const SWAY_ROLL: float = deg_to_rad(1.2)
const SWAY_SPEED: float = 4.0

@export var player: Player
@export var stamina: Stamina

var _bob_phase: float = 0.0
var _trauma: float = 0.0
var _sway_time: float = 0.0


func _process(delta: float) -> void:
	fov = player.fov_override if player.fov_override > 0.0 else Settings.field_of_view
	_update_bob(delta)
	_update_shake(delta)
	_sway_time += delta
	var is_swaying: bool = stamina.is_exhausted and Settings.camera_shake > 0.0
	rotation.z = sin(_sway_time * SWAY_SPEED) * SWAY_ROLL if is_swaying else 0.0


## Shakes the camera: 0.3 for a hard landing, 1.0 for something huge.
func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _update_bob(delta: float) -> void:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var target: float = 0.0
	if Settings.head_bob and player.is_on_floor() and speed > 0.5:
		_bob_phase = fmod(_bob_phase + speed * delta * BOB_PER_METRE, TAU)
		target = sin(_bob_phase) * BOB_HEIGHT
	position.y = move_toward(position.y, target, delta)


func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - SHAKE_DECAY * delta, 0.0)
	var strength: float = _trauma * _trauma * SHAKE_OFFSET * Settings.camera_shake
	h_offset = randf_range(-strength, strength)
	v_offset = randf_range(-strength, strength)
