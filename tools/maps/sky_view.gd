extends Node
## The sky and the wind in the real game: a new game, the dusk and then the night, looked at from the rider's position.
## godot --path . --resolution 960x540 res://tools/maps/sky_view.tscn -- OUT_PREFIX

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
	var camera: Camera3D = main.get_node(^"Screen/SubViewport/DevCamera") as Camera3D
	var level: Node = null
	for node: Node in main.find_children("*", "", true, false):
		if node.has_method(&"set_night"):
			level = node
	print("LEVEL ", level)
	var corn: MeshInstance3D = level.find_child("env_cornfield*", true, false) as MeshInstance3D
	var tree: MeshInstance3D = level.find_child("env_lone_tree_crown*", true, false) as MeshInstance3D
	print("CORN ", corn, " TREE ", tree)
	var corn_box: AABB = corn.global_transform * corn.get_aabb()
	var tree_box: AABB = tree.global_transform * tree.get_aabb()
	print("CORN box ", corn_box, " TREE box ", tree_box)
	var open_ground: Vector3 = tree_box.get_center() + Vector3(0.0, -tree_box.size.y * 0.5 + 1.7, 14.0)
	var field_edge: Vector3 = corn_box.get_center() + Vector3(0.0, 0.0, 0.0)
	field_edge.y = corn_box.position.y + 2.2
	level.call(&"set_night", true)
	await get_tree().create_timer(0.5).timeout
	await _shoot(prefix + "sky_", fly, camera, open_ground, [[0.0, 35.0], [90.0, 35.0], [180.0, 35.0], [270.0, 35.0]])
	await _shoot(prefix + "tree_", fly, camera, open_ground, [[0.0, 8.0], [90.0, 8.0], [180.0, 8.0], [270.0, 8.0]])
	# The same view of the field twice, a moment apart: the stalks must have moved.
	await _shoot(prefix + "corn_a_", fly, camera, field_edge, [[0.0, -8.0], [90.0, -8.0]])
	await get_tree().create_timer(1.7).timeout
	await _shoot(prefix + "corn_b_", fly, camera, field_edge, [[0.0, -8.0], [90.0, -8.0]])
	# The same field in the evening light, where the stalks can be seen: two frames a moment apart.
	level.call(&"set_night", false)
	await get_tree().create_timer(0.5).timeout
	print("WIND a ", Settings.shader_value(&"wind_strength"))
	await _shoot(prefix + "dcorn_a_", fly, camera, field_edge, [[0.0, -8.0], [90.0, -8.0]])
	await get_tree().create_timer(1.3).timeout
	print("WIND b ", Settings.shader_value(&"wind_strength"))
	await _shoot(prefix + "dcorn_b_", fly, camera, field_edge, [[0.0, -8.0], [90.0, -8.0]])
	get_tree().quit()


func _shoot(prefix: String, fly: DevFlyCam, camera: Camera3D, at: Vector3, views: Array) -> void:
	for index: int in views.size():
		var view: Array = views[index]
		fly._yaw = deg_to_rad(float(view[0]))
		fly._pitch = deg_to_rad(float(view[1]))
		camera.global_position = at
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [prefix, index])
