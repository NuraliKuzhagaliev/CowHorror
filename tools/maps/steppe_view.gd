extends Node
## Frames of the steppe level at night, from where the players are.
## godot --path . --resolution 960x540 res://tools/maps/steppe_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _camera: Camera3D
var _prefix: String
var _player: Player


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	await _wait(2.0)
	var story: SteppeStory = _level.story
	var steppe: Node3D = _level.steppe
	await _shot("a_start", _m("spawn_loc03") + Vector3(-4.0, 1.7, 0.0), _m("marker_bikes_parked") + Vector3(0.0, 1.0, 0.0))
	await _shot("b_bikes", _m("marker_bikes_parked") + Vector3(-5.0, 2.2, -1.0), _m("marker_bikes_parked") + Vector3(0.0, 0.8, 0.0))
	await _shot("c_tree", _m("marker_slide_bottom_04") + Vector3(-2.0, 2.0, 6.0), _m("marker_tree_evidence") + Vector3(0.0, 3.0, 0.0))
	await _shot("d_evidence", _m("marker_tree_evidence") + Vector3(-3.0, 2.0, -3.5), _m("marker_tree_evidence"))
	story.clues.show_clues()
	await _wait(0.5)
	await _shot("d2_clues", _m("marker_tree_evidence") + Vector3(-3.0, 2.0, -3.5), _m("marker_tree_evidence"))
	story._show_cow(_m("marker_cow_silhouette"), _m("marker_bikes_parked"))
	await _wait(0.5)
	await _shot("e_silhouette", _m("marker_bikes_parked") + Vector3(-4.0, 1.7, -1.0), _m("marker_cow_silhouette") + Vector3(0.0, 1.5, 0.0))
	story._show_cow(_m("marker_cow_watch_01"), _m("marker_tree_evidence"))
	await _wait(0.5)
	await _shot("f_hill", _m("marker_tree_evidence") + Vector3(-6.0, 2.0, -4.0), _m("marker_cow_watch_01") + Vector3(0.0, 2.0, 0.0))
	await _shot("f2_cow_close", _m("marker_cow_watch_01") + Vector3(-9.0, 2.0, -5.0), _m("marker_cow_watch_01") + Vector3(0.0, 1.4, 0.0))
	story._hide_cow()
	await _shot("g2_herd_close", _m("marker_herd_cow_05") + Vector3(-7.0, 2.2, -4.0), _m("marker_herd_cow_05") + Vector3(0.0, 1.0, 0.0))
	await _shot("g_herd", _m("trigger_herd_warn") + Vector3(-18.0, 2.0, 0.5), _m("marker_herd_transform") + Vector3(0.0, 1.2, 0.0))
	await _shot("h_swath", _m("path_swath_01") + Vector3(0.0, 3.0, -4.0), _m("path_swath_04") + Vector3(0.0, 1.0, 0.0))
	await _shot("i_corn", _m("trigger_field_enter") + Vector3(0.0, 1.5, 0.0), _m("path_field_guide_02") + Vector3(0.0, 1.5, 0.0))
	await _shot("j_farm", _m("path_field_guide_06") + Vector3(0.0, 1.6, 0.0), _m("marker_field_to_farm") + Vector3(0.0, 2.0, 8.0))
	get_tree().quit()


func _m(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.steppe, name_of)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	_player.global_position = from + Vector3(0.0, 40.0, 0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
