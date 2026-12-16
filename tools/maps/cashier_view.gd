extends Node
## Frames of the cashier: from the customer's side, from the side at the key press, and talking.
## godot --path . --resolution 960x540 res://tools/maps/cashier_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _camera: Camera3D
var _prefix: String
var _station: Node3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	level.cut_to_far()
	_camera = Camera3D.new()
	_camera.fov = 65.0
	add_child(_camera)
	await _wait(5.0)
	level.story.set_physics_process(false)
	var cashier: CashierNpc = level.story.cashier
	_station = level.get_node(^"RiversideFar") as Node3D
	await _shot("a_customer", Vector3(1581.3, 10.8, -97.6), Vector3(1581.75, 10.45, -100.0))
	await _shot("b_room", Vector3(1579.6, 11.0, -97.8), Vector3(1582.0, 10.2, -100.0))
	for moment: Array in [["c_press_side", CashierNpc.CLIP_COUNTER, CashierNpc.PRESS_AT],
			["d_talk", CashierNpc.CLIP_TALK, 1.5]]:
		cashier.animation.play(moment[1])
		cashier.animation.seek(float(moment[2]), true)
		cashier.animation.pause()
		if str(moment[0]) == "c_press_side":
			await _shot(str(moment[0]), Vector3(1580.3, 10.7, -99.7), Vector3(1581.9, 10.2, -99.55))
		else:
			await _shot(str(moment[0]), Vector3(1581.5, 10.8, -97.9), Vector3(1581.75, 10.5, -100.0))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = _station.to_global(from)
	_camera.look_at(_station.to_global(to))
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
