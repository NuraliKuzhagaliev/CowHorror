extends Node
## The developer mode in the real game: a new game, F4, then a flight high over the station and the road.
## godot --path . --resolution 960x540 res://tools/maps/fly_view.tscn -- OUT_PREFIX

const MAIN: PackedScene = preload("res://core/main.tscn")


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var main: Node = MAIN.instantiate()
	main.set("play_scenes", false)
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	for child: Node in main.get_node(^"UI").get_children():
		if child is MainMenu:
			(child as MainMenu).dismiss()
	main.call(&"_start_story")
	await get_tree().create_timer(4.0).timeout
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_F4
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().create_timer(0.5).timeout
	var fly: DevFlyCam = main.get_node(^"DevFlyCam") as DevFlyCam
	print("FLY active ", fly.active)
	var camera: Camera3D = main.get_node(^"Screen/SubViewport/DevCamera") as Camera3D
	# Fog off, to see far.
	var fog: InputEventKey = InputEventKey.new()
	fog.keycode = KEY_F
	fog.pressed = true
	Input.parse_input_event(fog)
	await get_tree().create_timer(0.3).timeout
	var views: Array = [["a_start", Vector3(0.0, 60.0, 60.0), -35.0, 0.0],
		["b_far_station", Vector3(1565.0, 50.0, -60.0), -30.0, 0.0]]
	for view: Array in views:
		fly._pitch = deg_to_rad(float(view[2]))
		fly._yaw = deg_to_rad(float(view[3]))
		camera.global_position = view[1] if str(view[0]) == "a_start" else RiversideKit.to_world(view[1] as Vector3)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, view[0]])
	get_tree().quit()
