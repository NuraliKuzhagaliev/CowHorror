class_name DreamKit
extends RefCounted
## What the dreams are made of, out of the artist's file (assets/farm/models/env_farm_dreams.glb): his materials and the
## cube of the sky.

const SCENE: PackedScene = preload("res://assets/farm/models/env_farm_dreams.glb")
const SHELL: String = "dream_%d_sky_shell"
## Colours of things that shine by themselves.
const BULB: Color = Color(1.0, 0.7, 0.4)
const FIRE: Color = Color(1.0, 0.45, 0.1)
## What the walls of the holes are made of (DreamGround): "pit_" and one of these names.
const PITS: Array[StringName] = [&"mat_wood_planks", &"mat_bridge_old_concrete", &"mat_field_soil"]
const WATER: Color = Color(0.015, 0.02, 0.03, 0.82)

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
			if source != null and source.resource_name != "":
				_materials[StringName(source.resource_name)] = _prepare(source)
				if PITS.has(StringName(source.resource_name)):
					_materials[StringName("pit_" + source.resource_name)] = _pit(source.albedo_texture)
	scene.free()
	_materials[&"dream_bulb"] = _glowing(BULB)
	_materials[&"dream_fire"] = _glowing(FIRE)
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK
	_materials[&"dream_dark"] = dark
	var water: StandardMaterial3D = StandardMaterial3D.new()
	water.albedo_color = WATER
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.08
	water.metallic_specular = 0.9
	_materials[&"dream_water"] = water


static func _pit(picture: Texture2D) -> ShaderMaterial:
	var walls: ShaderMaterial = ShaderMaterial.new()
	walls.shader = preload("res://game/farmstead/dreams/dream_pit.gdshader")
	walls.set_shader_parameter(&"tex", picture)
	return walls


static func _prepare(source: StandardMaterial3D) -> Material:
	var own: StandardMaterial3D = source.duplicate() as StandardMaterial3D
	own.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	own.cull_mode = BaseMaterial3D.CULL_DISABLED if own.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else BaseMaterial3D.CULL_BACK
	var drawn: ShaderMaterial = PsxMaterial.convert_material(own, false)
	return drawn if drawn != null else own


static func _glowing(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = 3.0
	return material
