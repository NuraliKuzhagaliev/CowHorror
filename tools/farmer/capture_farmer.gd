extends Node3D
## Capture helper (not shipped): the farmer walking up to a 2.05 m doorframe, stooping under it and straightening up.
## `-- OUT_PREFIX` writes OUT_PREFIX_NN.png every 0.4 s.
const FRAME_HEIGHT: float = 2.05
const SHOT_EVERY: float = 0.4
const SHOTS: int = 22

var _prefix: String = ""
var _t: float = 0.0
var _next: int = 0
var _farmer: Farmer
var _cam: Camera3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 150.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.3, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	add_child(env)
	Graybox.box(self, Vector3(80.0, 0.2, 80.0), Vector3(0.0, -0.1, 0.0), Color(0.3, 0.36, 0.22))
	var wall: Color = Color(0.55, 0.5, 0.42)
	Graybox.box(self, Vector3(0.3, FRAME_HEIGHT + 0.4, 0.3), Vector3(-0.75, (FRAME_HEIGHT + 0.4) / 2.0, -2.0), wall)
	Graybox.box(self, Vector3(1.8, 0.4, 0.3), Vector3(0.0, FRAME_HEIGHT + 0.2, -2.0), wall)
	_farmer = Farmer.new()
	_farmer.position = Vector3(0.0, 0.05, 0.0)
	add_child(_farmer)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.make_current()
	_cam.global_position = Vector3(5.0, 1.4, -2.0)
	_cam.look_at(Vector3(0.0, 1.1, -2.0))
	_farmer._goal = Vector3(0.0, 0.0, -10.0)
	_farmer._patrol_until = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < float(_next) * SHOT_EVERY:
		return
	_next += 1
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [_prefix, _next])
	if _next >= SHOTS:
		get_tree().quit()
