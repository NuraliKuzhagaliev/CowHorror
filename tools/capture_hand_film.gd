extends Node3D
## What comes into the hands and goes out of them, frame by frame, with the real keys: a filmstrip per case, the owner's
## view (or, with "side", a look from outside). For before/after comparisons of the hands. Not shipped.
## godot --path . --fixed-fps 30 --resolution 1280x720 res://tools/capture_hand_film.tscn -- OUT_PREFIX own|side [hero=0..3] [near] [case ...]
## `near`: only the part of the picture round the right hand.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const CELL: Vector2i = Vector2i(320, 180)
const COLUMNS: int = 6
## Every this many frames (30 a second) goes on the strip.
const EVERY: int = 2
const CELLS: int = 30
## case -> [things carried first, [second, action], ...]
const CASES: Dictionary[String, Array] = {
	"f_once": [["flashlight"], [0.2, "flashlight"], [1.2, "flashlight"]],
	"f_spam": [["flashlight"], [0.2, "flashlight"], [0.33, "flashlight"], [0.46, "flashlight"], [0.6, "flashlight"], [0.73, "flashlight"], [0.86, "flashlight"], [1.0, "flashlight"], [1.13, "flashlight"], [1.26, "flashlight"], [1.4, "flashlight"]],
	"f_then_q": [["flashlight"], [0.1, "flashlight"], [0.8, "phone"], [1.5, "phone"]],
	"q_once": [[], [0.2, "phone"], [1.2, "phone"]],
	"lighter": [[], [0.2, "lighter"], [1.3, "lighter"]],
	"camera": [["camcorder"], [0.2, "camcorder"], [1.3, "camcorder"]],
	"bottle": [["water"], [0.2, "slot_1"], [1.2, "slot_1"]],
	"bottle_f_q": [["water", "flashlight"], [0.1, "slot_1"], [0.6, "flashlight"], [1.2, "phone"]],
	"drop": [["water"], [0.1, "slot_1"], [0.9, "drop_item"]],
	"take": [[], [0.2, "interact"]],
	"take_torch": [[], [0.2, "interact"], [1.1, "flashlight"]],
	"take_full": [["water", "flashlight"], [0.2, "interact"]],
	"drink": [["water"], [0.1, "throw_item"]],
	"eat": [["chocolate"], [0.1, "throw_item"]],
	"wheel": [[], [0.2, "interact"], [1.4, "drop_item"]],
	"fuel": [[], [0.2, "interact"]],
	"take_wrench": [[], [0.2, "interact"], [1.0, "look 80 0.2"], [1.6, "interact"]],
	"take_keys": [[], [0.2, "interact"], [1.0, "look 80 0.2"], [1.6, "interact"]],
	"take_water": [[], [0.2, "interact"], [1.0, "look 80 0.2"], [1.6, "interact"]],
	"lay_table": [["water"], [0.0, "slot_1"], [0.0, "pitch -34"], [0.5, "drop_item"]],
	"lay_table_wrench": [["wrench"], [0.0, "slot_1"], [0.0, "pitch -34"], [0.5, "drop_item"]],
	"lay_floor": [["wrench"], [0.0, "slot_1"], [0.0, "pitch -58"], [0.5, "drop_item"]],
	"lay_fuel": [["pickup_fuel"], [0.0, "pitch -52"], [0.5, "drop_item"]],
	"lay_battery": [["pickup_battery"], [0.0, "pitch -52"], [0.5, "drop_item"]],
	"turn_keys": [["pickup_keys"], [0.1, "slot_1"], [0.55, "look 90 0.16"], [1.2, "look -90 0.16"]],
	"turn_wrench": [["wrench"], [0.1, "slot_1"], [0.55, "look 90 0.16"], [1.2, "look -90 0.16"]],
	"turn_water": [["water"], [0.1, "slot_1"], [0.55, "look 90 0.16"], [1.2, "look -90 0.16"]],
	"turn_jack": [["pickup_jack"], [0.1, "slot_1"], [0.55, "look 90 0.16"], [1.2, "look -90 0.16"]],
	"turn_fuel": [["pickup_fuel"], [0.55, "look 90 0.16"], [1.2, "look -90 0.16"]],
	"walk_wrench": [["wrench"], [0.1, "slot_1"], [0.5, "+move_forward"], [1.5, "-move_forward"]],
	"walk_fuel": [["pickup_fuel"], [0.3, "+move_forward"], [1.5, "-move_forward"]],
}
## What lies on the table in front of the player.
const ON_TABLE: Dictionary[String, String] = {
	"take": "energy_drink", "take_torch": "flashlight_yellow", "take_full": "tape", "wheel": "pickup_battery", "fuel": "pickup_fuel",
	"take_wrench": "wrench", "take_keys": "pickup_keys", "take_water": "water",
}

var _player: Player
var _hero: int = 0
var _is_near: bool = false
var _on_table: String = ""
## A turn of the view that goes on: radians a second, and seconds left.
var _turning: float = 0.0
var _turning_for: float = 0.0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	ItemTools.register_defaults()
	var shop: ShopService = ShopService.new()
	shop.name = "Shop"
	shop.set_process(false)
	add_child(shop)
	var names: PackedStringArray = args.slice(2)
	if names.is_empty():
		names = PackedStringArray(CASES.keys())
	for case_name: String in names:
		if case_name.begins_with("hero="):
			_hero = int(case_name.trim_prefix("hero="))
			continue
		if case_name == "near":
			_is_near = true
			continue
		_on_table = ON_TABLE.get(case_name, "")
		await _film(args[0] + case_name + ("_side" if args[1] == "side" else ""), CASES[case_name], args[1] == "side")
	get_tree().quit()


func _film(path: String, plan: Array, from_side: bool) -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = _hero
	add_child(_player)
	var things: Array[WorldItem] = []
	for id: String in plan[0]:
		var file: String = "res://game/items/data/%s.tres" % id
		if not ResourceLoader.exists(file):
			print("NO ITEM ", id)
			continue
		var item: WorldItem = ITEM.instantiate() as WorldItem
		item.data = load(file) as ItemData
		item.name = "Thing_" + id
		add_child(item)
		item.global_position = Vector3(0.3, 0.2, -0.8)
		things.append(item)
		await _wait(6)
		_player.inventory.pick_up(item)
		await _wait(4)
	if _on_table != "":
		var lies: WorldItem = ITEM.instantiate() as WorldItem
		lies.data = load("res://game/items/data/%s.tres" % _on_table) as ItemData
		lies.name = "Lies"
		add_child(lies)
		var is_big: bool = lies.data.is_heavy or _on_table == "pickup_fuel"
		lies.global_position = Vector3(0.0, 0.3 if is_big else 1.12, -0.95 if is_big else -0.75)
		lies.freeze = true
		things.append(lies)
		_player.set_pitch(-0.94 if is_big else -0.56)
	await _wait(30)
	var camera: Camera3D = null
	if from_side:
		camera = Camera3D.new()
		camera.fov = 40.0
		add_child(camera)
		camera.position = Vector3(1.9, 1.35, -1.6)
		camera.look_at(Vector3(0.0, 1.1, -0.1))
		camera.make_current()
	var table: Node3D = _table() if String(path.get_file()).begins_with("lay_table") else null
	var strip: Image = Image.create_empty(CELL.x * COLUMNS, CELL.y * ceili(float(CELLS) / COLUMNS), false, Image.FORMAT_RGB8)
	var next: int = 1
	for frame: int in CELLS * EVERY:
		while next < plan.size() and float(plan[next][0]) * 30.0 <= frame:
			_press(StringName(plan[next][1]))
			next += 1
		if _turning_for > 0.0:
			if _player.inspect.is_open():
				_player.inspect.turn(Vector2(_turning / 30.0, 0.0))
			else:
				_player.turn_view(_turning / 30.0, 0.0)
			_turning_for -= 1.0 / 30.0
		await RenderingServer.frame_post_draw
		if frame % EVERY == 0:
			var shot: Image = get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			if _is_near:
				var size: Vector2i = shot.get_size()
				shot = shot.get_region(Rect2i(size.x / 2, size.y * 5 / 8, size.x * 3 / 8, size.y * 3 / 8))
			shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
			var at: int = frame / EVERY
			strip.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(at % COLUMNS, at / COLUMNS) * CELL)
		await get_tree().process_frame
	strip.save_jpg(path + ".jpg", 0.85)
	print("FILM ", path)
	if camera != null:
		camera.free()
	if table != null:
		table.free()
	for item: WorldItem in things:
		if is_instance_valid(item):
			item.free()
	_player.free()
	await _wait(3)


## An action to press and let go; "+name" only presses it, "-name" lets it go; "look DEGREES SECONDS" turns the view.
func _press(what: StringName) -> void:
	var words: PackedStringArray = String(what).split(" ")
	if words[0] == "pitch":
		_player.set_pitch(deg_to_rad(float(words[1])))
		return
	if words[0] == "look":
		_turning_for = float(words[2])
		_turning = deg_to_rad(float(words[1])) / roundf(_turning_for * 30.0) * 30.0
		return
	var action: StringName = StringName(words[0].trim_prefix("+").trim_prefix("-"))
	if not InputMap.has_action(action):
		print("NO ACTION ", action)
		return
	for down: bool in [true, false]:
		if (down and words[0].begins_with("-")) or (not down and words[0].begins_with("+")):
			continue
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _table() -> Node3D:
	var table: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.4, 0.84, 0.7)
	shape.shape = box
	table.add_child(shape)
	table.position = Vector3(0.0, 0.42, -1.0)
	Graybox.visual(table, box.size, Vector3.ZERO, Color(0.42, 0.32, 0.22))
	add_child(table)
	return table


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
	Graybox.visual(self, Vector3(40.0, 0.1, 40.0), Vector3(0.0, -0.05, 0.0), Color(0.3, 0.27, 0.2))
	Graybox.visual(self, Vector3(1.0, 2.4, 1.0), Vector3(1.5, 1.2, -7.0), Color(0.4, 0.4, 0.35))
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
