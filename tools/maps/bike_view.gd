extends Node
## Close frames of the bicycle as the game draws it: from the side, three quarters and above.
## godot --path . --resolution 960x540 res://tools/maps/bike_view.tscn -- OUT_PREFIX


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var bike: Node3D = PsxMaterial.spawn(Vehicle.BIKE_MODEL)
	add_child(bike)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	add_child(light)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.55, 0.55, 0.58)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(world)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	var views: Array[Vector3] = [Vector3(2.8, 0.7, 0.0), Vector3(-2.0, 1.3, -1.9), Vector3(1.6, 1.8, 1.8)]
	for index: int in views.size():
		camera.position = views[index]
		camera.look_at(Vector3(0.0, 0.5, 0.0))
		camera.make_current()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%sv%d.png" % [prefix, index])
	get_tree().quit()
