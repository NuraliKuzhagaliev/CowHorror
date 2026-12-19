extends Node3D
## The sky alone, dusk and night, four ways round, and the same view again after the wind has changed: the clouds must
## stand still (the number printed is the mean change of a pixel, 0..255).
## godot --path . --resolution 640x360 res://tools/maps/sky_still.tscn -- OUT_PREFIX

const ROAD: Script = preload("res://levels/riverside_road/riverside_road.gd")

var _camera: Camera3D
var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var colours: Dictionary = ROAD.get_script_constant_map()
	var environment: Environment = Environment.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var material: ShaderMaterial = NightSky.make_material(
		colours["DUSK_SKY_TOP"], colours["DUSK_HORIZON"], colours["DUSK_FOG"], 0.0, 0.45, colours["DUSK_CLOUD"], 1.0)
	NightSky.attach(environment, material)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38.0, 40.0, 0.0)
	add_child(light)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	await _round("dusk")
	NightSky.look(material, colours["NIGHT_SKY_TOP"], colours["FOG"], colours["FOG"] * 0.4, 1.0, 0.5, colours["NIGHT_CLOUD"], 1.0)
	material.set_shader_parameter(&"moon_size", 0.034)
	await _round("night")
	# The view without the moon: the wind goes from a breeze to a storm, two seconds apart.
	material.set_shader_parameter(&"star_amount", 0.0)
	_camera.rotation_degrees = Vector3(35.0, 0.0, 0.0)
	Settings.set_wind(0.4, Vector2.RIGHT, 0.0)
	var before: Image = await _grab()
	Settings.set_wind(1.0, Vector2.RIGHT, 0.0)
	await get_tree().create_timer(2.0).timeout
	var after: Image = await _grab()
	print("SKY_CHANGE ", _difference(before, after))
	get_tree().quit()


func _round(label: String) -> void:
	for index: int in 4:
		_camera.rotation_degrees = Vector3(22.0, 90.0 * index + 130.0, 0.0)
		(await _grab()).save_png("%s%s_%d.png" % [_prefix, label, index])


func _grab() -> Image:
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _difference(first: Image, second: Image) -> float:
	var sum: float = 0.0
	for y: int in range(0, first.get_height(), 4):
		for x: int in range(0, first.get_width(), 4):
			sum += absf(first.get_pixel(x, y).get_luminance() - second.get_pixel(x, y).get_luminance())
	return sum * 255.0 * 16.0 / float(first.get_width() * first.get_height())
