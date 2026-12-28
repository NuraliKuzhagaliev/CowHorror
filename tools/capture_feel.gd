extends Node3D
## Capture helper for what the player feels of their own body (not shipped): strips of first-person frames over a landing,
## a hard stop, a knee that gives, a crawl and a fall, with a light in the hand.
## `godot --path . --fixed-fps 60 res://tools/capture_feel.tscn -- OUT_DIR [STATE,STATE] [CHARACTER]`

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
const FRAME: Vector2i = Vector2i(480, 270)
const COLUMNS: int = 4

## name, height it starts at, keys, seconds before the first picture, ticks between them, how many, look down (degrees),
## what happens at the first picture.
const STATES: Array[Dictionary] = [
	{"name": "land", "from": 0.9, "wait": 0.33, "every": 3, "count": 8, "pitch": -12.0},
	{"name": "knee", "keys": [&"move_forward", &"sprint"], "wait": 1.0, "every": 3, "count": 8, "then": &"spend", "pitch": -12.0},
	{"name": "skid", "keys": [&"move_forward", &"sprint"], "wait": 1.0, "every": 3, "count": 8, "then": &"stop", "pitch": -12.0},
	{"name": "shoes", "keys": [&"move_forward"], "wait": 1.0, "every": 4, "count": 8, "pitch": -62.0},
	{"name": "crawl", "keys": [&"move_forward", &"crouch"], "wait": 1.6, "every": 9, "count": 8, "pitch": -30.0, "roof": true},
	{"name": "crawl_ahead", "keys": [&"move_forward", &"crouch"], "wait": 1.6, "every": 9, "count": 8, "pitch": -5.0, "roof": true},
	{"name": "fall", "keys": [&"move_forward"], "wait": 0.6, "every": 11, "count": 12, "then": &"knock", "pitch": -8.0},
	{"name": "fall_up", "keys": [&"move_forward"], "wait": 0.6, "every": 4, "count": 16, "then": &"knock", "skip": 0.75, "pitch": -8.0},
]

var _out: String = "res://captures/feel"
var _only: PackedStringArray = []
var _character: int = 1
var _player: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else _out
	if args.size() > 1 and args[1] != "all":
		_only = args[1].split(",")
	_character = int(args[2]) if args.size() > 2 else 1
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.crouch_toggle = false
	Settings.head_bob = true
	Settings.camera_shake = 1.0
	_stage()
	for state: Dictionary in STATES:
		if _only.is_empty() or String(state["name"]) in _only:
			await _film(state)
	get_tree().quit()


func _stage() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 60.0, 0.0)
	sun.light_energy = 0.7
	add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.3, 0.33, 0.38)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(world)
	_box(Vector3(0.0, -0.5, 0.0), Vector3(200.0, 1.0, 200.0), Color(0.36, 0.32, 0.26))
	for i: int in 60:
		_paint(Vector3(0.0, 0.002, -float(i)), Vector3(200.0, 0.004, 0.06), Color(0.2, 0.18, 0.15))
		_paint(Vector3(-2.5, 0.5, -float(i) * 2.0), Vector3(0.12, 1.0, 0.12), Color(0.5, 0.45, 0.35))
		_paint(Vector3(2.5, 0.5, -float(i) * 2.0), Vector3(0.12, 1.0, 0.12), Color(0.5, 0.45, 0.35))


func _paint(at: Vector3, size: Vector3, colour: Color) -> void:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var cube: BoxMesh = BoxMesh.new()
	cube.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	cube.material = paint
	mesh.mesh = cube
	mesh.position = at
	add_child(mesh)


func _box(at: Vector3, size: Vector3, colour: Color) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.position = at
	_paint(at, size, colour)
	return body


func _film(state: Dictionary) -> void:
	var count: int = int(state["count"])
	var sheet: Image = Image.create(FRAME.x * COLUMNS, FRAME.y * ceili(float(count) / COLUMNS), false, Image.FORMAT_RGB8)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "1"
	_player.character = _character
	_player.position = Vector3(0.0, float(state.get("from", 0.0)), 0.0)
	add_child(_player)
	_player.set_pitch(deg_to_rad(float(state.get("pitch", 0.0))))
	var roof: Array[Node] = []
	if bool(state.get("roof", false)):
		roof.append(_box(Vector3(0.0, 1.65, -10.0), Vector3(5.0, 1.0, 17.0), Color(0.25, 0.2, 0.16)))
	for key: StringName in state.get("keys", []) as Array:
		Input.action_press(key)
	(_player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	await get_tree().create_timer(float(state["wait"])).timeout
	match state.get("then", &""):
		&"spend":
			(_player.get_node(^"%Stamina") as Stamina).spend(100.0)
		&"stop":
			for key: StringName in state["keys"] as Array:
				Input.action_release(key)
		&"knock":
			_player.knock.rpc_id(1, Vector3(0.0, 1.0, -3.0), 1.3)
	if state.has("skip"):
		await get_tree().create_timer(float(state["skip"])).timeout
	for index: int in count:
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_BILINEAR)
		@warning_ignore("integer_division")
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, FRAME), Vector2i(FRAME.x * (index % COLUMNS), FRAME.y * (index / COLUMNS)))
		for tick: int in int(state["every"]):
			await get_tree().process_frame
	for key: StringName in state.get("keys", []) as Array:
		Input.action_release(key)
	sheet.save_png("%s/%s.png" % [_out, state["name"]])
	print("saved ", state["name"])
	_player.free()
	for part: Node in roof:
		part.free()
