extends Node3D
## Capture helper for the way people move (not shipped): the body of a character led over a ruled floor, filmed from
## beside it in a strip of frames, one row for each body.
## `godot --path . --fixed-fps 60 res://tools/capture_gait.tscn -- OUT_DIR [STATE] [CHARACTERS, e.g. 0,1]`

const FRAME: Vector2i = Vector2i(220, 300)
const TICK: float = 1.0 / 60.0

## name, velocity (canonical: forward -Z), turn rate (rad/s), crouched, how many frames and ticks between them, ramp (degrees,
## down above 0), jump, where the camera is seen from the body (metres).
const STATES: Array[Dictionary] = [
	{"name": "walk", "to": Vector3(0, 0, -1.6)},
	{"name": "jog", "to": Vector3(0, 0, -3.74), "every": 3},
	{"name": "sprint", "to": Vector3(0, 0, -5.2), "every": 3},
	{"name": "back", "to": Vector3(0, 0, 2.81), "every": 3},
	{"name": "left", "to": Vector3(-3.37, 0, 0), "every": 3, "from": Vector3(0.4, 0.1, -3.4)},
	{"name": "diagonal", "to": Vector3(-2.6, 0, -2.6), "every": 3, "from": Vector3(1.6, 0.1, -3.0)},
	{"name": "backleft", "to": Vector3(-2.0, 0, 2.0), "every": 3, "from": Vector3(1.6, 0.1, -3.0)},
	{"name": "crouch", "to": Vector3(0, 0, -1.4), "crouched": true, "every": 4},
	{"name": "crawl", "to": Vector3(0, 0, -1.2), "crouched": true, "crawl": true, "every": 5},
	{"name": "crawl_behind", "to": Vector3(0, 0, -1.2), "crouched": true, "crawl": true, "every": 5, "from": Vector3(1.2, 0.3, 3.0)},
	{"name": "crawl_down", "to": Vector3(0, 0, -1.2), "crouched": true, "crawl": true, "every": 3, "wait": 2},
	{"name": "flat", "crouched": true, "flat": true, "every": 3, "wait": 2},
	{"name": "afraid", "to": Vector3.ZERO, "fear": 3, "every": 9, "wait": 80, "from": Vector3(1.4, 0.2, -3.0)},
	{"name": "afraid_walk", "to": Vector3(0, 0, -1.6), "fear": 3, "every": 4, "wait": 80, "from": Vector3(2.4, 0.2, -2.4)},
	{"name": "get_up", "crouched": true, "fell": true, "every": 6, "wait": 1, "from": Vector3(3.0, 0.4, -1.4)},
	{"name": "ramp", "to": Vector3(0, 0, -3.0), "ramp": 36.0, "every": 3},
	{"name": "stairs", "to": Vector3(0, 0, -1.5), "ramp": 31.3, "steps": true, "every": 5},
	{"name": "stairs_up", "to": Vector3(0, 0, -1.5), "ramp": -31.3, "steps": true, "every": 5},
	{"name": "stairs_run", "to": Vector3(0, 0, -3.4), "ramp": 31.3, "steps": true, "every": 3},
	{"name": "turn", "turn": 3.0, "every": 5, "wait": 6, "from": Vector3(1.4, 0.2, -3.0)},
	{"name": "stop", "to": Vector3(0, 0, -3.74), "stop": true, "every": 5, "wait": 48},
	{"name": "jump", "to": Vector3(0, 0, -3.0), "jump": true, "every": 7, "wait": 48},
	{"name": "front", "to": Vector3(0, 0, -3.74), "every": 3, "from": Vector3(0.0, 0.2, -3.6)},
	{"name": "behind_sprint", "to": Vector3(0, 0, -5.2), "every": 3, "from": Vector3(0.8, 0.4, 3.6)},
]
const COUNT: int = 9

var _out: String = "res://captures/gait"
var _only: String = ""
var _who: PackedStringArray = ["0", "1"]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else _out
	_only = args[1] if args.size() > 1 else ""
	if args.size() > 2:
		_who = args[2].split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_stage()
	await get_tree().process_frame
	for state: Dictionary in STATES:
		if _only != "" and _only != "all" and String(state["name"]) not in _only.split(","):
			continue
		await _film(state)
	get_tree().quit()


func _stage() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 60.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.42, 0.45, 0.5)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	add_child(world)


## A slab with a line every half metre, tipped down along -Z.
func _floor(ramp: float) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	for i: int in 121:
		var line: MeshInstance3D = MeshInstance3D.new()
		var cube: BoxMesh = BoxMesh.new()
		cube.size = Vector3(60.0, 0.02, 0.25)
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = Color(0.3, 0.29, 0.27) if i % 2 == 0 else Color(0.5, 0.48, 0.44)
		cube.material = paint
		line.mesh = cube
		line.position = Vector3(0.0, -0.01, -15.0 + 0.25 * i)
		body.add_child(line)
	add_child(body)
	body.rotation.x = -deg_to_rad(ramp)
	return body


## A flight of stairs along -Z (down 1, up -1) whose edges lie on the line the body is led along.
func _stairs(down: float) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	for i: int in range(-6, 34):
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(3.0, 1.0, 0.28)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(0.0, -0.17 * down * i - 0.5, -0.28 * i + 0.14 * down)
		body.add_child(shape)
		var tread: MeshInstance3D = MeshInstance3D.new()
		var cube: BoxMesh = BoxMesh.new()
		cube.size = box.size
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = Color(0.3, 0.29, 0.27) if i % 2 == 0 else Color(0.5, 0.48, 0.44)
		cube.material = paint
		tread.mesh = cube
		tread.position = shape.position
		body.add_child(tread)
	add_child(body)
	return body


func _film(state: Dictionary) -> void:
	var sheet: Image = Image.create(FRAME.x * COUNT, FRAME.y * _who.size(), false, Image.FORMAT_RGB8)
	for row: int in _who.size():
		var ground: StaticBody3D = _stairs(signf(float(state["ramp"]))) if state.has("steps") else _floor(float(state.get("ramp", 0.0)))
		var holder: Node3D = Node3D.new()
		var stand: Node3D = Node3D.new()
		var model: Node3D = Player.BODY_MODELS[int(_who[row])].instantiate() as Node3D
		holder.add_child(stand)
		stand.add_child(model)
		add_child(holder)
		if HumanRig.is_human(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D):
			HumanRig.prepare(model)
			model.rotation.y = HumanRig.MODEL_YAW
		PsxMaterial.apply_to(stand)
		var animator: CharacterAnimator = CharacterAnimator.new()
		animator.character = int(_who[row])
		holder.add_child(animator)
		animator.setup(stand, false)
		var view: SubViewport = SubViewport.new()
		view.size = FRAME
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var camera: Camera3D = Camera3D.new()
		camera.fov = 38.0
		view.add_child(camera)
		await _run(state, holder, animator, camera, view, sheet, row)
		view.free()
		holder.free()
		ground.free()
	sheet.save_png("%s/%s.png" % [_out, state["name"]])
	print("saved ", state["name"])


func _run(state: Dictionary, holder: Node3D, animator: CharacterAnimator, camera: Camera3D, view: SubViewport, sheet: Image, row: int) -> void:
	var velocity: Vector3 = state.get("to", Vector3.ZERO)
	var ramp: float = deg_to_rad(float(state.get("ramp", 0.0)))
	var every: int = int(state.get("every", 4))
	var wait: int = int(state.get("wait", 60))
	var yaw: float = 0.0
	var high: float = 0.0
	var rising: float = 0.0
	var pace: Vector3 = Vector3.ZERO
	var taken: int = 0
	for tick: int in wait + every * COUNT + 1:
		await get_tree().physics_frame
		var goal: Vector3 = velocity
		if bool(state.get("stop", false)) and tick >= wait:
			goal = Vector3.ZERO
		if tick >= wait:
			yaw += float(state.get("turn", 0.0)) * TICK
		pace = pace.move_toward(goal, 14.0 * TICK)
		if bool(state.get("jump", false)) and tick == wait:
			rising = 4.2
		if rising != 0.0:
			high += rising * TICK
			rising -= 9.8 * TICK
			if high <= 0.0:
				high = 0.0
				rising = 0.0
		holder.global_position += pace * TICK
		holder.global_position.y = holder.global_position.z * tan(ramp) + high
		holder.rotation.y = yaw
		var moved: Vector3 = Vector3(pace.x, rising if high > 0.0 else pace.z * tan(ramp) * 0.5, pace.z)
		# Half of the fall, or the body alone would take it for a jump: how steep it is is said here.
		animator.clock.slope = -tan(ramp)
		animator.clock.crawls = bool(state.get("crawl", false)) and tick > 1
		if bool(state.get("flat", false)):
			animator.clock.flat = move_toward(animator.clock.flat, 1.0, TICK / 0.18)
		animator.clock.fear = int(state.get("fear", 0))
		if bool(state.get("fell", false)):
			animator.clock.lies = tick < 24
		animator.update(moved, bool(state.get("crouched", false)) and not (state.has("fell") and tick > 56), yaw, 0.0, TICK)
		var from: Vector3 = state.get("from", Vector3(3.6, 0.0, 0.0))
		camera.global_position = holder.global_position - Vector3(0.0, high * 0.7, 0.0) + Vector3(0.0, 0.95, 0.0) + from
		camera.look_at(holder.global_position - Vector3(0.0, high * 0.7, 0.0) + Vector3(0.0, 0.9, 0.0))
		if tick >= wait and (tick - wait) % every == 0 and taken < COUNT:
			await RenderingServer.frame_post_draw
			var shot: Image = view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, FRAME), Vector2i(FRAME.x * taken, FRAME.y * row))
			taken += 1
