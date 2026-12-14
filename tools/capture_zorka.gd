extends Node3D
## Capture helper for the five bodies of Zorka (not shipped).
## `godot --path . res://tools/capture_zorka.tscn -- MODE OUTDIR` with MODE: lineup | front | walk | spider | transform.

var _mode: String = ""
var _out: String = ""
var _t: float = 0.0
var _shots: int = 0
var _camera: Camera3D
var _forms: Array[ZorkaForm] = []
var _bodies: Array[Node3D] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_mode = args[0]
	_out = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.12, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)
	Graybox.box(self, Vector3(80.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0), Color(0.22, 0.26, 0.2))
	_camera = Camera3D.new()
	_camera.far = 200.0
	add_child(_camera)
	_camera.make_current()
	match _mode:
		"lineup", "front":
			for stage: int in 5:
				_add_form(stage, Vector3((stage - 2) * 4.6, 0.0, 0.0))
		"walk":
			for stage: int in 5:
				var f: ZorkaForm = _add_form(stage, Vector3((stage - 2) * 4.6, 0.0, 0.0))
				f.set_intent(ZorkaClips.Intent.MOVE)
		"stage0", "stage1", "stage2", "stage3", "stage4":
			_add_form(int(_mode.trim_prefix("stage")), Vector3.ZERO)
		"spider":
			_add_form(ZorkaClips.Stage.S3, Vector3.ZERO)
		"transform":
			_add_form(ZorkaClips.Stage.S2, Vector3.ZERO)
	match _mode:
		"lineup", "walk":
			_camera.position = Vector3(0.0, 2.6, 16.0)
			_camera.look_at(Vector3(0.0, 1.3, 0.0))
		"front":
			_camera.position = Vector3(0.0, 2.2, -14.0)
			_camera.look_at(Vector3(0.0, 1.3, 0.0))
		"stage0", "stage1", "stage2", "stage3", "stage4":
			_camera.position = Vector3(-3.4, 1.9, -5.0) if _mode != "stage4" else Vector3(-3.0, 2.2, -6.5)
			_camera.look_at(Vector3(0.0, 1.2, 0.0))
		"spider", "transform":
			_camera.position = Vector3(5.5, 2.8, 6.0)
			_camera.look_at(Vector3(0.0, 1.1, 0.0))


func _add_form(stage: int, at: Vector3) -> ZorkaForm:
	var body: Node3D = Node3D.new()
	body.position = at
	add_child(body)
	var f: ZorkaForm = ZorkaForm.new()
	body.add_child(f)
	f.setup(stage)
	_forms.append(f)
	_bodies.append(body)
	return f


func _process(delta: float) -> void:
	_t += delta
	if _mode == "walk":
		for index: int in _bodies.size():
			_bodies[index].position.x += 1.2 * delta * 0.0
	if _mode == "transform" and _t > 0.5 and _shots == 0:
		_forms[0].set_stage(ZorkaClips.Stage.S3, true)
		_shots = 1
	var times: Array[float] = [1.2]
	if _mode == "transform":
		times = [1.0, 2.0, 3.0, 4.0, 4.6, 6.0]
	if _shots - (1 if _mode == "transform" else 0) < times.size() and _t >= times[_shots - (1 if _mode == "transform" else 0)] and (_mode != "transform" or _shots >= 1):
		var index: int = _shots - (1 if _mode == "transform" else 0)
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_out, _mode, index])
		_shots += 1
	if _shots - (1 if _mode == "transform" else 0) >= times.size():
		get_tree().quit()
