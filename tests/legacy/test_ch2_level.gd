extends GutTest
## Chapter 2 played through the real code paths: the post, the three puzzles, the tape, the visitor
## (hidden, exposed, closed doors, solo, a player who leaves), the ride out, and a checkpoint round trip.

const LEVEL: PackedScene = preload("res://levels/ch2_police/ch2_police.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.25
const SEED: int = 4242

var _level: Node3D
var _story: Ch2Story
var _event: HideEvent
var _visitor: ScriptedMover
var _radio: RadioSet
var _locker: DutyLocker
var _desk: KeyLock
var _player: Player
var _book: Notebook
var _director: ChapterDirector
var _messages: Array[String] = []
var _requested: Array[int] = []


func before_each() -> void:
	SeedService.seed_value = SEED
	_messages.clear()
	_requested.clear()
	add_child_autofree(NoiseSystem.new())
	_book = add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	_director = add_child_autofree(ChapterDirector.new())
	_director.chapter = 2
	_director.level_requested.connect(func(index: int) -> void: _requested.append(index))
	_level = add_child_autofree(LEVEL.instantiate())
	_story = _level.get("story") as Ch2Story
	_event = _level.get_node("Event") as HideEvent
	_visitor = _level.get_node("Visitor") as ScriptedMover
	_radio = _level.get_node("Radio") as RadioSet
	_locker = _level.get_node("Locker") as DutyLocker
	_desk = _level.get_node("DeskLock") as KeyLock
	_player = _add_player("1", 0, Vector3(0.0, 0.5, 3.0))
	await wait_physics_frames(2)


func _add_player(peer_name: String, character: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = peer_name
	player.character = character
	player.position = at
	add_child_autofree(player)
	player.message_requested.connect(func(key: String) -> void: _messages.append(key))
	return player


## Runs the story clock (and the visitor's) for this many seconds.
func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_visitor.advance(STEP)
		_story.tick(STEP)
		left -= STEP


func _run_event(limit: float = 160.0) -> void:
	var spent: float = 0.0
	while _event.is_running() and spent < limit:
		_visitor.advance(STEP)
		_story.tick(STEP)
		spent += STEP


func _take(node_name: String, by: Player = null) -> void:
	var taker: Player = _player if by == null else by
	taker.inventory.pick_up(_level.get_node(node_name) as WorldItem)
	await wait_physics_frames(1)


func _heard() -> Array[String]:
	return (_level.get("narrator") as StoryNarrator).heard


func _open_the_desk() -> void:
	await _take("DeskKey")
	_desk._on_interacted(_player)


func _fix_the_radio_and_tune(frequency: float) -> void:
	await _take("RadioFuse")
	_player.global_position = Ch2Rules.RADIO_AT + Vector3(0.0, 0.0, 1.0)
	_radio._on_interacted(_player)
	await wait_physics_frames(1)
	_radio._apply_frequency.rpc(frequency)


func _solve_the_locker() -> void:
	_player.global_position = Vector3(1.0, 0.5, 3.6)
	_locker._check.rpc_id(1, Ch2Rules.locker_code(SEED))


func _hide_in(spot_name: String, who: Player = null) -> void:
	var hider: Player = _player if who == null else who
	(_level.get_node(spot_name) as HideSpot)._on_interacted(hider)
	await wait_physics_frames(1)


## Everything is quiet and solved: the visitor's trigger is armed.
func _arm_the_event() -> void:
	_radio.is_solved = true
	_locker.is_solved = true


func _all_lamps_lit() -> bool:
	for node: Node in _level.find_children("Lamp*", "FlickeringLamp", false, false):
		if not (node as FlickeringLamp).lit:
			return false
	return true


# ---- the level ----------------------------------------------------------------------------

func test_the_level_has_what_the_story_needs() -> void:
	assert_eq(_level.get("spawn_point"), Ch2Rules.SPAWN)
	for node_name: String in ["FrontDoor", "HallDoor", "OfficeDoor", "ArchiveDoor", "CellDoor", "StorageDoor", "BackDoor", "LockerDoor"]:
		assert_not_null(_level.get_node(node_name) as Door, node_name)
	for node_name: String in ["DeskKey", "RadioFuse", "StudentCard", "FlarePistol", "Flare1", "Flare2", "Flare3", "Walkie0", "Walkie1"]:
		assert_not_null(_level.get_node(node_name) as WorldItem, node_name)
	assert_eq(((_level.get_node("StudentCard") as WorldItem).data).evidence_id, &"E2")
	for node_name: String in ["LockerA", "LockerB", "DeskSpot", "BunkSpot", "ArchiveLocker"]:
		assert_not_null(_level.get_node(node_name) as HideSpot, node_name)
		assert_true(Ch2Rules.SPOT_TAILS.has(node_name), "the visitor knows the way to %s" % node_name)
	for index: int in 4:
		assert_not_null(_level.get_node("Bike%d" % index) as Vehicle)
	var checkpoint: Checkpoint = _level.get_node("Checkpoint0") as Checkpoint
	assert_eq(checkpoint.checkpoint_id, "cp2_0")
	assert_eq(checkpoint.level_index, Chapters.level_index(2))
	assert_true((_level.get_node("StorageDoor") as Door).is_locked)
	assert_true((_level.get_node("LockerDoor") as Door).is_locked)
	assert_false(_visitor.visible, "the visitor is not there before the event")


func test_the_desk_key_lies_on_the_seeds_spot() -> void:
	var key: WorldItem = _level.get_node("DeskKey") as WorldItem
	assert_lt(key.global_position.distance_to(Ch2Rules.KEY_SPOTS[Ch2Rules.key_spot(SEED)]), 0.6)
	var other: int = 1
	while Ch2Rules.key_spot(other) == Ch2Rules.key_spot(SEED):
		other += 1
	SeedService.seed_value = other
	await wait_process_frames(2)
	assert_lt(key.global_position.distance_to(Ch2Rules.KEY_SPOTS[Ch2Rules.key_spot(other)]), 0.6, "an untouched key moves with a new seed")


func test_the_documents_carry_the_seeds_words() -> void:
	await wait_process_frames(2)
	assert_eq((_level.get_node("DutyLog") as NoteSheet).extra_codes.get("freq"), Ch2Rules.frequency_text(Ch2Rules.radio_frequency(SEED)))
	assert_eq((_level.get_node("LockerNote") as NoteSheet).extra_codes.get("initial"), Ch2Rules.note_initial(SEED))


# ---- P2: the desk ------------------------------------------------------------------------

func test_the_desk_stays_shut_without_its_key_and_hides_the_log() -> void:
	_desk._on_interacted(_player)
	assert_false(_desk.is_solved)
	assert_has(_messages, "C2_MSG_NEEDS_KEY")
	await wait_process_frames(2)
	assert_false((_level.get_node("Logger") as Node3D).visible, "the tape deck is inside the desk")
	var logger: StoryProp = _level.get_node("Logger") as StoryProp
	logger._on_interacted(_player)
	await wait_physics_frames(1)
	assert_false(_story.tape_playing, "a shut desk cannot be played")


func test_the_key_opens_the_desk_and_the_storage_and_stays_in_the_pocket() -> void:
	await _open_the_desk()
	await wait_process_frames(2)
	assert_true(_desk.is_solved)
	assert_true((_level.get_node("Logger") as Node3D).visible)
	var padlock: KeyLock = _level.get_node("Padlock") as KeyLock
	assert_true((_level.get_node("StorageDoor") as Door).is_locked)
	padlock._on_interacted(_player)
	assert_true(padlock.is_solved)
	assert_false((_level.get_node("StorageDoor") as Door).is_locked)
	assert_not_null(_player.inventory.find_item((_level.get_node("DeskKey") as WorldItem).data), "the key is not used up")


func test_a_key_lock_state_round_trips() -> void:
	await _open_the_desk()
	var state: Dictionary = JSON.parse_string(JSON.stringify(_desk.get_state())) as Dictionary
	_desk._apply_locked.rpc()
	assert_false(_desk.is_solved)
	_desk.set_state(state)
	assert_true(_desk.is_solved)


# ---- the tape ----------------------------------------------------------------------------

func test_the_tape_plays_to_the_end_once_and_points_to_the_radio() -> void:
	await _open_the_desk()
	await wait_process_frames(2)
	var logger: StoryProp = _level.get_node("Logger") as StoryProp
	logger._on_interacted(_player)
	assert_true(_story.tape_playing)
	_story._on_logger(logger)
	assert_has(_messages, "C2_MSG_TAPE_PLAYING")
	_run(20.0)
	assert_has(_heard(), "C2_BEK_001")
	assert_has(_heard(), "C2_BEK_002")
	assert_does_not_have(_heard(), "C2_BEK_003")
	_run(30.0)
	assert_has(_heard(), "C2_BEK_003")
	assert_false(_story.tape_playing)
	assert_true(_story.tape_heard)
	assert_eq(_book.objective_key, "C2_OBJ_RADIO")


# ---- P3: the radio -----------------------------------------------------------------------

func test_the_radio_needs_the_fuse_and_rejects_nonsense() -> void:
	_player.global_position = Ch2Rules.RADIO_AT + Vector3(0.0, 0.0, 1.0)
	_radio._on_interacted(_player)
	assert_has(_messages, "C2_MSG_RADIO_DEAD")
	assert_false(_radio.is_fused)
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	assert_true(_radio.is_fused)
	assert_null(_player.inventory.find_item((_level.get_node("RadioFuse") as WorldItem).data), "the fuse is used up")
	var before: float = _radio.frequency
	_radio._set_frequency.rpc_id(1, NAN)
	assert_eq(_radio.frequency, before, "NaN is ignored")
	_radio._set_frequency.rpc_id(1, 9999.0)
	assert_eq(_radio.frequency, Ch2Rules.DIAL_MAX, "the dial stops at its end")
	_player.global_position = Vector3(-9.0, 0.5, -5.0)
	_radio._set_frequency.rpc_id(1, 148.0)
	assert_eq(_radio.frequency, Ch2Rules.DIAL_MAX, "a player far from the set cannot turn the dial")


func test_the_wrong_channel_is_only_static() -> void:
	var wrong: float = Ch2Rules.FREQUENCIES[(Ch2Rules.frequency_index(SEED) + 1) % Ch2Rules.FREQUENCIES.size()]
	await _fix_the_radio_and_tune(wrong)
	assert_false(_radio.is_tuned())
	_radio.advance_live(60.0)
	assert_false(_radio.is_solved)
	assert_does_not_have(_heard(), "C2_BEK_004")


func test_the_right_channel_plays_the_live_sequence_and_is_done() -> void:
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	assert_true(_radio.is_tuned())
	watch_signals(_radio)
	for i: int in 160:
		_radio.advance_live(STEP)
	assert_has(_heard(), "C2_BEK_004")
	assert_true(_radio.is_solved)
	assert_signal_emitted(_radio, "heard_completed")
	assert_eq(_book.objective_key, "C2_OBJ_SEARCH")


func test_tuning_away_restarts_the_sequence() -> void:
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	for i: int in 70:
		_radio.advance_live(STEP)
	_radio._apply_frequency.rpc(Ch2Rules.DIAL_MIN)
	for i: int in 70:
		_radio.advance_live(STEP)
	assert_false(_radio.is_solved)
	_radio._apply_frequency.rpc(Ch2Rules.radio_frequency(SEED))
	for i: int in 160:
		_radio.advance_live(STEP)
	assert_true(_radio.is_solved)


func test_the_radio_state_round_trips() -> void:
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	_radio.is_solved = true
	var state: Dictionary = JSON.parse_string(JSON.stringify(_radio.get_state())) as Dictionary
	_radio._apply_restored.rpc(false, 146.0, false)
	_radio.set_state(state)
	assert_true(_radio.is_fused)
	assert_true(_radio.is_solved)
	assert_almost_eq(_radio.frequency, Ch2Rules.radio_frequency(SEED), 0.0001)


# ---- P4: the locker ----------------------------------------------------------------------

func test_the_locker_takes_only_the_officers_birthday() -> void:
	_player.global_position = Vector3(1.0, 0.5, 3.6)
	var wrong: String = "0000" if Ch2Rules.locker_code(SEED) != "0000" else "1111"
	_locker._check.rpc_id(1, wrong)
	assert_false(_locker.is_solved)
	assert_true((_level.get_node("LockerDoor") as Door).is_locked)
	_locker._check.rpc_id(1, Ch2Rules.locker_code(SEED))
	assert_true(_locker.is_solved)
	assert_false((_level.get_node("LockerDoor") as Door).is_locked)
	assert_has(_messages, "C2_HINT_PISTOL")


# ---- the visitor -------------------------------------------------------------------------

func test_the_visitor_waits_for_the_puzzles_and_for_a_quiet_moment() -> void:
	_run(30.0)
	assert_eq(_event.state, HideEvent.State.IDLE, "nothing is solved yet")
	_arm_the_event()
	_run(Ch2Rules.EVENT_QUIET - 1.0)
	assert_eq(_event.state, HideEvent.State.IDLE, "a short quiet is not enough")
	_run(2.0)
	assert_ne(_event.state, HideEvent.State.IDLE)


func test_the_visitor_comes_by_himself_after_twelve_minutes() -> void:
	_run(Ch2Rules.EVENT_FALLBACK - 10.0)
	assert_eq(_event.state, HideEvent.State.IDLE)
	_run(30.0)
	assert_ne(_event.state, HideEvent.State.IDLE, "nobody solved anything, he comes anyway")


func test_a_player_in_a_menu_delays_the_visitor() -> void:
	_arm_the_event()
	_run(Ch2Rules.EVENT_QUIET + 1.0)
	_event.cancel()
	assert_eq(_event.state, HideEvent.State.IDLE)
	_player.input_locked = true
	_run(40.0)
	assert_eq(_event.state, HideEvent.State.IDLE)
	_player.input_locked = false
	_run(1.0)
	assert_ne(_event.state, HideEvent.State.IDLE)


func test_nobody_hides_the_visitor_stops_and_looks_twice_at_most_and_goes() -> void:
	_player.global_position = Vector3(-3.0, 0.5, -1.0)
	watch_signals(_event)
	_event.begin()
	_run_event()
	assert_eq(_event.state, HideEvent.State.DONE)
	assert_signal_emitted(_event, "finished")
	assert_lte(_event.mercies, Ch2Rules.MERCY_LIMIT)
	assert_gte(_event.mercies, 1, "he saw the player in the corridor")
	assert_true(_event.bags_taken)
	assert_true(_all_lamps_lit(), "the lights come back")
	assert_true(_radio.has_power)
	assert_false(_visitor.visible)
	assert_false(_player.is_dead, "the visitor does not hurt")


func test_a_hidden_player_is_passed_by_and_the_visitor_stops_at_the_spot() -> void:
	await _hide_in("DeskSpot")
	watch_signals(_event)
	_event.begin()
	_run_event()
	assert_eq(_event.state, HideEvent.State.DONE)
	assert_eq(_event.mercies, 0, "nobody was in sight")
	assert_eq(_event.stood_at_spot, "DeskSpot")
	assert_eq(_event.hidden_at_stop, 1)
	assert_has(_messages, "C2_HINT_BREATH")
	assert_true(_player.hiding.is_in_spot(), "the player is still where they hid")
	assert_true(_all_lamps_lit())


func test_the_visitor_goes_to_the_hidden_player_nearest_the_fridge() -> void:
	var second: Player = _add_player("2", 1, Vector3(-9.0, 0.5, -4.0))
	await wait_physics_frames(1)
	await _hide_in("LockerA")
	await _hide_in("ArchiveLocker", second)
	_event.begin()
	_run_event()
	assert_eq(_event.stood_at_spot, "ArchiveLocker", "the archive locker is nearer to the fridge")
	assert_eq(_event.hidden_at_stop, 2)


func test_closed_and_locked_doors_do_not_stop_the_visitor() -> void:
	var opened: Array[String] = []
	_event.begin()
	var spent: float = 0.0
	while _event.is_running() and spent < 160.0:
		_visitor.advance(STEP)
		_story.tick(STEP)
		spent += STEP
		for door_name: String in ["BackDoor", "StorageDoor"]:
			if (_level.get_node(door_name) as Door).is_open and not opened.has(door_name):
				opened.append(door_name)
	assert_has(opened, "BackDoor")
	assert_has(opened, "StorageDoor", "even the padlocked storage door")
	assert_eq(_event.state, HideEvent.State.DONE)


func test_the_visitor_ignores_a_player_stuck_in_a_spot_and_finishes() -> void:
	await _hide_in("BunkSpot")
	_player.hiding.finish()
	_event.begin()
	_run_event()
	assert_eq(_event.state, HideEvent.State.DONE)


func test_a_player_who_leaves_during_the_event_does_not_break_it() -> void:
	var second: Player = _add_player("2", 1, Vector3(-3.0, 0.5, 4.0))
	await wait_physics_frames(1)
	await _hide_in("LockerB", second)
	_event.begin()
	_run(40.0)
	second.queue_free()
	await wait_physics_frames(2)
	_run_event()
	assert_eq(_event.state, HideEvent.State.DONE)
	assert_true(_all_lamps_lit())


func test_a_stuck_visitor_is_ended_by_the_watchdog() -> void:
	_event.begin()
	var spent: float = 0.0
	while _event.is_running() and spent < 300.0:
		_visitor.halt()
		_story.tick(STEP)
		spent += STEP
	assert_eq(_event.state, HideEvent.State.DONE)
	assert_lte(spent, Ch2Rules.EVENT_MAX + Ch2Rules.EVENT_PREP + 2.0)
	assert_true(_all_lamps_lit())
	assert_false(_visitor.visible)


func test_a_solo_player_gets_the_solo_line_and_a_group_the_group_lines() -> void:
	_event.begin()
	_run_event()
	_run(10.0)
	assert_has(_heard(), "C2_SOLO_041")


func test_a_group_hears_the_group_lines_after_the_visitor() -> void:
	var second: Player = _add_player("2", 1, Vector3(-3.0, 0.5, 4.0))
	await wait_physics_frames(1)
	assert_not_null(second)
	_event.begin()
	_run_event()
	_run(12.0)
	assert_has(_heard(), "C2_GRP_040_G")
	assert_has(_heard(), "C2_GRP_041_G")
	assert_does_not_have(_heard(), "C2_SOLO_041")


func test_the_radio_goes_dead_in_the_dark_and_comes_back() -> void:
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	_event.begin()
	_run(Ch2Rules.EVENT_PREP + 1.0)
	assert_false(_radio.has_power)
	_radio._on_interacted(_player)
	assert_has(_messages, "C2_MSG_NO_POWER")
	_run_event()
	assert_true(_radio.has_power)


# ---- scares ------------------------------------------------------------------------------

func test_the_hoofbeats_come_once_when_someone_is_inside() -> void:
	_run(Ch2Rules.HOOF_AFTER + 1.0)
	assert_true(_story.hoof_done)
	assert_has(_heard(), "C2_CAP_HOOVES")


func test_the_payphone_always_rings_for_a_solo_player_and_answers_once() -> void:
	_run(Ch2Rules.PHONE_AFTER + 1.0)
	assert_true(_story.phone_ringing)
	var payphone: StoryProp = _level.get_node("Payphone") as StoryProp
	payphone._on_interacted(_player)
	assert_true(_story.phone_answered)
	assert_false(_story.phone_ringing)
	_run(30.0)
	assert_false(_story.phone_ringing, "it does not ring again")


func test_a_dead_line_is_only_a_message() -> void:
	(_level.get_node("Landline") as StoryProp)._on_interacted(_player)
	assert_has(_messages, "C2_MSG_LINE_DEAD")


# ---- the whole chapter -------------------------------------------------------------------

func test_the_whole_chapter_can_be_played_and_completes() -> void:
	_run(1.0)
	assert_true(_story.arrival_said)
	assert_eq(_book.objective_key, "C2_OBJ_PHONE")
	# the desk and the tape
	await _open_the_desk()
	await wait_process_frames(2)
	(_level.get_node("Logger") as StoryProp)._on_interacted(_player)
	_run(50.0)
	assert_true(_story.tape_heard)
	# the storage, the fuse, the radio
	(_level.get_node("Padlock") as KeyLock)._on_interacted(_player)
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	for i: int in 160:
		_radio.advance_live(STEP)
	assert_true(_radio.is_solved)
	# the locker
	_solve_the_locker()
	assert_true(_locker.is_solved)
	await _take("FlarePistol")
	assert_not_null(_player.inventory.find_item((_level.get_node("FlarePistol") as WorldItem).data))
	# a bike is not enough before the visitor has come
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	bike._on_interacted(_player)
	_player.global_position = Vector3(-4.0, 0.5, Ch2Rules.LEAVE_Z + 4.0)
	_run(1.0)
	assert_has(_messages, "C2_MSG_NOT_YET")
	assert_false(_story.is_finished)
	bike._on_interacted(_player)
	# the visitor
	_player.global_position = Vector3(-3.0, 0.5, 3.0)
	await _hide_in("DeskSpot")
	_run(Ch2Rules.EVENT_QUIET + 2.0)
	_run_event()
	assert_true(_story.is_event_done)
	_run(8.0)
	assert_eq(_book.objective_key, "C2_OBJ_FARM")
	# the ride out
	_player.hiding.finish()
	await wait_physics_frames(1)
	bike._on_interacted(_player)
	_player.global_position = Vector3(-4.0, 0.5, Ch2Rules.LEAVE_Z + 4.0)
	watch_signals(_story)
	_run(0.5)
	assert_signal_emitted(_story, "chapter_completed")
	assert_true(_story.is_finished)
	assert_eq(_director.chapter, 3)
	assert_eq(_requested, [Chapters.level_index(3)] as Array[int])


func test_the_last_rider_is_waited_for_but_not_for_ever() -> void:
	var second: Player = _add_player("2", 1, Vector3(-3.0, 0.5, 4.0))
	await wait_physics_frames(1)
	assert_not_null(second)
	_story.is_event_done = true
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	bike._on_interacted(_player)
	_player.global_position = Vector3(-4.0, 0.5, Ch2Rules.LEAVE_Z + 4.0)
	_run(5.0)
	assert_false(_story.is_finished, "one player is still at the post")
	_run(Ch2Rules.LEAVE_COUNTDOWN + 1.0)
	assert_true(_story.is_finished, "the wait ends")


func test_the_chapter_survives_a_checkpoint_round_trip() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	await _open_the_desk()
	await wait_process_frames(2)
	await _fix_the_radio_and_tune(Ch2Rules.radio_frequency(SEED))
	_story.tape_heard = true
	_story.hoof_done = true
	var snapshot: Dictionary = service.snapshot(_level, "cp2_0", Ch2Rules.SPAWN, Chapters.level_index(2))
	assert_true(SaveData.is_valid(snapshot, 8))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(snapshot)) as Dictionary
	_desk._apply_locked.rpc()
	_radio._apply_restored.rpc(false, 146.0, false)
	_story.tape_heard = false
	_story.hoof_done = false
	service.restore(_level, saved)
	await wait_physics_frames(2)
	assert_true(_desk.is_solved)
	assert_true(_radio.is_fused)
	assert_almost_eq(_radio.frequency, Ch2Rules.radio_frequency(SEED), 0.0001)
	assert_true(_story.tape_heard)
	assert_true(_story.hoof_done)
	assert_eq(_event.state, HideEvent.State.IDLE)


func test_a_restore_during_the_event_puts_the_lights_back() -> void:
	_event.begin()
	_run(Ch2Rules.EVENT_PREP + 8.0)
	assert_false(_all_lamps_lit())
	_story.set_state({"elapsed": 100.0})
	await wait_physics_frames(1)
	assert_eq(_event.state, HideEvent.State.IDLE)
	assert_true(_all_lamps_lit())
	assert_false(_visitor.visible)
