class_name AfterRain
extends RefCounted
## A level under or after the rain: wet ground that shines where a light meets it, and a light mist.

const DARKER: float = 0.85
const ROUGHNESS: float = 0.5
const SHINE: float = 0.55
## A road is a sheet no thicker than this on the ground (`Graybox.strip`).
const SHEET: float = 0.12
const MIST_FROM: float = 3.0
const MIST_TO: float = 115.0
const MIST_PALER: float = 0.07


## The ground `ground` and the roads that lie straight in the level.
static func soak(level: Node3D, ground: Node) -> void:
	for node: Node in ground.find_children("*", "MeshInstance3D", true, false):
		_wet(node as MeshInstance3D, DARKER)
	for node: Node in level.get_children():
		var sheet: MeshInstance3D = node as MeshInstance3D
		if sheet != null and sheet.get_aabb().size.y <= SHEET:
			# Not darker: a road has to be found at night.
			_wet(sheet, 1.0)


static func _wet(mesh: MeshInstance3D, darker: float) -> void:
	var dry: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
	if dry == null:
		return
	var wet: BaseMaterial3D = dry.duplicate() as BaseMaterial3D
	wet.albedo_color = Color(dry.albedo_color * darker, dry.albedo_color.a)
	wet.roughness = ROUGHNESS
	wet.metallic_specular = SHINE
	mesh.material_override = wet


static func mist(environment: Environment) -> void:
	environment.fog_depth_begin = MIST_FROM
	environment.fog_depth_end = MIST_TO
	environment.fog_light_color = environment.fog_light_color.lightened(MIST_PALER)
