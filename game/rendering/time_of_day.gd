class_name TimeOfDay
extends RefCounted
## The sky, the ambient light, the fog and the moon of every chapter in one place (docs/GDD.md
## section 8: chapter 1 sunset into night, chapters 2 to 4 night, chapter 3 with fog, chapter 5
## night into dawn). A level asks for its preset with build_night() or build_dusk(); the numbers
## live here only. Cosmetic: every peer builds it on its own.

enum Preset { POLICE_NIGHT, ROAD_NIGHT, FARM_NIGHT }

## Per preset: the background, the ambient light, the fog and the moon.
const NIGHTS: Dictionary[Preset, Dictionary] = {
	Preset.POLICE_NIGHT: {
		"background": Color(0.02, 0.025, 0.05), "ambient": Color(0.3, 0.32, 0.45), "ambient_energy": 0.4,
		"fog": Color(0.04, 0.045, 0.08), "fog_density": 0.01,
		"moon_rotation": Vector3(-50.0, 30.0, 0.0), "moon_energy": 0.05,
	},
	# Chapter 3 is the foggy one. In every night the moon is seen but lights next to nothing: the flashlight matters.
	Preset.ROAD_NIGHT: {
		"background": Color(0.02, 0.03, 0.05), "ambient": Color(0.2, 0.24, 0.35), "ambient_energy": 0.5,
		"fog": Color(0.1, 0.13, 0.2), "fog_density": 0.012,
		"moon_rotation": Vector3(-50.0, 20.0, 0.0), "moon_energy": 0.12,
	},
	# The farm of chapters 4 and 5: dark, thick fog, a dim moon.
	Preset.FARM_NIGHT: {
		"background": Color(0.03, 0.04, 0.07), "ambient": Color(0.25, 0.28, 0.4), "ambient_energy": 0.3,
		"fog": Color(0.05, 0.065, 0.1), "fog_density": 0.02,
		"moon_rotation": Vector3(-50.0, 20.0, 0.0), "moon_energy": 0.04,
	},
}
const MOON_COLOUR: Color = Color(0.6, 0.7, 1.0)
## How much of the mist's colour the night sky takes: little, so the stars show through even a foggy night.
const FOG_SKY_AFFECT: float = 0.12

# Chapter 1: a sunset that turns into night.
const SUNSET_HORIZON: Color = Color(0.85, 0.42, 0.22)
const NIGHT_HORIZON: Color = Color(0.1, 0.1, 0.17)
const SUNSET_TOP: Color = Color(0.22, 0.28, 0.5)
const NIGHT_TOP: Color = Color(0.01, 0.012, 0.035)
const SUN_COLOUR: Color = Color(1.0, 0.7, 0.45)
const GROUND_BOTTOM: Color = Color(0.03, 0.03, 0.04)

# The end of chapter 5, ending A: the highway at dawn.
const DAWN_BACKGROUND: Color = Color(0.45, 0.5, 0.62)
const DAWN_AMBIENT: Color = Color(0.7, 0.62, 0.55)
const DAWN_FOG: Color = Color(0.6, 0.55, 0.5)


## A night: a WorldEnvironment (background colour, ambient light, fog) and the moon, both added
## to `parent`. Returns the WorldEnvironment.
static func build_night(parent: Node, preset: Preset, world_name: String = "WorldEnvironment", moon_name: String = "Moon") -> WorldEnvironment:
	var look: Dictionary = NIGHTS[preset]
	var environment: Environment = Environment.new()
	# The sky has stars and a few small clouds drifting with the wind; the background colour stays as the base
	# of the look (and what the dawn blends from).
	environment.background_color = look["background"]
	NightSky.attach(environment, _night_sky(look, 1.0))
	environment.fog_sky_affect = FOG_SKY_AFFECT
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = look["ambient"]
	environment.ambient_light_energy = look["ambient_energy"]
	environment.fog_enabled = Settings.fog_enabled()
	environment.fog_light_color = look["fog"]
	environment.fog_density = look["fog_density"]
	environment.fog_aerial_perspective = 0.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = world_name
	world.environment = environment
	parent.add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = moon_name
	moon.rotation_degrees = look["moon_rotation"]
	moon.light_energy = look["moon_energy"]
	moon.light_color = MOON_COLOUR
	parent.add_child(moon)
	return world


## Chapter 1: a procedural sky and a low sun. Returns {"sky", "environment", "sun"}; call
## apply_dusk() with them as the night comes on.
static func build_dusk(parent: Node) -> Dictionary:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.3, 0.3, 0.42)
	environment.fog_enabled = Settings.fog_enabled()
	environment.fog_light_color = Color(0.08, 0.08, 0.13)
	environment.fog_density = 0.0015
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	parent.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = SUN_COLOUR
	parent.add_child(sun)
	var parts: Dictionary = {"sky": sky_material, "environment": environment, "sun": sun}
	apply_dusk(sky_material, environment, sun, 0.0)
	return parts


## 0 is the sunset of the first minute, 1 the full night.
static func apply_dusk(sky: ProceduralSkyMaterial, environment: Environment, sun: DirectionalLight3D, night: float) -> void:
	sky.sky_top_color = SUNSET_TOP.lerp(NIGHT_TOP, night)
	sky.sky_horizon_color = SUNSET_HORIZON.lerp(NIGHT_HORIZON, night)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = GROUND_BOTTOM
	sky.sun_angle_max = 0.0
	environment.ambient_light_energy = lerpf(0.9, 0.3, night)
	sun.rotation_degrees = Vector3(lerpf(-9.0, -50.0, night), -30.0, 0.0)
	sun.light_energy = lerpf(0.9, 0.05, night)
	sun.light_color = SUN_COLOUR.lerp(MOON_COLOUR, night)


## The sky of a night preset: dark at the top, the colour of the mist at the horizon. `stars` is 0..1.
static func _night_sky(look: Dictionary, stars: float) -> ShaderMaterial:
	var base: Color = look["background"]
	return NightSky.make_material(base * 0.45, look["fog"], base, stars, 0.4, (look["fog"] as Color).lightened(0.12), 1.0)


## Chapter 5, ending A: the night environment turns toward dawn. 0 leaves it as it is, 1 is the
## morning (a pale background, warm ambient light, light fog).
static func blend_to_dawn(environment: Environment, from: Preset, amount: float) -> void:
	var look: Dictionary = NIGHTS[from]
	var t: float = clampf(amount, 0.0, 1.0)
	environment.background_color = (look["background"] as Color).lerp(DAWN_BACKGROUND, t)
	var sky: ShaderMaterial = null if environment.sky == null else environment.sky.sky_material as ShaderMaterial
	if sky != null:
		var base: Color = look["background"]
		var horizon: Color = (look["fog"] as Color).lerp(DAWN_FOG, t)
		NightSky.look(sky, (base * 0.45).lerp(DAWN_BACKGROUND, t), horizon, base.lerp(DAWN_BACKGROUND, t), 1.0 - t, 0.4,
			(look["fog"] as Color).lightened(0.12).lerp(DAWN_AMBIENT, t), 1.0 - t)
	environment.ambient_light_color = (look["ambient"] as Color).lerp(DAWN_AMBIENT, t)
	environment.ambient_light_energy = lerpf(float(look["ambient_energy"]), 0.8, t)
	environment.fog_light_color = (look["fog"] as Color).lerp(DAWN_FOG, t)
	environment.fog_density = lerpf(float(look["fog_density"]), float(look["fog_density"]) * 0.4, t)
