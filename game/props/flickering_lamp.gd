class_name FlickeringLamp
extends Node3D
## A ceiling tube with a bad ballast: it hums, stutters and sometimes goes out for a moment.
## Everything is built here (fixture, tube, light, sounds), so a lamp is one node to place.
## It is only presentation: each peer runs its own copy from its own clock, nothing is sent.
##
## The look comes from FlickerPattern. The sound follows the light: a steady buzz that sags
## with the level, a short zzt when the tube drops out and a tick when it catches again.

const BUZZ: String = "res://assets/audio/sfx/synth/lamp/lamp_buzz_01.wav"
const STUTTER: String = "res://assets/audio/sfx/synth/lamp/lamp_stutter.tres"
const TICK: String = "res://assets/audio/sfx/synth/lamp/lamp_tick.tres"
const DIE: String = "res://assets/audio/sfx/synth/lamp/lamp_die.tres"

const TUBE_COLOR: Color = Color(0.82, 1.0, 0.9)
const OFF_COLOR: Color = Color(0.07, 0.09, 0.08)
## How quickly the tube follows the schedule: the phosphor lags a little behind the mains.
const FOLLOW_SPEED: float = 28.0
## A drop-out shorter than this makes no tick when the tube catches again.
const MIN_OUT_FOR_TICK: float = 0.1

## Different lamps in one room should not blink together: give each its own number.
@export var seed_offset: int = 0
@export var lit: bool = true:
	set(value):
		lit = value
		if is_node_ready():
			_apply_lit()
@export var energy: float = 4.5
@export var light_color: Color = Color(0.78, 1.0, 0.88)
@export var reach: float = 7.0
## Reduce the flicker to slow, shallow changes. Follows the Clean preset unless set by hand.
@export var follow_clean_preset: bool = true
@export var buzz_volume_db: float = 4.0

var level: float = 1.0
var _pattern: FlickerPattern
var _clock: float = 0.0
var _tube_material: StandardMaterial3D
var _spot: SpotLight3D
var _fill: OmniLight3D
var _buzz: AudioStreamPlayer3D
var _effects: AudioStreamPlayer3D
var _was_out: bool = false
var _out_since: float = 0.0


func _ready() -> void:
	_pattern = FlickerPattern.new(hash(String(name)) + seed_offset, _reduced())
	_clock = float(seed_offset) * 1.7
	_build_fixture()
	_build_lights()
	_build_sound()
	_apply_lit()


func _process(delta: float) -> void:
	_clock += delta
	var target: float = _pattern.level_at(_clock)
	if target >= 1.0:
		# A steady tube still shimmers a little.
		target = 0.96 + 0.04 * sin(_clock * TAU * 3.1)
	level = move_toward(level, target, delta * FOLLOW_SPEED)
	_show(level)
	_react_to_out(_pattern.is_out(_clock), delta)


## Switch the lamp off for good with the dying sound (a fuse, a monster); it stays dark.
func die() -> void:
	if not lit:
		return
	lit = false
	_play_effect(DIE)


func _reduced() -> bool:
	return follow_clean_preset and Settings.camera_shake <= 0.0 and not Settings.head_bob


func _build_fixture() -> void:
	var housing: MeshInstance3D = MeshInstance3D.new()
	housing.name = "Housing"
	var housing_mesh: BoxMesh = BoxMesh.new()
	housing_mesh.size = Vector3(1.3, 0.07, 0.2)
	var housing_material: StandardMaterial3D = StandardMaterial3D.new()
	housing_material.albedo_color = Color(0.32, 0.33, 0.31)
	housing_material.roughness = 0.9
	housing_mesh.material = housing_material
	housing.mesh = housing_mesh
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(housing)
	var tube: MeshInstance3D = MeshInstance3D.new()
	tube.name = "Tube"
	var tube_mesh: BoxMesh = BoxMesh.new()
	tube_mesh.size = Vector3(1.18, 0.045, 0.07)
	_tube_material = StandardMaterial3D.new()
	_tube_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tube_material.disable_fog = true
	tube_mesh.material = _tube_material
	tube.mesh = tube_mesh
	tube.position = Vector3(0.0, -0.055, 0.0)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tube)


func _build_lights() -> void:
	_spot = SpotLight3D.new()
	_spot.name = "Pool"
	_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_spot.position = Vector3(0.0, -0.08, 0.0)
	_spot.spot_angle = 70.0
	_spot.spot_range = reach
	_spot.spot_attenuation = 0.9
	_spot.light_color = light_color
	_spot.shadow_enabled = Settings.flashlight_shadows()
	# The tube is a long thin source, not a bulb: a slight bias keeps the shadows clean.
	_spot.shadow_normal_bias = 1.5
	add_child(_spot)
	_fill = OmniLight3D.new()
	_fill.name = "Fill"
	_fill.position = Vector3(0.0, -0.3, 0.0)
	_fill.omni_range = reach * 0.8
	_fill.light_color = light_color
	_fill.shadow_enabled = false
	add_child(_fill)


func _build_sound() -> void:
	_buzz = _make_speaker("Buzz", 3.0, reach * 1.8)
	var loop: AudioStream = _load_stream(BUZZ)
	if loop != null:
		_buzz.stream = loop
	_effects = _make_speaker("Effects", 4.0, reach * 2.5)


func _make_speaker(speaker_name: String, unit: float, max_range: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.name = speaker_name
	speaker.bus = Settings.BUS_SFX
	speaker.unit_size = unit
	speaker.max_distance = max_range
	speaker.position = Vector3(0.0, -0.1, 0.0)
	add_child(speaker)
	return speaker


func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("FlickeringLamp: missing sound %s" % path)
		return null
	return load(path) as AudioStream


func _apply_lit() -> void:
	set_process(lit)
	if _buzz == null:
		return
	if lit:
		_was_out = false
		if _buzz.stream != null and not _buzz.playing:
			_buzz.play(randf() * 3.0)
	else:
		_buzz.stop()
		level = 0.0
		_show(0.0)


func _show(value: float) -> void:
	var shown: float = clampf(value, 0.0, 1.0)
	_tube_material.albedo_color = OFF_COLOR.lerp(TUBE_COLOR, shown)
	_spot.light_energy = energy * shown
	_fill.light_energy = energy * 0.2 * shown
	_spot.visible = shown > 0.01
	_fill.visible = _spot.visible
	if _buzz.stream != null:
		_buzz.volume_db = buzz_volume_db + lerpf(-34.0, 0.0, shown)
		_buzz.pitch_scale = lerpf(0.88, 1.0, shown)


func _react_to_out(out: bool, delta: float) -> void:
	if out and not _was_out:
		_out_since = 0.0
		_play_effect(STUTTER)
	elif out:
		_out_since += delta
	elif _was_out and _out_since >= MIN_OUT_FOR_TICK:
		_play_effect(TICK)
	_was_out = out


func _play_effect(path: String) -> void:
	var heard: AudioStream = _load_stream(path)
	if heard == null:
		return
	_effects.stream = heard
	_effects.play()
