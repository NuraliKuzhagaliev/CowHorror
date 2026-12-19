class_name SteppeNight
extends RefCounted
## The night of the steppe, as in the riverside level: a sky with a moon that is seen but lights next to nothing, and
## thin fog. Shared by the embankment road and the farm.

const SKY: Color = Color(0.039, 0.051, 0.078)
const AMBIENT: Color = Color(0.11, 0.133, 0.188)
const FOG: Color = Color(0.078, 0.102, 0.141)
const SKY_TOP: Color = Color(0.012, 0.017, 0.042)
const CLOUD: Color = Color(0.17, 0.2, 0.31)
const MOON: Color = Color(0.75, 0.82, 1.0)


static func build(level: Node3D) -> Environment:
	var environment: Environment = Environment.new()
	environment.background_color = SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT
	# The moon is only seen; what lights the way is the bike's lamp and the flashlight.
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = FOG
	environment.fog_density = 0.012
	environment.fog_sky_affect = 0.12
	var sky: ShaderMaterial = NightSky.make_material(SKY_TOP, FOG, FOG * 0.4, 1.0, 0.5, CLOUD, 1.0)
	sky.set_shader_parameter(&"moon_color", MOON)
	sky.set_shader_parameter(&"moon_size", 0.034)
	NightSky.attach(environment, sky)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "Sky"
	world.environment = environment
	level.add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.56, 0.64, 0.84)
	moon.light_energy = 0.03
	moon.rotation_degrees = Vector3(-38.0, 40.0, 0.0)
	level.add_child(moon)
	return environment
