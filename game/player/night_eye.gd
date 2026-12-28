class_name NightEye
extends Node3D
## NightShot really sees in the dark: while it is on, the owner's own camera has its own air with much more light in it and
## an infrared lamp beside it. Only on the peer of the one who looks through the camcorder; nobody else is lit by it.

const AMBIENT: Color = Color(0.62, 0.78, 0.70)
const AMBIENT_ENERGY: float = 0.62
const SKY_SHARE: float = 0.1
const LAMP_ENERGY: float = 2.3
const LAMP_RANGE: float = 21.0
const LAMP_ANGLE: float = 42.0
## The level's air changes (fog, dawn): it is looked at again this often.
const REFRESH_EVERY: float = 0.25
const FADE_IN: float = 4.0
const FADE_OUT: float = 6.0

## 0 off, 1 fully on.
var amount: float = 0.0
var is_on: bool = false
## How much NightShot is left (0..1): the lamp sinks at the end.
var charge: float = 1.0

var _camera: Camera3D
var _before: Environment
var _air: Environment
var _lamp: SpotLight3D
var _clock: float = 0.0


static func create(camera: Camera3D) -> NightEye:
	var eye: NightEye = NightEye.new()
	eye.name = "NightEye"
	eye._camera = camera
	camera.add_child(eye)
	return eye


func _ready() -> void:
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(0.85, 1.0, 0.9)
	_lamp.spot_range = LAMP_RANGE
	_lamp.spot_angle = LAMP_ANGLE
	_lamp.spot_angle_attenuation = 0.8
	_lamp.spot_attenuation = 0.5
	_lamp.shadow_enabled = false
	_lamp.visible = false
	add_child(_lamp)


func _exit_tree() -> void:
	_give_back()


func _process(delta: float) -> void:
	amount = move_toward(amount, 1.0 if is_on else 0.0, delta * (FADE_IN if is_on else FADE_OUT))
	_lamp.visible = amount > 0.0
	if amount <= 0.0:
		_give_back()
		return
	# It needs no light of the sky: the walls of a room are nothing to it.
	Settings.set_shader(&"room_off", amount)
	_lamp.light_energy = LAMP_ENERGY * amount * (0.4 + 0.6 * clampf(charge * 5.0, 0.0, 1.0))
	_clock -= delta
	if _clock <= 0.0 or is_on != (amount >= 1.0):
		_clock = REFRESH_EVERY
		_take_air()


func _take_air() -> void:
	if _air == null:
		_before = _camera.environment
	var source: Environment = _before if _before != null else _camera.get_world_3d().environment
	if source == null:
		return
	_air = source.duplicate() as Environment
	_air.ambient_light_color = source.ambient_light_color.lerp(AMBIENT, amount)
	_air.ambient_light_energy = lerpf(source.ambient_light_energy, AMBIENT_ENERGY, amount)
	_air.ambient_light_sky_contribution = lerpf(source.ambient_light_sky_contribution, SKY_SHARE, amount)
	_camera.environment = _air


func _give_back() -> void:
	if _air != null:
		Settings.set_shader(&"room_off", 0.0)
	if _air != null and is_instance_valid(_camera):
		_camera.environment = _before
	_air = null
	_before = null
