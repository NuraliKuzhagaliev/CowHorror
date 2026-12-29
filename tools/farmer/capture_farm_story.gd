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


## Tied, then empty as they find it: from the door of the barn, over the cloth, and the names.
func _case_sack() -> void:
	var sack: FarmSack = _level.get(&"sack") as FarmSack
	for friend: Array in [[2, 0], [3, 1], [4, 3]]:
		await _join(friend[0], friend[1])
	sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	var front: Vector3 = sack.global_basis.z
	await _stand(FarmSack.PLACE + front * 2.6 + Vector3(0.0, 0.1, 0.6), FarmSack.PLACE + Vector3.UP * 0.2)
	await _light()
	await _shoot("tied")
	sack._apply_empty()
	await _stand(Vector3(16.4, 0.1, -61.8), FarmSack.PLACE)
	await _shoot("from_the_door")
	await _stand(FarmSack.PLACE + front * 2.2 + Vector3(0.0, 0.1, 0.4), sack.names_at() + Vector3.DOWN * 0.2)
	await _shoot("over_the_cloth")
	await _stand(FarmSack.PLACE + front * 0.55 + Vector3.UP * 0.1, sack.names_at())
	var focus: Interactable = (_player.get_node(^"%Interactor") as Interactor).focus
	print("SACK focus ", focus.prompt_key if focus != null else "NOTHING", " names ", sack.names)
	await _shoot("names")
	_key(&"interact", true)
	await _wait(4)
	_key(&"interact", false)
	await _wait(70)
	await _shoot("reads")


## As whoever wakes sees him: out of two of the cages, by the lamps alone, then by their own light; near; and past him.
func _case_arman() -> void:
	var arman: ArmanRemains = _level.get(&"arman") as ArmanRemains
	var chest: Vector3 = arman.body.bone_position(&"chest")
	print("ARMAN wrist ", arman.body.bone_position(&"hand.r"), " chest ", chest, " foot ", arman.body.bone_position(&"foot.r"), " head ", arman.body.bone_position(&"head"))
	await _stand(Vector3(81.7, -2.85, -96.6), chest)
	await _wait(20)
	await _shoot("cage_2")
	await _stand(Vector3(85.5, -2.85, -96.6), chest)
	await _wait(10)
	await _shoot("cage_4")
	print("ARMAN seen ", arman.was_seen)
	await _light()
	await _stand(Vector3(83.6, -2.85, -96.6), chest)
	await _shoot("cage_3_phone")
	await _stand(arman.global_position + Vector3(0.5, 0.1, -2.0), chest)
	await _shoot("near")
	await _stand(arman.global_position + Vector3(-1.3, 0.1, -0.9), chest + Vector3.UP * 0.2)
	await _shoot("side")
	_watch(arman.global_position + Vector3(-0.3, 1.5, -2.6), arman.global_position + Vector3.UP * 1.1, 55.0)
	await _shoot("whole")
	_watch(arman.global_position + Vector3(2.0, 1.5, 1.4), arman.global_position + Vector3.UP * 1.1, 55.0)
	await _shoot("behind")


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


# ---- the end of the chapter --------------------------------------------------------------------------------------

func _aboard(seat: int, more: Array = []) -> PickupTruck:
	var truck: PickupTruck = (_level.get(&"pickup") as FarmPickup).vehicle
	var farm: Node3D = _level.get(&"farm") as Node3D
	var from: Vector3 = SteppeKit.marker(farm, "marker_farmer_caught")
	var at: Vector3 = SteppeKit.marker(farm, "marker_exit_stall")
	truck.global_position = at + Vector3.UP * 0.4
	# As it comes round the bend of the track.
	truck.rotation.y = atan2(from.x - at.x, from.z - at.z) + 0.2
	truck.reset_physics_interpolation()
	truck.occupants[seat] = 1
	_player.vehicle = truck
	_player.seat = seat
	for index: int in more.size():
		var friend: Player = await _join(index + 2, [0, 1, 3][index])
		truck.occupants[more[index]] = index + 2
		friend.vehicle = truck
		friend.seat = more[index]
	(_level.get(&"gate") as YardGate)._apply_hits(YardGate.HITS, false)
	await _wait(40)
	return truck


## From this seat: he counts, she has him, she holds him up, she takes the light.
func _film_the_end(seat: int, more: Array, times: Array, from_near: bool = false) -> void:
	await _aboard(seat, more)
	var finale: FarmFinale = _level.get(&"finale")
	finale.storm.begin(0.5)
	_player.camera().make_current()
	await _wait(30)
	finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS - 5.0)
	var show: FarmFinaleShow = finale.show
	show.set_process(false)
	for time: float in times:
		var until: int = 0
		while show.clock < time and until < 3000:
			until += 1
			finale._clock = show.clock + FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS
			finale._look_back()
			show._process(1.0 / 60.0)
			await get_tree().physics_frame
		if from_near:
			_watch(show.to_global(Vector3(1.6, 1.7, -5.2)), show.to_global(Vector3(0.0, 2.1, 1.0)), 62.0)
		await _shoot(("m%.1f" % -time if time < 0.0 else "%.1f" % time))
	print("END seen %s hand %s place %s truck %s" % [show.seen, show.hand != null and show.hand.palm.is_finite(), show.her_place(), show.truck.global_position])


func _case_end_driver() -> void:
	await _film_the_end(0, [1, 4, 5], [-3.0, -0.6, 0.1, 0.45, 1.6, 3.4, 4.9, 6.1, 6.9, 7.5, 8.0, 8.4, 8.9, 9.1])


func _case_end_bed() -> void:
	await _film_the_end(4, [0, 1, 5], [-3.0, -0.5, 0.45, 2.0, 3.6, 4.9, 6.1, 7.6, 9.0])


func _case_end_near() -> void:
	await _film_the_end(4, [0, 1, 5], [-3.0, -2.5, -0.4, 0.1, 0.45, 0.9, 1.6, 2.4, 3.4, 4.8, 5.3, 6.1, 7.3, 7.8, 8.3, 9.2], true)


## Behind the truck as it drives.
func _case_end_drive() -> void:
	var truck: PickupTruck = await _aboard(4, [0, 1, 5])
	var finale: FarmFinale = _level.get(&"finale")
	finale.storm.begin(0.5)
	await _wait(30)
	finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.STRIKE + FarmFinaleShow.ENGINE_AFTER - 0.3)
	await _seconds(0.5)
	finale._apply_stage(FarmFinale.Stage.GO, 0.0)
	var farm: Node3D = _level.get(&"farm") as Node3D
	var points: Array[Vector3] = [truck.global_position]
	for mark: String in ["path_exit_after", "path_exit_02", "path_exit_03", "marker_exit_end"]:
		points.append(SteppeKit.marker(farm, mark) + Vector3.UP * 0.4)
	truck.set_physics_process(false)
	_player.camera().make_current()
	var gone: float = 0.0
	# The second and the fourth: while the lightning shows her.
	var times: Array[float] = [1.0, FarmFinaleShow.SHOWN_AT[0] + 0.1, 5.0, FarmFinaleShow.SHOWN_AT[1] + 0.1, 9.0, INF]
	for tick: int in 60 * 10:
		gone += minf(tick / 60.0 * 3.0, 9.0) / 60.0
		var left: float = gone
		for index: int in points.size() - 1:
			var leg: float = points[index].distance_to(points[index + 1])
			if left <= leg:
				var way: Vector3 = points[index + 1] - points[index]
				truck.global_position = points[index].lerp(points[index + 1], left / leg)
				truck.rotation.y = lerp_angle(truck.rotation.y, atan2(-way.x, -way.z), 0.04)
				break
			left -= leg
		finale._eyes.hold_own(finale.show.her_place() + Vector3.UP * 1.8, 0.5)
		await get_tree().physics_frame
		if tick / 60.0 >= times[0]:
			times.remove_at(0)
			await _shoot("%.1f" % (tick / 60.0))
			print("END drive %.1f her %.1f m behind, pace %.1f" % [tick / 60.0, finale.show.her_place().distance_to(truck.global_position), finale.show.get(&"_pace")])


func _case_dark() -> void:
	var dark: DarkLantern = DarkLantern.begin(_level, 101)
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(4000.0, 4000.0)
	var under: CanvasLayer = CanvasLayer.new()
	under.layer = 100
	under.add_child(black)
	_level.add_child(under)
	for time: float in [4.4, 4.9, 5.6, 6.6]:
		while is_instance_valid(dark) and dark.clock < time:
			await get_tree().process_frame
		await _shoot("%.1f" % time)



## The yard, the fence and the house with nothing, two and four parts in the truck, from the same places.
func _case_lamps() -> void:
	var dusk: FarmDusk = _level.get(&"dusk") as FarmDusk
	dusk.set_process(false)
	for parts: int in [0, 1, 2, 3, 4]:
		dusk._show(parts)
		_watch(Vector3(58.0, 5.5, -22.0), Vector3(82.0, 1.5, -30.0), 80.0)
		await _wait(6)
		await _shoot("yard_%d" % parts)
		if parts in [0, 4]:
			_watch(Vector3(76.0, 1.7, -22.0), Vector3(76.0, 3.0, 0.0), 75.0)
			await _wait(6)
			await _shoot("fence_%d" % parts)
			_watch(Vector3(84.0, 1.7, -66.0), Vector3(70.0, 2.6, -50.0), 75.0)
			await _wait(6)
			await _shoot("house_%d" % parts)


## The first one awake in the basement: the face at the bars, the ring, his back, the door.
func _case_belt() -> void:
	var under: FarmUnderground = _level.get(&"under") as FarmUnderground
	var cages: FarmCages = _level.get(&"cages") as FarmCages
	var story: FarmsteadStory = _level.get(&"story") as FarmsteadStory
	for step: int in FarmsteadRules.Step.values():
		(_level.get(&"pickup") as FarmPickup)._apply_step(step)
	cages.in_basement = true
	cages.move_below(_player)
	story._begin_search(Vector3(84.0, -2.9, -90.0))
	story._enter(FarmsteadStory.Phase.BASEMENT)
	cages.dreams._leave_dream()
	await _wait(150)
	cages.dreams.wake(1)
	cages.dreams._leave_dream()
	_player.camera().make_current()
	for index: int in 14:
		await _seconds(0.8)
		var farmer: FarmsteadFarmer = _level.hunters.farmer as FarmsteadFarmer
		(_level.get(&"finale") as FarmFinale)._eyes.hold_own(farmer.global_position + Vector3.UP * 1.3, 0.7)
		await _shoot(KeyShown.Step.keys()[under.shown.step].to_lower())
		print("BELT %s at %s in hand %.1f heard %s" % [KeyShown.Step.keys()[under.shown.step], farmer.global_position.snappedf(0.1), under.belt.in_hand, story.narrator.heard])
