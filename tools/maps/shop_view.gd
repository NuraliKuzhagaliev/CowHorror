extends Node
## Looks at the shop of the petrol station (not shipped): its shelves, door and notes, the cashier's scene, Arman with
## his camcorder there, the dog at its bowl.
##   godot --path . --resolution 960x540 res://tools/maps/shop_view.tscn -- <folder/> <hall|scare|arman>

var _level: Node3D
var _story: RiversideStory
var _shop: AzsShop
var _camera: Camera3D
var _player: Player
var _out: String


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = ProjectSettings.globalize_path("res://") + args[0]
	_level = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_story = _level.get(&"story") as RiversideStory
	_shop = _level.get(&"shop") as AzsShop
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	_player.position = _at(1577.5, 9.3, -102.5)
	add_child(_player)
	_level.call(&"set_night", true)
	_story.set_physics_process(false)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	add_child(_camera)
	_camera.make_current()
	await _wait(1.5)
	match args[1]:
		"hall":
			await _hall()
		"scare":
			await _scare()
		"arman":
			await _arman()
	get_tree().quit()


func _hall() -> void:
	_player.global_position = _at(1577.5, 9.3, -94.0)
	await _shot("a_door", _at(1579.0, 10.8, -94.6), _at(1576.7, 10.4, -97.8))
	_player.global_position = _at(1576.7, 9.3, -98.8)
	await _wait(0.8)
	await _shot("b_door_open", _at(1579.0, 10.8, -94.6), _at(1576.7, 10.4, -97.8))
	_player.global_position = _at(1577.5, 9.3, -94.0)
	await _wait(0.8)
	await _shot("c_hall", _at(1576.8, 10.8, -98.6), _at(1577.0, 10.0, -106.0))
	await _shot("d_counter", _at(1580.6, 10.8, -97.6), _at(1581.0, 10.1, -100.0))
	await _shot("e_wing", _at(1578.6, 10.8, -100.7), _at(1580.2, 10.1, -100.7))
	await _shot("f_shelves", _at(1574.45, 10.8, -99.6), _at(1575.6, 10.7, -101.0))
	await _shot("g_dogfood", _at(1574.5, 10.8, -100.6), _at(1573.0, 10.8, -100.6))
	await _shot("h_cooler", _at(1575.7, 10.8, -104.6), _at(1575.7, 10.4, -106.3))
	await _shot("i_note", _at(1577.9, 10.8, -99.1), _at(1577.7, 10.7, -97.7))
	await _shot("j_notecashier", _at(1582.0, 10.75, -98.5), _at(1582.0, 10.2, -99.2))
	await _shot("k_bowl", _at(1572.6, 10.6, -95.2), _at(1571.0, 9.3, -97.0))
	(_level.get(&"dog") as StrayDog)._apply_state(StrayDog.State.EATING, _at(1570.27, 9.2, -96.8), 0.0)
	(_level.get(&"dog") as StrayDog)._eat_left = 9.0
	await _wait(1.5)
	await _shot("l_dog_eats", _at(1572.6, 10.6, -95.2), _at(1571.0, 9.3, -97.0))


func _scare() -> void:
	_player.global_position = _at(1577.0, 9.3, -99.3)
	_story._enter(RiversideStory.Phase.CAUGHT)
	_story.scare.catch_them()
	for index: int in 9:
		_camera.global_position = _at(1577.3, 10.8, -101.4)
		_camera.look_at(_story.cashier.figure.global_position + Vector3.UP * 1.35)
		await _grab("a_%d_%.2f" % [index, _story.scare.clock])
		if index > 1:
			await _wait(0.6)
	await _wait(0.6)
	await _shot("b_revealed", _at(1577.1, 10.8, -100.4), _story.cashier.figure.global_position + Vector3.UP * 1.45)
	_story.cashier.say("CS_WHY")
	await _wait(0.8)
	await _shot("c_talks", _at(1577.1, 10.8, -100.6), _story.cashier.figure.global_position + Vector3.UP * 1.3)
	_story.scare.walk_to_counter()
	await _wait(2.4)
	await _shot("d_walks", _at(1577.4, 10.8, -100.2), _story.cashier.figure.global_position + Vector3.UP * 1.1)
	while _story.scare.state != CashierScare.State.AT_COUNTER:
		await _wait(0.2)
	await _wait(0.5)
	print("VIEW player ", RiversideKit.to_model(_player.global_position), " figure ", RiversideKit.to_model(_story.cashier.figure.global_position))
	await _shot("e_counter", _at(1581.0, 10.8, -97.9), _at(1581.7, 10.4, -100.0))


func _arman() -> void:
	var friend: RoadFriend = _story.friend
	friend.dismount(Transform3D(Basis.IDENTITY, _at(1565.5, 9.2, -97.3)))
	friend.film(true)
	friend.place(_at(1574.0, 9.2, -96.6), 0.0)
	friend.start(_story.on_ground(PackedVector3Array([Vector3(1573.0, 9.2, -96.6), Vector3(1576.5, 9.2, -96.7), Vector3(1576.7, 9.2, -102.9), Vector3(1574.5, 9.2, -103.2), Vector3(1572.4, 9.2, -103.5)])), 2.2)
	await _wait(1.0)
	await _shot("a_enters", _at(1577.6, 10.8, -100.6), friend.global_position + Vector3.UP * 1.1)
	while friend.is_moving:
		await _wait(0.1)
	friend.reach_for(RiversideKit.to_world(RiversideStory.WC_DOOR))
	await _wait(1.0)
	await _shot("b_handle", _at(1574.6, 10.8, -103.0), _at(1572.5, 10.1, -104.0))
	friend.reach_for(Vector3.INF)
	friend.start(_story.on_ground(RiversideStory.WAY_TO_WAIT), 1.5)
	while friend.is_moving:
		await _wait(0.1)
	await _wait(1.0)
	await _shot("c_waits", _at(1576.9, 10.8, -102.4), friend.global_position + Vector3.UP * 1.1)
	friend.walk_bike(true)
	friend.place(_at(1570.0, 9.2, -90.0), 0.0)
	await _wait(0.6)
	await _shot("d_pushes", friend.global_position + Vector3(2.2, 1.5, 2.2), friend.global_position + Vector3.UP * 0.8)
	friend.mount()
	await _wait(0.6)
	await _shot("e_rides", friend.global_position + Vector3(2.4, 1.5, 2.4), friend.global_position + Vector3.UP * 0.8)


func _at(x: float, y: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, y, z))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	await _wait(0.15)
	await _grab(shot_name)


func _grab(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out + shot_name + ".png")
