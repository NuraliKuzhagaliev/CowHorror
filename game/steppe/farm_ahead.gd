class_name FarmAhead
extends Node3D
## The warm lights of the farm that glimmer through the corn ahead of the riders (docs/story/SCRIPT_2026-12-22.md): the
## lanterns on stakes along the path and the high one over the gap, where they stand on the farm's own map, so nothing
## jumps when the field becomes the farm (`FarmLights` shows the same glows there). They come up as the eye goes into
## the field, not from the road. Every peer does this for itself.

## From the point where the team comes out on the farm's map: metres to the right, up from the ground and ahead.
const LIGHTS: Array[Vector3] = [Vector3(1.2, 2.9, 23.0), Vector3(-3.0, 2.4, 45.0), Vector3(-1.0, 1.8, 67.0), Vector3(0.5, 9.6, 95.8)]
const SIZES: Array[float] = [1.8, 1.8, 1.8, 8.0]
const WARM: Color = Color("ff9440")
## Near by as strong and as big as the farm's own far glows; from farther than NEAR they are brighter and stay
## as big on the screen as at that distance, or a lit field and the blur of fear would swallow them.
const STRENGTH: float = 0.55
const FAR_STRENGTH: float = 1.0
const NEAR: float = 100.0
const FARTHEST: float = 260.0
## The glow comes up between these distances to the farm (metres): the edge of the field and well inside the corn.
const FIRST_SEEN: float = 240.0
const FULL: float = 150.0
const TREMBLE: float = 0.18

var _glows: Array[StandardMaterial3D] = []
var _travel: Vector3 = Vector3.BACK
var _time: float = 0.0


## `mark` is where the farm begins, `travel` the flat way the team rides there.
static func create(level: Node3D, mark: Vector3, travel: Vector3) -> FarmAhead:
	var made: FarmAhead = FarmAhead.new()
	made.name = "FarmAhead"
	made.position = mark
	made._travel = travel
	level.add_child(made)
	return made


## `distance` to where the farm begins.
static func strength_at(distance: float) -> float:
	return lerpf(STRENGTH, FAR_STRENGTH, smoothstep(0.0, NEAR, distance)) * (1.0 - smoothstep(FULL, FIRST_SEEN, distance))


static func size_at(distance: float) -> float:
	return clampf(distance, NEAR, FARTHEST) / NEAR


func _ready() -> void:
	var picture: GradientTexture2D = _picture()
	var right: Vector3 = _travel.cross(Vector3.UP)
	for index: int in LIGHTS.size():
		var glow: StandardMaterial3D = _material(picture)
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2.ONE * SIZES[index]
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = glow
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at: Vector3 = LIGHTS[index]
		mesh.position = right * at.x + Vector3.UP * at.y + _travel * at.z
		add_child(mesh)
		_glows.append(glow)


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	var strength: float = 0.0
	if camera != null:
		var ahead: float = (global_position - camera.global_position).dot(_travel)
		strength = strength_at(ahead)
	visible = strength > 0.0
	if not visible:
		return
	for mesh: Node in get_children():
		(mesh as MeshInstance3D).scale = Vector3.ONE * size_at((mesh as MeshInstance3D).global_position.distance_to(camera.global_position))
	for index: int in _glows.size():
		var wave: float = sin(_time * 7.3 + index * 2.1) * 0.6 + sin(_time * 17.9 + index) * 0.4
		var light: float = strength * (1.0 - TREMBLE * (0.5 + 0.5 * wave))
		_glows[index].albedo_color = Color(WARM.r * light, WARM.g * light, WARM.b * light)


## Seen through the corn, not put out by the fog.
static func _material(picture: Texture2D) -> StandardMaterial3D:
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.disable_fog = true
	glow.no_depth_test = true
	glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.render_priority = 10
	glow.albedo_texture = picture
	return glow


static func _picture() -> GradientTexture2D:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.35, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.8), Color(1.0, 1.0, 1.0, 0.22), Color(1.0, 1.0, 1.0, 0.0)])
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = ramp
	picture.width = 64
	picture.height = 64
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	return picture
