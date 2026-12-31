extends Node
## Not shipped. The scares of the farm as a player sees them, in the real game (Main) with its final screen effect.
## godot --path . --resolution 1280x720 res://tools/capture_scares_farm.tscn -- OUT_FOLDER MODE [args]
##   look NAME x y z tx ty tz ...      pictures from feet at x y z towards a point, the torch lit
##   fridge | turn | wardrobe | ...    one scare: a sheet of twelve frames round the hit, and the longest frame of it
##   ... soft    in the soft mode;   fridge x phone | fridge x camera    with that before the eyes
##   counts [refused]    he counts in his den: from the key, from the hole, and how he comes

const MAIN: PackedScene = preload("res://core/main.tscn")
const CELL: Vector2i = Vector2i(640, 360)

var _out: String
var _main: Node
var _level: Node3D
var _player: Player
var _args: PackedStringArray
var _slowest: float = 0.0
var _is_timing: bool = false


func _ready() -> void:
	_args = OS.get_cmdline_user_args()
	_out = _args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.picture = Settings.Picture.PIXELS
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	Settings.apply()
	for menu: Node in _main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	CutscenePlayer.enabled = false
	_main.call(&"_start_chapter", 2)
	await _until(_find_level)
	await get_tree().create_timer(6.0).timeout
	_player = Graybox.players(get_tree())[0]
	(_level.get(&"story") as Node).set_physics_process(false)
	(_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["TorchBarnTable"].take(_player)
	await _frames(30)
	Settings.scares = Settings.Scares.SOFT if _args.has("soft") else Settings.Scares.FULL
	var mode: String = _args[1]
	if mode == "look":
		await _look()
	else:
		await call(StringName("_" + mode))
	get_tree().quit()


func _process(delta: float) -> void:
	if _is_timing:
		if delta > 0.03:
			print("NOTE frame of %.0f ms, card at %.2f" % [delta * 1000.0, _scares().director._run.clock if _scares().director._run != null else -1.0])
			var finale: FarmFinale = _level.get(&"finale") as FarmFinale
			if finale != null and finale.show != null:
				print("NOTE clock of the finale %.2f" % finale.show.clock)
		_slowest = maxf(_slowest, delta)


func _find_level() -> bool:
	for node: Node in _main.find_children("*", "FarmsteadStory", true, false):
		_level = node.get_parent() as Node3D
	return _level != null and not Graybox.players(get_tree()).is_empty()


func _until(done: Callable, seconds: float = 40.0) -> void:
	var left: float = seconds
	while left > 0.0:
		if done.call():
			return
		await get_tree().process_frame
		left -= get_process_delta_time()
	push_error("waited in vain")


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _stand(feet: Vector3, at: Vector3) -> void:
	_player.global_position = feet
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_turn_to(at)


func _turn_to(at: Vector3) -> void:
	var to: Vector3 = at - _player.global_position - Vector3.UP * 1.62
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _torch(on: bool) -> void:
	if _player.flashlight.is_on != on:
		_player.flashlight.toggle()


func _point(from: int) -> Vector3:
	return Vector3(float(_args[from]), float(_args[from + 1]), float(_args[from + 2]))


func _look() -> void:
	_torch(true)
	(_level.get(&"under") as FarmUnderground)._apply_stage(UndergroundRules.Stage.OPEN, true)
	for index: int in range(2, _args.size(), 7):
		_stand(_point(index + 1), _point(index + 4))
		await _frames(45)
		await _save(_args[index])


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _save(called: String) -> void:
	(await _picture()).save_png("%s/%s.png" % [_out, called])


## Twelve pictures at these seconds from now, on one sheet, and each of `whole` in full size.
func _strip(called: String, times: Array[float], whole: Array[int] = []) -> void:
	if _args.has("time"):
		# The clean number: nothing is read back from the graphics card.
		_slowest = 0.0
		_is_timing = true
		await _wait(times[-1] + 1.0)
		_is_timing = false
		print("SLOWEST %s %.1f ms" % [called, _slowest * 1000.0])
		return
	var sheet: Image = Image.create_empty(CELL.x * 3, CELL.y * ceili(times.size() / 3.0), false, Image.FORMAT_RGB8)
	var clock: float = 0.0
	for index: int in times.size():
		while clock < times[index]:
			await get_tree().process_frame
			clock += get_process_delta_time()
		var picture: Image = await _picture()
		if whole.has(index):
			picture.save_png("%s/%s_%02d.png" % [_out, called, index])
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, CELL), Vector2i(index % 3 * CELL.x, index / 3 * CELL.y))
	sheet.save_jpg("%s/%s.jpg" % [_out, called], 0.9)


# ---- the scares ----------------------------------------------------------------------------------------------------------

func _scares() -> FarmsteadScares:
	return _level.get(&"scares") as FarmsteadScares


## Everything that would refuse a scare is out of the way.
func _allow() -> void:
	_scares().on_farm = 1000.0
	_scares().signs.noticed = {0: true, 1: true}
	var story: FarmsteadStory = _level.get(&"story") as FarmsteadStory
	story.phase = FarmsteadStory.Phase.LOOK
	ScareDirector.rhythm.story_beat()
	await _wait(0.2)
	ScareDirector.rhythm.advance(1200.0)


func _fridge() -> void:
	_torch(true)
	await _allow()
	_stand(Vector3(64.15, 0.65, -46.75), Vector3(65.3, 1.45, -47.25))
	await _wait(2.0)
	var furniture: Openables = _level.get(&"furniture") as Openables
	var door: Openables.Part = furniture.parts_of("house_fridge")[0]
	print("MAY ", _scares().may_fridge(), " free ", _scares().director.is_free(), " wait ", _level.story.scares_wait(), " hunted ", _scares().director._is_hunted(), " signs ", _scares().signs.count(), " playing ", _scares().director.is_playing(), " been ", ScareDirector.evening)
	if _args.has("phone"):
		_player.pocket_light._apply_kind(PocketLight.Kind.PHONE, true, true)
		await _wait(1.0)
		await _save("phone_before")
	elif _args.has("camera"):
		_player.camera_strap.is_raised = true
		_player.camera_strap.lift = CamcorderPose.AT_EYE
	_is_timing = true
	furniture._on_used(_player, door)
	if _args.has("time"):
		await _wait(3.0)
		print("SLOWEST %.1f ms" % (_slowest * 1000.0))
		return
	await _strip("fridge", [0.2, 0.42, 0.52, 0.58, 0.68, 0.85, 1.05, 1.2, 1.4, 1.65, 1.95, 2.4] as Array[float], [3, 5, 7, 8] as Array[int])
	print("SLOWEST %.1f ms" % (_slowest * 1000.0))
	await _wait(2.0)
	_turn_to(Vector3(65.3, 1.7, -47.2))
	await _wait(0.3)
	await _save("fridge_print")


func _turn() -> void:
	_torch(true)
	await _allow()
	_stand(Vector3(64.15, 0.65, -46.75), Vector3(65.3, 1.45, -47.25))
	await _wait(1.0)
	var furniture: Openables = _level.get(&"furniture") as Openables
	var door: Openables.Part = furniture.parts_of("house_fridge")[0]
	if door.state != Openables.State.OPEN:
		furniture._on_used(_player, door)
	else:
		_scares()._open_for = 0.0
	await _wait(2.5)
	_turn_to(Vector3(61.0, 1.6, -44.0))
	await _strip("turn", [0.05, 0.12, 0.2, 0.26, 0.35, 0.5, 0.7, 0.85, 1.0, 1.3, 1.6, 2.0] as Array[float], [4, 6] as Array[int])


func _prints() -> void:
	_torch(true)
	await _allow()
	_scares().signs._apply_trail(0.0)
	var way: MultiMeshInstance3D = _scares().signs._trail
	print("NOTE ", way.visible, " ", way.multimesh.instance_count, " ", way.get_aabb(), " ", way.multimesh.get_instance_transform(5))
	_stand(Vector3(63.6, 0.65, -40.0), Vector3(62.6, 0.6, -42.0))
	await _wait(1.0)
	await _save("near")
	_stand(Vector3(60.0, 0.65, -40.6), Vector3(56.0, 0.6, -39.2))
	await _wait(1.0)
	await _save("corridor")
	_stand(Vector3(56.8, 0.65, -39.4), Vector3(53.9, 0.6, -35.2))
	await _wait(1.0)
	await _save("hall")
	_stand(Vector3(57.3, 0.65, -32.6), HouseSigns.STRAW_AT)
	await _wait(1.0)
	await _save("straw")


func _signs() -> void:
	_torch(true)
	await _allow()
	var signs: HouseSigns = _scares().signs
	_stand(Vector3(63.6, 0.65, -44.0 - 1.6), HouseSigns.BOWLS[0])
	await _wait(1.0)
	await _save("bowl_0")
	signs._apply_trail(0.0)
	_stand(Vector3(61.6, 0.65, -37.6), Vector3(62.9, 0.6, -42.0))
	await _wait(1.0)
	await _save("trail_door")
	_stand(Vector3(60.0, 0.65, -40.0), Vector3(54.0, 0.4, -36.3))
	await _wait(1.0)
	await _save("trail_hall")
	signs._wet_for = 60.0
	await _wait(0.5)
	await _save("trail_dry")
	_stand(Vector3(57.3, 0.65, -32.6), HouseSigns.STRAW_AT)
	await _wait(1.0)
	await _save("straw")
	signs._put_bowl(2)
	_stand(Vector3(57.6, 0.65, -36.2), HouseSigns.BOWLS[2])
	await _wait(1.0)
	await _save("bowl_2")
	signs._put_bowl(1)
	_stand(Vector3(68.8, 3.65, -51.2), HouseSigns.BOWLS[1])
	await _wait(1.0)
	await _save("bowl_1")
	signs._put_bowl(3)
	_stand(Vector3(64.6, -1.75, -44.6), HouseSigns.BOWL_BELOW)
	await _wait(1.0)
	await _save("bowl_3")
	_stand(Vector3(68.4, 3.65, -50.6), HouseSigns.HOLE + Vector3.UP * 0.2)
	await _wait(1.0)
	signs._apply_heel()
	await _strip("heel", [0.05, 0.2, 0.35, 0.45, 0.52, 0.6, 0.68, 0.76, 0.85, 0.95, 1.1, 1.3] as Array[float], [0, 5])


func _closets() -> void:
	await _allow()
	var asel: Asel = _scares().asel
	for called: String in ["HideBedroomWardrobe", "HideGrandpaWardrobe", "HideNwWardrobe", "HideLandingWardrobe"]:
		var spot: HideSpot = _level.get_node(called) as HideSpot
		_stand(spot.exit_position(), spot.global_position + Vector3.UP * 1.5)
		await _wait(0.5)
		_torch(false)
		spot._apply_enter(1)
		await _wait(1.6)
		for side: float in [-1.0, 1.0]:
			var at: Vector3 = spot.global_transform * Vector3(side * 0.6, 0.05, -0.12)
			asel.appear(Asel.facing(at, spot.global_position), &"asel_hush", 1.0)
			_player.rotation.y = spot.global_rotation.y - side * 1.04
			_player.set_pitch(-0.6)
			await _wait(0.4)
			_scares().director.kit.light_face(asel.face_point(), _player.view_transform().origin, 0.5)
			await _wait(0.1)
			await _save("%s_%s" % [called, "right" if side > 0.0 else "left"])
			asel.vanish()
			_scares().director.kit.dark()
		spot._apply_leave(1)
		await _wait(1.0)


func _hide_in(called: String) -> HideSpot:
	var spot: HideSpot = _level.get_node(called) as HideSpot
	_stand(spot.exit_position(), spot.global_position + Vector3.UP * 1.5)
	await _wait(0.5)
	spot._apply_enter(1)
	await _wait(1.6)
	return spot


func _wardrobe() -> void:
	await _allow()
	var called: String = _args[2] if _args.size() > 2 else "HideBedroomWardrobe"
	var spot: HideSpot = await _hide_in(called)
	await _save("before_%s" % called)
	_turn_in(spot)
	await _wait(0.3)
	await _save("clothes_%s" % called)
	_player.rotation.y = spot.global_rotation.y
	await _wait(0.5)
	var scares: FarmsteadScares = _scares()
	scares._wardrobe.next_spot = spot
	(_level.get(&"hunters") as FarmHunters).farmer.global_position = spot.exit_position() + Vector3.UP * 40.0
	_is_timing = true
	scares.director.start(AselWardrobe.ID, 1)
	print("NOTE ", scares.director.playing())
	await _wait(3.2)
	_turn_in(spot)
	await _strip("wardrobe_%s" % called, [0.2, 1.4, 2.2, 2.5, 3.0, 3.5, 4.5, 6.0, 7.6, 8.4, 9.2, 10.2] as Array[float], [1, 3, 5, 9])
	print("SLOWEST %.1f ms" % (_slowest * 1000.0))


func _turn_in(spot: HideSpot) -> void:
	_player.rotation.y = spot.global_rotation.y - 1.04
	_player.set_pitch(-0.55)


## Where her face is in each clip, in her own space.
func _measure() -> void:
	var asel: Asel = _scares().asel
	for clip: StringName in [&"asel_idle", &"asel_look", &"asel_coats", &"asel_hush", &"asel_reach", &"asel_curled", &"asel_peek_up", &"asel_rear"]:
		for at: float in [0.0, 0.5, 1.0, 2.0]:
			asel.appear(Transform3D(Basis.IDENTITY, Vector3(0.0, 60.0, 0.0)), clip, minf(at, asel.clip_length(clip) - 0.01))
			await _frames(1)
			print("NOTE %s %.1f of %.2f: %.2v hand %.2v" % [clip, at, asel.clip_length(clip), asel.face_point() - asel.global_position, asel.bone("hand_r") - asel.global_position if asel._skeleton.find_bone("hand_r") >= 0 else Vector3.ZERO])
	var names: PackedStringArray = []
	for bone: int in asel._skeleton.get_bone_count():
		names.append(asel._skeleton.get_bone_name(bone))
	print("NOTE ", names)


func _niche() -> void:
	await _allow()
	var spot: Node3D = _scares()._niche.hollows[_args[2] if _args.size() > 2 else "hide_ug_niche_hangar"]
	(_level.get(&"under") as FarmUnderground)._apply_stage(UndergroundRules.Stage.OPEN, true)
	(_level.get(&"story") as FarmsteadStory).phase = FarmsteadStory.Phase.KEY
	await _wait(0.2)
	ScareDirector.rhythm.advance(1200.0)
	_torch(true)
	var way: Callable = func(x: float, y: float) -> Vector3: return spot.global_transform * Vector3(x, y, AselNiche.PASSAGE_AT)
	Input.action_press(&"crouch")
	_stand(way.call(1.9, 0.05), way.call(-3.0, 1.2))
	await _wait(1.2)
	print("NOTE eyes over the floor ", _player.view_transform().origin.y - _player.global_position.y)
	await _save("passage")
	_stand(way.call(0.3, 0.05), spot.global_transform * Vector3(0.0, 0.3, 0.0))
	await _wait(1.0)
	await _save("hollow")
	_stand(way.call(4.5, 0.05), way.call(-3.0, 1.2))
	await _wait(1.0)
	_stand(way.call(1.0, 0.05), way.call(-3.0, 1.0))
	_is_timing = true
	await _strip("niche", [0.05, 0.15, 0.3, 0.45, 0.7, 1.0, 1.5, 2.1, 2.6, 2.9, 3.2, 3.8] as Array[float], [2, 4, 7])
	print("NOTE ", _scares()._gone_by, ScareDirector.evening, _scares()._niche.bar.state)


func _coat() -> void:
	await _allow()
	(_level.get(&"story") as FarmsteadStory).phase = FarmsteadStory.Phase.KEY
	var scares: FarmsteadScares = _scares()
	scares.one_of_two = CoatComesOff.ID
	scares.set_physics_process(false)
	_torch(true)
	var at: Vector3 = CoatHook.FLOOR
	var farmer: FarmsteadFarmer = (_level.get(&"hunters") as FarmHunters).farmer
	_stand(at + Vector3(-4.0, 0.1, 1.9), at + Vector3(1.0, 1.4, 0.4))
	await _wait(1.0)
	await _save("far")
	_stand(at + Vector3(-1.0, 0.1, 2.0), at + Vector3(0.0, 1.3, 0.0))
	await _wait(0.6)
	await _save("coat")
	farmer.activate(at + Vector3(0.6, 0.05, 1.2))
	scares.hook._apply_step(CoatHook.Step.HANGS)
	await _wait(1.2)
	await _save("him")
	# By him, with the back to him; the head comes round at the sound.
	var looks: bool = _args.size() < 3 or _args[2] != "away"
	_stand(at + Vector3(1.7, 0.1, 1.5), at + Vector3(5.0, 1.5, 1.4))
	await _wait(0.5)
	_is_timing = true
	scares.director.start(CoatComesOff.ID, 1)
	if looks:
		get_tree().create_timer(0.3).timeout.connect(func() -> void: _stand(at + Vector3(2.0, 0.1, 1.5), at + Vector3(0.0, 1.75, 0.6)))
	await _strip("coat", [0.05, 0.2, 0.34, 0.45, 0.6, 0.75, 0.9, 1.05, 1.16, 1.25, 1.4, 1.7] as Array[float], [2, 5, 9])
	print("NOTE state ", farmer.state, " visible ", farmer.visible)


func _match() -> void:
	await _allow()
	var story: FarmsteadStory = _level.get(&"story") as FarmsteadStory
	var farmer: FarmsteadFarmer = (_level.get(&"hunters") as FarmHunters).farmer
	var under: FarmUnderground = _level.get(&"under") as FarmUnderground
	under._apply_stage(UndergroundRules.Stage.OPEN, true)
	story.phase = FarmsteadStory.Phase.KEY
	await _wait(0.3)
	ScareDirector.rhythm.advance(1200.0)
	_scares()._since_hit = 500.0
	farmer.set_gaunt(true)
	_stand(Vector3(90.0, 0.1, -20.0), Vector3(90.0, 1.0, -10.0))
	await _wait(0.3)
	farmer.activate(DenLurk.SEAT + Vector3(-0.3, 0.05, -0.2))
	under.belt._den = DenLurk.SEAT + Vector3(-2.0, 0.0, -1.5)
	under.belt.at = UndergroundRules.KeyAt.BELT
	_scares().lurk.go_there()
	under.belt.at = UndergroundRules.KeyAt.DEN
	await _wait(3.0)
	# The stills first, with nobody watching for a torch on him.
	_scares().set_physics_process(false)
	_torch(true)
	_stand(Vector3(30.4, -2.95, -60.2), Vector3(27.4, -2.0, -56.0))
	await _wait(1.0)
	print("NOTE step ", _scares().lurk.step, " at ", farmer.global_position, " sit ", farmer.pose.sit)
	await _save("dark_from_east")
	_stand(Vector3(25.2, -2.95, -55.8), Vector3(27.4, -2.2, -56.0))
	await _wait(0.5)
	await _save("dark_from_south")
	_stand(Vector3(27.2, -2.95, -57.0), Vector3(27.4, -2.2, -56.0))
	await _wait(1.0)
	await _save("at_the_key")
	if _args.has("counts"):
		_scares().set_physics_process(true)
		await _counts()
		return
	if _args.has("free"):
		# As when the fridge has had the chapter's one turn of the eyes.
		ScareKit._seized[ChapterDirector.current.chapter if ChapterDirector.current != null else 0] = "x"
	_scares().set_physics_process(true)
	# The picture that was just written is not the scare's.
	await _wait(0.5)
	_is_timing = true
	_scares()._strike(_player)
	print("NOTE ", _scares().director.playing())
	if _args.has("time"):
		if _args.has("runs"):
			await _wait(2.6)
			_stand(Vector3(25.1, -2.95, -51.5), Vector3(25.1, -2.0, -45.0))
			await _wait(0.4)
			print("NOTE before the chase %.1f ms" % (_slowest * 1000.0))
		await _wait(3.5 if not _args.has("runs") else 1.2)
		print("NOTE state ", farmer.state)
		print("SLOWEST %.1f ms" % (_slowest * 1000.0))
		return
	await _strip("match", [0.1, 0.25, 0.4, 0.7, 1.1, 1.4, 1.47, 1.55, 1.7, 2.0, 2.5, 3.2] as Array[float], [4, 6, 7, 8, 10, 11])
	await _wait(0.6)
	print("NOTE state ", farmer.state, " gap ", farmer.global_position.distance_to(_player.global_position))


func _counts() -> void:
	var lurk: DenLurk = _scares().lurk
	var farmer: FarmsteadFarmer = (_level.get(&"hunters") as FarmHunters).farmer
	if _args.has("refused"):
		_scares()._since_hit = 5.0
	_scares()._strike(_player)
	if _args.has("refused"):
		await _strip("refused", [0.05, 0.2, 0.5, 0.9, 1.3, 1.6, 1.8, 2.0, 2.3, 2.6, 2.8, 3.1] as Array[float], [2, 5, 10])
		return
	await _until(func() -> bool: return lurk.is_counting(), 8.0)
	await _strip("from_the_key", [0.3, 0.8, 0.95, 1.05, 1.2, 1.5, 1.9, 2.2, 2.35, 2.45, 2.6, 3.0] as Array[float], [3, 9])
	(_player.get_node(^"%Stance") as Stance)._wants_crouch = true
	_stand(Vector3(33.2, -2.95, -59.95), Vector3(28.0, -2.0, -57.0))
	await _strip("from_the_hole", [0.4, 0.8, 1.2, 1.6, 2.0, 2.4, 2.8, 3.2, 3.6, 4.0, 4.4, 4.8] as Array[float], [2, 8])
	_stand(Vector3(41.0, -2.95, -60.0), Vector3(30.0, -2.6, -60.0))
	await _until(func() -> bool: return not lurk.is_counting(), 20.0)
	print("NOTE he comes, state ", farmer.state)
	await _strip("he_comes", [0.2, 0.6, 1.0, 1.4, 1.8, 2.2, 2.6, 3.0, 3.3, 3.6, 3.9, 4.2] as Array[float], [2, 5, 8])


## The starter: [starter SEAT?]: 0 the driver, 1 beside him, 4 in the bed.
func _starter() -> void:
	await _allow()
	var story: FarmsteadStory = _level.get(&"story") as FarmsteadStory
	var farmer: FarmsteadFarmer = (_level.get(&"hunters") as FarmHunters).farmer
	var under: FarmUnderground = _level.get(&"under") as FarmUnderground
	var pickup: FarmPickup = _level.get(&"pickup") as FarmPickup
	under._apply_stage(UndergroundRules.Stage.OPEN, true)
	pickup._apply_all(false, FarmsteadRules.Step.values())
	story.phase = FarmsteadStory.Phase.START
	farmer.set_gaunt(true)
	farmer.activate(Vector3(60.0, 0.1, -20.0))
	_stand(Vector3(94.0, 0.2, -72.4), Vector3(94.0, 1.0, -70.0))
	await _wait(1.0)
	_scares()._since_hit = 500.0
	pickup.vehicle.seat(_player)
	await _wait(3.0)
	_torch(false)
	print("NOTE seat ", pickup.vehicle.driver(), " may ", _scares().may_starter(), " eyes ", pickup.vehicle.to_local(_player.view_transform().origin))
	_turn_to(Vector3(99.0, 1.3, -70.0))
	pickup.vehicle._begin_crank()
	await _wait(1.25)
	print("NOTE step ", _scares().glass.step, " coughs ", pickup.vehicle.coughs_left)
	await _strip("lantern", [0.3, 0.8, 1.2, 1.5, 1.8, 2.1, 2.4, 2.7, 3.0, 3.3, 3.6, 4.0] as Array[float], [4, 6])
	print("NOTE step ", _scares().glass.step, " at ", farmer.global_position)
	if _args.has("aside"):
		_turn_to(pickup.vehicle.to_global(Vector3(-1.4, 1.6, -0.6)))
	if _args.has("down"):
		_turn_to(pickup.vehicle.to_global(Vector3(-0.3, 1.3, -1.0)))
	if _args.has("soft"):
		Settings.scares = Settings.Scares.SOFT
	pickup.vehicle._begin_crank()
	await _wait(1.2)
	_is_timing = true
	if _args.has("time"):
		await _wait(8.0)
		print("SLOWEST %.1f ms, step %d" % [_slowest * 1000.0, _scares().glass.step])
		return
	await _strip("palm", [0.3, 0.6, 0.66, 0.8, 1.1, 1.4, 1.6, 1.9, 2.4, 3.0, 3.6, 5.0] as Array[float], [2, 4, 6, 8])
	print("NOTE step ", _scares().glass.step, " at ", farmer.global_position, " playing ", _scares().director.playing())


## The count at the gate: count SEAT [others in the truck].
func _count() -> void:
	var pickup: FarmPickup = _level.get(&"pickup") as FarmPickup
	var finale: FarmFinale = _level.get(&"finale") as FarmFinale
	var truck: PickupTruck = pickup.vehicle as PickupTruck
	(_level.get(&"story") as FarmsteadStory).phase = FarmsteadStory.Phase.ESCAPE
	pickup._apply_all(false, FarmsteadRules.Step.values())
	var seat: int = int(_args[2])
	if _args.has("bare"):
		BedGuest.of((_level.get(&"pickup") as FarmPickup).vehicle as PickupTruck).set_process(false)
	truck.seats_at_once = true
	truck.global_position = SteppeKit.marker(_level.get(&"farm") as Node3D, "marker_exit_stall") + Vector3.UP * 0.4
	# Along the track, away from where he comes from.
	var along: Vector3 = truck.global_position - SteppeKit.marker(_level.get(&"farm") as Node3D, "marker_farmer_caught")
	truck.rotation.y = atan2(-along.x, -along.z)
	print("NOTE heading ", rad_to_deg(truck.rotation.y))
	truck.reset_physics_interpolation()
	var seats: Array[int] = truck.occupants.duplicate()
	seats[seat] = 1
	truck._broadcast_seats(seats)
	for index: int in (int(_args[3]) if _args.size() > 3 else 0):
		truck.occupants[truck.occupants.find(0)] = 7 + index
	await _wait(1.0)
	_torch(false)
	await _bed_from_above(truck, "bed_before")
	finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.COUNTS_FROM - 0.6)
	get_tree().physics_frame.connect(func() -> void: finale.tick(1.0 / 60.0, true))
	var until: float = finale.show.counted_until()
	print("NOTE counted until ", until)
	var from: float = finale.show.clock
	var times: Array[float] = []
	for at: float in [FarmFinaleShow.COUNTS_FROM + 0.4, until - 0.1, until + 0.2, until + 0.4, until + 0.6, until + 0.8, until + 1.1, -0.2, 0.3, 0.9, 1.3, 1.8]:
		times.append(at - from)
	times.sort()
	await _strip("count", times, [4, 5, 6, 7])
	finale.show.clock = FarmFinaleShow.UPRIGHT_AGAIN
	finale.show.follow(0.0)
	finale._apply_stage(FarmFinale.Stage.GO, 0.0)
	truck.speed = 4.0
	await _wait(2.0)
	await _bed_from_above(truck, "bed_after")


## Into the bed, over the tail gate, by the light of a torch.
func _bed_from_above(truck: PickupTruck, called: String) -> void:
	var before: Camera3D = _player.get_viewport().get_camera_3d()
	var eye: Camera3D = Camera3D.new()
	var light: SpotLight3D = SpotLight3D.new()
	light.spot_range = 5.0
	light.spot_angle = 40.0
	eye.add_child(light)
	truck.body.sprung.add_child(eye)
	eye.look_at_from_position(truck.body.sprung.to_global(Vector3(0.45, 2.0, 2.95)), BedGuest.of(truck).global_position)
	eye.make_current()
	await _wait(0.2)
	await _save(called)
	before.make_current()
	eye.queue_free()
