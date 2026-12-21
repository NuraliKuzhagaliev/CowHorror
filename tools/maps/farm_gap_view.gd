extends Node
## The farm fence by a bright light: the gap the team crawls under and the sheets over the old holes, from eye height
## outside, crouched in the gap, from inside, and from the saddle of a bike.
## godot --path . --resolution 960x540 res://tools/maps/farm_gap_view.tscn -- OUT_PREFIX

func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var environment: Environment = (level.get_node(^"Sky") as WorldEnvironment).environment
	environment.fog_enabled = false
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 1.0
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	var gap: Vector3 = Vector3(FarmFence.GAP_AT.x, 0.0, FarmFence.GAP_AT.y)
	var views: Dictionary[String, Array] = {
		"a_wait": [level.spawn_point + Vector3(0.0, 1.35, 0.0), gap + Vector3.UP * 0.8],
		"b_bike": [level.spawn_point + Vector3(-1.5, 1.45, 2.0), gap + Vector3.UP * 0.8],
		"c_close": [gap + Vector3(0.0, 1.0, 2.2), gap + Vector3(0.0, 0.6, 0.0)],
		"d_crouched": [gap + Vector3(0.0, 0.95, 0.6), gap + Vector3(0.0, 0.8, -5.0)],
		"e_inside": [gap + Vector3(-2.0, 1.62, -5.0), gap + Vector3(0.0, 0.8, 0.0)],
		"f_patch_south": [Vector3(21.5, 1.62, -6.0), Vector3(21.75, 1.0, 0.0)],
		"g_patch_east": [Vector3(134.0, 1.62, -21.5), Vector3(140.0, 1.0, -21.6)],
		"i_gate": [Vector3(132.0, 1.62, -70.0), Vector3(140.0, 1.2, -70.0)],
		"h_patch_out": [Vector3(115.5, 1.62, 3.5), Vector3(115.9, 1.0, 0.0)],
	}
	await get_tree().create_timer(1.0).timeout
	for shot: String in views:
		camera.global_position = views[shot][0]
		camera.look_at(views[shot][1])
		await get_tree().create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, shot])
	get_tree().quit()
