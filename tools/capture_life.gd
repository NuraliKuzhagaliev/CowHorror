extends Node3D
## Capture helper (not shipped): the small life of stage 11 in strips of frames: the gait of the dog and of the cashier, the
## farmer on the stair of the hangar, what a body does while its line is typed, the moths at the lamps.
## godot --path . --fixed-fps 60 --resolution 960x540 res://tools/capture_life.tscn -- OUT_DIR dog,cashier,farmer,talk,busy,moths

const CELL: Vector2i = Vector2i(240, 240)
const COUNT: int = 8
const TICK: float = 1.0 / 60.0
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
## Name, speed (m/s), turn (radians a second), ticks between two pictures, ticks before the first, stops at the first.
const DOG: Array[Array] = [
	["walk", 1.6, 0.0, 6, 60, false], ["trot", 3.6, 0.0, 3, 60, false], ["run", 8.5, 0.0, 2, 90, false],
	["turn", 0.0, 2.6, 6, 10, false], ["stop", 3.6, 0.0, 5, 60, true], ["sit", 0.0, 0.0, 5, 10, false],
]

var _out: String = ""
var _camera: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	for what: String in args[1].split(","):
		await call("_film_" + what)
	get_tree().quit()


func _stage(parent: Node3D) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 40.0, 0.0)
	parent.add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.42, 0.45, 0.5)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	parent.add_child(world)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	for index: int in 321:
		var line: MeshInstance3D = MeshInstance3D.new()
		var cube: BoxMesh = BoxMesh.new()
		cube.size = Vector3(80.0, 0.02, 0.25)
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = Color(0.3, 0.29, 0.27) if index % 2 == 0 else Color(0.5, 0.48, 0.44)
		cube.material = paint
		line.mesh = cube
		line.position = Vector3(0.0, -0.01, -40.0 + 0.25 * index)
		ground.add_child(line)
	parent.add_child(ground)


func _sheet(rows: int) -> Image:
	return Image.create_empty(CELL.x * COUNT, CELL.y * rows, false, Image.FORMAT_RGB8)


func _shoot(sheet: Image, column: int, row: int) -> void:
	await RenderingServer.frame_post_draw
	var shot: Image = get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var side: int = mini(shot.get_width(), shot.get_height())
	shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, (shot.get_height() - side) / 2, side, side))
	shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * column, CELL.y * row))


func _look(from: Vector3, at: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(at)
	_camera.reset_physics_interpolation()
	_camera.make_current()


func _film_dog() -> void:
	var stage: Node3D = Node3D.new()
	add_child(stage)
	_stage(stage)
	var dog: StrayDog = StrayDog.join(stage, Vector3.ZERO, 0.0)
	dog._apply_state(StrayDog.State.FOLLOWING, Vector3.ZERO, 0.0)
	dog.set_physics_process(false)
	var sheet: Image = _sheet(DOG.size())
	for row: int in DOG.size():
		var what: Array = DOG[row]
		dog._apply_state(StrayDog.State.FOLLOWING, Vector3(0.0, 0.0, -20.0), 0.0)
		dog._sitting = what[0] == "sit"
		var pace: float = 0.0
		for tick: int in int(what[4]) + int(what[3]) * COUNT:
			await get_tree().physics_frame
			var is_on: bool = tick >= int(what[4])
			pace = move_toward(pace, 0.0 if bool(what[5]) and is_on else float(what[1]), StrayDog.ACCELERATION * TICK)
			dog.global_position += dog.global_basis.z * pace * TICK
			dog._speed = pace
			if is_on:
				dog.rotation.y += float(what[2]) * TICK
			dog._animate(TICK)
			_look(dog.global_position + Vector3(2.1, 0.55, 0.0), dog.global_position + Vector3(0.0, 0.35, 0.0))
			if is_on and (tick - int(what[4])) % int(what[3]) == 0:
				await _shoot(sheet, (tick - int(what[4])) / int(what[3]), row)
	sheet.save_png(_out.path_join("dog.png"))
	stage.free()


func _film_cashier() -> void:
	var stage: Node3D = Node3D.new()
	add_child(stage)
	_stage(stage)
	var narrator: StoryNarrator = StoryNarrator.new()
	stage.add_child(narrator)
	var man: CashierNpc = CashierNpc.create(stage, narrator, Vector3(0.0, 0.0, -30.0), 0.0)
	man.leave_counter(true)
	var way: PackedVector3Array = [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 2.6), Vector3(2.4, 0.0, 2.6), Vector3(2.4, 0.0, 2.7)]
	var sheet: Image = _sheet(3)
	var along: float = 0.0
	for tick: int in 260:
		await get_tree().physics_frame
		along = minf(along + CashierScare.WALK_SPEED * TICK, PathWalker.length(way))
		man.place_figure(PathWalker.point_at(way, along), PathWalker.heading_at(way, along), false)
		var at: Vector3 = man.figure.global_position
		_look(at + Vector3(3.4, 1.0, -1.2), at + Vector3(0.0, 0.85, 0.0))
		for row: int in 3:
			var since: int = tick - [30, 84, 165][row]
			if since >= 0 and since < COUNT * 7 and since % 7 == 0:
				await _shoot(sheet, since / 7, row)
	sheet.save_png(_out.path_join("cashier.png"))
	stage.free()


func _film_farmer() -> void:
	for system: Node in [NoiseSystem.new(), DeathDirector.new()] as Array[Node]:
		add_child(system)
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = Vector3(20.0, 1.0, -120.0)
	add_child(player)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 70.0, 0.0)
	sun.light_energy = 2.0
	add_child(sun)
	await get_tree().create_timer(4.0).timeout
	(level.get(&"story") as Node).set_physics_process(false)
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	var farmer: FarmsteadFarmer = hunters.farmer
	# Somebody hides at the end of the catwalk, and he goes to listen there.
	var spot: HideSpot = level.get_node(^"HideHangarCatwalkEnd") as HideSpot
	player.global_position = spot.exit_position()
	spot._apply_enter(1)
	await get_tree().create_timer(1.0).timeout
	hunters.wake_farmer(Vector3(130.1, 0.1, -15.5))
	await get_tree().create_timer(0.2).timeout
	print("he goes: ", farmer._begin_visit(spot, false))
	var sheet: Image = _sheet(4)
	var taken: int = 0
	var highest: float = -INF
	for tick: int in 2600:
		await get_tree().physics_frame
		var at: Vector3 = farmer.global_position
		if at.y > 0.15 and taken < COUNT * 2 and tick % 9 == 0 or taken >= COUNT * 2 and at.y < highest - 0.15 and taken < COUNT * 4 and tick % 9 == 0:
			_look(Vector3(at.x - 4.6, at.y + 1.6, at.z + 0.4), at + Vector3(0.0, 1.0, 0.0))
			await _shoot(sheet, taken % COUNT, taken / COUNT)
			print("%d: at %s sunk %.2f soles %s model %.2f steep %.2f" % [taken, at.snapped(Vector3.ONE * 0.01), farmer.rig().stride.sunk, farmer.rig().stride.sole, farmer.rig()._model.position.y, farmer.rig().stride.steep])
			taken += 1
		highest = maxf(highest, at.y)
		if taken == COUNT * 2 and at.y > 3.9:
			# Down again.
			player.hiding.reset()
			spot.occupants.clear()
			player.global_position = Vector3(20.0, 1.0, -120.0)
	sheet.save_png(_out.path_join("farmer.png"))
	print("farmer: %d pictures, highest %.2f" % [taken, highest])
	level.free()
	player.free()
	sun.free()


func _film_talk() -> void:
	var stage: Node3D = Node3D.new()
	add_child(stage)
	_stage(stage)
	var sheet: Image = _sheet(5)
	for row: int in 5:
		var body: Node3D
		if row < 4:
			var player: Player = PLAYER.instantiate() as Player
			player.name = str(row + 2)
			player.character = row
			player.set_multiplayer_authority(row + 2)
			stage.add_child(player)
			player.set_physics_process(false)
			body = player
		else:
			var friend: RoadFriend = RoadFriend.new()
			stage.add_child(friend)
			body = friend
			friend._apply_dismount(Transform3D(Basis.IDENTITY, Vector3(9.0, 0.0, 0.0)))
		body.global_position = Vector3(0.0, 0.0, -4.0 * row)
		await get_tree().create_timer(0.8).timeout
		var ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, body.global_rotation.y)
		for index: int in COUNT:
			var kind: int = index / 2
			var gesture: SpeechGesture = SpeechGesture.new()
			gesture.kind = kind as SpeechGesture.Kind
			gesture.seconds = 3.0
			(body.get(&"animator") if row < 4 else body).set(&"speech", gesture)
			for tick: int in 27 if index % 2 == 0 else 60:
				await get_tree().physics_frame
				if row < 4:
					# Nobody sends word of this teammate: it stands.
					(body as Player).animator.update(Vector3.ZERO, false, body.rotation.y, 0.0, TICK)
			var at: Vector3 = body.global_position
			_look(at + ahead * 2.6 + ahead.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.5, at + Vector3.UP * 1.05)
			await _shoot(sheet, index, row)
			gesture.end()
			await get_tree().create_timer(0.5).timeout
	sheet.save_png(_out.path_join("talk.png"))
	stage.free()


## The same four with a bottle in the hand (the other one talks), with a canister at the side, and on a bike (only the head).
func _film_busy() -> void:
	var stage: Node3D = Node3D.new()
	add_child(stage)
	_stage(stage)
	var sheet: Image = _sheet(3)
	for row: int in 3:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(row + 2)
		player.character = row
		player.set_multiplayer_authority(row + 2)
		stage.add_child(player)
		player.set_physics_process(false)
		player.global_position = Vector3(0.0, 0.0, -6.0 * row)
		var bike: Vehicle = null
		if row == 2:
			bike = Vehicle.create(Vehicle.Kind.BIKE)
			stage.add_child(bike)
			bike.set_physics_process(false)
			bike.global_transform = player.global_transform
			bike.occupants[0] = 4
			player.vehicle = bike
			player.animator.ride = bike
			player.animator.ride_seat = 0
			player.animator.ride_peer = 4
			player.animator.seated = true
		else:
			var item: WorldItem = ITEM.instantiate() as WorldItem
			item.data = load("res://game/items/data/%s.tres" % ["bottle", "canister"][row]) as ItemData
			stage.add_child(item)
			item.global_position = player.global_position + Vector3.FORWARD
			player.inventory.pick_up(item)
		var stand: Callable = func(ticks: int) -> void:
			for tick: int in ticks:
				await get_tree().physics_frame
				player.animator.update(Vector3.ZERO, false, player.rotation.y, 0.0, TICK)
		await stand.call(90)
		for index: int in COUNT:
			var gesture: SpeechGesture = SpeechGesture.new()
			gesture.kind = (index / 2) as SpeechGesture.Kind
			gesture.seconds = 3.0
			player.animator.speech = gesture
			await stand.call(27 if index % 2 == 0 else 60)
			var at: Vector3 = player.global_position
			_look(at + Vector3(1.6, 1.6, -2.7), at + Vector3.UP * 1.0)
			await _shoot(sheet, index, row)
			gesture.end()
			await stand.call(40)
	sheet.save_png(_out.path_join("busy.png"))
	stage.free()


func _film_moths() -> void:
	var paths: Array[String] = ["res://levels/riverside_road/riverside_road.tscn", "res://levels/steppe_road/steppe_road.tscn", "res://levels/farmstead/farmstead.tscn"]
	for path: String in paths:
		var level: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		add_child(level)
		await get_tree().create_timer(3.0).timeout
		if level.get(&"story") is RiversideStory:
			(level.get(&"story") as RiversideStory).intro.end()
		await get_tree().create_timer(3.0).timeout
		var all: Array[Node] = level.find_children("LampMoths*", "Node3D", false, false)
		for index: int in all.size():
			var moths: LampMoths = all[index] as LampMoths
			var at: Vector3 = moths.global_position
			var from: Vector3 = Vector3(-3.0, -1.6, -2.4) if path.contains("steppe") else Vector3(3.6, -2.0, 2.4)
			_look(at + from, at)
			await get_tree().create_timer(0.6).timeout
			# The lamp of the bus stop is a bad one: wait until it burns.
			for frame: int in 900:
				if moths._moths.visible:
					break
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("moths_%s_%d.png" % [path.get_file().get_basename(), index]))
			print("%s %d: at %s, shown %s, there %.2f" % [path.get_file(), index, at, moths._moths.visible, moths.there])
		level.free()
