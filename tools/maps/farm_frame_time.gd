extends Node
## Frame time of the farm at the places where most of it is in view. Window of the game's size, no frame cap.
## godot --path . res://tools/maps/farm_frame_time.tscn -- OUT_FOLDER [low]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRAMES: int = 180
const WARM_UP: int = 60
## Where the eyes are and what they look at.
const VIEWS: Dictionary[String, Array] = {
	"corn_ride": [Vector3(76.0, 1.7, 80.0), Vector3(76.0, 1.5, 0.0)],
	"gap": [Vector3(76.0, 1.7, 4.0), Vector3(76.0, 1.5, -60.0)],
	"yard": [Vector3(76.0, 1.7, -20.0), Vector3(50.0, 1.5, -70.0)],
	"yard_to_garage": [Vector3(60.0, 1.7, -30.0), Vector3(94.0, 1.5, -70.0)],
	"gate_out": [Vector3(120.0, 1.7, -70.0), Vector3(212.0, 1.0, -132.0)],
	"house_kitchen": [Vector3(57.5, 2.2, -40.5), Vector3(65.0, 1.2, -47.0)],
	"house_big_room": [Vector3(66.5, 2.2, -41.0), Vector3(50.0, 1.4, -55.0)],
	"house_upstairs": [Vector3(60.0, 5.2, -45.0), Vector3(50.0, 4.4, -56.0)],
	"over_the_field": [Vector3(100.0, 9.0, -20.0), Vector3(76.0, 0.0, 90.0)],
}


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_cmdline_user_args().has("low"):
		Settings.quality = Settings.Quality.LOW
		Settings.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().size = Vector2i(1280, 720)
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.global_position = level.get(&"spawn_point")
	player.set_physics_process(false)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	for view: String in VIEWS:
		camera.look_at_from_position(VIEWS[view][0] as Vector3, VIEWS[view][1] as Vector3)
		camera.reset_physics_interpolation()
		for frame: int in WARM_UP:
			await get_tree().process_frame
		var times: Array[float] = []
		var before: int = Time.get_ticks_usec()
		for frame: int in FRAMES:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			times.append((now - before) / 1000.0)
			before = now
		times.sort()
		print("FRAME %s: median %.1f ms, 95%% %.1f ms, %d draw calls, %d k triangles" % [
			view, times[FRAMES / 2], times[int(FRAMES * 0.95)],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, view])
	get_tree().quit()
