extends Node
## The bridge by a bright light: its entrance, sides and what lies under it (model coordinates).
## godot --path . --resolution 960x540 res://tools/maps/bridge_side_view.tscn -- OUT_PREFIX

const VIEWS: Dictionary[String, Array] = {
	"a_entrance": [Vector3(1505.0, 14.0, -70.0), Vector3(1505.0, 9.0, -54.0)],
	"b_left_side": [Vector3(1494.0, 11.5, -61.0), Vector3(1502.0, 8.5, -55.0)],
	"b_on_deck": [Vector3(1504.0, 11.2, -60.0), Vector3(1501.0, 10.2, -52.0)],
	"c_right_side": [Vector3(1520.0, 11.5, -61.0), Vector3(1509.0, 8.5, -54.0)],
	"d_edge": [Vector3(1505.8, 12.4, -24.0), Vector3(1503.6, 9.0, -3.0)],
	"e_back_from_span": [Vector3(1500.5, 8.6, 5.0), Vector3(1504.0, 9.3, -8.0)],
	"f_under": [Vector3(1485.0, 3.0, -5.0), Vector3(1504.0, 2.0, 0.0)],
}


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	level.set_night(true)
	var environment: Environment = (level.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	environment.fog_enabled = false
	environment.volumetric_fog_enabled = false
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 1.0
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	await get_tree().create_timer(1.0).timeout
	for shot: String in VIEWS:
		camera.global_position = RiversideKit.to_world(VIEWS[shot][0])
		camera.look_at(RiversideKit.to_world(VIEWS[shot][1]))
		await get_tree().create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, shot])
	get_tree().quit()
