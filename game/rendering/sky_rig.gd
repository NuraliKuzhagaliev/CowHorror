class_name SkyRig
extends Node3D
## The painted sky of map set v23 with the light, the fog and the water that belong to it (after the map artist's
## `sky_rig.gd`). A level makes one; it builds the level's only WorldEnvironment (child `Sky`) and its sun or moon.
## Cosmetic: every peer runs its own, the level tells them all when it changes.
## - `apply` shows a sky at once, `change_to` turns one into another (clouds roll in and out);
## - `vision` shows the sky of a nightmare for a moment, to this player alone;
## - `RoadFog` and `Storm` work on top of `environment` and of `set_storm`.

signal sky_changed(kind: Kind)

enum Kind { NONE, SUNSET, NIGHT_STARS, NIGHT_CLOUDS, DAWN, RED_MOON, ECLIPSE }

const GROUP: StringName = &"sky_rig"
const SHADER: Shader = preload("res://assets/shaders/sky_psx.gdshader")
const PICTURES: String = "res://assets/sky/textures/%s.png"
## What the sky and the water that mirrors it share.
const SHARED: Array[StringName] = [
	&"sky_a", &"sky_b", &"cloud_tex", &"blend", &"mix_a", &"mix_b", &"yaw", &"storm", &"flash", &"dissolve", &"sky_tint",
]
const SHADOW_REACH: float = 60.0
## The moon is seen, but it does not light the land (the owner, 2026-12-19): the artist's 0.34 made a flashlight useless.
const MOON_ENERGY: float = 0.12


## One sky: its picture and the numbers that go with it.
class Look:
	extends RefCounted
	var picture: String
	## Stars, drifting clouds, the moon behind them (0..1 each).
	var layers: Vector3
	var sun_colour: Color
	var sun_energy: float
	## Height of the sun or moon over the horizon (degrees).
	var sun_height: float
	var ambient: Color
	var ambient_energy: float
	## The share of the ambient light that comes from the sky itself.
	var ambient_sky: float
	var fog: Color
	## Begin, end (metres), curve, density.
	var fog_depth: Vector4
	## How much of its colour the fog takes from the sky, and how much of it lies on the sky.
	var fog_sky: Vector2
	## How much sky the water shows, and the path of the moon on it.
	var water: Vector2
	## The painted sky is multiplied by this: how much of its light is left, and how red that is.
	var tint: Color

	func _init(name_of: String, layers_of: Vector3, sun: Array, light: Array, mist: Array, mirror: Vector2, paint: Color = Color.WHITE) -> void:
		picture = name_of
		layers = layers_of
		sun_colour = sun[0]
		sun_energy = sun[1]
		sun_height = sun[2]
		ambient = light[0]
		ambient_energy = light[1]
		ambient_sky = light[2]
		fog = mist[0]
		fog_depth = mist[1]
		fog_sky = mist[2]
		water = mirror
		tint = paint

	## The numbers between this one and another.
	func toward(other: Look, share: float) -> Look:
		return Look.new(other.picture, other.layers,
			[sun_colour.lerp(other.sun_colour, share), lerpf(sun_energy, other.sun_energy, share), lerpf(sun_height, other.sun_height, share)],
			[ambient.lerp(other.ambient, share), lerpf(ambient_energy, other.ambient_energy, share), lerpf(ambient_sky, other.ambient_sky, share)],
			[fog.lerp(other.fog, share), fog_depth.lerp(other.fog_depth, share), fog_sky.lerp(other.fog_sky, share)],
			water.lerp(other.water, share), tint.lerp(other.tint, share))


## Where the glow of the dusk or the moon stands: 0 is -Z, 90 is +X (degrees).
var heading: float = 0.0:
	set(value):
		heading = value
		_aim()
var kind: Kind = Kind.NONE
var environment: Environment
var light: DirectionalLight3D
var material: ShaderMaterial
## The numbers on screen now.
var look: Look
## How much more of the night this player's eyes see when they have got used to the dark (RoomLight; 1 is no more).
var eyes: float = 1.0:
	set(value):
		eyes = value
		if look != null:
			environment.ambient_light_energy = look.ambient_energy * eyes

var _from: Look
var _to: Look
var _tween: Tween
var _water: Array[ShaderMaterial] = []


static func looks(which: Kind) -> Look:
	match which:
		Kind.SUNSET:
			# The last of a blood red evening (the owner, 2027-01-01: everything darker, from the first minute on).
			return Look.new("sky_1_sunset", Vector3.ZERO, [Color("ff6a48"), 0.34, 9.0], [Color("a06464"), 1.05, 0.7],
				[Color("4a2024"), Vector4(14.0, 420.0, 0.8, 0.92), Vector2(0.85, 0.0)], Vector2(0.95, 0.0), Color(0.56, 0.27, 0.27))
		Kind.NIGHT_STARS:
			return Look.new("sky_2_night_stars", Vector3(0.4, 0.0, 0.0), [Color("a9b4ff"), MOON_ENERGY, 34.0], [Color("343a66"), 0.8, 0.65],
				[Color("0a0a16"), Vector4(10.0, 260.0, 0.8, 0.96), Vector2(0.8, 0.0)], Vector2(0.95, 1.0), Color(0.5, 0.48, 0.56))
		Kind.DAWN:
			return Look.new("sky_4_dawn", Vector3(0.9, 0.0, 0.0), [Color("ffc79a"), 0.7, 11.0], [Color("8f8fc0"), 0.85, 0.75],
				[Color("c9a2a4"), Vector4(10.0, 420.0, 0.75, 0.92), Vector2(0.85, 0.0)], Vector2(0.95, 0.0))
		Kind.RED_MOON:
			return Look.new("sky_5_dream_red_moon", Vector3.ZERO, [Color("ffb0a0"), 0.24, 26.0], [Color("6a2430"), 0.8, 0.55],
				[Color("16040a"), Vector4(8.0, 240.0, 0.75, 0.95), Vector2(0.4, 0.0)], Vector2(0.95, 0.8))
		Kind.ECLIPSE:
			return Look.new("sky_6_dream_eclipse", Vector3.ZERO, [Color("ff5a48"), 0.16, 30.0], [Color("401820"), 0.8, 0.55],
				[Color("0c0205"), Vector4(6.0, 180.0, 0.7, 0.97), Vector2(0.35, 0.0)], Vector2(0.95, 0.4))
	return Look.new("sky_3_night_clouds", Vector3(0.0, 1.0, 0.4), [Color("8f9ac8"), MOON_ENERGY * 0.6, 36.0], [Color("2c3252"), 1.45, 0.55],
		[Color("0a0b16"), Vector4(6.0, 170.0, 0.7, 0.97), Vector2(0.48, 0.12)], Vector2(0.9, 0.5))


## `light_name` is what the level calls its sun or moon.
static func create(level: Node3D, which: Kind, heading_of: float = 0.0, light_name: String = "Moon") -> SkyRig:
	var rig: SkyRig = SkyRig.new()
	rig.name = "SkyRig"
	rig._build(level, light_name)
	rig.heading = heading_of
	level.add_child(rig)
	rig.apply(which)
	return rig


## The rig of the level `node` is in, or null.
static func of(node: Node) -> SkyRig:
	return node.get_tree().get_first_node_in_group(GROUP) as SkyRig if node.is_inside_tree() else null


func _build(level: Node3D, light_name: String) -> void:
	add_to_group(GROUP)
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"star_tex", _picture("sky_stars"))
	material.set_shader_parameter(&"cloud_tex", _picture("sky_clouds"))
	environment = Environment.new()
	var sky: Sky = Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# The pictures are painted for the 15 bits of the screen: nothing may bend their colours.
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "Sky"
	world.environment = environment
	level.add_child(world)
	light = DirectionalLight3D.new()
	light.name = light_name
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = SHADOW_REACH
	light.shadow_blur = 0.6
	light.shadow_opacity = 0.72
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	level.add_child(light)


static func _picture(name_of: String) -> Texture2D:
	return load(PICTURES % name_of) as Texture2D


## At once.
func apply(which: Kind) -> void:
	if which == Kind.NONE:
		return
	_stop()
	kind = which
	_to = looks(which)
	_from = _to
	material.set_shader_parameter(&"sky_a", _picture(_to.picture))
	material.set_shader_parameter(&"mix_a", _to.layers)
	material.set_shader_parameter(&"mix_b", _to.layers)
	material.set_shader_parameter(&"dissolve", 0.0)
	_step(1.0)
	material.set_shader_parameter(&"blend", 0.0)
	refresh_water()
	sky_changed.emit(which)


## Slowly, in `seconds`.
func change_to(which: Kind, seconds: float) -> void:
	if which == kind or which == Kind.NONE:
		return
	if seconds <= 0.05 or not is_inside_tree():
		apply(which)
		return
	if _tween != null:
		# Half way between two: from what is nearer.
		apply(kind)
	_from = look
	_to = looks(which)
	kind = which
	material.set_shader_parameter(&"sky_b", _picture(_to.picture))
	material.set_shader_parameter(&"mix_b", _to.layers)
	_tween = create_tween()
	_tween.tween_method(_step, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(apply.bind(which))


## For `hold` seconds the sky of a nightmare stands there, pixel by pixel, then falls back in `back` seconds.
func vision(which: Kind = Kind.RED_MOON, hold: float = 1.4, back: float = 3.2) -> void:
	if _tween != null or kind == Kind.NONE or not is_inside_tree():
		return
	_from = looks(kind)
	_to = looks(which)
	material.set_shader_parameter(&"sky_b", _picture(_to.picture))
	material.set_shader_parameter(&"mix_b", _to.layers)
	material.set_shader_parameter(&"dissolve", 1.0)
	_tween = create_tween()
	_tween.tween_method(_step, 0.0, 1.0, 0.12)
	_tween.tween_interval(hold)
	_tween.tween_method(_step, 1.0, 0.0, back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(apply.bind(kind))


## Bad weather darkens the sky (0..1), lightning lights the clouds from inside (0..1).
func set_storm(power: float, flash: float) -> void:
	material.set_shader_parameter(&"storm", power)
	material.set_shader_parameter(&"flash", flash)
	_push_water()


## The river mirrors this sky. Called again when a level has put its water in.
func refresh_water() -> void:
	_water.clear()
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(RiverWater.GROUP):
		_water.append_array(RiverWater.materials_of(node as MeshInstance3D))
	_push_water()


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _push_water() -> void:
	for water: ShaderMaterial in _water:
		for parameter: StringName in SHARED:
			water.set_shader_parameter(parameter, material.get_shader_parameter(parameter))
		water.set_shader_parameter(&"mirror", look.water.x)
		water.set_shader_parameter(&"moon_path", look.water.y)


func _step(share: float) -> void:
	look = _from.toward(_to, share)
	material.set_shader_parameter(&"blend", share)
	_aim()
	light.light_color = look.sun_colour
	light.light_energy = look.sun_energy
	environment.ambient_light_color = look.ambient
	environment.ambient_light_energy = look.ambient_energy * eyes
	environment.ambient_light_sky_contribution = look.ambient_sky
	environment.fog_light_color = look.fog
	environment.fog_depth_begin = look.fog_depth.x
	environment.fog_depth_end = look.fog_depth.y
	environment.fog_depth_curve = look.fog_depth.z
	environment.fog_density = look.fog_depth.w
	environment.fog_aerial_perspective = look.fog_sky.x
	environment.fog_sky_affect = look.fog_sky.y
	material.set_shader_parameter(&"sky_tint", Vector3(look.tint.r, look.tint.g, look.tint.b))
	_push_water()


## The light falls from where the moon or the glow is painted.
func _aim() -> void:
	material.set_shader_parameter(&"yaw", deg_to_rad(heading))
	if look != null:
		light.rotation = Vector3(-deg_to_rad(look.sun_height), PI - deg_to_rad(heading), 0.0)
