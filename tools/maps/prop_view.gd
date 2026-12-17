extends Node
## A close frame of every prop of the station's yard, seen from the side away from the shop, to judge each one.
## godot --path . --resolution 640x480 res://tools/maps/prop_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 6.0
	lamp.light_energy = 1.2
	add_child(lamp)
	await get_tree().create_timer(1.0).timeout
	level.story.set_physics_process(false)
	var station: Node3D = level.get_node(^"RiversideFar") as Node3D
	var index: int = 0
	for model: Node3D in station.get_node(^"YardProps").get_children():
		# Straight out from the wall the prop stands by.
		var frame: Transform3D = YardProps.shop_frame()
		var away: Vector3 = frame.basis * Vector3(0.0, 0.0, 1.0)
		match str(model.get_meta(&"side")):
			"east":
				away = frame.basis * Vector3.RIGHT
			"back":
				away = frame.basis * Vector3(0.0, 0.0, -1.0)
			"":
				away = frame.basis * Vector3(0.0, 0.0, -1.0)
		var eye: Vector3 = model.position + away * 2.3 + away.cross(Vector3.UP) * 0.9 + Vector3.UP * 1.5
		camera.global_position = station.to_global(eye)
		camera.look_at(station.to_global(model.position + Vector3.UP * 0.35))
		lamp.global_position = camera.global_position
		camera.make_current()
		camera.reset_physics_interpolation()
		await get_tree().create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%02d.png" % [prefix, index])
		index += 1
	for view: Array in [["w_east", Vector3(12.5, 2.4, 1.0), Vector3(7.0, 0.3, 0.8)],
			["w_back", Vector3(3.0, 2.6, -10.5), Vector3(2.2, 0.3, -4.5)],
			["w_front", Vector3(6.5, 1.8, 9.5), Vector3(3.8, 0.5, 4.5)],
			["w_along", Vector3(9.0, 1.6, 5.6), Vector3(2.0, 0.6, 4.7)]]:
		camera.global_position = station.to_global(YardProps.shop_frame() * (view[1] as Vector3))
		camera.look_at(station.to_global(YardProps.shop_frame() * (view[2] as Vector3)))
		lamp.global_position = camera.global_position
		camera.reset_physics_interpolation()
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, view[0]])
	get_tree().quit()
