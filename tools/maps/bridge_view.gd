extends Node
## Frames of the bridge edge breaking: the walker's own view and one from the side.
## godot --path . --resolution 960x540 res://tools/maps/bridge_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	level.cut_to_far()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	await _wait(4.0)
	player.global_position = RiversideKit.to_world(Vector3(1505.0, 10.8, -14.0))
	var toward: Vector3 = RiversideKit.to_world(Vector3(1502.8, 9.0, -3.0)) - player.global_position
	player.rotation.y = atan2(-toward.x, -toward.z)
	player.set("_pitch", -0.6)
	(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	await _wait(1.0)
	await _shot("a_own_before")
	var side: Camera3D = Camera3D.new()
	add_child(side)
	side.global_position = RiversideKit.to_world(Vector3(1496.0, 13.5, -16.0))
	side.look_at(RiversideKit.to_world(Vector3(1503.0, 9.0, -8.0)))
	var own: Camera3D = get_viewport().get_camera_3d()
	side.make_current()
	await _shot("b_side_before")
	own.make_current()
	player.global_position = RiversideKit.to_world(Vector3(1504.6, 10.4, -10.8))
	await _wait(0.55)
	await _shot("c_own_falling")
	side.make_current()
	await _shot("d_side_falling")
	await _wait(3.0)
	await _shot("e_side_after")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
