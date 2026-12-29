extends Node
## What came with map set v25: somebody else under one table after the other, seen from beside it, the own eyes under one,
## and the thin rain over the yard. The world at 640x360, twice as large on screen, quality low.
## godot --path . --resolution 1280x720 res://tools/maps/v25_view.tscn -- OUT_FOLDER

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PICTURE: Vector2i = Vector2i(640, 360)
## The number of the table, and from where it is looked at (metres from its middle).
const TABLES: Dictionary[int, Vector3] = {
	1: Vector3(0.6, 0.75, 1.9), 6: Vector3(0.9, 0.8, -1.7), 9: Vector3(-1.9, 0.8, 0.3), 13: Vector3(0.7, 0.8, -1.9), 17: Vector3(0.4, 0.8, 2.0),
}

var _out: String
var _level: Node3D
var _own: Player
var _friend: Player
var _camera: Camera3D
var _world: SubViewport


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().unfocusable = true
	Settings.quality = Settings.Quality.LOW
	Settings.crouch_toggle = false
	Settings.apply()
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.stretch = true
	screen.stretch_shrink = 2
	add_child(screen)
	_world = SubViewport.new()
	screen.add_child(_world)
	_world.add_child(NoiseSystem.new())
	add_child(Notebook.new())
	_level = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	_world.add_child(_level)
	_own = _body("1")
	_friend = _body("2")
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_world.add_child(_camera)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	_camera.add_child(lamp)
	await get_tree().create_timer(1.0).timeout
	(_level.get(&"story") as Node).set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for number: int in TABLES:
		await _under(number, TABLES[number])
	await _own_eyes()
	await _rain()
	get_tree().quit()


func _body(called: String) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = called
	player.set_multiplayer_authority(called.to_int())
	player.position = _level.get(&"spawn_point")
	_world.add_child(player)
	return player


func _under(number: int, from: Vector3) -> void:
	var table: TableCrawl.Table = TableCrawl.current.tables[number - 1]
	var sync: PlayerSync = _friend.get_node(^"Sync") as PlayerSync
	sync.set(&"_interpolator", NetInterpolator.new())
	sync.net_position = table.middle
	sync.net_yaw = 0.0 if table.half.y > table.half.x else PI / 2.0
	sync.net_crouched = true
	_friend.global_position = table.middle
	_camera.make_current()
	_camera.look_at_from_position(table.middle + from, table.middle + Vector3.UP * 0.35)
	for word: int in 32:
		# The word of its owner, as over the net.
		sync.call(&"_on_synchronized")
		await get_tree().create_timer(0.05).timeout
	print("UNDER %d room %.2f friend at %s crawls %s flat %.2f" % [number, table.room, _friend.global_position - table.middle, _friend.gait.crawls, _friend.gait.flat])
	await _shoot("under_%02d" % number)


## Crawls in and looks out.
func _own_eyes() -> void:
	var table: TableCrawl.Table = TableCrawl.current.tables[0]
	_own.global_position = table.middle + Vector3(table.half.x + 0.6, 0.05, 0.0)
	_own.rotation.y = PI / 2.0
	(_own.get_node(^"%Camera") as Camera3D).make_current()
	Input.action_press(&"crouch")
	await get_tree().create_timer(0.5).timeout
	await _shoot("own_before")
	Input.action_press(&"move_forward")
	await get_tree().create_timer(0.85).timeout
	Input.action_release(&"move_forward")
	await get_tree().create_timer(0.4).timeout
	print("OWN outside %.2f eyes %.2f" % [table.outside(_own.global_position), (_own.get_node(^"%Stance") as Stance).eye_height])
	await _shoot("own_under")
	Input.action_release(&"crouch")


func _rain() -> void:
	var storm: Storm = (_level.get(&"finale") as FarmFinale).storm
	storm.begin(0.2)
	_camera.make_current()
	_camera.look_at_from_position(Vector3(76.0, 1.65, -14.0), Vector3(84.0, 2.4, -40.0))
	for shot: int in 3:
		await get_tree().create_timer(1.4).timeout
		await _shoot("rain_%d" % shot)
	storm.flash(1.0)
	await get_tree().create_timer(0.05).timeout
	await _shoot("rain_flash")


func _shoot(called: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = _world.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png("%s/%s.png" % [_out, called])
