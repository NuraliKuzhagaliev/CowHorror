extends Node3D
## Capture helper (not shipped): a character of the shared rig on a bike, from the side. `-- OUT.png SLOT`
var _frame: int = 0
var _out: String = ""
var _animator: CharacterAnimator
var _bike: Vehicle


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	var slot: int = int(OS.get_cmdline_user_args()[1])
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 150.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.13, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(env)
	_bike = Vehicle.create(Vehicle.Kind.BIKE)
	add_child(_bike)
	var anchor: Node3D = Node3D.new()
	add_child(anchor)
	anchor.global_transform = _bike.seat_transform(0)
	var model: Node3D = (Player.BODY_MODELS[slot] as PackedScene).instantiate() as Node3D
	HumanRig.prepare(model)
	model.rotation.y = HumanRig.MODEL_YAW
	var holder: Node3D = Node3D.new()
	holder.add_child(model)
	anchor.add_child(holder)
	PsxMaterial.apply_to(holder)
	_animator = CharacterAnimator.new()
	anchor.add_child(_animator)
	_animator.setup(holder, false)
	_animator.ride = _bike
	_animator.seated = true
	_bike.speed = 4.0
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(4.0, 0.9, -0.2)
	cam.rotation.y = PI / 2.0
	cam.fov = 50.0
	add_child(cam)
	cam.make_current()


func _process(_delta: float) -> void:
	_frame += 1
	_animator.update(Vector3(0, 0, -4.0), false, 0.0, 0.0, 0.03)
	if _frame == 40:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
