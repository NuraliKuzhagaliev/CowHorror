extends GutTest
## The light the developer asked for on 2026-12-19: a pink sunset without a sun on the first location, and nights in which
## the moon is seen but does not light the land.

const ROAD: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
## More than this and the ground is readable without a flashlight.
const MOON_LIMIT: float = 0.13


func test_the_first_location_is_after_sunset_and_the_night_has_stars() -> void:
	var level: Node3D = ROAD.instantiate() as Node3D
	add_child_autofree(level)
	await wait_physics_frames(2)
	var sky: ShaderMaterial = level.get(&"_sky_material") as ShaderMaterial
	var sun: DirectionalLight3D = level.get_node(^"Sun") as DirectionalLight3D
	assert_eq(float(sky.get_shader_parameter(&"dusk_amount")), 1.0)
	assert_eq(float(sky.get_shader_parameter(&"moon_amount")), 0.0, "no sun disc")
	assert_eq(float(sky.get_shader_parameter(&"star_amount")), 0.0)
	var evening: float = sun.light_energy
	level.call(&"set_night", true)
	assert_eq(float(sky.get_shader_parameter(&"dusk_amount")), 0.0, "nothing pink is left at night")
	assert_eq(float(sky.get_shader_parameter(&"star_amount")), 1.0)
	assert_lt(sun.light_energy, MOON_LIMIT)
	assert_lt(sun.light_energy, evening)


func test_the_moon_of_every_night_is_weak() -> void:
	for preset: int in TimeOfDay.NIGHTS:
		assert_lt(float(TimeOfDay.NIGHTS[preset]["moon_energy"]), MOON_LIMIT)
	for path: String in ["res://levels/n2_farm/n2_farm.gd"]:
		var constants: Dictionary = (load(path) as Script).get_script_constant_map()
		assert_lt(float(constants["NIGHT_MOON"]), MOON_LIMIT)


## The light reaches the figure and nothing else, and the figure keeps its usual layer.
func test_a_figure_light_leaves_the_ground_dark() -> void:
	var figure: Node3D = add_child_autofree(Node3D.new())
	var mesh: MeshInstance3D = MeshInstance3D.new()
	figure.add_child(mesh)
	var light: OmniLight3D = OmniLight3D.new()
	figure.add_child(light)
	FigureLight.mark(figure)
	FigureLight.limit(light)
	var ground: MeshInstance3D = add_child_autofree(MeshInstance3D.new())
	assert_ne(mesh.layers & light.light_cull_mask, 0)
	assert_eq(mesh.layers & 1, 1)
	assert_eq(ground.layers & light.light_cull_mask, 0)
