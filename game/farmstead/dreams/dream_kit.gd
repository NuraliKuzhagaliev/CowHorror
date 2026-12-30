class_name DreamKit
extends RefCounted
## What the dreams are made of: the artist's pairs of pictures, clean and rotten (assets/farm/dream, dream_rot.gdshader), his
## few other materials and the cube of the sky (assets/farm/models/env_farm_dreams.glb).

const SCENE: PackedScene = preload("res://assets/farm/models/env_farm_dreams.glb")
const SHELL: String = "dream_%d_sky_shell"
## Colours of things that shine by themselves.
const FIRE: Color = Color(1.0, 0.45, 0.1)
## What the walls of the holes are made of (DreamGround): "pit_" and one of these names.
const PITS: Array[StringName] = [&"mat_wood_planks", &"mat_bridge_old_concrete", &"mat_field_soil"]
const WATER: Color = Color(0.015, 0.02, 0.03, 0.82)

const PICTURES: String = "res://assets/farm/dream/dr_%s.png"
## Surface -> the name of its two pictures, "_a" clean and "_b" rotten.
const ROTS: Dictionary[StringName, String] = {
	&"mat_fh_wallpaper": "wallpaper", &"mat_fh_wall_int": "wall_int", &"mat_fh_floor": "floor", &"mat_fh_ceiling": "ceiling",
	&"mat_wood_planks": "planks", &"mat_bridge_old_concrete": "concrete", &"mat_l3_asphalt": "asphalt", &"mat_ug_mudfloor": "mudfloor",
	&"mat_graffiti_a": "graffiti_a", &"mat_graffiti_b": "graffiti_b", &"mat_field_soil": "soil", &"mat_ground_grass_dry": "grass_dry",
	&"mat_tree_bark": "bark", &"mat_hay": "hay", &"mat_bloody_clothes": "cloth", &"mat_metal_rust": "metal",
	&"mat_l3_corn_row": "corn", &"mat_l3_grass_tuft": "tuft", &"mat_l3_grass_tuft_b": "tuft_b", &"dream_door": "door", &"dream_tile": "tile",
}
## Those with holes in them: how far they thin out near the eyes and how far their tops sway (metres).
const CUT_OUT: Dictionary[StringName, Vector2] = {
	&"mat_l3_corn_row": Vector2(0.95, 0.16), &"mat_l3_grass_tuft": Vector2(0.0, 0.05), &"mat_l3_grass_tuft_b": Vector2(0.0, 0.05),
}
## Painted eyes that open: surface -> the map of them.
const EYES: Dictionary[StringName, String] = {&"mat_graffiti_a": "eyes_a", &"mat_graffiti_b": "eyes_b"}
## Lamps and what is on them: how bright each shines by itself.
const SHINING: Dictionary[StringName, float] = {&"lamp_bulb": 1.5, &"lamp_tube": 1.35, &"lamp_shade_in": 0.55}
const RECORDING: Color = Color(1.0, 0.08, 0.05)
const LENS: Color = Color(0.4, 0.62, 0.95)
const CAMERA: Color = Color(0.55, 0.57, 0.62)
## The glow on the bottom of a barrel that burns: under the flame, never brighter than it.
const EMBERS: Color = Color(0.5, 0.1, 0.02)
## The sackcloth of a scarecrow's face: pale, and in the darkest corn still a shade lighter than all round it.
const SACK: Color = Color(1.0, 0.9, 0.72)
const SACK_SHINES: float = 0.1
## The bones of the one behind: long in the ground.
const OLD_BONE: Color = Color(0.66, 0.6, 0.5)
const CORD: Color = Color(0.045, 0.04, 0.036)

static var _materials: Dictionary[StringName, Material] = {}
static var _shell: Mesh


## The materials by their names, ready for the PS1 look; those with holes in them (corn, stains) are seen from both sides.
static func materials() -> Dictionary[StringName, Material]:
	if _materials.is_empty():
		_read()
	return _materials


## The inner walls of a cube 120 m wide, its middle a little above the ground of the dream.
static func shell() -> Mesh:
	if _shell == null:
		_read()
	return _shell


static func _read() -> void:
	var scene: Node = SCENE.instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if String(piece.name) == SHELL % 1:
			_shell = piece.mesh
		for surface: int in piece.mesh.get_surface_count():
			var source: StandardMaterial3D = piece.mesh.surface_get_material(surface) as StandardMaterial3D
			if source != null and source.resource_name != "" and not ROTS.has(StringName(source.resource_name)):
				_materials[StringName(source.resource_name)] = _prepare(source)
	scene.free()
	var mask: Texture2D = picture("mask")
	for surface: StringName in ROTS:
		_materials[surface] = _rotting(surface, picture(ROTS[surface] + "_a"), picture(ROTS[surface] + "_b"), mask)
	for surface: StringName in PITS:
		_materials[StringName("pit_" + surface)] = _pit(picture(ROTS[surface] + "_b"))
	_let_blood_come_through(mask)
	for part: String in ["bone", "flesh", "cloth"]:
		var skin: StandardMaterial3D = _plain("cr_" + part, 0.0)
		if part == "cloth":
			skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			skin.alpha_scissor_threshold = 0.5
		elif part == "bone":
			skin.albedo_color = OLD_BONE
		_materials[StringName("creature_" + part)] = skin
	_materials[&"dream_fire"] = _glowing(FIRE, 3.0)
	_materials[&"dream_recording"] = _glowing(RECORDING, 3.0)
	_materials[&"dream_lens"] = _glowing(LENS, 0.9)
	_materials[&"dream_embers"] = _glowing(EMBERS, 1.0)
	var sack: StandardMaterial3D = _plain("cr_sack", SACK_SHINES)
	sack.albedo_color = SACK
	_materials[&"dream_sack"] = sack
	var hood: StandardMaterial3D = _plain("planks_b", 0.0)
	hood.albedo_color = Color(0.16, 0.15, 0.17)
	_materials[&"dream_hood"] = hood
	var body: StandardMaterial3D = _plain("metal_a", 0.0)
	body.albedo_color = CAMERA
	_materials[&"dream_camera"] = body
	_materials[&"lamp_bulb"] = _plain("lamp_bulb", SHINING[&"lamp_bulb"])
	_materials[&"lamp_tube"] = _plain("lamp_tube", SHINING[&"lamp_tube"])
	_materials[&"lamp_tube_dead"] = _plain("lamp_tube", 0.0)
	(_materials[&"lamp_tube_dead"] as StandardMaterial3D).albedo_color = Color(0.34, 0.33, 0.3)
	_materials[&"lamp_shade"] = _plain("lamp_shade", 0.0)
	_materials[&"lamp_shade_in"] = _plain("lamp_shade", SHINING[&"lamp_shade_in"])
	_materials[&"lamp_fitting"] = _plain("lamp_fix", 0.0)
	var cord: StandardMaterial3D = StandardMaterial3D.new()
	cord.albedo_color = CORD
	cord.metallic_specular = 0.0
	cord.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[&"lamp_cord"] = cord
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[&"dream_dark"] = dark
	var water: StandardMaterial3D = StandardMaterial3D.new()
	water.albedo_color = WATER
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.08
	water.metallic_specular = 0.9
	_materials[&"dream_water"] = water


static func picture(of: String) -> Texture2D:
	return load(PICTURES % of) as Texture2D


static func _rotting(surface: StringName, clean: Texture2D, rotten: Texture2D, mask: Texture2D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://game/farmstead/dreams/dream_rot.gdshader")
	material.set_shader_parameter(&"clean_tex", clean)
	material.set_shader_parameter(&"rot_tex", rotten)
	material.set_shader_parameter(&"mask", mask)
	if CUT_OUT.has(surface):
		material.set_shader_parameter(&"cut", 0.5)
		material.set_shader_parameter(&"near_fade", CUT_OUT[surface].x)
		material.set_shader_parameter(&"sway", CUT_OUT[surface].y)
	if EYES.has(surface):
		material.set_shader_parameter(&"has_eyes", true)
		material.set_shader_parameter(&"eye_map", picture(EYES[surface]))
		material.set_shader_parameter(&"eye_atlas", picture("eye"))
	return material


## There is no blood at first: it comes through with the rot.
static func _let_blood_come_through(mask: Texture2D) -> void:
	const BLOOD: StringName = &"mat_blood_decal"
	var stain: Texture2D = null
	var drawn: Material = _materials[BLOOD]
	if drawn is ShaderMaterial:
		stain = (drawn as ShaderMaterial).get_shader_parameter(&"albedo_tex") as Texture2D
	else:
		stain = (drawn as BaseMaterial3D).albedo_texture
	var nothing: ImageTexture = ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	var material: ShaderMaterial = _rotting(BLOOD, nothing, stain, mask)
	material.set_shader_parameter(&"cut", 0.5)
	_materials[BLOOD] = material


## The lamps go out or burn (0..1): the bulbs themselves, not only their light.
static func light_lamps(share: float) -> void:
	for lamp: StringName in SHINING:
		(materials()[lamp] as StandardMaterial3D).emission_energy_multiplier = SHINING[lamp] * share


static func _plain(of: String, shines: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = picture(of)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.metallic_specular = 0.0
	if shines > 0.0:
		material.emission_enabled = true
		material.emission = Color.BLACK
		material.emission_texture = material.albedo_texture
		material.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		material.emission_energy_multiplier = shines
	return material


static func _pit(picture_of: Texture2D) -> ShaderMaterial:
	var walls: ShaderMaterial = ShaderMaterial.new()
	walls.shader = preload("res://game/farmstead/dreams/dream_pit.gdshader")
	walls.set_shader_parameter(&"tex", picture_of)
	return walls


static func _prepare(source: StandardMaterial3D) -> Material:
	var own: StandardMaterial3D = source.duplicate() as StandardMaterial3D
	own.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	own.cull_mode = BaseMaterial3D.CULL_DISABLED if own.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else BaseMaterial3D.CULL_BACK
	var drawn: ShaderMaterial = PsxMaterial.convert_material(own, false)
	return drawn if drawn != null else own


static func _glowing(colour: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	return material
