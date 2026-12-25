extends Node3D
## Capture helper (not shipped): fixed views of the two riverside locations, with fps and draw calls.
## `-- OUT_PREFIX` writes OUT_PREFIX_NN.png

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
## [name, eye (model coordinates), target (model coordinates)]
const VIEWS: Array = [
	["01_start", Vector3(-19.8, 2.2, -61.9), Vector3(20.0, 2.0, -52.0)],
	["02_city_back", Vector3(70.0, 3.0, -42.0), Vector3(-20.0, 6.0, -50.0)],
	["03_bridge_view", Vector3(1434.7, 11.2, -70.6), Vector3(1500.0, 8.0, -20.0)],
	["04_station", Vector3(1545.0, 11.0, -68.0), Vector3(1578.0, 10.0, -100.0)],
	["05_shop", Vector3(1576.8, 10.8, -97.5), Vector3(1584.0, 10.0, -101.5)],
	["06_far_end", Vector3(1500.0, 5.6, 20.0), Vector3(1493.0, 4.5, 60.0)],
	["07_shelves", Vector3(1575.0, 11.0, -99.0), Vector3(1583.0, 10.0, -104.0)],
]
const SETTLE_SECONDS: float = 1.5

var _prefix: String = ""
var _camera: Camera3D
var _index: int = -1
var _level: Node
var _clock: float = 0.0
var _busy: bool = false


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var level: Node = LEVEL.instantiate()
	add_child(level)
	_level = level
	if OS.get_cmdline_user_args().has("bright"):
		# A day-like light to check the geometry itself.
		for node: Node in level.find_children("*", "WorldEnvironment", true, false):
			var environment: Environment = (node as WorldEnvironment).environment
			environment.fog_enabled = false
			environment.volumetric_fog_enabled = false
			environment.ambient_light_color = Color.WHITE
			environment.ambient_light_energy = 1.0
	_camera = Camera3D.new()
	_camera.fov = 70.0
	add_child(_camera)
	_camera.make_current()
	_next()


func _next() -> void:
	_index += 1
	_clock = 0.0
	if _index >= VIEWS.size():
		get_tree().quit()
		return
	level_night(_index >= 2)
	_camera.global_position = RiversideKit.to_world(VIEWS[_index][1])
	_camera.look_at(RiversideKit.to_world(VIEWS[_index][2]))


## The station is seen at night, the town at dusk.
func level_night(night: bool) -> void:
	if bool(_level.get(&"is_night")) != night:
		_level.call(&"set_night", night)
	_level.call(&"cover", false, 0.0)


func _process(delta: float) -> void:
	_clock += delta
	if _busy or _index >= VIEWS.size() or _clock < SETTLE_SECONDS:
		return
	_busy = true
	print("VIEW %s fps %d draw_calls %d primitives %d" % [VIEWS[_index][0], Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_prefix, VIEWS[_index][0]])
	_busy = false
	_next()
