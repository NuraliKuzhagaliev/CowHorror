extends Node3D
## Capture helper for the gap in the farm's fence (not shipped): a player crawls in, is caught and pulls free, seen through
## their own eyes and from the yard. `godot --path . --fixed-fps 60 res://tools/capture_snag.tscn -- OUT_DIR [CHARACTER]`

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const FRAME: Vector2i = Vector2i(480, 270)
const SHOTS: int = 6

var _sheet: Image = Image.create(FRAME.x * SHOTS / 2, FRAME.y * 4, false, Image.FORMAT_RGB8)
var _view: SubViewport
var _taken: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "res://captures/snag"
	DirAccess.make_dir_recursive_absolute(out)
	Settings.crouch_toggle = false
	Settings.head_bob = true
	Settings.camera_shake = 1.0
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.character = int(args[1]) if args.size() > 1 else 0
	player.position = Vector3(FarmFence.GAP_AT.x, 0.4, 1.9)
	add_child(player)
	player.set_pitch(deg_to_rad(-14.0))
	_view = SubViewport.new()
	_view.size = FRAME
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 42.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(77.5, 1.0, -3.6), Vector3(76.0, 0.6, 0.0))
	var torch: OmniLight3D = OmniLight3D.new()
	torch.omni_range = 7.0
	torch.light_energy = 0.7
	add_child(torch)
	torch.position = Vector3(77.0, 2.2, -2.4)
	await get_tree().create_timer(1.0).timeout
	(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	(level.get(&"story") as Node).set_physics_process(false)
	(level.get(&"hunters") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	var snag: FenceSnag = FarmFence.current.get_node(^"FenceSnag") as FenceSnag
	while player.global_position.z > 0.55:
		await get_tree().physics_frame
	await _shoot()
	while not snag.is_held:
		await get_tree().physics_frame
	await get_tree().create_timer(0.25).timeout
	await _shoot()
	while snag.strain < 0.85:
		await get_tree().physics_frame
	await _shoot()
	while snag.is_held:
		await get_tree().physics_frame
	await get_tree().create_timer(0.12).timeout
	await _shoot()
	await get_tree().create_timer(0.7).timeout
	await _shoot()
	while player.global_position.z > -2.6:
		await get_tree().physics_frame
	player.global_position = Vector3(72.0, 0.2, -4.0)
	camera.look_at_from_position(Vector3(76.4, 1.1, -1.1), Vector3(76.05, 1.1, 0.0))
	await get_tree().create_timer(0.4).timeout
	await _shoot()
	_sheet.save_png("%s/snag.png" % out)
	print("saved snag, torn: ", snag.torn)
	get_tree().quit()


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var own: Image = get_viewport().get_texture().get_image()
	var yard: Image = _view.get_texture().get_image()
	var row: int = _taken / 3 * 2
	for part: int in 2:
		var shot: Image = [own, yard][part]
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_BILINEAR)
		_sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, FRAME), Vector2i(FRAME.x * (_taken % 3), FRAME.y * (row + part)))
	_taken += 1
