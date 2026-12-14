extends GutTest
## Shared steps of the story bot (tests/test_story_bot.gd): it plays the whole story through the real Main
## scene, solo and offline, with each chapter's own mechanics. Nothing here calls complete_chapter(): a chapter
## ends because the level's own story code decides so. Helpers drive the level that Main loaded (the
## "Level" node under Screen/SubViewport), the way the per-chapter playthrough tests drive a bare level:
## the player is teleported next to things, items go through inventory.pick_up, interactions are the same
## calls the Interactable ends in, and the story clocks are advanced by hand in 0.25 s steps.
##
## This file is a base class, not a test file (no test_ prefix), and it has no class_name on purpose.

const MAIN: PackedScene = preload("res://core/main.tscn")
const STEP: float = 0.25
## Fixed so that the global RNG (and with it the run's seed) is the same on every run.
const RNG_SEED: int = 20260101

var _main: Node
var _director: ChapterDirector
var _service: CheckpointService
var _messages: Array[String] = []
var _reached: Array[String] = []


func after_each() -> void:
	_normal_clock()
	_restore_user_files()


# ---- the run ---------------------------------------------------------------------------------

## Main with a test profile and no cooldown between chapter completions.
func _boot_main() -> void:
	TranslationServer.set_locale("en")
	_keep_user_files()
	_messages.clear()
	_main = MAIN.instantiate()
	_main.set("play_scenes", false)
	add_child_autofree(_main)
	await get_tree().process_frame
	_director = ChapterDirector.current
	_director.cooldown_msec = 0
	_service = CheckpointService.current
	_reached.clear()
	_service.reached.connect(func(id: String) -> void: _reached.append(id))


## The main menu's Play: a new story from chapter 1 (the seed comes from the seeded global RNG).
func _play_new_story() -> void:
	seed(RNG_SEED)
	_main.call(&"_start_story")
	await wait_physics_frames(6)
	_hook_player_messages()


func _level() -> Node3D:
	return _main.get_node_or_null(^"Screen/SubViewport/Level") as Node3D


func _level_script_path() -> String:
	var level: Node = _level()
	return level.get_script().resource_path if level != null and level.get_script() != null else ""


func _player() -> Player:
	var found: Array[Node] = get_tree().get_nodes_in_group(&"players")
	return found[0] as Player if not found.is_empty() else null


func _hook_player_messages() -> void:
	var player: Player = _player()
	if player != null and not player.message_requested.is_connected(_on_message):
		player.message_requested.connect(_on_message)


func _on_message(key: String) -> void:
	_messages.append(key)


## Waits (in process frames) until Main has put the level of this script in place.
func _wait_for_level(name_part: String, seconds: float = 8.0) -> bool:
	var reached: bool = await wait_until(func() -> bool: return _level_script_path().contains(name_part), seconds)
	await wait_physics_frames(4)
	_hook_player_messages()
	return reached


## What every chapter must satisfy once its level is in: the chapter number, the level script, the
## objective, the player at the level's spawn and no engine errors so far.
func _assert_chapter_entered(chapter: int, level_part: String, spawn_tolerance: float = 3.0) -> void:
	var tag: String = "chapter %d" % chapter
	assert_eq(_director.chapter, chapter, "%s: ChapterDirector.chapter" % tag)
	assert_string_contains(_level_script_path(), level_part, "%s: the level script" % tag)
	var info: Dictionary = Chapters.info(chapter)
	assert_eq(Notebook.current.objective_key, String(info["objective"]), "%s: the first objective" % tag)
	var level: Node3D = _level()
	var wanted: Vector3 = level.get(&"spawn_point") as Vector3
	var player: Player = _player()
	assert_not_null(player, "%s: a player exists" % tag)
	if player != null:
		assert_lt(player.global_position.distance_to(wanted), spawn_tolerance, "%s: the player stands at the spawn_point" % tag)
	_assert_no_script_errors(tag)


func _assert_no_script_errors(tag: String) -> void:
	assert_eq(get_errors().size(), 0, "%s: no engine or script errors so far" % tag)


# ---- generic helpers -------------------------------------------------------------------------

func _take_item(node_name: String, parent: Node = null) -> WorldItem:
	var holder: Node = _level() if parent == null else parent
	var item: WorldItem = holder.get_node(node_name) as WorldItem
	_player().inventory.pick_up(item)
	await wait_physics_frames(2)
	return item


func _teleport(at: Vector3) -> void:
	var player: Player = _player()
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await get_tree().physics_frame


func _heard(level: Node) -> Array[String]:
	return (level.get("narrator") as StoryNarrator).heard


# ---- chapter 1: the steppe -------------------------------------------------------------------

func _play_chapter_1() -> void:
	var level: Node3D = _level()
	var story: Ch1Story = level.get("story") as Ch1Story
	var arman: ScriptedMover = level.get_node("Arman") as ScriptedMover
	var fire: CampFire = level.get_node("Fire") as CampFire
	var player: Player = _player()
	var run: Callable = func(seconds: float) -> void:
		var left: float = seconds
		while left > 0.0 and story.is_inside_tree() and story.phase != Ch1Story.Phase.DONE:
			arman.advance(STEP)
			story.tick(STEP)
			left -= STEP
	# The ride behind Arman, with the whole road spoken.
	var spent: float = 0.0
	while story.phase < Ch1Story.Phase.FIREWOOD and spent < 400.0:
		arman.advance(STEP)
		story.tick(STEP)
		player.global_position = arman.global_position + Vector3(0.0, 0.5, 6.0)
		spent += STEP
	assert_eq(story.phase, Ch1Story.Phase.FIREWOOD, "Arman led the ride to the camp")
	for line: String in ["C1_ARM_001_S", "C1_ARM_002", "C1_ARM_004", "C1_ARM_005_S"]:
		assert_has(_heard(level), line)
	# P1: three branches on the seed's spots, the matches, the fire.
	player.global_position = Ch1Rules.FIRE_PIT + Vector3(2.0, 0.5, 0.0)
	var spots: Array[int] = Ch1Rules.branch_spots(SeedService.seed_value)
	for index: int in spots.size():
		await _take_item("Branch%d" % index)
		fire._on_interacted(player)
	await _take_item("Matches")
	fire._on_interacted(player)
	assert_true(fire.is_lit, "three branches and the matches light the fire")
	assert_has(_heard(level), "C1_ARM_013")
	run.call(0.25)
	assert_eq(story.phase, Ch1Story.Phase.CALM)
	run.call(Ch1Rules.CALM_SECONDS)
	assert_eq(story.phase, Ch1Story.Phase.WATCH)
	# E1: the whistle on the well rim (optional evidence).
	player.global_position = Ch1Rules.CAMP + Vector3(0.0, 0.5, 4.0)
	await _take_item("Whistle")
	assert_true(_director.has_evidence(&"E1"), "the whistle counts as E1")
	# Arman vanishes, the meteors, the bell.
	run.call(75.0)
	assert_eq(story.phase, Ch1Story.Phase.WAIT_SEARCH)
	assert_eq(story.meteors, 8)
	assert_false((level.get_node("Arman/Body") as Node3D).visible, "Arman is gone")
	run.call(Ch1Rules.SEARCH_WAIT + 1.0)
	assert_eq(story.phase, Ch1Story.Phase.SEARCH)
	assert_eq(Notebook.current.objective_key, "C1_OBJ_FIND")
	(level.get_node("PropSneakers") as StoryProp)._on_interacted(player)
	run.call(4.0)
	(level.get_node("PropFlashlight") as StoryProp)._on_interacted(player)
	run.call(0.5)
	assert_eq(story.phase, Ch1Story.Phase.CALL)
	# The phone: no network on the flat, a failed call on the kurgan.
	story._on_phone(player)
	assert_has(_messages, "C1_MSG_NO_NETWORK")
	player.global_position = Ch1Rules.KURGAN + Vector3(1.0, Ch1Rules.KURGAN_HEIGHT + 0.5, 0.0)
	story._on_phone(player)
	run.call(4.0)
	assert_has(_messages, "C1_MSG_CALL_FAILED")
	assert_eq(story.phase, Ch1Story.Phase.SILHOUETTE)
	run.call(3.5)
	assert_true((level.get_node("RidgeCow") as Node3D).visible, "the cow stands on the ridge")
	run.call(8.0)
	assert_eq(story.phase, Ch1Story.Phase.RIDE_OUT)
	assert_eq(Notebook.current.objective_key, "C1_OBJ_RIDE")
	# The ride out ends the chapter by itself: the end zone calls ChapterDirector.complete_chapter().
	var bike: Vehicle = level.get_node("Bike0") as Vehicle
	bike._on_interacted(player)
	player.global_position = Vector3(Ch1Rules.HALFWAY_X + 5.0, 0.5, -1440.0)
	run.call(0.5)
	assert_true(story.bell_chased, "the cowbell follows the rider")
	bike._on_interacted(player)
	player.global_position = Vector3(Ch1Rules.END_ZONE_X + 8.0, 0.5, -1440.0)
	run.call(0.5)
	assert_eq(story.phase, Ch1Story.Phase.DONE)


# ---- chapter 2: the police post --------------------------------------------------------------

func _play_chapter_2() -> void:
	var level: Node3D = _level()
	var story: Ch2Story = level.get("story") as Ch2Story
	var event: HideEvent = level.get_node("Event") as HideEvent
	var visitor: ScriptedMover = level.get_node("Visitor") as ScriptedMover
	var radio: RadioSet = level.get_node("Radio") as RadioSet
	var locker: DutyLocker = level.get_node("Locker") as DutyLocker
	var desk: KeyLock = level.get_node("DeskLock") as KeyLock
	var player: Player = _player()
	var seed_value: int = SeedService.seed_value
	var run: Callable = func(seconds: float) -> void:
		var left: float = seconds
		while left > 0.0 and story.is_inside_tree() and not story.is_finished:
			visitor.advance(STEP)
			story.tick(STEP)
			left -= STEP
	# The player walks in through the front door into the hall.
	player.global_position = Vector3(0.0, 0.5, 3.0)
	run.call(1.0)
	assert_true(story.arrival_said, "the arrival line was said")
	assert_eq(Notebook.current.objective_key, "C2_OBJ_PHONE")
	# P2: the desk key lies on the seed's spot; the desk hides the tape deck.
	var key: WorldItem = level.get_node("DeskKey") as WorldItem
	assert_lt(key.global_position.distance_to(Ch2Rules.KEY_SPOTS[Ch2Rules.key_spot(seed_value)]), 0.6, "the key lies on the seed's spot")
	await _take_item("DeskKey")
	desk._on_interacted(player)
	assert_true(desk.is_solved, "the key opens the desk")
	await wait_process_frames(2)
	(level.get_node("Logger") as StoryProp)._on_interacted(player)
	run.call(50.0)
	assert_true(story.tape_heard, "the tape was heard to the end")
	assert_eq(Notebook.current.objective_key, "C2_OBJ_RADIO")
	(level.get_node("Padlock") as KeyLock)._on_interacted(player)
	assert_false((level.get_node("StorageDoor") as Door).is_locked, "the key opens the storage padlock")
	# P3: the fuse, the dial and the live broadcast.
	await _take_item("RadioFuse")
	player.global_position = Ch2Rules.RADIO_AT + Vector3(0.0, 0.0, 1.0)
	radio._on_interacted(player)
	await wait_physics_frames(1)
	assert_true(radio.is_fused)
	radio._apply_frequency.rpc(Ch2Rules.radio_frequency(seed_value))
	assert_true(radio.is_tuned(), "the seed's channel is tuned")
	for i: int in 160:
		radio.advance_live(STEP)
	assert_true(radio.is_solved, "the live sequence was heard")
	assert_eq(Notebook.current.objective_key, "C2_OBJ_SEARCH")
	# P4: the officer's birthday opens the locker with the flare pistol; E2 is the student card.
	player.global_position = Vector3(1.0, 0.5, 3.6)
	locker._check.rpc_id(1, Ch2Rules.locker_code(seed_value))
	assert_true(locker.is_solved, "the locker opens with the code from the notes")
	await _take_item("FlarePistol")
	await _take_item("StudentCard")
	assert_true(_director.has_evidence(&"E2"), "the student card counts as E2")
	# A bike is not enough before the visitor has come.
	var bike: Vehicle = level.get_node("Bike0") as Vehicle
	bike._on_interacted(player)
	player.global_position = Vector3(-4.0, 0.5, Ch2Rules.LEAVE_Z + 4.0)
	run.call(1.0)
	assert_has(_messages, "C2_MSG_NOT_YET")
	assert_false(story.is_finished)
	bike._on_interacted(player)
	# The visitor: hide at the desk while the lights go out and he walks the post.
	player.global_position = Vector3(-3.0, 0.5, 3.0)
	(level.get_node("DeskSpot") as HideSpot)._on_interacted(player)
	await wait_physics_frames(1)
	run.call(Ch2Rules.EVENT_QUIET + 2.0)
	var spent: float = 0.0
	while event.is_running() and spent < 160.0:
		visitor.advance(STEP)
		story.tick(STEP)
		spent += STEP
	assert_true(story.is_event_done, "the visitor came and went")
	assert_false(player.is_dead, "hidden, the player is passed by")
	run.call(8.0)
	assert_eq(Notebook.current.objective_key, "C2_OBJ_FARM")
	# The ride out ends the chapter.
	player.hiding.finish()
	await wait_physics_frames(1)
	bike._on_interacted(player)
	player.global_position = Vector3(-4.0, 0.5, Ch2Rules.LEAVE_Z + 4.0)
	run.call(0.5)
	assert_true(story.is_finished)


# ---- chapter 3: the hunt ---------------------------------------------------------------------

const SPEED_UP: int = 8
const TICKS: int = 60


## Game seconds, with the clock running SPEED_UP times faster (same 1/60 s step per physics tick).
func _speed_up_clock() -> void:
	Engine.physics_ticks_per_second = TICKS * SPEED_UP
	Engine.time_scale = float(SPEED_UP)


func _normal_clock() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = TICKS


func _sim_seconds(seconds: float) -> void:
	for tick: int in int(seconds * float(TICKS)):
		await get_tree().physics_frame


## Runs until the test is true; returns false on a timeout (game seconds).
func _until(done: Callable, seconds: float) -> bool:
	for tick: int in int(seconds * float(TICKS)):
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


## Moves the bike along a path at a speed, as if ridden, with a callback every tick.
func _ride(bike: Vehicle, path: PackedVector3Array, to: float, speed: float, each_tick: Callable) -> void:
	var distance: float = 0.0
	var step: float = speed / float(TICKS)
	while distance < to and bike.driver() != 0 and not bike.is_wrecked:
		distance += step
		var at: Vector3 = Ch3Layout.point_at(path, distance)
		var ahead: Vector3 = Ch3Layout.point_at(path, distance + 1.0) - at
		bike.global_position = at + Vector3.UP * 0.05
		bike.rotation.y = atan2(-ahead.x, -ahead.z)
		bike.speed = speed
		each_tick.call()
		await get_tree().physics_frame


func _play_chapter_3() -> void:
	_speed_up_clock()
	var level: Node3D = _level()
	var player: Player = _player()
	var chase: Ch3Chase = level.chase
	var bike: Vehicle = chase.bikes[0]
	await _sim_seconds(1.5)
	assert_eq(bike.occupants, [1] as Array[int], "the player is seated on the first bike")
	assert_eq(player.vehicle, bike)
	assert_eq(chase.stage, Ch3Rules.Stage.ROAD)
	assert_eq(_service.last.get("checkpoint_id"), "cp3_0", "the start is a checkpoint")
	assert_true(SaveData.exists(), "the checkpoint wrote the save file")
	# E3: Arman's phone opens the road.
	player.inventory.pick_up(level.phone)
	await _sim_seconds(0.2)
	assert_true(_director.has_evidence(&"E3"), "the phone counts as E3")
	assert_eq(chase.phone_gate.collision_layer, 0, "the fog wall is open")
	# The whole chase on the real track at road speed: she stays behind and never kills.
	var path: PackedVector3Array = PackedVector3Array([Vector3(0.0, 0.0, -440.0)])
	path.append_array(Ch3Layout.track())
	var chase_path: PackedVector3Array = Ch3Layout.chase_path()
	var settled_gaps: Array[float] = []
	var sample: Callable = func() -> void:
		if chase.stage != Ch3Rules.Stage.CHASE:
			return
		var zorka: Ch3Zorka = level.zorka
		settled_gaps.append(Ch3Layout.progress(chase_path, bike.global_position) - Ch3Layout.progress(chase_path, zorka.global_position))
	await _ride(bike, path, Ch3Layout.length_of(path), 6.5, sample)
	assert_false(player.is_dead, "a rider at road speed is never caught")
	assert_gt(settled_gaps.size(), 5000, "the chase lasts about two minutes")
	assert_lt(settled_gaps.slice(1800).min(), 25.0)
	assert_gt(settled_gaps.slice(1800).min(), 6.0, "she stays behind")
	# The crash into the canal, checkpoint 3.1.
	assert_true(await _until(func() -> bool: return chase.stage == Ch3Rules.Stage.CANAL, 5.0), "the bridge crash")
	assert_true(bike.is_wrecked)
	assert_false(player.is_dead, "nobody dies of the crash")
	assert_true(await _until(func() -> bool: return _service.last.get("checkpoint_id") == "cp3_1", 3.0), "CP3.1")
	# The lesson: hide under the bridge until her route is over.
	assert_true(await _until(func() -> bool: return level.zorka.mode == Ch3Zorka.Mode.ROUTE, 20.0), "she walks the route")
	var spot: HideSpot = level.get_node("BridgeSpot") as HideSpot
	spot._on_interacted(player)
	await _sim_seconds(1.2)
	assert_true(player.hiding.is_hidden())
	var watch: Callable = func() -> bool: return level.zorka.mode == Ch3Zorka.Mode.AI or player.is_dead
	assert_true(await _until(watch, 160.0), "the route ends")
	assert_false(player.is_dead, "hidden and quiet: she walks on")
	assert_eq(chase.stage, Ch3Rules.Stage.FIELD, "route finished: the field stage")
	spot._apply_leave.rpc(1)
	await _sim_seconds(1.0)
	await _chapter_3_field_and_yard(level)
	await _chapter_3_fence_and_barn(level)


func _chapter_3_field_and_yard(level: Node3D) -> void:
	var player: Player = _player()
	var zorka: Ch3Zorka = level.zorka
	# The yard: checkpoint 3.2, the objective, the horn, the wristwatch (E4).
	zorka.place(Vector3(-160.0, 0.0, -1200.0), 0.0)
	zorka.go_backstage(100.0)
	await _teleport(Ch3Layout.YARD_ENTRANCE + Vector3(0.0, 0.05, 0.0))
	assert_true(await _until(func() -> bool: return _service.last.get("checkpoint_id") == "cp3_2", 3.0), "CP3.2")
	assert_eq(Notebook.current.objective_key, "C3_OBJ_YARD")
	await _teleport(Ch3Layout.HORN_AT + Vector3(0.0, 0.05, 4.0))
	(level.get_node("TractorHorn") as TractorHorn)._on_used(player)
	player.inventory.pick_up(level.get_node("Wristwatch") as WorldItem)
	await _sim_seconds(0.2)
	assert_true(_director.has_evidence(&"E4"), "the wristwatch counts as E4")


func _chapter_3_fence_and_barn(level: Node3D) -> void:
	var player: Player = _player()
	var zorka: Ch3Zorka = level.zorka
	# P5: the wire cutters cut the panel.
	var fence: Ch3Fence = level.fence
	fence._on_cut_used(player)
	assert_eq(fence.state, Ch3Rules.Fence.CLOSED, "no cutters yet")
	player.inventory.pick_up(level.cutters)
	await _sim_seconds(0.2)
	fence._on_cut_used(player)
	assert_eq(fence.state, Ch3Rules.Fence.CUT)
	# The run: the first player over the line wakes her; she charges, then walks to the doors.
	await _teleport(Vector3(Ch3Layout.CUT_X, 0.05, Ch3Layout.RUN_Z - 1.0))
	var finale: Ch3Finale = level.finale
	assert_true(await _until(func() -> bool: return finale.phase == Ch3Finale.Phase.HUNT, 2.0))
	assert_eq(level.chase.stage, Ch3Rules.Stage.FINALE)
	assert_eq(Notebook.current.objective_key, "C3_OBJ_BARN")
	assert_eq(zorka.state, Zorka.State.CHASE)
	finale._charged = true
	assert_true(await _until(func() -> bool: return finale.phase == Ch3Finale.Phase.SLAMMING, 40.0), "she walks to the doors")
	# P6: push both leaves shut, alone; the chapter ends by itself.
	var left: BarnDoorLeaf = level.leaves[0]
	var right: BarnDoorLeaf = level.leaves[1]
	await _teleport(Vector3(Ch3Layout.BARN_X - 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5))
	left.push.set_holding(player, true)
	assert_true(await _until(func() -> bool: return left.is_latched, 20.0), "the left leaf is shut")
	left.push.set_holding(player, false)
	await _teleport(Vector3(Ch3Layout.BARN_X + 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5))
	right.push.set_holding(player, true)
	assert_true(await _until(func() -> bool: return right.is_latched, 20.0), "the right leaf is shut")
	assert_lt(finale.slams, Ch3Rules.BREACH_SLAM, "before the breach")
	assert_true(await _until(func() -> bool: return _director.chapter == 4, 20.0), "the chapter ends by itself")
	assert_false(player.is_dead)
	_normal_clock()


# ---- chapter 4: the farm ---------------------------------------------------------------------

func _at(spot: Vector3) -> void:
	await _teleport(spot)
	await wait_physics_frames(2)


func _use(target: Node) -> void:
	(target.get_node("Interactable") as Interactable).interact(_player())
	await wait_physics_frames(1)


func _lock_try(lock: CodeLock, code: String) -> void:
	lock._check.rpc_id(1, code)
	await wait_physics_frames(2)


func _play_chapter_4() -> void:
	var level: Node3D = _level()
	var player: Player = _player()
	var seed_value: int = SeedService.seed_value
	var facts: Ch4Progress = level.progress
	# Zorka is kept quiet so the scripted steps are not interrupted (her rules have their own tests).
	level.monsters.zorka.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(3)
	await _at(FarmLayout.SPAWN_CH4)
	await wait_seconds(1.0)
	assert_true(_reached.has("cp4_0"), "the chapter starts with checkpoint zero")
	await _use(level.get_node("FuseNote"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_FUSES")
	# 4A: the milk tank code (the tags of the seed's cows), fuse A, the stethoscope (E5).
	await _at(Vector3(11.5, 0.05, -25.0))
	var tank: CodeLock = level.barn.tank_lock
	var right: String = ""
	for cow: int in Ch4Rules.chosen_cows(seed_value):
		right += str(level.barn.cows[cow].ear_tag)
	await _lock_try(tank, "999" if right != "999" else "111")
	assert_false(tank.is_solved, "a wrong code is rejected")
	await _lock_try(tank, right)
	assert_true(tank.is_solved)
	assert_false((level.get_node("NicheDoor") as Door).is_locked)
	await _at(Vector3(10.5, 0.05, -25.5))
	await _take_item("FuseA")
	await wait_seconds(1.0)
	assert_true(facts.has(&"fuse_a"))
	assert_true(_reached.has("cp4_1"))
	await _take_item("Stethoscope")
	assert_true(_director.has_evidence(&"E5"), "the stethoscope counts as E5")
	# 4B: the ladder to the hayloft and fuse B; both fuses open the hatch (cp4.2).
	await _take_item("Ladder")
	level.barn.ladder_spot._on_interacted(player)
	await wait_physics_frames(2)
	assert_eq((level.barn.ramp as StaticBody3D).collision_layer, 1, "the ladder makes the ramp")
	await _take_item("FuseB")
	assert_true(facts.has(&"fuse_b"))
	await _at(Vector3(17.5, 0.05, -9.0))
	await wait_seconds(1.0)
	assert_true(_reached.has("cp4_2"))
	assert_true(facts.has(&"hatch"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_HOUSE")
	# 4C: the crate under the window, the house (cp4.3), the desk date lock, the shed key, the farmer.
	player.inventory.drop_all()
	await wait_physics_frames(2)
	await _take_item("Crate")
	level.house.crate_spot._on_interacted(player)
	await wait_physics_frames(2)
	assert_eq((level.house.crate_step as StaticBody3D).collision_layer, 1, "the crate stands under the sill")
	await _at(Vector3(34.0, 0.05, -50.5))
	await wait_seconds(1.0)
	assert_true(_reached.has("cp4_3"))
	assert_true(facts.has(&"inside"))
	await _at(Vector3(43.0, 0.05, -50.5))
	var date: DateLock = level.house.desk_lock
	var date_code: String = Ch4Rules.date_code(seed_value)
	await _lock_try(date, "0000" if date_code != "0000" else "1111")
	assert_false(date.is_solved)
	await _lock_try(date, date_code)
	assert_true(date.is_solved)
	assert_false(level.house.closet_door.is_locked)
	await _take_item("Earring")
	assert_true(_director.has_evidence(&"E6"), "the earring counts as E6")
	assert_false(level.monsters.farmer.is_active)
	await _take_item("ShedKey")
	assert_true(facts.has(&"reveal"))
	await _at(Vector3(34.0, 0.05, -57.5))
	await wait_seconds(5.0)
	var farmer: FarmFarmer = level.monsters.farmer
	assert_true(farmer.is_active, "the farmer climbed out of the cellar")
	assert_true(_reached.has("cp4_4"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_GEN")
	farmer.process_mode = Node.PROCESS_MODE_DISABLED
	# 4D: the generator shed, fuel, the plug from the tractor, the choke, three pulls (cp4.5).
	level.power.shed_lock._on_interacted(player)
	await wait_physics_frames(2)
	assert_true(level.power.shed_lock.is_open, "the shed key opens the shed")
	var generator: FarmGenerator = level.power.generator
	player.inventory.drop_all()
	await wait_physics_frames(2)
	await _at(Vector3(-47.5, 0.05, -2.5))
	await _take_item("Canister")
	generator._on_fuel(player)
	await wait_physics_frames(2)
	assert_eq(generator.stage, Generator.Stage.FUELED)
	await _at(Vector3(-49.0, 0.05, -26.0))
	var source: SparkPlugSource = level.power.plug_source
	source._on_interacted(player)
	await wait_physics_frames(2)
	await _take_item("SparkPlug")
	await _at(Vector3(-47.5, 0.05, -2.5))
	generator._on_plug(player)
	assert_true(generator.plug_installed)
	await _take_item("Wrench")
	generator._on_wedge(player)
	assert_true(generator.wedged, "solo: the choke is wedged with the wrench")
	for pull: int in 3:
		generator._on_cord(player)
	await wait_physics_frames(2)
	assert_true(generator.is_running())
	assert_true(facts.has(&"gen"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_FUSEBOX")
	await _at(Vector3(-44.5, 0.05, -2.5))
	await wait_seconds(1.0)
	assert_true(_reached.has("cp4_5"))
	# The fuse cabinet: three fuses in the colours of the labels; the power wakes the farm.
	player.inventory.drop_all()
	await wait_physics_frames(2)
	await _at(Vector3(9.5, 0.05, -3.5))
	var barn: FarmBarn = level.barn
	var order: Array[StringName] = Ch4Rules.label_order(seed_value)
	var names: Dictionary = {&"red": "FuseA", &"blue": "FuseB", &"yellow": "FuseC"}
	for i: int in 3:
		await _take_item(names[order[i]])
		barn.sockets[i]._on_interacted(player)
		await wait_physics_frames(2)
	assert_true(facts.has(&"power"), "generator running and three matching fuses")
	assert_true(barn.lamps[0].visible)
	assert_eq(Notebook.current.objective_key, "C4_OBJ_KEYS")
	await wait_seconds(6.5)
	assert_eq(level.monsters.farmer.zones, Ch4Rules.FARMER_ZONES_AWAKE, "the siren released the monsters")
	assert_true(_reached.has("cp4_6"))
	# The cellar: the hoist lowers the body; the car keys and the badge (E7).
	await _at(Vector3(28.0, -3.95, -43.5))
	await wait_seconds(1.0)
	assert_true(_reached.has("cp4_7"))
	var hoist: Hoist = level.cellar.hoist
	await _at(Vector3(34.5, -3.95, -52.0))
	hoist._on_interacted(player)
	await wait_seconds(3.3)
	assert_true(hoist.is_done)
	await _take_item("CarKeys")
	await _take_item("PoliceBadge")
	assert_true(facts.has(&"keys"))
	assert_true(_director.has_evidence(&"E7"), "the badge is the required evidence")
	assert_eq(Notebook.current.objective_key, "C4_OBJ_YARD")
	# The yard ends the chapter by itself, and chapter 5 starts on the same level.
	await _at(Vector3(34.0, 0.05, -22.0))
	await wait_seconds(0.6)
	assert_true(level.scares.finished)
	assert_eq(_director.chapter, 5, "the yard hands over to chapter five")


# ---- chapter 5: the escape -------------------------------------------------------------------

func _ch5() -> Ch5Controller:
	return _level().get_node("Ch5") as Ch5Controller


## Advances the host logic of the parts by `seconds` in one-second ticks.
func _advance(seconds: int, step: float = 1.0) -> void:
	var ch5: Ch5Controller = _ch5()
	for tick: int in seconds:
		ch5._physics_process(step)
		ch5.charger._physics_process(step)
		ch5.ashes._physics_process(step)
		ch5.gate._physics_process(step)
		ch5.car._physics_process(step)


func _carry(item_name: String) -> void:
	await _take_item(item_name, _ch5())


## Chapter 5 is on (title card done, the team at the kit): the stage, the objective, the spawn.
func _assert_chapter_five_is_on() -> void:
	var ch5: Ch5Controller = _ch5()
	assert_not_null(ch5, "FarmEscape.attach ran on the real farm")
	assert_eq(_director.chapter, 5)
	assert_eq(ch5.stage, Ch5Rules.Stage.CHARGE, "chapter 5 is on")
	assert_eq(Notebook.current.objective_key, String(Chapters.info(5)["objective"]), "chapter 5: the first objective")
	assert_lt(_player().global_position.distance_to(FarmLayout.SPAWN_CH5), 3.0, "chapter 5: the team stands at the chapter 5 spawn")
	assert_not_null(Ch5World.monsters_of(get_tree())["cow"], "the real cow is found")
	_assert_no_script_errors("chapter 5")


## The whole escape through the level's own parts. `burn` pours the fuel and lights the barn on the way.
## Ends when the finale has picked an ending (the screen is up).
func _play_chapter_5(burn: bool) -> void:
	var ch5: Ch5Controller = _ch5()
	var player: Player = _player()
	if burn:
		# Three spots of fuel, then a match: the barn burns (and everybody stays outside).
		await _carry("Matches")
		await _carry("Canister")
		for spot: int in 3:
			ch5.ashes._on_pour(player, spot)
		assert_eq(ch5.ashes.fuel_left, 0)
		var doorway: Vector3 = Vector3((FarmLayout.BARN_MIN.x + FarmLayout.BARN_MAX.x) / 2.0, 0.5, FarmLayout.BARN_MAX.z + 6.0)
		await _teleport(doorway)
		ch5.ashes._on_light(player, false, 0)
		assert_eq(ch5.ashes.burn, Ch5Rules.Burn.FIRE)
		assert_true(_director.flag(&"barn_burned"), "a burning barn sets the story flag")
		_advance(60)
		assert_eq(ch5.ashes.burn, Ch5Rules.Burn.DONE, "the fire burns out")
		assert_false(player.is_dead, "the player stayed outside")
	# The charger: the battery charges 75 s with a hum; the car takes it and starts on the second turn.
	ch5.charger._on_socket(player)
	assert_false(ch5.charger.battery_in, "no battery in hand: refused")
	await _carry("Battery")
	ch5.charger._on_socket(player)
	assert_true(ch5.charger.battery_in)
	_advance(80)
	assert_true(ch5.charger.charged)
	assert_eq(ch5.stage, Ch5Rules.Stage.INSTALL)
	ch5.charger._on_socket(player)
	await wait_physics_frames(1)
	await _carry("Battery")
	ch5.car._on_hood(player)
	ch5.car._on_key(player)
	assert_false(ch5.car.engine_on, "the first turn only coughs")
	ch5.car._on_key(player)
	await wait_physics_frames(2)
	assert_true(ch5.car.engine_on)
	assert_eq(ch5.stage, Ch5Rules.Stage.READY)
	assert_true(_reached.has("cp5_1"))
	# The gate: a button, open for 20 s.
	ch5.gate._on_button(player)
	_advance(2)
	assert_eq(ch5.gate.state, Ch5Rules.GateState.OPEN)
	# Everybody aboard, over the line: the chase starts (cp5.2).
	var vehicle: Vehicle = ch5.car.vehicle
	vehicle._on_interacted(player)
	assert_eq(vehicle.driver(), 1)
	vehicle.global_position = Ch5Track.at(10.0) + Vector3.UP * 0.2
	vehicle.speed = 10.0
	ch5._physics_process(0.1)
	assert_eq(ch5.stage, Ch5Rules.Stage.CHASE)
	assert_true(_reached.has("cp5_2"))
	ch5.chase._physics_process(2.5)
	assert_not_null(ch5.chase.cow, "she appears behind the car")
	# The bridge: the finale plays itself out and picks the ending.
	var trigger_s: float = Ch5Track.s_at_final_z(float(Ch5Rules.FINALE["trigger_z"])) + 3.0
	vehicle.global_position = Ch5Track.at(trigger_s) + Vector3.UP * 0.2
	vehicle.speed = 14.0
	ch5.chase._physics_process(0.1)
	assert_eq(ch5.stage, Ch5Rules.Stage.FINALE)
	var guard: int = 0
	while _director.ending == &"" and guard < 400:
		vehicle.global_position.z += 0.8
		ch5.finale._physics_process(0.1)
		guard += 1
	await wait_physics_frames(2)
	assert_true(ch5.finale.impacted)


## The ending the rules give for what the run collected, the screen, the save file and the way back.
func _assert_ending(expected: StringName, burned: bool) -> void:
	assert_eq(Chapters.ending_for(_director.evidence, burned), expected, "the rules give this ending")
	assert_eq(_director.ending, expected, "the director picked the ending by the rules")
	assert_false(SaveData.exists(), "the run is over: the save file is gone")
	var found: Profile = Profile.new()
	assert_gte(found.endings_found(), 1, "the profile remembers the ending")
	var screen: EndingScreen = null
	for child: Node in _main.get_node("UI").get_children():
		if child is EndingScreen:
			screen = child as EndingScreen
	assert_not_null(screen, "the ending screen is up")
	_assert_no_script_errors("the ending")
	if screen != null:
		assert_eq(screen.ending, expected)
		screen.closed.emit()
		await wait_physics_frames(4)
		assert_eq(_director.ending, &"", "closing the screen starts a fresh state")
		assert_string_contains(_level().scene_file_path, "sandbox", "back in the first room, the main menu is built")


# ---- the player's own files are not touched --------------------------------------------------

const KEPT_FILES: Array[String] = ["user://saves/save_1.json", "user://profile.cfg"]


## The bot writes checkpoints and a profile like a real game: keep the developer's own files safe.
func _keep_user_files() -> void:
	for path: String in KEPT_FILES:
		var kept: String = path + ".bot_backup"
		if FileAccess.file_exists(path):
			DirAccess.copy_absolute(path, kept)
			DirAccess.remove_absolute(path)


func _restore_user_files() -> void:
	for path: String in KEPT_FILES:
		var kept: String = path + ".bot_backup"
		DirAccess.remove_absolute(path)
		if FileAccess.file_exists(kept):
			DirAccess.copy_absolute(kept, path)
			DirAccess.remove_absolute(kept)
