extends Node
## Development tool, not shipped: what the farm tells (FarmSack, ArmanRemains, EarTag, HerdBoard, FarmDusk, BeltKey) as
## pictures, in the real level, on the game's own small screen, mostly by the player's own eyes and flashlight.
##   Godot_console.exe --path . --fixed-fps 30 --resolution 960x540 res://tools/farmer/capture_farm_story.tscn -- OUT_FOLDER case [case ...]
## Writes OUT_FOLDER/<case>_NN.png. A case is a function `_case_<name>` here.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const SMALL: Vector2i = Vector2i(640, 360)

var _out: String = ""
var _world: SubViewport
var _level: Node3D
var _player: Player
var _watcher: Camera3D
var _friends: Array[Player] = []
var _case: String = ""
var _shots: int = 0


func _ready() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_out = words[0]
	DirAccess.make_dir_recursive_absolute(_out)
	CutscenePlayer.enabled = false
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.stretch = false
	add_child(screen)
	_world = SubViewport.new()
	_world.size = SMALL
	_world.audio_listener_enable_3d = true
	screen.add_child(_world)
	for called: String in words.slice(1):
		await _begin(called)
		await call("_case_" + called)
		await _end()
	get_tree().quit()


func _begin(called: String) -> void:
	_case = called
	_shots = 0
	for service: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new()]:
		_world.add_child(service)
	_level = LEVEL.instantiate() as Node3D
	_world.add_child(_level)
	_player = await _join(1, 2)
	(_level.get(&"story") as Node).set_physics_process(false)
	_watcher = Camera3D.new()
	_watcher.fov = 60.0
	_world.add_child(_watcher)
	await _wait(20)


func _end() -> void:
	for child: Node in _world.get_children():
		child.queue_free()
	_friends.clear()
	await _wait(4)


func _join(peer: int, character: int) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.character = character
	if peer != 1:
		made.set_multiplayer_authority(peer)
		_friends.append(made)
	_world.add_child(made)
	made.global_position = Vector3(60.0, 0.3, -20.0 - peer)
	await _wait(3)
	return made


## The own flashlight in the hand, shining.
func _light() -> void:
	var torch: WorldItem = ITEM.instantiate() as WorldItem
	torch.data = load("res://game/items/data/flashlight.tres") as ItemData
	torch.name = "CaseTorch"
	_world.add_child(torch)
	torch.global_position = _player.global_position + Vector3.UP
	await _wait(4)
	_player.inventory.pick_up(torch)
	await _wait(4)
	var beam: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	if not beam.is_on:
		beam.toggle()
	await _wait(30)


func _stand(at: Vector3, look: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_turn_to(look)
	_player.reset_physics_interpolation()
	_player.camera().make_current()
	await _wait(12)
	_turn_to(look)
	await _wait(3)


func _turn_to(look: Vector3) -> void:
	var to: Vector3 = look - (_player.global_position + Vector3.UP * 1.62)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _watch(from: Vector3, at: Vector3, fov: float = 60.0) -> void:
	_watcher.fov = fov
	_watcher.global_position = from
	_watcher.look_at(at)
	_watcher.make_current()


func _shoot(what: String = "") -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot: Image = _world.get_texture().get_image()
	shot.resize(SMALL.x * 2, SMALL.y * 2, Image.INTERPOLATE_NEAREST)
	shot.save_png("%s/%s_%02d%s.png" % [_out, _case, _shots, "_" + what if what != "" else ""])
	_shots += 1


func _key(action: StringName, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _seconds(long: float) -> void:
	await _wait(roundi(long * 60.0))


## Nobody plays the friends: their bodies are told here that they stand.
func _physics_process(delta: float) -> void:
	for friend: Player in _friends:
		if is_instance_valid(friend) and friend.animator != null:
			friend.animator.update(Vector3.ZERO, false, friend.rotation.y, 0.0, delta)


# ---- the cases ---------------------------------------------------------------------------------------------------

## He crosses the yard with it, comes into the barn, lays it down.
func _case_walk() -> void:
	var walk: SackWalk = _level.get(&"walk") as SackWalk
	await _light()
	await _stand(Vector3(86.4, 0.1, -66.8), Vector3(79.5, 1.8, -58.0))
	walk.play()
	for metres: float in [18.0, 27.0]:
		walk.set(&"_walked", metres)
		await _wait(40)
		_turn_to(walk.global_position + Vector3.UP * 2.0)
		await _wait(4)
		await _shoot("yard")
	walk.set(&"_walked", SackWalk.length() - 2.0)
	_watch(Vector3(19.0, 1.7, -64.4), Vector3(14.2, 1.2, -65.8), 65.0)
	for pause: int in [30, 40, 25, 25, 25, 30, 25]:
		await _wait(pause)
		await _shoot("lays")
	print("WALK playing %s laying %.2f" % [walk.is_playing, float(walk.get(&"_laying"))])


func _case_sack() -> void:
	var sack: FarmSack = _level.get(&"sack") as FarmSack
	for friend: Array in [[2, 0], [3, 1], [4, 3]]:
		await _join(friend[0], friend[1])
	sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	var front: Vector3 = sack.global_basis.z
	await _stand(FarmSack.PLACE + front * 2.6 + Vector3(0.0, 0.1, 0.6), FarmSack.PLACE + Vector3.UP * 0.2)
	await _shoot("lamp_only")
	await _light()
	await _shoot("closed")
	await _stand(FarmSack.PLACE + front * 0.95 + Vector3.UP * 0.1, FarmSack.PLACE + Vector3.UP * 0.2)
	var focus: Interactable = (_player.get_node(^"%Interactor") as Interactor).focus
	print("SACK focus ", focus.prompt_key if focus != null else "NOTHING")
	_key(&"interact", true)
	for pause: int in [22, 20, 20, 22, 40, 60, 60]:
		await _wait(pause)
		if sack.is_open:
			_key(&"interact", false)
		await _shoot("opens")
	print("SACK open %s names %s side %s" % [sack.is_open, sack.names, sack.get(&"_side")])
	await _stand(FarmSack.PLACE + front * 1.2 + Vector3.UP * 0.1, sack.names_at())
	await _shoot("open")
	_watch(FarmSack.PLACE + front * 1.1 + Vector3.UP * 1.0, sack.names_at(), 40.0)
	await _shoot("near")


func _case_arman() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var chest: Vector3 = arman.body.bone_position(&"chest")
	await _light()
	await _stand(Vector3(37.8, 0.1, -10.5), chest)
	print("ARMAN seen from far ", arman.was_seen)
	await _shoot("aisle")
	await _stand(Vector3(37.6, 0.1, -7.6), chest)
	await _wait(20)
	print("ARMAN seen ", arman.was_seen)
	await _shoot("near")
	await _stand(Vector3(37.2, 0.1, -6.75), arman.body.bone_position(&"head"))
	await _shoot("over_the_trough")
	_watch(chest + Vector3(-1.2, 1.5, 0.9), chest + Vector3(-0.2, 0.0, 0.0), 60.0)
	await _shoot("above")


## The wrist on waking, yellow and red; the tag beside the flashlight; a friend's red one; the board from the cage and near.
func _case_tag() -> void:
	var cages: FarmCages = _level.get(&"cages") as FarmCages
	cages.dreams.set_physics_process(false)
	var bed: Vector3 = cages.bed(0)
	for colour: EarTag.Colour in [EarTag.Colour.YELLOW, EarTag.Colour.RED]:
		_player.global_position = bed
		_player.rotation.y = PI
		_player.reset_physics_interpolation()
		cages.catches[1] = int(colour)
		_player.set_asleep(true)
		cages.shut_in(1, 0)
		cages.dreams._leave_dream()
		await _wait(30)
		cages.dreams._apply_reset()
		_player.camera().make_current()
		for pause: float in [1.2, 0.5, 0.5, 0.8, 1.0, 1.0]:
			await _seconds(pause)
			await _shoot(EarTag.Colour.keys()[colour].to_lower())
	print("TAG ", cages.tags)
	await _stand(bed + Vector3(-0.6, 0.0, 0.7), HerdBoard.AT)
	await _shoot("board_from_the_cage")
	cages.reset()
	await _light()
	await _stand(Vector3(16.0, 0.1, -66.4), Vector3(16.2, 0.4, -69.0))
	await _shoot("beside_the_light")
	var friend: Player = await _join(2, 3)
	friend.global_position = Vector3(16.6, 0.1, -68.2)
	friend.rotation.y = 0.7
	cages._apply_tag(2, EarTag.Colour.RED, 2, false)
	await _wait(20)
	await _shoot("friend")
	_watch(Vector3(16.1, 1.2, -66.7), Vector3(16.5, 0.85, -68.2), 45.0)
	await _shoot("friend_near")


func _case_board() -> void:
	var cages: FarmCages = _level.get(&"cages") as FarmCages
	for friend: Array in [[2, 0], [3, 1], [4, 3]]:
		await _join(friend[0], friend[1])
	cages._apply_tag(1, EarTag.Colour.RED, 2, false)
	cages._apply_tag(3, EarTag.Colour.YELLOW, 1, false)
	await _light()
	await _stand(HerdBoard.AT * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.1, -3.4), HerdBoard.AT)
	await _seconds(0.6)
	await _shoot("room")
	await _stand(HerdBoard.AT * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.1, -1.6), HerdBoard.AT)
	var focus: Interactable = (_player.get_node(^"%Interactor") as Interactor).focus
	print("BOARD focus ", focus.prompt_key if focus != null else "NOTHING")
	await _shoot("near")
	_watch(HerdBoard.AT + Vector3(-0.6, 0.0, -1.2), HerdBoard.AT + Vector3(-0.6, 0.0, 0.0), 50.0)
	await _shoot("right")
	_watch(HerdBoard.AT + Vector3(0.6, 0.0, -1.2), HerdBoard.AT + Vector3(0.6, 0.0, 0.0), 50.0)
	await _shoot("left")
