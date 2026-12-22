class_name FarmAhead
extends Node3D
## The warm lights of the farm that glimmer through the corn ahead of the riders (docs/story/SCRIPT_2026-12-22.md). The
## lanterns and their glows are the artist's (`env_loc03_farm_far_*`), as far from where the farm begins as on its own
## map, so nothing jumps when the field becomes the farm. The near glows show when the fog lets them (`RoadFog`); the
## far ones (`*_halo_far`) shine through the corn, and only to an eye in that field. Every peer does this for itself.

const GLOWS: String = "*farm_far*_halo*"
const FAR: String = "_halo_far"
## Near by as strong as the farm's own far glows (`FarmLights`); from farther than NEAR they are brighter and stay as
## big on the screen as at that distance, or a lit field and the blur of fear would swallow them.
const STRENGTH: float = 0.55
const FAR_STRENGTH: float = 1.0
const NEAR: float = 100.0
const FARTHEST: float = 260.0
## The far glows come up between these distances to the farm (metres): the edge of the field and well inside the corn.
const FIRST_SEEN: float = 240.0
const FULL: float = 150.0
const TREMBLE: float = 0.18

var _far: Array[MeshInstance3D] = []
var _looks: Array[StandardMaterial3D] = []
var _travel: Vector3 = Vector3.BACK
var _half_width: float = 0.0
var _time: float = 0.0


## `mark` is where the farm begins, `travel` the flat way the team rides there, `half_width` how wide the field is.
static func create(level: Node3D, model: Node3D, mark: Vector3, travel: Vector3, half_width: float) -> FarmAhead:
	var made: FarmAhead = FarmAhead.new()
	made.name = "FarmAhead"
	made.position = mark
	made._travel = travel
	made._half_width = half_width
	for node: Node in model.find_children(GLOWS, "MeshInstance3D", true, false):
		made._dress(node as MeshInstance3D)
	level.add_child(made)
	return made


## `distance` to where the farm begins.
static func strength_at(distance: float) -> float:
	return lerpf(STRENGTH, FAR_STRENGTH, smoothstep(0.0, NEAR, distance)) * (1.0 - smoothstep(FULL, FIRST_SEEN, distance))


static func size_at(distance: float) -> float:
	return clampf(distance, NEAR, FARTHEST) / NEAR


## How strong the far glows are to an eye at `point`: nothing outside the field.
func strength_for(point: Vector3) -> float:
	var to_farm: Vector3 = position - point
	if absf(to_farm.dot(_travel.cross(Vector3.UP))) > _half_width:
		return 0.0
	return strength_at(to_farm.dot(_travel))


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	var strength: float = strength_for(camera.global_position) if camera != null else 0.0
	for index: int in _far.size():
		var mesh: MeshInstance3D = _far[index]
		mesh.visible = strength > 0.0
		if not mesh.visible:
			continue
		mesh.scale = Vector3.ONE * size_at(mesh.global_position.distance_to(camera.global_position))
		var wave: float = sin(_time * 7.3 + index * 2.1) * 0.6 + sin(_time * 17.9 + index) * 0.4
		var light: float = strength * (1.0 - TREMBLE * (0.5 + 0.5 * wave))
		_looks[index].albedo_color = Color(light, light, light)


## Faces the eye, shines by itself, is not put out by the fog; a far one shows through the corn as well.
func _dress(mesh: MeshInstance3D) -> void:
	var source: StandardMaterial3D = mesh.get_active_material(0) as StandardMaterial3D
	if source == null:
		return
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_texture = source.albedo_texture
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.disable_fog = true
	glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mesh.material_override = glow
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if String(mesh.name).ends_with(FAR):
		glow.no_depth_test = true
		glow.render_priority = 10
		mesh.visible = false
		_far.append(mesh)
		_looks.append(glow)
