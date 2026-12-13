class_name Ch5ChaseCow
extends Node3D
## Zorka as the car chase and the bridge see her: the real model and bell, moved by the chase
## director (host) and shown by everyone. It is not in the "monsters" group, so the Director and
## the vehicle's own ramming ignore it. The hitbox is hit by the flare pistol's ray (on_stunned).

const MODEL: PackedScene = preload("res://assets/models/creatures/zorka.glb")
const SOUND_PATH: String = "res://assets/audio/sfx/cow_%s.wav"
const BELL_EVERY: float = 0.4

## Host only: a flare hit her.
signal flared

var running: bool = true

var _hitbox: AnimatableBody3D
var _bell: AudioStreamPlayer3D
var _bellow: AudioStreamPlayer3D
var _bell_clock: float = 0.0
var _target: Transform3D
var _has_target: bool = false


func _ready() -> void:
	var model: Node3D = PsxMaterial.spawn(MODEL)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.QUADRUPED)
	_hitbox = AnimatableBody3D.new()
	_hitbox.collision_layer = 1 << 3
	_hitbox.collision_mask = 0
	_hitbox.sync_to_physics = false
	var shape: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = Vector3(1.8, 1.7, 3.2)
	shape.shape = bounds
	shape.position.y = 0.85
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_bell = _make_sound("bell", 0.0)
	_bellow = _make_sound("bellow", 4.0)


func _process(delta: float) -> void:
	if _has_target:
		global_transform = global_transform.interpolate_with(_target, clampf(delta * 14.0, 0.0, 1.0))
	_bell_clock -= delta
	if running and _bell_clock <= 0.0:
		_bell_clock = BELL_EVERY
		_bell.pitch_scale = randf_range(0.92, 1.08)
		_bell.play()


## Every peer: the place the director put her.
func set_target(where: Transform3D, snap: bool = false) -> void:
	_target = where
	_has_target = true
	if snap:
		global_transform = where


func bellow() -> void:
	_bellow.play()


## One bell and nothing else (under the water).
func ring_once(pitch: float) -> void:
	_bell.pitch_scale = pitch
	_bell.volume_db = -8.0
	_bell.play()


## The flare pistol's ray found her.
func on_stunned(_seconds: float) -> void:
	flared.emit()


func _make_sound(sound: String, volume: float) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = load(SOUND_PATH % sound) as AudioStream
	player.bus = Settings.BUS_SFX
	player.unit_size = 8.0
	player.max_distance = 60.0
	player.volume_db = volume
	player.position = Vector3(0.0, 1.4, 0.0)
	add_child(player)
	return player
