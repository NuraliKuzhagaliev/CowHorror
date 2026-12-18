extends GutTest
## The time of day of every chapter (docs/GDD.md section 8) comes from TimeOfDay: ch1 sunset into
## night, ch2 night, ch3 night with fog, ch4 and ch5 night on the farm, ch5 ending A at dawn.

const CH1: PackedScene = preload("res://levels/ch1_steppe/ch1_steppe.tscn")
const CH2: PackedScene = preload("res://levels/ch2_police/ch2_police.tscn")
const CH3: PackedScene = preload("res://levels/ch3_hunt/ch3_hunt.tscn")
const FARM: PackedScene = preload("res://levels/farm/farm.tscn")


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	add_child_autofree(ChapterDirector.new())


func _environment_of(level: Node) -> Environment:
	for node: Node in level.find_children("*", "WorldEnvironment", true, false):
		return (node as WorldEnvironment).environment
	return null


func _moon_of(level: Node) -> DirectionalLight3D:
	for node: Node in level.find_children("*", "DirectionalLight3D", true, false):
		return node as DirectionalLight3D
	return null


func _brightness(colour: Color) -> float:
	return colour.get_luminance()


func test_every_night_preset_is_dark_with_a_cool_moon_and_fog_that_follows_the_setting() -> void:
	for preset: int in TimeOfDay.NIGHTS:
		var holder: Node3D = add_child_autofree(Node3D.new())
		var world: WorldEnvironment = TimeOfDay.build_night(holder, preset as TimeOfDay.Preset)
		var environment: Environment = world.environment
		assert_eq(environment.background_mode, Environment.BG_SKY, "a sky with stars, not a flat colour")
		var sky: ShaderMaterial = environment.sky.sky_material as ShaderMaterial
		assert_almost_eq(float(sky.get_shader_parameter(&"star_amount")), 1.0, 0.001, "the stars are out")
		assert_lt(environment.fog_sky_affect, 0.3, "the mist leaves the stars visible")
		assert_lt(_brightness(environment.background_color), 0.06, "a night sky is dark")
		assert_eq(environment.fog_enabled, Settings.fog_enabled())
		assert_gt(environment.fog_density, 0.0)
		var moon: DirectionalLight3D = _moon_of(holder)
		assert_not_null(moon)
		assert_gt(moon.light_color.b, moon.light_color.r, "a blue moon")


func test_the_road_of_chapter_three_is_the_foggiest_open_air_and_the_farm_the_thickest() -> void:
	var road: float = float(TimeOfDay.NIGHTS[TimeOfDay.Preset.ROAD_NIGHT]["fog_density"])
	var police: float = float(TimeOfDay.NIGHTS[TimeOfDay.Preset.POLICE_NIGHT]["fog_density"])
	assert_gt(road, police, "chapter 3 is the night with fog")
	assert_gt(float(TimeOfDay.NIGHTS[TimeOfDay.Preset.FARM_NIGHT]["fog_density"]), road)


func test_dusk_goes_from_a_warm_bright_sunset_to_a_dark_blue_night() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var parts: Dictionary = TimeOfDay.build_dusk(holder)
	var sky: ProceduralSkyMaterial = parts["sky"]
	var environment: Environment = parts["environment"]
	var sun: DirectionalLight3D = parts["sun"]
	assert_gt(sky.sky_horizon_color.r, sky.sky_horizon_color.b, "the sunset horizon is orange")
	assert_almost_eq(sun.light_energy, 0.9, 0.001)
	assert_almost_eq(environment.ambient_light_energy, 0.9, 0.001)
	TimeOfDay.apply_dusk(sky, environment, sun, 1.0)
	assert_lt(_brightness(sky.sky_top_color), 0.03)
	assert_lt(_brightness(sky.sky_horizon_color), 0.15)
	assert_almost_eq(sun.light_energy, 0.05, 0.001)
	assert_gt(sun.light_color.b, sun.light_color.r, "the sun is a moon now")
	TimeOfDay.apply_dusk(sky, environment, sun, 0.5)
	assert_gt(sun.light_energy, 0.05)
	assert_lt(sun.light_energy, 0.9, "halfway between")


func test_dawn_blends_from_the_night_it_started_in() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var environment: Environment = TimeOfDay.build_night(holder, TimeOfDay.Preset.FARM_NIGHT).environment
	var night_background: Color = environment.background_color
	TimeOfDay.blend_to_dawn(environment, TimeOfDay.Preset.FARM_NIGHT, 0.0)
	assert_eq(environment.background_color, night_background, "nothing changes at 0")
	TimeOfDay.blend_to_dawn(environment, TimeOfDay.Preset.FARM_NIGHT, 1.0)
	assert_gt(_brightness(environment.background_color), 0.3, "a pale morning")
	assert_lt(environment.fog_density, float(TimeOfDay.NIGHTS[TimeOfDay.Preset.FARM_NIGHT]["fog_density"]), "the fog lifts")
	TimeOfDay.blend_to_dawn(environment, TimeOfDay.Preset.FARM_NIGHT, 7.0)
	assert_eq(environment.background_color, TimeOfDay.DAWN_BACKGROUND, "more than 1 counts as 1")


func test_chapter_one_starts_at_sunset() -> void:
	var level: Node3D = add_child_autofree(CH1.instantiate())
	await wait_physics_frames(2)
	var environment: Environment = _environment_of(level)
	assert_eq(environment.background_mode, Environment.BG_SKY)
	var sky: ProceduralSkyMaterial = environment.sky.sky_material as ProceduralSkyMaterial
	assert_gt(sky.sky_horizon_color.r, 0.5, "an orange horizon at the start")


func test_chapter_one_darkens_into_night_as_the_story_goes_on() -> void:
	var level: Node3D = add_child_autofree(CH1.instantiate())
	await wait_physics_frames(2)
	level._follow_dusk(1.0)
	var sky: ProceduralSkyMaterial = _environment_of(level).sky.sky_material as ProceduralSkyMaterial
	assert_lt(_brightness(sky.sky_horizon_color), 0.15, "night at the end of the dusk")


func test_chapter_two_is_a_dark_night() -> void:
	var level: Node3D = add_child_autofree(CH2.instantiate())
	await wait_physics_frames(2)
	var environment: Environment = _environment_of(level)
	assert_eq(environment.background_color, TimeOfDay.NIGHTS[TimeOfDay.Preset.POLICE_NIGHT]["background"])
	assert_lt(_moon_of(level).light_energy, 0.3, "the village is dark")


func test_chapter_three_is_a_night_with_fog() -> void:
	var level: Node3D = add_child_autofree(CH3.instantiate())
	await wait_physics_frames(2)
	var environment: Environment = _environment_of(level)
	assert_eq(environment.fog_enabled, Settings.fog_enabled())
	assert_almost_eq(environment.fog_density, 0.012, 0.0001)
	assert_lt(_brightness(environment.background_color), 0.06)


func test_the_farm_of_chapters_four_and_five_is_a_night() -> void:
	var level: Node3D = add_child_autofree(FARM.instantiate())
	await wait_physics_frames(3)
	var sky: WorldEnvironment = level.find_child("Sky", true, false) as WorldEnvironment
	assert_not_null(sky, "the farm keeps its node names")
	assert_not_null(level.find_child("Moon", true, false))
	assert_eq(sky.environment.background_color, TimeOfDay.NIGHTS[TimeOfDay.Preset.FARM_NIGHT]["background"])
