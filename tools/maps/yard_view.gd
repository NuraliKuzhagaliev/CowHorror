extends Node
## Frames of the petrol station's yard and the road by it, to see where things stand.
## godot --path . --resolution 960x540 res://tools/maps/yard_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _camera: Camera3D
var _prefix: String
var _station: Node3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	add_child(_camera)
	await _wait(1.0)
	level.story.set_physics_process(false)
	_station = level.get_node(^"RiversideFar") as Node3D
	# By daylight-like evening, so that shapes can be read.
	await _shot("a_top", Vector3(1575.0, 45.0, -96.0), Vector3(1575.0, 9.0, -100.0))
	await _shot("b_from_road", Vector3(1556.0, 14.0, -80.0), Vector3(1576.0, 10.0, -101.0))
	await _shot("c_front", Vector3(1570.0, 11.2, -84.0), Vector3(1582.0, 10.0, -101.0))
	await _shot("d_side", Vector3(1590.0, 12.0, -82.0), Vector3(1574.0, 9.5, -100.0))
	await _shot("e_parking", Vector3(1558.0, 11.5, -104.0), Vector3(1570.0, 9.5, -96.0))
	await _shot("f_east", Vector3(1592.0, 11.6, -93.0), Vector3(1586.0, 9.6, -100.0))
	await _shot("g_back", Vector3(1584.5, 11.8, -114.0), Vector3(1577.0, 9.4, -108.0))
	await _shot("h_front", Vector3(1578.0, 11.0, -92.0), Vector3(1582.0, 9.7, -96.0))
	# The time of day the team is really here.
	level.set_night(true)
	await _shot("n_east", Vector3(1589.0, 10.8, -96.0), Vector3(1586.0, 9.5, -99.5))
	await _shot("n_tyres", Vector3(1588.5, 10.9, -103.0), Vector3(1586.0, 9.4, -102.0))
	await _shot("n_back", Vector3(1579.0, 11.0, -112.0), Vector3(1578.0, 9.4, -108.5))
	await _shot("n_front", Vector3(1584.0, 10.9, -92.8), Vector3(1581.5, 9.6, -96.0))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = _station.to_global(from)
	_camera.look_at(_station.to_global(to), Vector3.UP if name_of != "a_top" else Vector3.FORWARD)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
