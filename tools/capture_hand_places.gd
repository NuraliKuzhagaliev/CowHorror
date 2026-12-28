extends Node3D
## The hands where they have something else to do: on a bike, walking it, beside the driver of the pickup, a flashlight that
## dies, one that is looked over. Rows of frames through the player's own eyes. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_hand_places.tscn -- OUT.jpg [hero] [case ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const CELL: Vector2i = Vector2i(320, 180)
const COLUMNS: int = 6
const CASES: PackedStringArray = ["bike", "push", "passenger_phone", "passenger_camera", "passenger_item", "dead", "look_over"]

var _player: Player
var _frames: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	var cases: PackedStringArray = args.slice(2) if args.size() > 2 else CASES
	for case_name: String in cases:
		_player = PLAYER.instantiate() as Player
		_player.name = "1"
		_player.character = int(args[1]) if args.size() > 1 else 1
		add_child(_player)
		await _wait(0.4)
		await call("_" + case_name)
		while _frames.size() % COLUMNS != 0:
			_frames.append(Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGB8))
		for node: Node in get_tree().get_nodes_in_group(&"hand_stage"):
			node.free()
		await _wait(0.1)
	var sheet: Image = Image.create_empty(CELL.x * COLUMNS, CELL.y * (_frames.size() / COLUMNS), false, Image.FORMAT_RGB8)
	for index: int in _frames.size():
		sheet.blit_rect(_frames[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index % COLUMNS, index / COLUMNS) * CELL)
	sheet.save_jpg(args[0], 0.88)
	get_tree().quit()


func _stage(node: Node3D) -> void:
	node.add_to_group(&"hand_stage")
	if node.get_parent() == null:
		add_child(node)


func _give(id: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % id) as ItemData
	item.name = id.to_pascal_case()
	_stage(item)
	_player.inventory.pick_up(item)
	return item


func _bike() -> void:
	_stage(_player)
	var ride: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	_stage(ride)
	_give("flashlight")
	ride.occupants[0] = 1
	_player.board(ride, 0)
	await _wait(0.8)
	await _shoot(1, 0.0)
	_player.flashlight.toggle()
	await _shoot(3, 0.14)
	_player.pocket_light.read(true)
	await _shoot(4, 0.2)
	_player.pocket_light.read(false)
	await _shoot(4, 0.14)


func _push() -> void:
	_stage(_player)
	var ride: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	ride.position = Vector3(0.6, 0.0, 0.0)
	_stage(ride)
	_give("flashlight")
	await _wait(0.3)
	BikePush.nearest_free(_player).request_take.rpc_id(1)
	await _wait(0.8)
	await _shoot(1, 0.0)
	_player.set_pitch(-0.4)
	await _wait(0.2)
	await _shoot(1, 0.0)
	_player.flashlight.toggle()
	await _shoot(4, 0.12)


func _seat_beside_the_driver() -> void:
	_stage(_player)
	var truck: PickupTruck = PickupTruck.make()
	_stage(truck)
	await _wait(0.3)
	truck.occupants[1] = 1
	_player.board(truck, 1)
	await _wait(3.6)


func _passenger_phone() -> void:
	await _seat_beside_the_driver()
	await _shoot(1, 0.0)
	_player.pocket_light.read(true)
	await _shoot(5, 0.2)


func _passenger_camera() -> void:
	_give("camcorder")
	await _seat_beside_the_driver()
	await _shoot(1, 0.0)
	_player.camera_strap.raise()
	await _shoot(5, 0.25)


func _passenger_item() -> void:
	_give("water")
	await _seat_beside_the_driver()
	await _wait(0.6)
	await _shoot(3, 0.1)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.inventory.eat_held()
	await _shoot(3, 0.35)


func _dead() -> void:
	_stage(_player)
	_give("flashlight")
	await _wait(0.4)
	_player.flashlight.toggle()
	await _wait(0.4)
	await _shoot(1, 0.0)
	_player.flashlight.charge = 0.00001
	await _shoot(2, 0.4)
	await _wait(Flashlight.THROW_AFTER - 0.85)
	await _shoot(9, 0.1)


func _look_over() -> void:
	_stage(_player)
	_give("flashlight_army")
	await _wait(0.5)
	await _shoot(1, 0.0)
	_player.inspect.open_item(_player.flashlight.item)
	await _shoot(5, 0.07)
	_player.inspect.close()
	await _shoot(6, 0.07)


func _shoot(count: int, every: float) -> void:
	for _i: int in count:
		await _wait(every)
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
		_frames.append(shot)


func _wait(seconds: float) -> void:
	for _i: int in maxi(roundi(seconds * 30.0), 1):
		await get_tree().process_frame


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.12, 0.14, 0.2)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.42, 0.44, 0.5)
	add_child(sky)
	Graybox.visual(self, Vector3(60.0, 0.1, 60.0), Vector3(0.0, -0.05, 0.0), Color(0.3, 0.27, 0.2))
	Graybox.visual(self, Vector3(1.0, 2.4, 1.0), Vector3(1.5, 1.2, -7.0), Color(0.4, 0.4, 0.35))
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
