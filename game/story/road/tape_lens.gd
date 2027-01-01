class_name TapeLens
extends SubViewport
## The lens of Arman's camcorder: renders one frame of the world as the camera sees it, not as the players do. At night it has an
## air of its own, without the fog that closes the eyes of the players and light enough to tell who is who, and by NightShot an infrared
## lamp on the camera that no player ever sees. The picture is developed on the graphics card (tape_develop.gdshader).

const SIZE: Vector2i = Vector2i(320, 240)
## Nearer than this is his own hand, or the grass it lies in: never in the picture.
const NEAR: float = 0.15
const FAR: float = 160.0
## Seen only by this camera (the whole body of the one who plays here, head and all; and the lamp of NightShot).
const LAYER: int = OwnBodyLook.WHOLE_BODY_LAYER
const DEVELOP: Shader = preload("res://assets/shaders/tape_develop.gdshader")
## For each `TapeShot.Light`: the gain, how much colour is left, how far the corners go dark.
const GAIN: Array[float] = [1.3, 2.5, 2.6]
const COLOUR: Array[float] = [0.8, 0.85, 0.0]
const CORNERS: Array[float] = [0.0, 0.5, 0.45]
## The night as the lamp and as NightShot leave it: what is beyond their light, and the light that is everywhere.
const DARK: Array[Color] = [Color.BLACK, Color(0.016, 0.021, 0.034), Color(0.022, 0.022, 0.022)]
const AMBIENT: Array[float] = [0.0, 0.24, 0.2]
const AMBIENT_COLOUR: Color = Color(0.72, 0.8, 1.0)
## What stands farther behind the one who is filmed than this sinks into the dark, over so many metres.
const DARK_BEHIND: float = 3.0
const DARK_OVER: float = 40.0
const INFRARED_ENERGY: float = 2.4
const INFRARED_RANGE: float = 60.0

var _camera: Camera3D
var _look: ShaderMaterial
var _airs: Array[Environment] = []
var _infrared: SpotLight3D


static func create(parent: Node) -> TapeLens:
	var made: TapeLens = TapeLens.new()
	made.name = "Lens"
	parent.add_child(made)
	return made


func _ready() -> void:
	size = SIZE
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_DISABLED
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.near = NEAR
	_camera.far = FAR
	_camera.cull_mask = 1048575 | LAYER
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	_infrared = SpotLight3D.new()
	_infrared.name = "Infrared"
	_infrared.layers = LAYER
	_infrared.spot_angle = 50.0
	_infrared.spot_range = INFRARED_RANGE
	_infrared.spot_attenuation = 0.35
	_infrared.light_volumetric_fog_energy = 0.0
	_infrared.visible = false
	_camera.add_child(_infrared)
	for light: int in TapeShot.Light.size():
		_airs.append(_air(light))
	_build_darkroom()


## Where the picture is developed: over the whole of it.
func _build_darkroom() -> void:
	_look = ShaderMaterial.new()
	_look.shader = DEVELOP
	var sheet: ColorRect = ColorRect.new()
	sheet.name = "Darkroom"
	sheet.material = _look
	sheet.size = SIZE
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)


## The air of the camera by this light; by day that of the level itself.
static func _air(light: int) -> Environment:
	if light == TapeShot.Light.DAY:
		return null
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = DARK[light]
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = AMBIENT_COLOUR
	air.ambient_light_energy = AMBIENT[light]
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_light_color = DARK[light]
	air.fog_density = 1.0
	air.fog_sky_affect = 1.0
	return air


## One frame, as it is now: null where nothing renders. `far`: how far off the one is who is filmed.
func take(shot: TapeShot, far: float) -> Image:
	_camera.global_transform = shot.from
	_camera.fov = shot.fov
	var air: Environment = _airs[shot.light]
	if air != null:
		air.fog_depth_begin = far + DARK_BEHIND
		air.fog_depth_end = far + DARK_BEHIND + DARK_OVER
	_camera.environment = air
	_look.set_shader_parameter(&"gain", GAIN[shot.light])
	_look.set_shader_parameter(&"colour", COLOUR[shot.light])
	_look.set_shader_parameter(&"corners", CORNERS[shot.light])
	_look.set_shader_parameter(&"night", 1.0 if shot.light == TapeShot.Light.NIGHT_SHOT else 0.0)
	_infrared.visible = shot.light == TapeShot.Light.NIGHT_SHOT
	_infrared.light_energy = INFRARED_ENERGY * clampf(far / 8.0, 0.1, 2.5)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_infrared.visible = false
	return get_texture().get_image() if is_inside_tree() else null
