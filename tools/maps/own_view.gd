extends Node3D
## Capture helper (not shipped): what a player sees of their own body, in every posture and three looks.
## `godot res://tools/maps/own_view.tscn -- OUT_PREFIX CHARACTER`

const LOOKS: Array[float] = [0.0, -0.8, -2.0]

var _level: Node3D
var _player: Player
var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	_level = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate()
	add_child(_level)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	_player.character = int(OS.get_cmdline_user_args()[1])
	_player.position = Vector3(-23.0, 0.3, 415.0)
	add_child(_player)
	_run()


## Pitch in radians, negative is down (the player clamps it).
func _shot(name_of: String, pitch: float) -> void:
	_player.set(&"_pitch", clampf(pitch, deg_to_rad(-89.0), deg_to_rad(89.0)))
	_player.look(Vector2.ZERO)
	await get_tree().create_timer(0.9).timeout


	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])


func _looks(tag: String) -> void:
	for index: int in LOOKS.size():
		await _shot("%s_%d" % [tag, index], LOOKS[index])


func _run() -> void:
	await get_tree().create_timer(0.6).timeout
	(_player.get_node("%Camera") as Camera3D).make_current()
	await _looks("a_stand")
	Input.action_press(&"crouch")
	await _looks("b_crouch")
	Input.action_release(&"crouch")
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	var push: BikePush = bike.get_node("Push") as BikePush
	for on: int in [-1, 1]:
		_player.global_position = bike.global_position + bike.global_basis.x * on * 0.8
		_player.rotation.y = bike.rotation.y
		push.take(_player)
		await _looks("c_push%s" % ("R" if on < 0 else "L"))
		push.release()
		await get_tree().create_timer(0.4).timeout
	_player.global_position = bike.global_position + bike.global_basis.x * 0.8
	bike._on_interacted(_player)
	await _looks("d_ride")
	get_tree().quit()
