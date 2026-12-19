class_name NightSky
extends RefCounted
## The sky of the open-air maps (assets/shaders/night_sky.gdshader): a gradient, stars at night, clouds that
## creep very slowly and the moon where the level's directional light stands. Cosmetic: every peer builds its own.

const SHADER: Shader = preload("res://assets/shaders/night_sky.gdshader")


## A sky material with the given look. `stars` and `moon` are 0..1 (0 at dusk), `clouds` is the share of the sky covered.
static func make_material(top: Color, horizon: Color, ground: Color, stars: float, clouds: float, cloud_colour: Color, moon: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	look(material, top, horizon, ground, stars, clouds, cloud_colour, moon)
	return material


## Changes the look of a material made here (the dusk turning into night).
static func look(material: ShaderMaterial, top: Color, horizon: Color, ground: Color, stars: float, clouds: float, cloud_colour: Color, moon: float) -> void:
	material.set_shader_parameter(&"top_color", top)
	material.set_shader_parameter(&"horizon_color", horizon)
	material.set_shader_parameter(&"ground_color", ground)
	material.set_shader_parameter(&"star_amount", stars)
	material.set_shader_parameter(&"cloud_amount", clouds)
	material.set_shader_parameter(&"cloud_color", cloud_colour)
	material.set_shader_parameter(&"moon_amount", moon)


## The colours of the sky after sunset; the `dusk_amount` of the material shows (1) or hides (0) them.
static func add_dusk(material: ShaderMaterial, middle: Color, cool: Color, cool_side: Vector2, veil: Color, shade: Color) -> void:
	material.set_shader_parameter(&"mid_color", middle)
	material.set_shader_parameter(&"cool_color", cool)
	material.set_shader_parameter(&"cool_side", cool_side.normalized())
	material.set_shader_parameter(&"veil_color", veil)
	material.set_shader_parameter(&"veil_shade", shade)
	material.set_shader_parameter(&"dusk_amount", 1.0)


## Draws the sky of `material` as the background of `environment`.
static func attach(environment: Environment, material: ShaderMaterial) -> void:
	var sky: Sky = Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
