class_name ScareWarmUp
extends Node3D
## Everything a scare of the farm is drawn with is drawn once while the level is loading, behind the loading picture and before nobody's eyes:
## the first frame of a face must not be the frame in which the graphics card gets to know it.

const FRAMES: int = 12
const AHEAD: float = 3.0

var _left: int = FRAMES
var _shown: Node3D
var _lamp: SpotLight3D


## `model` stays whose it is; it is put before the camera, no bigger than a hair, and hidden again.
static func show_once(level: Node3D, model: Node3D) -> void:
	var one: ScareWarmUp = ScareWarmUp.new()
	one.name = "WarmUp" + model.name
	one._shown = model
	level.add_child(one)


func _ready() -> void:
	_lamp = SpotLight3D.new()
	_lamp.spot_range = 2.0
	_lamp.light_energy = 0.01
	add_child(_lamp)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_left -= 1
	if _left <= 0 or not is_instance_valid(_shown):
		if is_instance_valid(_shown):
			_shown.visible = false
			_shown.scale = Vector3.ONE
		queue_free()
		return
	var view: Transform3D = camera.global_transform
	_shown.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.004), view.origin - view.basis.z * AHEAD)
	_shown.visible = true
	_lamp.global_position = view.origin
