extends GutTest
## The storm (Storm) over a painted sky (SkyRig): how bad it gets, what it does to the clouds, and that it ends without a
## trace; and the weather of the later chapters.

const VILLAGE: PackedScene = preload("res://levels/n3_village/n3_village.tscn")
const FOREST: PackedScene = preload("res://levels/n4_forest/n4_forest.tscn")

var _level: Node3D
var _sky: SkyRig
var _storm: Storm


func before_each() -> void:
	_level = add_child_autofree(Node3D.new()) as Node3D
	_sky = SkyRig.create(_level, SkyRig.Kind.NIGHT_CLOUDS)
	_storm = Storm.create(_level)


func _clouds(part: StringName) -> float:
	return _sky.material.get_shader_parameter(part)


func test_the_clouds_darken_and_lightning_lights_them() -> void:
	_storm.begin(0.1)
	await wait_seconds(0.4)
	assert_eq(_storm.power, 1.0)
	assert_eq(_clouds(&"storm"), 1.0)
	_storm._sun.light_energy = Storm.PEAK
	_storm._apply_weather()
	assert_almost_eq(_clouds(&"flash"), 1.0, 0.001)


## What the graphics card has to learn for it is learned while the level loads: the truck stood still in the gate for it.
func test_the_rain_is_ready_before_it_falls() -> void:
	var rain: GPUParticles3D = _storm._rain
	assert_not_null(rain)
	assert_not_null(_storm._splash)
	assert_false(rain.emitting)
	_storm.begin(0.1)
	assert_eq(_storm._rain, rain)
	assert_eq(_storm.find_children("*", "GPUParticles3D", true, false).size(), 2)


## A drop before the nose was a grey stripe over half the picture.
func test_no_drop_is_wide_or_near() -> void:
	_storm.begin(0.1)
	var drop: ShaderMaterial = _storm._rain.draw_pass_1.surface_get_material(0) as ShaderMaterial
	assert_eq(drop.shader, Storm.DROP_SHADER)
	assert_gte(drop.get_shader_parameter(&"near_cut"), 1.0)


func test_calm_leaves_nothing() -> void:
	var fog: Color = _sky.environment.fog_light_color
	_storm.begin(0.1)
	await wait_seconds(0.3)
	assert_ne(_sky.environment.fog_light_color, fog)
	_storm.calm()
	assert_eq(_clouds(&"storm"), 0.0)
	assert_eq(_clouds(&"flash"), 0.0)
	assert_true(_sky.environment.fog_light_color.is_equal_approx(fog))


func test_a_calmer_rain_stops_and_comes_again() -> void:
	_storm.ease_to(0.45, 0.1)
	await wait_seconds(0.3)
	assert_true(_storm.is_on)
	assert_almost_eq(_storm.power, 0.45, 0.001)
	_storm.ease_to(0.0, 0.1)
	await wait_seconds(0.3)
	assert_eq(_storm.power, 0.0)
	assert_false(_storm._rain.emitting)
	_storm.ease_to(0.45, 0.1)
	await wait_seconds(0.3)
	assert_almost_eq(_storm.power, 0.45, 0.001)


func test_it_rains_in_the_village_and_not_at_the_post() -> void:
	add_child_autofree(NoiseSystem.new())
	var village: Node3D = add_child_autofree(VILLAGE.instantiate()) as Node3D
	var camera: Camera3D = Camera3D.new()
	village.add_child(camera)
	camera.position = Vector3(0.0, 1.7, -150.0)
	camera.make_current()
	await wait_seconds(1.4)
	var storm: Storm = village.get(&"storm") as Storm
	assert_eq(storm.strength, 0.45)
	camera.position = N3Rules.POST_CENTRE + Vector3.UP * 1.7
	await wait_seconds(1.4)
	assert_eq(storm.strength, 0.0, "it stops, slowly")
	assert_lt(storm.power, 0.45)


func test_the_forest_is_dry_and_sees_a_morning() -> void:
	add_child_autofree(NoiseSystem.new())
	var forest: Node3D = add_child_autofree(FOREST.instantiate()) as Node3D
	await wait_physics_frames(2)
	var sky: SkyRig = forest.get_node(^"SkyRig") as SkyRig
	assert_eq(sky.kind, SkyRig.Kind.NIGHT_CLOUDS)
	assert_null(forest.find_child("Storm", true, false))
	var shows_dawn: Array[bool] = [false]
	for step: CutsceneStep in N4Scenes.build_signal({}).steps:
		shows_dawn[0] = shows_dawn[0] or (step.kind == CutsceneStep.WORLD and step.args["property"] == "is_morning")
	assert_true(shows_dawn[0], "the last scene of those who lived")
	forest.set(&"is_morning", true)
	assert_eq(sky.kind, SkyRig.Kind.DAWN)
