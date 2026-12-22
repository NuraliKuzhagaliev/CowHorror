class_name FarmLights
extends Node
## The lights that lead the team out of the corn to the farm (docs/reference/artist_v15/ASSETS_farm.md, v11): kerosene
## lanterns on stakes along the trampled path, on the fence, and the high one over the gap. Each has a glow (`*_halo`)
## that faces the eye and is not put out by the fog; the stakes and the high lamp have a second one (`*_halo_far`) that
## shines through the corn, shown only while the camera is in the field before the fence. Every peer does this for itself.

const LANTERN: Color = Color("ff9440")
const LANTERN_RANGE: float = 6.0
const LANTERN_ENERGY: float = 1.1
## Landmarks fade only beyond this (metres); the other lamps of the map much sooner.
const LANDMARK_FADE: float = 140.0
const FADE_LENGTH: float = 15.0
## A flame trembles by this share of its light, it does not go out like a bulb.
const TREMBLE: float = 0.22
const BEACON: String = "light_p_farm_beacon"
const ZONE: String = "zone_halo_far_arrival"
const HALO: String = "mat_halo_"
const HALO_FAR: String = "mat_halo_far"
const HALO_FAR_STRENGTH: float = 0.55

var _far: Array[MeshInstance3D] = []
var _zone: AABB = AABB()
var _flames: Array[OmniLight3D] = []
var _time: float = 0.0


## Before `RiversideKit.build_lights_and_led`, so that it finds nothing left to do at the lanterns.
static func apply_to(holder: Node3D) -> FarmLights:
	var lights: FarmLights = FarmLights.new()
	lights.name = "FarmLights"
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		lights._dress_halo(node as MeshInstance3D)
	for node: Node in holder.find_children("light_l_*", "Node3D", true, false):
		lights._light_lantern(node as Node3D)
	var zone: Node3D = holder.find_child(ZONE, true, false) as Node3D
	if zone != null:
		var half: Vector3 = zone.scale.abs()
		lights._zone = AABB(zone.position - half, half * 2.0)
	holder.add_child(lights)
	return lights


## After the lamps of the map are made: the high one is a landmark too.
static func reach_far(holder: Node3D) -> void:
	var beacon: Node = holder.find_child(BEACON, true, false)
	var light: Light3D = beacon.get_node_or_null(^"Light") as Light3D if beacon != null else null
	if light != null:
		light.distance_fade_begin = LANDMARK_FADE


func _light_lantern(anchor: Node3D) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	light.omni_range = LANTERN_RANGE
	light.light_color = LANTERN
	light.light_energy = LANTERN_ENERGY
	light.distance_fade_enabled = true
	light.distance_fade_begin = LANDMARK_FADE
	light.distance_fade_length = FADE_LENGTH
	anchor.add_child(light)
	_flames.append(light)


func _dress_halo(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return
	var source: StandardMaterial3D = mesh.get_active_material(0) as StandardMaterial3D
	if source == null or not source.resource_name.begins_with(HALO):
		return
	var is_far: bool = source.resource_name.begins_with(HALO_FAR)
	var glow: StandardMaterial3D = source.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.disable_fog = true
	glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	if is_far:
		glow.no_depth_test = true
		glow.render_priority = 10
		glow.albedo_color = Color(HALO_FAR_STRENGTH, HALO_FAR_STRENGTH, HALO_FAR_STRENGTH)
		mesh.visible = false
		_far.append(mesh)
	# As an override of the whole mesh: the PS1 material does not take it for one of its own.
	mesh.material_override = glow
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_time += delta
	for index: int in _flames.size():
		var wave: float = sin(_time * 7.3 + index * 2.1) * 0.6 + sin(_time * 17.9 + index) * 0.4
		_flames[index].light_energy = LANTERN_ENERGY * (1.0 - TREMBLE * (0.5 + 0.5 * wave))
	var camera: Camera3D = get_viewport().get_camera_3d()
	var is_in_the_field: bool = camera != null and _zone.has_point(camera.global_position)
	for mesh: MeshInstance3D in _far:
		mesh.visible = is_in_the_field
