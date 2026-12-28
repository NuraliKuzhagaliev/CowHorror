extends Node3D
## The farmer goes by, stops, lifts his lantern at the player and lets them be, as the player sees it. Not shipped.
## godot --path . --fixed-fps 60 --resolution 960x540 res://tools/farmer/capture_wary.tscn -- OUT_PREFIX [film=1] [moves=1]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
const CELL: Vector2i = Vector2i(480, 270)
## In the open yard, and his way across it.
const HERE: Vector3 = Vector3(62.0, 0.1, -79.0)
const HIS_WAY: Array[Vector3] = [Vector3(52.0, 0.1, -72.0), Vector3(74.0, 0.1, -70.5)]

var _shots: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var film: bool = args.has("film=1")
	add_child(NoiseSystem.new())
	add_child(DialogueDirector.new())
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	(level.get(&"story") as Node).set_physics_process(false)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = 1
	add_child(player)
	player.global_position = HERE
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var hud: Hud = HUD.instantiate() as Hud
	layer.add_child(hud)
	hud.bind(player)
	await _wait(20)
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	var farmer: FarmsteadFarmer = hunters.farmer
	hunters.wake_farmer(HIS_WAY[0])
	await _wait(2)
	farmer.rotation.y = -PI / 2.0
	farmer.throat._tune_in = 0.6
	var last: int = 0
	var gone: int = -1
	for tick: int in 60 * 18:
		farmer._goal = HIS_WAY[1]
		farmer._patrol_until = 0.0
		var to: Vector3 = farmer.global_position + Vector3.UP * 1.9 - player.camera().global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), 0.08)
		player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
		if args.has("moves=1") and farmer.wary_level >= FarmerWary.NEARLY:
			player.global_position += player.global_basis.x * 2.0 / 60.0
		await get_tree().physics_frame
		if farmer.wary_level != last:
			print("%.2f step %d at %.1v gap %.1f state %s" % [tick / 60.0, farmer.wary_level, farmer.global_position, farmer.global_position.distance_to(player.global_position), Zorka.State.keys()[farmer.state]])
			last = farmer.wary_level
			if last == 0:
				gone = tick
		if not film and (tick % 60 == 30) and _shots.size() < 16:
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			if last > 0:
				shot.save_jpg("%s_%02d.jpg" % [args[0], _shots.size()], 0.9)
			shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
			_shots.append(shot)
			print("SHOT %d at %.2f step %d" % [_shots.size() - 1, tick / 60.0, last])
		if gone > 0 and tick - gone > (60 * 9 if film else 60 * 3) or (level.get(&"carry") as FarmCarry).is_on():
			break
	if not film:
		var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGB8)
		for index: int in _shots.size():
			@warning_ignore("integer_division")
			sheet.blit_rect(_shots[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index % 4, index / 4) * CELL)
		sheet.save_jpg("%s_sheet.jpg" % args[0], 0.88)
	get_tree().quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
