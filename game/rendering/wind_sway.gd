class_name WindSway
extends RefCounted
## Makes the alpha-cut plants of a model move in the wind: grass, corn, wheat, sunflowers, reeds, bushes and the
## crowns of trees get the wind material (assets/shaders/psx_foliage.gdshader) in place of the plain one. The shared
## material keeps the texture and the alpha cut; each mesh tells it where its own base is, so the roots stay still.
## Trunks and everything solid are not touched.

const SHADER: Shader = preload("res://assets/shaders/psx_foliage.gdshader")

## How far the top of each kind of plant leans in the strongest wind (metres): a material name part -> lean.
const LEAN: Dictionary[String, float] = {
	"corn_row": 0.3, "wheat_row": 0.22, "sunflower_row": 0.12, "reeds": 0.26, "grass_tuft": 0.18,
	"thornbush": 0.1, "foliage_bush": 0.14, "foliage_poplar": 0.45, "foliage_elm": 0.3, "drytree": 0.12,
}
## Plants too short to bend much and bushes keep a smaller flutter.
const DEFAULT_LEAN: float = 0.15
## Meshes of plants larger than this (metres: whole fields and lawns, not one tree or bush) throw no shadow.
const NO_SHADOW_SIZE: float = 25.0

static var _cache: Dictionary[String, ShaderMaterial] = {}


## The lean of a material (metres), or 0 if it is not a plant that moves.
static func lean_for(material_name: String) -> float:
	var lowered: String = material_name.to_lower()
	for part: String in LEAN:
		if lowered.contains(part):
			return LEAN[part]
	return DEFAULT_LEAN if lowered.contains("foliage") else 0.0


## Every plant mesh under `root` moves in the wind. `fade` (metres gone, metres whole) dithers the stalks of the corn
## away in front of the eyes, so riding through the field never puts the view inside a leaf. Returns how many surfaces
## were changed.
static func apply_to(root: Node, fade: Vector2 = Vector2.ZERO) -> int:
	var changed: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box: AABB = mesh.get_aabb()
		var touched: bool = false
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if source == null or source.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				continue
			var lean: float = lean_for(source.resource_name)
			if lean <= 0.0:
				continue
			var is_corn: bool = source.resource_name.to_lower().contains("corn_row")
			mesh.set_surface_override_material(surface, _material_for(source, lean, fade if is_corn else Vector2.ZERO))
			changed += 1
			touched = true
		if touched:
			# Cut-out leaves in a shadow map cost more than anything else here, and their shadows flicker in the wind.
			if mesh.get_aabb().size.length() > NO_SHADOW_SIZE:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.set_instance_shader_parameter(&"base_y", box.position.y)
			mesh.set_instance_shader_parameter(&"height", maxf(box.size.y, 0.1))
	return changed


## Something big runs through the plants: they bend away from `at` within `reach` metres (0: nothing does). This peer only.
static func bend(at: Vector3, reach: float) -> void:
	for key: String in _cache:
		_cache[key].set_shader_parameter(&"pushed_by", Vector4(at.x, at.y, at.z, reach))


## The way something big has just come through the plants: they lie down along it and their tops still shudder. Up to
## WAKES places, each x and z in the world, how much is left of it (0 to 1) and its reach (metres). This peer only.
const WAKES: int = 6


static func wake(places: Array[Vector4]) -> void:
	var all: PackedVector4Array = PackedVector4Array(places.slice(0, WAKES))
	all.resize(WAKES)
	for key: String in _cache:
		_cache[key].set_shader_parameter(&"wake", all)
		_cache[key].set_shader_parameter(&"has_wake", not places.is_empty())


static func _material_for(source: StandardMaterial3D, lean: float, fade: Vector2) -> ShaderMaterial:
	var key: String = "%d_%s" % [source.get_instance_id(), fade]
	if _cache.has(key) and is_instance_valid(_cache[key]):
		return _cache[key]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"albedo", source.albedo_color)
	material.set_shader_parameter(&"alpha_cut", source.alpha_scissor_threshold)
	material.set_shader_parameter(&"uv_scale", Vector2(source.uv1_scale.x, source.uv1_scale.y))
	material.set_shader_parameter(&"use_vertex_color", source.vertex_color_use_as_albedo)
	material.set_shader_parameter(&"sway", lean)
	material.set_shader_parameter(&"fade_range", fade)
	if source.albedo_texture != null:
		material.set_shader_parameter(&"albedo_tex", source.albedo_texture)
	_cache[key] = material
	return material
