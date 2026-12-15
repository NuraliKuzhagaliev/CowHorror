extends Node3D
## Capture helper for the characters of the shared rig (P2, P3, P4; not shipped): one row per character, one column per state,
## all driven through CharacterAnimator like in the game. `godot --path . res://tools/capture_chars.tscn -- OUT.png [front|back|first]`

const STATES: Array[Dictionary] = [
	{"v": Vector3.ZERO}, {"v": Vector3(0, 0, -3.74)}, {"v": Vector3(0, 0, -5.2)}, {"v": Vector3(0, 0, -1.4), "crouch": true},
	{"v": Vector3(0, 0, -2.0), "light": true}, {"v": Vector3.ZERO, "phone": true}, {"v": Vector3.ZERO, "hide": 1}, {"v": Vector3.ZERO, "hide": 4},
]
var _frame: int = 0
var _out: String = ""
var _rigs: Array = []


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	var side: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "front"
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
	var only: int = int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size() > 2 else -1
	for row: int in 3:
		if only >= 0 and row != only:
			continue
		for col: int in STATES.size():
			var anchor: Node3D = Node3D.new()
			anchor.position = Vector3((col - 3.5) * 1.2, 0.0, 0.0 if only >= 0 else -row * 2.2)
			add_child(anchor)
			var model: Node3D = (Player.BODY_MODELS[row + 1] as PackedScene).instantiate() as Node3D
			HumanRig.prepare(model)
			model.rotation.y = HumanRig.MODEL_YAW
			var holder: Node3D = Node3D.new()
			holder.add_child(model)
			anchor.add_child(holder)
			PsxMaterial.apply_to(holder)
			var animator: CharacterAnimator = CharacterAnimator.new()
			anchor.add_child(animator)
			animator.setup(holder, side == "first" and col == 0)
			var s: Dictionary = STATES[col]
			animator.light_on = s.get("light", false)
			animator.holding = s.get("phone", false)
			animator.held_phone = s.get("phone", false)
			animator.hiding = s.has("hide")
			animator.hiding_kind = s.get("hide", -1)
			if side == "back":
				anchor.rotation.y = PI
			_rigs.append([animator, s])
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0.0, 1.2, -6.0 if side == "frontcam" else 6.0)
	cam.fov = 40.0
	if side == "frontcam":
		cam.rotation.y = PI
	add_child(cam)
	cam.make_current()


func _process(_delta: float) -> void:
	_frame += 1
	for rig: Array in _rigs:
		(rig[0] as CharacterAnimator).update(rig[1]["v"], rig[1].get("crouch", false), 0.0, 0.0, 0.03)
	if _frame == 45:
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
