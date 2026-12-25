extends Node
## Frames of the bridge coming down: the walker's own view and one from the side, by the light of the game.
## godot --path . --resolution 960x540 res://tools/maps/bridge_view.tscn -- OUT_PREFIX [bright=1]

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _prefix: String
var _player: Player
var _side: Camera3D
var _own: Camera3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	level.set_night(true)
	level.story.set_physics_process(false)
	level.cover(false, 0.0)
	if OS.get_cmdline_user_args().has("bright=1"):
		var environment: Environment = (level.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		environment.fog_enabled = false
		environment.volumetric_fog_enabled = false
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 0.8
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = RiversideKit.to_world(Vector3(1505.6, 9.8, -56.0))
	add_child(_player)
	await _wait(1.0)
	(_player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	_own = get_viewport().get_camera_3d()
	_side = Camera3D.new()
	add_child(_side)
	_side.global_position = RiversideKit.to_world(Vector3(1481.0, 14.0, -14.0))
	_side.look_at(RiversideKit.to_world(Vector3(1503.0, 7.0, -14.0)))
	await _pair("a_fence", Vector3(1507.0, 9.8, -64.5), Vector3(1506.0, 10.4, -57.0))
	level.gate.open_at_once()
	await _pair("a_open", Vector3(1507.0, 9.8, -64.5), Vector3(1506.0, 10.4, -57.0))
	await _pair("a_entrance", Vector3(1505.6, 9.8, -56.0), Vector3(1505.6, 10.6, -40.0))
	await _pair("b_edge", Vector3(1505.0, 10.6, -14.0), Vector3(1503.0, 8.0, 0.0))
	_place(Vector3(1504.5, 10.4, -10.0), Vector3(1502.0, 7.0, 3.0))
	await _wait(BridgeCollapse.DREAD + 0.75)
	await _both("c_falling")
	await _wait(0.45)
	await _both("d_struck")
	await _wait(1.5)
	await _both("e_down")
	var collapse: BridgeCollapse = level.collapse
	_place(Vector3(1498.0, 6.9, 8.0), Vector3(1505.0, 8.0, -30.0))
	collapse._apply_state(BridgeCollapse.State.GONE, 0.0)
	await _wait(1.6)
	await _both("f_first")
	await _wait(0.5)
	await _both("f_falling")
	await _wait(0.7)
	await _both("f_splash")
	await _wait(4.0)
	await _pair("g_gone", Vector3(1501.0, 7.4, 3.5), Vector3(1505.0, 6.0, -30.0))
	get_tree().quit()


func _place(at: Vector3, toward: Vector3) -> void:
	_player.global_position = RiversideKit.to_world(at)
	var way: Vector3 = RiversideKit.to_world(toward) - (_player.global_position + Vector3.UP * 1.6)
	_player.rotation.y = atan2(-way.x, -way.z)
	_player.set("_pitch", atan2(way.y, Vector2(way.x, way.z).length()))


func _pair(name_of: String, at: Vector3, toward: Vector3) -> void:
	_place(at, toward)
	await _wait(0.5)
	await _both(name_of)


func _both(name_of: String) -> void:
	_own.make_current()
	await _shot(name_of + "_own")
	_side.make_current()
	await _shot(name_of + "_side")
	_own.make_current()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
