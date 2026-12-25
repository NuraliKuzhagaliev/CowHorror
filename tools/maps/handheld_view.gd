extends Node3D
## The things of the pocket in a hero's hands, in the dark: the owner's own view and the same hero seen from outside.
## Each shot is a name from SHOTS; a player's things are driven through their real API. Not shipped.
## godot --path . --resolution 960x540 res://tools/maps/handheld_view.tscn -- OUT_PREFIX [character] [shot shot ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _own: Camera3D
var _outside: Camera3D
var _out: String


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
	await get_tree().create_timer(0.5).timeout
	_own = get_viewport().get_camera_3d()
	for shot: String in args.slice(2):
		await call("_shot_" + shot)
		_player.pocket_light.shine(PocketLight.Kind.NONE)
		_player.flashlight.set_on(false)
		await _wait(0.5)
	get_tree().quit()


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
		var torch: WorldItem = preload("res://game/items/world_item.tscn").instantiate() as WorldItem
		torch.name = String(id)
		torch.data = ItemCatalog.data(id)
		torch.position = Vector3(0.0, 0.3, -0.8)
		add_child(torch)
		await _wait(0.1)
		_player.inventory.pick_up(torch)
		_player.flashlight.toggle()
		await _wait(0.6)
		await _both(id)
		torch.use_up()
		await _wait(0.5)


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
