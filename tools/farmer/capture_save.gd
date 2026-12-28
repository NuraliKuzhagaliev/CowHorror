extends Node3D
## A bottle bursts at the farmer's feet and he lets a friend go, as whoever threw it sees it. Not shipped.
## godot --path . --fixed-fps 60 --resolution 960x540 res://tools/farmer/capture_save.tscn -- OUT_PREFIX [leg=1]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(480, 270)
const YARD: Vector3 = Vector3(60.0, 0.1, -70.0)
const EVERY: int = 12

var _shots: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(DialogueDirector.new())
	CutscenePlayer.enabled = false
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	(level.get(&"story") as Node).set_physics_process(false)
	var thrower: Player = _player("1", 1, 1, YARD + Vector3(-7.0, 0.1, 1.5))
	var friend: Player = _player("7", 7, 2, YARD + Vector3(1.7, 0.1, 0.0))
	await _wait(20)
	var farmer: FarmsteadFarmer = (level.get(&"hunters") as FarmHunters).farmer
	var carry: FarmCarry = level.get(&"carry") as FarmCarry
	carry.by_leg_chance = 1.0 if args.has("leg=1") else 0.0
	(level.get(&"hunters") as FarmHunters).wake_farmer(YARD)
	await _wait(3)
	farmer._catch(friend)
	while carry.phase != FarmCarry.Phase.RUN:
		_watch(thrower, farmer)
		await get_tree().physics_frame
	await _wait(8)
	var bottle: WorldItem = (level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["BottleWoodpile"]
	bottle.throw(farmer.global_position + Vector3(-1.4, 1.6, 0.9), Vector3(1.0, -9.0, -1.0))
	for tick: int in EVERY * 12:
		_watch(thrower, farmer)
		await get_tree().physics_frame
		if tick % EVERY == 0:
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.save_jpg("%s_%02d.jpg" % [args[0], _shots.size()], 0.92)
			shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
			_shots.append(shot)
			print("%d phase %s up %.2f state %s wary %d gap %.1f friend at %.2v" % [_shots.size() - 1, FarmCarry.Phase.find_key(carry.phase), carry.seat.up, Zorka.State.find_key(farmer.state), farmer.wary_level, farmer.global_position.distance_to(thrower.global_position), friend.global_position])
	var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * 3, false, Image.FORMAT_RGB8)
	for index: int in _shots.size():
		@warning_ignore("integer_division")
		sheet.blit_rect(_shots[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index % 4, index / 4) * CELL)
	sheet.save_jpg("%s_sheet.jpg" % args[0], 0.9)
	get_tree().quit()


func _player(called: String, peer: int, character: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = called
	player.character = character
	player.set_multiplayer_authority(peer)
	add_child(player)
	player.global_position = at
	return player


func _watch(player: Player, farmer: FarmsteadFarmer) -> void:
	var to: Vector3 = farmer.global_position + Vector3.UP * 1.5 - player.camera().global_position
	player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), 0.3)
	player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
