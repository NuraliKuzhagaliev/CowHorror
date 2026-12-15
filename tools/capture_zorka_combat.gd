extends Node3D
## Capture helper for Zorka's combat form (not shipped). Run with Movie Maker:
## `godot --path . res://tools/capture_zorka_combat.tscn --write-movie <dir>/f.png --fixed-fps 30 --quit-after N -- MODE [STAGE]`
## MODE: transform | revert | chase | side | night.  STAGE: 0, 1 or 2 (the cow body), default 0.

var _mode: String = "transform"
var _t: float = 0.0
var _camera: Camera3D
var _holder: Node3D
var _form: ZorkaForm
var _started: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_mode = args[0]
	var stage: int = int(args[1]) if args.size() > 1 else ZorkaClips.Stage.S0
	var dark: bool = _mode in ["chase", "night"]
	_light(dark)
	Graybox.box(self, Vector3(120.0, 1.0, 120.0), Vector3(0.0, -0.5, 0.0), Color(0.2, 0.22, 0.17))
	_holder = Node3D.new()
	add_child(_holder)
	_form = ZorkaForm.new()
	_holder.add_child(_form)
	_form.setup(stage)
	_form.set_intent(ZorkaClips.Intent.MOVE)
	_camera = Camera3D.new()
	_camera.far = 200.0
	_camera.fov = 70.0
	add_child(_camera)
	_camera.make_current()
	match _mode:
		"transform", "night":
			_camera.position = Vector3(3.0, 1.7, -3.0)
			_camera.look_at(Vector3(0.0, 1.0, -0.2))
		"revert":
			_form.set_combat(true, false)
			_camera.position = Vector3(4.6, 1.9, -4.4)
			_camera.look_at(Vector3(0.0, 1.0, -0.2))
		"chase":
			# The player's eyes: she comes straight at the camera out of the dark.
			_form.set_combat(true, false)
			_holder.position = Vector3(0.0, 0.0, -26.0)
			_holder.rotation.y = PI
			_camera.position = Vector3(0.0, 1.6, 0.0)
			_camera.look_at(Vector3(0.0, 1.1, -10.0))
			var torch: SpotLight3D = SpotLight3D.new()
			torch.spot_range = 30.0
			torch.spot_angle = 24.0
			torch.light_energy = 4.0
			torch.shadow_enabled = true
			_camera.add_child(torch)
		"side":
			_form.set_combat(true, false)
			_holder.position = Vector3(0.0, 0.0, 10.0)
			_camera.position = Vector3(7.5, 1.4, 0.0)
			_camera.look_at(Vector3(0.0, 0.8, 0.0))
	if _mode == "night":
		var torch2: SpotLight3D = SpotLight3D.new()
		torch2.spot_range = 20.0
		torch2.spot_angle = 30.0
		torch2.light_energy = 3.0
		torch2.shadow_enabled = true
		_camera.add_child(torch2)


func _light(dark: bool) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 0.15 if dark else 1.0
	sun.shadow_enabled = true
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.025, 0.035) if dark else Color(0.1, 0.12, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.12, 0.12, 0.15) if dark else Color(0.5, 0.5, 0.55)
	env.environment.fog_enabled = dark
	env.environment.fog_light_color = Color(0.03, 0.035, 0.045)
	env.environment.fog_density = 0.04
	add_child(env)


func _process(delta: float) -> void:
	_t += delta
	match _mode:
		"transform", "night":
			if not _started and _t >= 0.3:
				_started = true
				_form.set_combat(true)
		"revert":
			if not _started and _t >= 0.3:
				_started = true
				_form.set_combat(false)
		"chase":
			_holder.position.z = minf(_holder.position.z + Zorka.CHASE_SPEED * delta, -2.2)
		"side":
			# The camera rides beside her, so a planted tip must stay put on the ground while the body passes over it.
			_holder.position.z -= Zorka.CHASE_SPEED * delta
			_camera.position = Vector3(4.8, 1.2, _holder.position.z)
			_camera.look_at(Vector3(0.0, 0.7, _holder.position.z))
