extends Node3D
## Long work, frame by frame, as whoever does it sees it and as a friend beside them does: a strip per job (own view on
## the left of each pair). For looking at what moves under the hands. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_jobs.tscn -- OUT_PREFIX [hero=0..3] [job ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const CELL: Vector2i = Vector2i(384, 216)
const PAIRS: int = 12
## job -> [step of the truck, thing in the hands ("" none), where one stands (the truck's own space), where one looks]
const JOBS: Dictionary[String, Array] = {
	"tarp": [-1, "", Vector3(1.9, 0.0, 3.0), Vector3(0.6, 1.2, 2.0)],
	"jack_up": [FarmsteadRules.Step.JACK_UP, "pickup_jack", Vector3(2.0, 0.0, 1.5), Vector3(0.95, 0.35, 1.45)],
	"nuts": [FarmsteadRules.Step.NUTS, "wrench", Vector3(1.95, 0.0, 1.95), Vector3(0.8, 0.4, 1.77)],
	"wheel": [FarmsteadRules.Step.WHEEL_ON, "pickup_wheel", Vector3(2.05, 0.0, 1.77), Vector3(0.95, 0.45, 1.77)],
	"jack_down": [FarmsteadRules.Step.JACK_DOWN, "", Vector3(2.0, 0.0, 1.5), Vector3(0.95, 0.35, 1.45)],
	"battery": [FarmsteadRules.Step.BATTERY, "pickup_battery", Vector3(-0.44, 0.0, -3.4), Vector3(-0.44, 0.95, -2.3)],
	"belt": [FarmsteadRules.Step.BELT, "pickup_belt", Vector3(0.1, 0.0, -3.4), Vector3(0.0, 0.9, -2.2)],
	"keys": [FarmsteadRules.Step.KEYS, "pickup_keys", Vector3(-1.9, 0.0, -0.2), Vector3(-0.7, 1.2, -0.6)],
	"fuel": [FarmsteadRules.Step.FUEL, "pickup_fuel", Vector3(-2.0, 0.0, 1.0), Vector3(-0.95, 1.0, 1.0)],
}

var _hero: int = 1
var _pickup: FarmPickup
var _player: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var names: PackedStringArray = PackedStringArray()
	for word: String in args.slice(1):
		if word.begins_with("hero="):
			_hero = int(word.trim_prefix("hero="))
		else:
			names.append(word)
	for job: String in (names if not names.is_empty() else PackedStringArray(JOBS.keys())):
		await _film(args[0] + job, job)
	get_tree().quit()


func _film(path: String, job: String) -> void:
	var plan: Array = JOBS[job]
	var step: int = plan[0]
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = Color(0.36, 0.38, 0.3)
	_pickup = FarmPickup.create(self, cloth)
	await _wait(3)
	if step >= 0:
		var before: Array = []
		if step == FarmsteadRules.Step.NUTS:
			before = [FarmsteadRules.Step.JACK_UP]
		elif step == FarmsteadRules.Step.WHEEL_ON:
			before = [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS]
		elif step == FarmsteadRules.Step.JACK_DOWN:
			before = [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.WHEEL_ON]
		_pickup._apply_all(false, before)
	var truck: Transform3D = _pickup.vehicle.global_transform
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = _hero
	add_child(_player)
	_player.global_position = truck * (plan[2] as Vector3)
	var to: Vector3 = truck * (plan[3] as Vector3) - (_player.global_position + Vector3.UP * 1.6)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	var thing: WorldItem = null
	if plan[1] != "":
		thing = ITEM.instantiate() as WorldItem
		thing.data = load("res://game/items/data/%s.tres" % plan[1]) as ItemData
		thing.name = "Thing"
		add_child(thing)
		thing.global_position = _player.global_position + Vector3.UP * 0.4
		await _wait(3)
		_player.inventory.pick_up(thing)
	await _wait(30)
	var point: RepairPoint = _pickup._tarp_point if step < 0 else _pickup._points[step]
	var own: Camera3D = _player.camera()
	var side: Camera3D = Camera3D.new()
	side.fov = 48.0
	add_child(side)
	var across: Vector3 = to.cross(Vector3.UP).normalized()
	var middle: Vector3 = _player.global_position.lerp(truck * (plan[3] as Vector3), 0.5) + Vector3.UP * 0.35
	side.global_position = middle + across * 2.1 + Vector3.UP * 0.9 - to.normalized() * 0.9
	side.look_at(middle)
	var strip: Image = Image.create_empty(CELL.x * 4, CELL.y * (PAIRS / 2), false, Image.FORMAT_RGB8)
	var every: int = maxi(roundi((point.seconds + 0.5) * 30.0 / PAIRS), 1)
	var event: InputEventAction = InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	Input.parse_input_event(event)
	for frame: int in every * PAIRS:
		if frame % every == every / 2:
			var at: int = frame / every
			for view: int in 2:
				(side if view == 1 else own).make_current()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				strip.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i((at % 2) * 2 + view, at / 2) * CELL)
		await get_tree().process_frame
	var up: InputEventAction = InputEventAction.new()
	up.action = &"interact"
	Input.parse_input_event(up)
	strip.save_jpg(path + ".jpg", 0.85)
	print("FILM ", path)
	side.free()
	if is_instance_valid(thing):
		thing.free()
	_player.free()
	_pickup.vehicle.free()
	_pickup.free()
	await _wait(3)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.25, 0.3, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.7
	add_child(sun)
	Graybox.visual(self, Vector3(300.0, 0.1, 300.0), Vector3(0.0, 0.0, 0.0), Color(0.3, 0.27, 0.2))
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(300.0, 1.0, 300.0)
	shape.shape = box
	shape.position.y = -0.45
	ground.add_child(shape)
	add_child(ground)
