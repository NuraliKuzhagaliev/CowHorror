extends Node
## Frames looking off the two open ends of the road: the end of the evening location and the start of the night one.
## godot --path . --resolution 960x540 res://tools/maps/edge_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _camera: Camera3D
var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_camera = Camera3D.new()
	_camera.far = 900.0
	add_child(_camera)
	await _wait(2.0)
	level.story.set_physics_process(false)
	var end: Vector3 = RiversideKit.ROUTE[-1]
	await _shot("a_end", Vector3(end.x, 2.0, 70.0), Vector3(end.x, 1.0, -60.0))
	await _shot("b_end_high", Vector3(end.x, 25.0, 110.0), Vector3(end.x, 0.0, -40.0))
	level.cut_to_far()
	await _wait(5.0)
	var start: Vector3 = RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)
	await _shot("c_back", start + Vector3(0.0, 1.8, -8.0), start + Vector3(0.0, 1.0, 30.0))
	await _shot("d_back_high", start + Vector3(0.0, 20.0, -20.0), start + Vector3(0.0, 0.0, 25.0))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
