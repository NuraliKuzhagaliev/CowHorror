extends Node3D
## The things of the pocket in a hero's hands, in the dark: the owner's own view and the same hero seen from outside.
## Each shot is a name from SHOTS; a player's things are driven through their real API. Not shipped.
## godot --path . --resolution 960x540 res://tools/maps/handheld_view.tscn -- OUT_PREFIX [character] [shot shot ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _own: Camera3D
var _outside: Camera3D
var _out: String
var _friend: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	_build_stage()
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = int(args[1]) if args.size() > 1 else 0
	add_child(_player)
	_outside = Camera3D.new()
	_outside.fov = 38.0
	add_child(_outside)
	add_child(ChapterDirector.new())
	add_child(TapeLog.new())
	ItemTools.register_defaults()
	await get_tree().create_timer(0.5).timeout
	_own = get_viewport().get_camera_3d()
	for shot: String in args.slice(2):
		await call("_shot_" + shot)
		_player.pocket_light.shine(PocketLight.Kind.NONE)
		_player.flashlight.set_on(false)
		await _wait(0.5)
	get_tree().quit()


## Here is a network (PlaceRules).
func has_phone_signal() -> bool:
	return true


## Nobody plays the friend: their poses arrive from here.
func _process(_delta: float) -> void:
	if _friend == null:
		return
	var sync: PlayerSync = _friend.find_children("*", "PlayerSync", true, false)[0] as PlayerSync
	sync.net_position = _friend.global_position
	sync.net_yaw = PI
	sync._on_synchronized()


func _shot_lighter_full() -> void:
	await _lighter(1.0, "lighter_full")


func _shot_lighter_low() -> void:
	await _lighter(0.06, "lighter_low")


func _lighter(gas: float, shot: String) -> void:
	_player.lighter.restore(gas)
	_player.lighter.press()
	for _try: int in 100:
		if _player.lighter.is_burning:
			break
		await _wait(0.1)
	await _wait(0.6)
	await _both(shot)


func _shot_torches() -> void:
	for id: StringName in ItemCatalog.FLASHLIGHTS:
		var torch: WorldItem = await _give(id)
		_player.flashlight.toggle()
		await _wait(0.6)
		await _both(id)
		torch.use_up()
		await _wait(0.5)


func _give(id: StringName) -> WorldItem:
	var thing: WorldItem = preload("res://game/items/world_item.tscn").instantiate() as WorldItem
	thing.name = String(id)
	thing.data = ItemCatalog.data(id)
	thing.position = Vector3(0.0, 0.3, -0.8)
	add_child(thing)
	await _wait(0.1)
	_player.inventory.pick_up(thing)
	return thing


## Up to the eyes in steps, stopped at each for the picture; then the files on its screen.
func _shot_camcorder() -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(1.5, 2.6, -1.4)
	lamp.omni_range = 9.0
	lamp.light_energy = 1.2
	add_child(lamp)
	var strap: CameraStrap = _player.camera_strap
	if strap.camera() == null:
		await _give(ItemCatalog.CAMERA)
	await _wait(0.4)
	await _both("cam_0_strap")
	strap.raise()
	for lift: float in [0.05, 0.55, 1.0, 1.55, 2.0]:
		await _until(func() -> bool: return strap.lift >= lift)
		strap.set_process(false)
		await _wait(0.15)
		await _both("cam_%d" % roundi(lift * 100.0))
		strap.set_process(true)
	await _wait(0.6)
	await _save("cam_view")
	lamp.queue_free()
	await _save("cam_dark")
	TapeLog.current.ask_night()
	await _wait(0.8)
	await _save("cam_night")
	TapeLog.current.ask_night()
	strap.lower()
	await _wait(1.2)


## The camera round a friend's neck and at their eyes, and in Arman's hand while he is alive.
func _shot_friend() -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(1.0, 2.6, -0.6)
	lamp.omni_range = 9.0
	lamp.light_energy = 1.6
	add_child(lamp)
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	friend.character = (_player.character + 1) % PlayerRegistry.CHARACTERS.size()
	friend.position = Vector3(0.0, 0.0, -1.5)
	friend.rotation.y = PI
	add_child(friend)
	_friend = friend
	await _wait(0.3)
	var camera: WorldItem = await _give(ItemCatalog.CAMERA)
	camera.take(friend)
	await _wait(0.6)
	await _save("friend_strap")
	friend.pocket_light._apply_kind(PocketLight.Kind.PHONE, false, true)
	await _wait(0.8)
	await _save("friend_phone")
	friend.pocket_light._apply_kind(PocketLight.Kind.PHONE, true, true)
	await _wait(0.8)
	await _save("friend_reads")
	friend.pocket_light._apply_kind(PocketLight.Kind.NONE, false, false)
	await _wait(0.4)
	friend.camera_strap._apply_raised(true)
	for lift: float in [0.6, 2.0]:
		await _until(func() -> bool: return friend.camera_strap.lift >= lift)
		await _save("friend_%d" % roundi(lift * 100.0))
	_friend = null
	friend.queue_free()
	await _wait(0.1)
	var arman: ArmanCamcorder = ArmanCamcorder.new()
	add_child(arman)
	arman.global_position = Vector3(-0.1, 1.5, -0.45)
	arman.rotation_degrees = Vector3(0.0, 205.0, 0.0)
	await _wait(0.3)
	await _save("arman_front")
	arman.rotation_degrees = Vector3(0.0, 20.0, 0.0)
	await _save("arman_back")
	arman.queue_free()


## The phone as a torch and before the face, and some of its screens.
func _shot_phone() -> void:
	var light: PocketLight = _player.pocket_light
	light.shine(PocketLight.Kind.PHONE)
	await _wait(0.8)
	await _both("phone_torch")
	light.read(true)
	await _wait(0.12)
	await _save("phone_way")
	await _wait(0.8)
	await _both("phone_home")
	var screen: PhoneScreen = light.get_node(^"PhoneScreen") as PhoneScreen
	screen.ui.bars = 4
	screen.press(&"ok")
	await _save("phone_menu")
	await _phone_page(screen, PhoneMail.Box.of(true), "inbox")
	var page: PhoneMail.Write = PhoneMail.Write.to(PhoneBook.number_of((_player.character + 1) % 4))
	page.text = "I am at the bridge. Do you see the lights over there? " + Pixel.COW
	await _phone_page(screen, page, "sms")
	var snake: PhoneSnake = PhoneSnake.new()
	for cell: int in 14:
		snake.body.append(Vector2i(4 - mini(cell, 2), 16 + maxi(cell - 2, 0)))
	snake.is_paused = false
	await _phone_page(screen, snake, "snake")
	await _phone_page(screen, PhoneCall.to(PhoneBook.MOM), "call")
	await _phone_page(screen, PhonePeople.new(), "contacts")
	await _phone_page(screen, PhoneRadioFm.new(), "radio")
	await _phone_page(screen, PhoneClock.new(), "clock")
	await _phone_page(screen, PhoneCalc.new(), "calc")
	await _phone_page(screen, PhoneSettings.new(), "settings")
	_player.pocket_light.post.came.emit((_player.character + 2) % 4, "Look behind you")
	await _wait(0.2)
	await _save("phone_came")
	light.set_lamp(false)
	await _wait(0.2)
	await _save("phone_dark")


func _phone_page(screen: PhoneScreen, page: PhoneApp, shot: String) -> void:
	screen.ui.home()
	screen.ui.open(page)
	await _wait(0.3)
	await _save("phone_" + shot)


func _shot_files() -> void:
	var strap: CameraStrap = _player.camera_strap
	var camera: WorldItem = strap.camera() if strap.camera() != null else await _give(ItemCatalog.CAMERA)
	strap.raise()
	await _wait(1.6)
	var tool: CamcorderTool = ItemTools.handler_for(ItemData.Tool.CAMCORDER) as CamcorderTool
	for shot: String in ["folders", "files", "clip"]:
		tool.use_pressed(_player, camera)
		tool.use_released(_player, camera)
		await _wait(1.5)
		await _save("files_" + shot)
	tool._menu.back()
	tool._menu.step(1)
	tool.use_pressed(_player, camera)
	tool.use_released(_player, camera)
	await _wait(0.3)
	await _save("files_photo")
	tool._menu.back()
	tool._menu.back()
	for down: int in 4:
		tool._menu.step(1)
	tool.use_pressed(_player, camera)
	tool.use_released(_player, camera)
	await _wait(0.3)
	await _save("files_locked")
	tool.shut()
	strap.lower()
	await _wait(1.2)


func _until(done: Callable) -> void:
	for _frame: int in 600:
		if done.call():
			return
		await get_tree().process_frame


## The same moment through the hero's eyes and from a friend's place.
func _both(shot: String) -> void:
	await _save(shot + "_own")
	var chest: Vector3 = _player.global_position + Vector3(0.0, 1.25, 0.0)
	_outside.look_at_from_position(chest + Vector3(0.9, 0.25, -1.7), chest)
	_outside.current = true
	var layers: Dictionary[VisualInstance3D, int] = {}
	for other: Node in _player.find_children("*", "VisualInstance3D", true, false):
		layers[other as VisualInstance3D] = (other as VisualInstance3D).layers
		(other as VisualInstance3D).layers |= 1
	_player.animator.show_head(true)
	await _save(shot + "_side")
	for other: VisualInstance3D in layers:
		if is_instance_valid(other):
			other.layers = layers[other]
	_player.animator.show_head(false)
	_own.current = true


func _save(shot: String) -> void:
	await _wait(0.1)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [_out, shot], 0.9)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _build_stage() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.02, 0.025, 0.04)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.1, 0.11, 0.15)
	add_child(sky)
	_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0), Color(0.3, 0.27, 0.22))
	_box(Vector3(6.0, 3.0, 0.3), Vector3(0.0, 1.5, -4.0), Color(0.42, 0.4, 0.36))
	_box(Vector3(0.7, 0.9, 0.7), Vector3(-1.2, 0.45, -2.8), Color(0.45, 0.3, 0.18))


func _box(size: Vector3, at: Vector3, colour: Color) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var look: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	mesh.material = paint
	look.mesh = mesh
	body.add_child(look)
	body.position = at
	add_child(body)
