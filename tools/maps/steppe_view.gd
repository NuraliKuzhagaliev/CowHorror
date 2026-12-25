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
	story.set_physics_process(false)
	await _shot("a_start", _on_ground(_m("spawn_loc03") + Vector3(-4.0, 0.0, 0.0)) + Vector3.UP * 1.7, _m("marker_bikes_parked") + Vector3(0.0, 1.0, 0.0))
	for index: int in [3, 6, 9]:
		var on_the_way: Vector3 = _m("path_road_%02d" % index)
		await _shot("a%d_road" % index, _on_ground(on_the_way) + Vector3.UP * 1.5, _on_ground(on_the_way + Vector3.RIGHT * 25.0) + Vector3.UP * 1.2)
	for share: Array in [["0", RoadFog.THICK], ["half", RoadFog.closed_by_repair(0.5)], ["all", RoadFog.closed_by_repair(1.0)]]:
		story.fog.clear_to(float(share[1]), 0.0)
		await _shot("b_bikes_%s" % share[0], _m("marker_bikes_parked") + Vector3(-5.0, 1.6, -1.0), _m("marker_bikes_parked") + Vector3(0.0, 0.8, 0.0))
		await _shot("b_tree_%s" % share[0], _m("marker_bikes_parked") + Vector3(0.0, 1.6, 0.0), _m("marker_tree_evidence") + Vector3(0.0, 1.0, 0.0))
	story.loss.skip_to_end()
	story.clues.show_clues()
	story.fog.clear_to(RoadFog.CLEAR_TREE, 0.0)
	await _shot("c_tree", _m("marker_bikes_parked") + Vector3(0.0, 1.6, 5.0), _m("marker_tree_evidence") + Vector3(0.0, 2.0, 0.0))
	story.fog.clear_to(RoadFog.CLEAR_TAPE, 0.0)
	await _shot("d_evidence", _m("marker_tree_evidence") + Vector3(-4.5, 2.2, -5.5), _m("marker_tree_evidence"))
	await _shot("d2_camcorder", story.clues.camera_at + Vector3(-0.15, 0.45, -0.35), story.clues.camera_at)
	await _shot("d3_backpack", _m("event_tree_backpack") + Vector3(-1.4, 1.3, -1.4), _m("event_tree_backpack") + Vector3(0.0, 0.1, 0.0))
	story.reveal.show_done()
	for step: int in 150:
		story.reveal.keep_her()
		await get_tree().physics_frame
	print("COW legs %.1f at %s, tentacles %s" % [story.cow.leg_length, story.cow.global_position, story.cow.is_in_tentacle_form()])
	await _shot("e_behind_them", _m("marker_group_wait") + Vector3(4.0, 1.7, 0.0), _m("marker_cow_stage4") + Vector3(0.0, 4.5, 0.0))
	await _shot("f_cow_close", _m("marker_cow_stage4") + Vector3(13.0, 2.0, 2.5), _m("marker_cow_stage4") + Vector3(0.0, 4.4, 0.0))
	story.stage.cut()
	story.fog.clear_to(RoadFog.CLEAR_ALL, 0.0)
	await _shot("g2_herd_close", _m("marker_herd_cow_05") + Vector3(-7.0, 2.2, -4.0), _m("marker_herd_cow_05") + Vector3(0.0, 1.0, 0.0))
	await _shot("g_herd", _m("trigger_herd_warn") + Vector3(-18.0, 2.0, 0.5), _m("marker_herd_transform") + Vector3(0.0, 1.2, 0.0))
	await _shot("h_swath", _m("path_swath_01") + Vector3(0.0, 3.0, -4.0), _m("path_swath_04") + Vector3(0.0, 1.0, 0.0))
	story.fog.hand_over(0.0)
	await _wait(0.1)
	await _shot("i_corn", _m("trigger_field_enter") + Vector3(0.0, 1.5, 0.0), _m("path_field_guide_02") + Vector3(0.0, 1.5, 0.0))
	for index: int in [3, 10, 16, 19]:
		var at: Vector3 = _on_ground(_m("path_field_guide_%02d" % index)) + Vector3.UP * 1.6
		await _shot("i%02d_lights" % index, at, _m("path_field_guide_%02d" % (index + 1)) + Vector3.UP * 1.6)
	get_tree().quit()


func _m(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.steppe, name_of)


func _on_ground(at: Vector3) -> Vector3:
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 6.0, 1))
	return hit["position"] as Vector3 if not hit.is_empty() else at


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	# Not on its way there from the last place.
	_camera.reset_physics_interpolation()
	_player.global_position = from + Vector3(0.0, 40.0, 0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
