extends Node3D
## The pickup and the people in it, from outside and through their own eyes. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_truck.tscn -- OUT.png MODE ARGS
##   full A B C D E F G H   who sits in seats 0 to 7 (character 0 to 3, - for nobody), from six sides
##   board WHO SEAT [out]   twelve moments of getting in (or out)
##   eyes WHO SEAT          what the rider sees: ahead, down, left, right, back, up
##   repair                 broken, on the jack, with the wheel, the battery, the belt and the key; the bonnet from above
##   tarp                   the farmer's truck as it is found, then broken in the yard with the parts on the ground
##   drive WHO              the driver at full lock either way, braking, over a bump

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(640, 360)
const COLUMNS: int = 3

var _truck: PickupTruck
var _people: Array[Player] = []
var _camera: Camera3D
var _sheet: Image
var _shots: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_build_stage()
	_truck = PickupTruck.make()
	_truck.name = "Truck"
	add_child(_truck)
	_camera = Camera3D.new()
	_camera.fov = 45.0
	_camera.near = 0.02
	add_child(_camera)
	match args[1]:
		"full":
			await _full(args.slice(2))
		"board":
			await _board(int(args[2]), int(args[3]), args.size() > 4)
		"eyes":
			await _eyes(int(args[2]), int(args[3]))
		"tarp":
			await _tarp()
		"repair":
			await _repair()
		"drive":
			await _drive(int(args[2]))
	_save(args[0])
	get_tree().quit()


## Somebody else's body (peer 2 and up), or the viewer's own (peer 1).
func _person(peer: int, character: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.character = character
	player.position = at
	add_child(player)
	_people.append(player)
	return player


func _physics_process(_delta: float) -> void:
	for player: Player in _people:
		if not player.is_multiplayer_authority():
			var sync: PlayerSync = player.find_children("*", "MultiplayerSynchronizer", true, false)[0] as PlayerSync
			(sync.get(&"_interpolator") as NetInterpolator).push(Time.get_ticks_usec() / 1000000.0, player.global_position, player.rotation.y)


func _seat(peer: int, seat: int) -> void:
	var next: Array[int] = _truck.occupants.duplicate()
	next[seat] = peer
	_truck._apply_occupants(next)


func _full(who: PackedStringArray) -> void:
	_truck.seats_at_once = true
	for seat: int in who.size():
		if who[seat] != "-":
			_person(seat + 2, int(who[seat]), _truck.to_global(_truck.seat_offsets[seat]))
			_seat(seat + 2, seat)
	await get_tree().create_timer(1.0).timeout
	for view: Array in [
		[Vector3(-3.2, 2.3, -3.6), Vector3(0.0, 1.0, 0.2)], [Vector3(3.4, 2.2, 0.4), Vector3(0.0, 1.1, 0.4)], [Vector3(-2.4, 2.9, 4.4), Vector3(0.0, 0.9, 1.4)],
		[Vector3(-1.9, 1.75, -0.6), Vector3(0.0, 1.25, 0.1)], [Vector3(0.0, 4.4, 2.2), Vector3(0.0, 0.8, 1.79)], [Vector3(0.0, 1.5, -2.6), Vector3(0.0, 1.3, 0.0)],
	]:
		await _look(view[0] as Vector3, view[1] as Vector3)


func _board(character: int, seat: int, out: bool) -> void:
	var side: float = signf(_truck.seat_offsets[seat].x)
	var bed: bool = TruckLayout.is_bed(seat)
	var start: Vector3 = Vector3(side * 0.5, 0.05, 4.3) if bed else Vector3(side * 2.2, 0.05, TruckLayout.clear_spot(seat).z + 0.4)
	_truck.seats_at_once = out
	_person(2, character, _truck.to_global(_truck.seat_offsets[seat]) if out else start)
	await get_tree().create_timer(0.4).timeout
	if out:
		_seat(2, seat)
		await get_tree().create_timer(0.8).timeout
		_truck.seats_at_once = false
		var nobody: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
		_truck._apply_occupants(nobody)
	else:
		_seat(2, seat)
	if not _truck.moves.has(2):
		push_error("nobody is on the way")
		return
	var length: float = _truck.moves[2].seconds()
	print("seconds %.2f" % length)
	for index: int in 12:
		var from: Vector3 = Vector3(side * 2.9, 1.7, 4.6) if bed else Vector3(side * 3.6, 1.6, TruckLayout.SEATS[seat].z + 1.9)
		await _look(from, Vector3(side * 0.6, 0.95, TruckLayout.SEATS[seat].z), maxf(length / 11.0 - 0.05, 0.02))


func _eyes(character: int, seat: int) -> void:
	_truck.seats_at_once = true
	var player: Player = _person(1, character, _truck.to_global(_truck.seat_offsets[seat]))
	_seat(1, seat)
	await get_tree().create_timer(0.9).timeout
	var own: Camera3D = player.find_children("*", "Camera3D", true, false)[0] as Camera3D
	own.make_current()
	for look: Vector2 in [Vector2.ZERO, Vector2(0.0, -0.8), Vector2(1.3, -0.1), Vector2(-1.3, -0.1), Vector2(2.4, 0.0), Vector2(-2.4, 0.0), Vector2(2.4, -0.5), Vector2(1.3, -0.6), Vector2(0.0, 0.5)]:
		player.set(&"_ride_look", look.x)
		player.set_pitch(look.y)
		await get_tree().create_timer(0.5).timeout
		_shots.append(await _shot())
	print("eye in the truck: ", _truck.to_local(own.global_position))


func _tarp() -> void:
	_truck.queue_free()
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = Color(0.36, 0.38, 0.3)
	var pickup: FarmPickup = FarmPickup.create(self, cloth)
	_truck = pickup.vehicle
	var views: Array[Array] = [[Vector3(-4.2, 2.0, -3.6), Vector3(0.0, 0.8, 0.0)], [Vector3(3.6, 1.7, 3.9), Vector3(0.0, 0.8, 0.3)], [Vector3(-4.6, 1.2, 0.3), Vector3(0.0, 0.9, 0.0)]]
	for view: Array in views:
		await _look(view[0] as Vector3, view[1] as Vector3, 0.4)
	pickup._apply_uncovered()
	var at: float = -1.2
	for part: String in ["battery", "wheel", "jack", "belt", "keys"]:
		var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
		item.data = load("res://game/items/data/pickup_%s.tres" % part) as ItemData
		add_child(item)
		item.global_position = _truck.to_global(Vector3(2.4, 0.4, at))
		at += 0.75
	await get_tree().create_timer(1.5).timeout
	for view: Array in [views[0], views[1], [Vector3(4.2, 1.3, 0.3), Vector3(2.4, 0.1, 0.3)]]:
		await _look(view[0] as Vector3, view[1] as Vector3, 0.4)


func _repair() -> void:
	var body: TruckBody = _truck.body
	for part: StringName in [&"battery", &"belt", &"keys"]:
		body.show_part(part, false)
	body.hood_wanted = 1.0
	var corner: Array[Vector3] = [Vector3(3.2, 1.3, 3.9), Vector3(0.7, 0.6, 1.5)]
	var engine: Array[Vector3] = [Vector3(-0.5, 2.0, -3.6), Vector3(-0.1, 0.9, -2.2)]
	var wheel: Array[Vector3] = [Vector3(-0.2, 1.45, 0.1), Vector3(-0.35, 1.2, -0.75)]
	for stage: Array in [[false, false, corner], [false, true, corner], [true, true, corner], [true, false, corner]]:
		body.set_corner(stage[0] as bool, stage[1] as bool)
		await get_tree().create_timer(1.6).timeout
		await _look(corner[0], corner[1])
	await _look(engine[0], engine[1])
	body.show_part(&"battery", true)
	body.show_part(&"belt", true)
	await _look(engine[0], engine[1])
	await _look(Vector3(0.2, 1.7, -2.9), Vector3(0.1, 0.85, -2.2))
	await _look(wheel[0], wheel[1])
	body.show_part(&"keys", true)
	await _look(wheel[0], wheel[1])
	await _look(Vector3(-4.2, 2.0, -3.4), Vector3(0.0, 0.9, -0.8))


func _drive(character: int) -> void:
	_truck.seats_at_once = true
	_person(1, character, _truck.to_global(_truck.seat_offsets[0]))
	_seat(1, 0)
	_truck._apply_engine(Vehicle.EngineState.RUNNING)
	_truck.fuel.litres = 20.0
	await get_tree().create_timer(0.6).timeout
	for keys: Array in [[&"move_forward"], [&"move_forward", &"move_left"], [&"move_forward", &"move_right"], [&"jump"], [&"move_back"], []]:
		for key: StringName in keys:
			Input.action_press(key)
		await get_tree().create_timer(1.0 if keys != [&"jump"] else 0.35).timeout
		print("%s speed %.1f controls %s at %s" % [keys, _truck.speed, _truck.controls, _truck.global_position.snapped(Vector3.ONE * 0.1)])
		await _look(Vector3(0.45, 1.95, 0.55), Vector3(-0.45, 1.1, -0.75), 0.0)
		await _look(Vector3(-3.4, 1.4, -3.4), Vector3(0.0, 0.8, -0.4), 0.0)
		for key: StringName in keys:
			Input.action_release(key)


## A picture from a point of the truck's space.
func _look(from: Vector3, at: Vector3, after: float = 0.1) -> void:
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	_camera.global_position = _truck.to_global(from)
	_camera.look_at(_truck.to_global(at))
	_camera.make_current()
	_camera.reset_physics_interpolation()
	_shots.append(await _shot())


func _shot() -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _save(path: String) -> void:
	var rows: int = ceili(_shots.size() / float(COLUMNS))
	_sheet = Image.create_empty(CELL.x * COLUMNS, CELL.y * rows, false, Image.FORMAT_RGB8)
	for index: int in _shots.size():
		var shot: Image = _shots[index]
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
		_sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(index % COLUMNS, floori(index / float(COLUMNS))) * CELL)
	_sheet.save_png(path)


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.45, 0.5, 0.58)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	add_child(sun)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(400.0, 1.0, 400.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
	Graybox.visual(ground, box.size, shape.position, Color(0.3, 0.32, 0.28))
