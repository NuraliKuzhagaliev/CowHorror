extends Node3D
## Things of the petrol station under a player's hand, in the real level: own view and a look from the side in pairs.
## Not shipped. godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_station.tscn -- OUT_PREFIX [case ...]

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(384, 216)
const PAIRS: int = 8
## case -> [where one stands, what one looks at (the map's own coordinates), seconds the key is held, seconds of film]
const CASES: Dictionary[String, Array] = {
	"nozzle": [Vector3(1579.95, 9.3, -88.9), Vector3(1578.94, 10.33, -89.23), 0.0, 2.0],
	"machine": [Vector3(1586.0, 9.25, -99.8), Vector3(1584.95, 10.2, -99.95), 0.0, 1.2],
	"tap": [Vector3.ZERO, Vector3.ZERO, 0.0, 4.5],
	"bell": [Vector3(1580.85, 9.25, -100.7), Vector3(1581.72, 10.2, -100.98), 0.0, 1.0],
	"freezer": [Vector3(1571.4, 9.25, -100.5), Vector3(1571.25, 10.07, -99.55), 0.0, 1.2],
	"gate": [Vector3(1581.5, 9.25, -103.4), Vector3(1582.2, 9.95, -102.95), 0.0, 1.0],
	"candy": [Vector3.ZERO, Vector3.ZERO, 0.0, 1.0], "chocolate": [Vector3.ZERO, Vector3.ZERO, 0.0, 1.2], "water": [Vector3.ZERO, Vector3.ZERO, 0.0, 1.2],
	"dog": [Vector3.ZERO, Vector3.ZERO, 1.6, 2.4], "pet": [Vector3.ZERO, Vector3.ZERO, 0.0, 1.8],
	"till": [Vector3(1580.75, 9.25, -100.6), Vector3(1582.2, 10.35, -100.6), 0.0, 6.0],
}

var _level: Node3D
var _far: Node3D
var _player: Player


func _ready() -> void:
	process_physics_priority = 50
	var args: PackedStringArray = OS.get_cmdline_user_args()
	CutscenePlayer.enabled = false
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	_far = _level.get_node(^"RiversideFar") as Node3D
	await _wait(8)
	_level.call(&"cut_to_far")
	for node: Node in _level.find_children("*", "", true, false):
		if node.get_script() != null and String((node.get_script() as Script).resource_path).ends_with("bridge_intro.gd"):
			node.set_physics_process(false)
	await _wait(150)
	for called: String in args.slice(1):
		await _film(args[0] + called, called)
	get_tree().quit()


## The story, stopped at its beginning, would hold the feet.
func _physics_process(_delta: float) -> void:
	if is_instance_valid(_player):
		_player.feet_locked = false


func _place(model: Vector3) -> Vector3:
	return _far.to_global(model)


func _film(path: String, called: String) -> void:
	var plan: Array = CASES[called]
	var stand: Vector3 = _place(plan[0])
	var look: Vector3 = _place(plan[1])
	var shop: AzsShop = _level.get(&"shop") as AzsShop
	var dog: StrayDog = _level.get(&"dog") as StrayDog
	var thing: String = ""
	match called:
		"candy", "chocolate", "water":
			var box: Node3D = _far.find_child(ShopShelf.BOX % {"candy": "candy", "chocolate": "bar", "water": "water"}[called], true, false) as Node3D
			look = MeshCut.middle(box as MeshInstance3D)
			stand = _floor_before(look)
			if called == "water":
				for door: Node in _far.find_children("Fridge*", "Door", true, false):
					(door as Door).swing(true, (door as Door).global_position + Vector3.UP, 0.01)
		"tap":
			var sink: Node3D = _far.find_child("Washbasin", true, false) as Node3D
			look = sink.to_global(Vector3(-0.1, 0.9, 0.0))
			stand = sink.to_global(Vector3(-1.05, 0.06, 0.0))
		"dog", "pet":
			look = dog._bowl_at if called == "dog" else dog.global_position + Vector3.UP * 0.5
			thing = "dog_food" if called == "dog" else ""
			if called == "pet":
				dog._apply_state(StrayDog.State.FOLLOWING, dog.global_position, dog.rotation.y)
				dog.set_physics_process(false)
			stand = _floor_before(look)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	add_child(_player)
	_player.global_position = stand
	_player.reset_physics_interpolation()
	if thing != "":
		var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
		item.data = load("res://game/items/data/%s.tres" % thing) as ItemData
		item.name = "Thing"
		add_child(item)
		item.global_position = stand + Vector3.UP * 0.4
		await _wait(3)
		_player.inventory.pick_up(item)
	var to: Vector3 = look - (stand + Vector3.UP * 1.62)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	if called == "till":
		await _fill_the_bill(shop)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 5.0
	lamp.light_energy = 1.0
	add_child(lamp)
	lamp.global_position = stand + Vector3(0.0, 2.2, 0.0)
	_player.input_locked = false
	_player.feet_locked = false
	await _wait(25)
	var focus: Interactable = (_player.get_node(^"%Interactor") as Interactor).focus
	var ray: RayCast3D = _player.get_node(^"%Interactor") as RayCast3D
	if focus == null:
		print("FOCUS blocked: climb %s input %s feet %s dead %s hide %s down %.1f note %s inspect %s ride %s" % [_player.is_climbing, _player.input_locked,
			_player.feet_locked, _player.is_dead, _player.hiding.is_in_spot(), _player.down_left, NotebookPanel.blocks_interaction(),
			_player.inspect != null and _player.inspect.blocks_interaction(), _player.vehicle])
	print("FOCUS %s: %s" % [called, str(focus.get_parent().name) + " " + focus.prompt_key if focus != null else "NOTHING, hits %s" % str(ray.get_collider())])
	var own: Camera3D = _player.camera()
	var side: Camera3D = Camera3D.new()
	side.fov = 55.0
	side.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(side)
	var flat: Vector3 = Vector3(to.x, 0.0, to.z).normalized()
	var middle: Vector3 = stand + flat * 0.5 + Vector3.UP * 1.05
	side.global_position = _clear(middle, middle + flat.cross(Vector3.UP) * 1.8 + Vector3.UP * 0.6 - flat * 0.4)
	side.look_at(middle)
	var strip: Image = Image.create_empty(CELL.x * 4, CELL.y * (PAIRS / 2), false, Image.FORMAT_RGB8)
	var every: int = maxi(roundi(float(plan[3]) * 30.0 / PAIRS), 1)
	if called == "till":
		shop.request_pay()
	else:
		_key(true)
	for frame: int in every * PAIRS:
		if frame == maxi(roundi(float(plan[2]) * 30.0), 2):
			_key(false)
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
	strip.save_jpg(path + ".jpg", 0.85)
	print("FILM ", path)
	side.free()
	lamp.free()
	_player.free()
	await _wait(3)


func _fill_the_bill(shop: AzsShop) -> void:
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.cashier.return_to_counter()
	shop.open_till(true)
	for good: int in [ShopGoods.Good.TAPE, ShopGoods.Good.CHOCOLATE, ShopGoods.Good.WATER, ShopGoods.Good.KURT]:
		shop.take(_player, good)
		await _wait(4)
	await _wait(50)
	if is_instance_valid(shop.menu):
		shop.menu.hide()


## A stride before something, on the side where there is floor and no wall.
func _floor_before(look: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for step: int in 16:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * step / 16.0)
		var at: Vector3 = look + way * 0.95 + Vector3.UP * 0.3
		var free: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, look + way * 0.35 + Vector3.UP * 0.35, 1)
		if not space.intersect_ray(free).is_empty():
			continue
		var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.0, 1))
		if down.is_empty():
			continue
		var floor_at: Vector3 = down["position"]
		var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.28
		capsule.height = 1.7
		body.shape = capsule
		body.transform = Transform3D(Basis.IDENTITY, floor_at + Vector3.UP * 0.95)
		body.collision_mask = 1
		if space.intersect_shape(body, 1).is_empty():
			return floor_at + Vector3.UP * 0.03
	return look + Vector3(0.0, -1.0, 0.9)


func _clear(middle: Vector3, wanted: Vector3) -> Vector3:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, wanted, 1))
	return wanted if hit.is_empty() else middle.lerp(hit["position"] as Vector3, 0.9)


func _key(down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"interact"
	event.pressed = down
	Input.parse_input_event(event)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame
