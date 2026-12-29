extends Node3D
## The farmer at a hiding place as whoever is in there sees it, and from the side, moment after moment, on the real farm.
## For looking at what moves. Not shipped.
## For the sound: --write-movie FILE.avi and film=1.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/farmer/capture_visit.tscn -- OUT_PREFIX [spot=HideBedroomWardrobe] [breathes=1] [seen=1] [low=1]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
const CELL: Vector2i = Vector2i(480, 270)

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _side: Camera3D
var _args: Dictionary[String, String] = {}
var _out: String = ""
var _shots: Array[Image] = []
var _breathes: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	for word: String in args.slice(1):
		_args[word.get_slice("=", 0)] = word.get_slice("=", 1)
	_breathes = _args.has("breathes")
	if _args.has("low"):
		Settings.quality = Settings.Quality.LOW
	add_child(NoiseSystem.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	await _wait(10)
	var spot: HideSpot = _level.get_node(NodePath(_args.get("spot", "HideBedroomWardrobe"))) as HideSpot
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	add_child(_player)
	_player.global_position = spot.exit_position()
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var hud: Hud = HUD.instantiate() as Hud
	layer.add_child(hud)
	hud.bind(_player)
	_side = Camera3D.new()
	_side.fov = 70.0
	add_child(_side)
	spot._apply_enter(1)
	await _wait(60)
	_player.rotation.y = spot.global_rotation.y + float(_args.get("yaw", "0"))
	_player.set_pitch(float(_args.get("pitch", "0")))
	await _shoot("empty")
	_farmer = _level.get(&"hunters").farmer as FarmsteadFarmer
	var out: Vector3 = -spot.global_basis.z
	var from: Vector3 = spot.exit_position() + out * float(_args.get("from", "3.0"))
	_farmer.activate(from)
	await _wait(3)
	_farmer._begin_visit(spot, _args.has("seen"))
	var around: Vector3 = spot.global_position + Vector3.UP * 1.5
	_side.global_position = around + out * 2.2 + out.cross(Vector3.UP) * float(_args.get("aside", "2.2")) + Vector3.UP * 0.5
	_side.look_at(around + out * 0.7)
	var last: int = -1
	for tick: int in 1200:
		await get_tree().physics_frame
		var step: int = int(_farmer.visit_show.step)
		_hold(not _breathes and step == int(HideVisit.Step.LISTEN))
		if _farmer.carry.is_on():
			await _wait(8)
			await _shoot("caught")
			break
		if step != last:
			if is_instance_valid(_farmer.visit_show.spot):
				var eyes: Vector3 = _farmer.visit_show.spot.view_position(0)
				print("  face %.2v wanted %.2v eyes %.2v crawl %.2f" % [_farmer.to_global(_farmer.rig().face()), _farmer.visit_show.face_place(), eyes, _farmer.rig().crawl()])
			print("%.2f step %s at %.2v stoop %.2f doubt %.2f stamina %.0f" % [tick / 60.0, HideVisit.Step.keys()[step], _farmer.global_position, _farmer.rig().stoop(), _farmer.visit_show.doubt, (_player.get_node(^"%Stamina") as Stamina).value])
			last = step
			if step == 0:
				break
		if step > 0 and _is_time(step):
			await _shoot(HideVisit.Step.keys()[step])
	await _wait(400 if _args.has("film") else 50)
	await _shoot("after")
	if not _args.has("film"):
		_save()
	get_tree().quit()


## In the middle of every step, and again near its end when it is a long one.
func _is_time(step: int) -> bool:
	var at: int = roundi(_farmer.visit_show.clock * 60.0)
	return at in ([20, 45] if step == int(HideVisit.Step.STOP) else ([12] if step == int(HideVisit.Step.OPEN) else [50, 100]))


func _hold(on: bool) -> void:
	if on != Input.is_action_pressed(&"hold_breath"):
		if on:
			Input.action_press(&"hold_breath")
		else:
			Input.action_release(&"hold_breath")


func _shoot(called: String) -> void:
	if _args.has("film"):
		# With --write-movie: his own eyes and ears all the way, nothing in between.
		return
	for camera: Camera3D in [_player.camera(), _side]:
		camera.make_current()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		if _args.has("big") and camera != _side:
			shot.save_jpg("%s_%02d_%s.jpg" % [_out, _shots.size() / 2, called], 0.9)
		shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
		_shots.append(shot)
	_player.camera().make_current()
	print("SHOT %d %s" % [_shots.size() / 2 - 1, called])


## Eight moments a sheet: his own view above, the side below.
func _save() -> void:
	for first: int in range(0, _shots.size(), 8):
		var some: Array[Image] = _shots.slice(first, first + 8)
		var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGB8)
		for index: int in some.size():
			@warning_ignore("integer_division")
			sheet.blit_rect(some[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index / 2, index % 2) * CELL)
		@warning_ignore("integer_division")
		sheet.save_jpg("%s_sheet%d.jpg" % [_out, first / 8], 0.88)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
