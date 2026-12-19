class_name RiverWater
extends RefCounted
## Makes the river of the artist's maps flow: its plain material is replaced by assets/shaders/psx_water.gdshader.

const SHADER: Shader = preload("res://assets/shaders/psx_water.gdshader")
const MATERIALS: Array[String] = ["mat_water_river", "mat_l3_water"]


## `flow` is where the water goes, in world x and z. Returns how many surfaces flow now.
static func apply_to(root: Node, flow: Vector2) -> int:
	var changed: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if source == null or not source.resource_name in MATERIALS or source.albedo_texture == null:
				continue
			var water: ShaderMaterial = ShaderMaterial.new()
			water.shader = SHADER
			water.set_shader_parameter(&"albedo_tex", source.albedo_texture)
			water.set_shader_parameter(&"flow_dir", flow)
			mesh.set_surface_override_material(surface, water)
			changed += 1
	return changed
