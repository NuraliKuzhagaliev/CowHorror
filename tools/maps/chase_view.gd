extends Node
## Frames of the cow under the lamp, her block ahead, the corn and the end card.
## godot --path . --resolution 960x540 res://tools/maps/chase_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _camera: Camera3D
var _prefix: String
var _level: Node3D
var _player: Player


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_level.cut_to_far()
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	_camera = Camera3D.new()
	add_child(_camera)
	await _wait(4.0)
	_level.story.set_physics_process(false)
	_player.set_physics_process(false)
	var chase: RoadChase = _level.story.chase
	_put(RoadChase.WAIT_SPOT)
	chase.begin()
	await _wait(1.5)
	await _shot("a_cow_far", _at(Vector3(1722.0, 1.7, 80.0)), _at(RoadChase.FIRST_SEEN + Vector3.UP))
	await _shot("b_cow_near", _at(Vector3(1699.0, 1.7, 80.0)), _at(RoadChase.FIRST_SEEN + Vector3.UP))
	chase.stage = RoadChase.Stage.FOLLOW
	_put(Vector3(1842.0, 0.1, 75.0))
	await _wait(2.0)
	_torch(Vector3(1902.0, 3.0, 63.0))
	await _shot("c_ahead", _at(Vector3(1888.0, 1.8, 68.0)), _at(RoadChase.BLOCK_SPOT + Vector3.UP))
	_torch(Vector3(1897.0, 3.0, 113.0))
	await _shot("d_corn", _at(Vector3(1892.0, 1.6, 103.0)), _at(Vector3(1903.0, 1.2, 123.0)))
	_level.card("MSG_CHAPTER_END", true)
	await _wait(2.5)
	await _grab("e_end")
	get_tree().quit()


var _light: OmniLight3D


## A lamp of the tool's own where it looks, so that the frame can be judged.
func _torch(at: Vector3) -> void:
	if _light == null:
		_light = OmniLight3D.new()
		_light.omni_range = 14.0
		_light.light_energy = 1.2
		add_child(_light)
	_light.global_position = _at(at)


func _put(model: Vector3) -> void:
	_player.global_position = _at(model) + Vector3.UP * 0.2


func _at(model: Vector3) -> Vector3:
	return RiversideKit.to_world(model)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.3)
	await _grab(name_of)


func _grab(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
