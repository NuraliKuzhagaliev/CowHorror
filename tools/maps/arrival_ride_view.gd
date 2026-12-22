extends Node
## The way in to the farm as it is played: a rider's eyes on the track, a look back at the cow, the gap, the cow at the
## fence. godot --path . --fixed-fps 30 res://tools/maps/arrival_ride_view.tscn -- OUT_FOLDER

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPEED: float = 8.0

var _out: String
var _number: int = 0
var _camera: Camera3D


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(960, 540)
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.global_position = level.get(&"spawn_point")
	player.set_physics_process(false)
	player.visible = false
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	for step: int in 30:
		await get_tree().physics_frame
	var at: Vector3 = player.global_position
	var shots: Dictionary[int, bool] = {88: false, 60: true, 22: false, 14: false, 9: false}
	while at.z > 4.5:
		at.z -= SPEED / 60.0
		at.x = move_toward(at.x, 76.0, 0.05)
		player.global_position = at
		await get_tree().physics_frame
		for mark: int in shots.keys():
			if at.z <= mark:
				await _shoot(at + Vector3.UP * 1.3, Vector3(0.0, -0.05, 1.0 if shots[mark] else -1.0))
				shots.erase(mark)
	await _shoot(Vector3(76.0, 1.0, 2.6), Vector3(0.0, -0.15, -1.0))
	for second: int in 2:
		await get_tree().create_timer(1.3).timeout
		await _shoot(Vector3(76.0, 1.5, 3.5), Vector3(0.0, 0.0, 1.0))
	get_tree().quit()


func _shoot(from: Vector3, way: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(from + way)
	_camera.reset_physics_interpolation()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_out, _number])
	_number += 1
