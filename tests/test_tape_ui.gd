extends GutTest
## The screens of the tape on real nodes: viewfinder lock, gallery (navigation, delete flow), upload panel, the PC and
## the police TV (`TapeScreen`: refusals, upload time, power, verdict), the playback hook.

const LAB: PackedScene = preload("res://levels/test/tape_lab.tscn")

var _lab: TapeLab
var _log: TapeLog
var _player: Player


func before_each() -> void:
	_lab = add_child_autofree(LAB.instantiate()) as TapeLab
	await wait_physics_frames(8)
	_log = _lab.tape
	_log.stills.root = "user://test_tape_ui/"
	_player = _lab.player
	_lab.put_player(Vector3.ZERO, _lab.cow.global_position)
	await wait_physics_frames(2)


func after_each() -> void:
	var dir: DirAccess = DirAccess.open("user://test_tape_ui/")
	if dir != null:
		for file: String in dir.get_files():
			dir.remove(file)
	DirAccess.remove_absolute("user://test_tape_ui/")
	CutscenePlayer.enabled = false


func _clip(category: int, quality: int) -> String:
	return _log.add_scripted_clip(category, quality, [] as Array[Image])


func _screen(mode: TapeScreen.Mode) -> TapeScreen:
	var screen: TapeScreen = TapeScreen.new()
	screen.mode = mode
	screen.seconds_per_clip = 2.0
	screen.position = Vector3(0.0, 1.0, -1.5)
	_lab.world.add_child(screen)
	return screen


# ---- viewfinder ---------------------------------------------------------------------------------------------

func test_the_focus_brackets_lock_on_a_well_filmed_cow_and_not_on_an_empty_view() -> void:
	_log.local_aim(_player, _lab.camcorder, true)
	var finder: TapeViewfinder = null
	for child: Node in _log.get_children():
		if child is TapeViewfinder:
			finder = child as TapeViewfinder
	assert_not_null(finder)
	await wait_seconds(0.5)
	assert_true(finder._locked, "the lit cow at 14 m films well")
	_lab.put_player(Vector3.ZERO, Vector3(40.0, 0.0, 5.0))
	await wait_seconds(0.5)
	assert_false(finder._locked)


## Through the camcorder the scale of the zoom is where the hand and the backpack are written.
func test_the_hand_is_not_written_over_the_scale_of_the_zoom() -> void:
	var hud: Hud = add_child_autofree((load("res://ui/hud/hud.tscn") as PackedScene).instantiate()) as Hud
	var hand: Control = hud.get_node(^"%Slots") as Control
	await wait_process_frames(2)
	assert_true(hand.visible)
	_log.local_aim(_player, _lab.camcorder, true)
	await wait_process_frames(2)
	assert_true(_log.view_is_up())
	assert_false(hand.visible)
	_log.local_aim(_player, _lab.camcorder, false)
	await wait_seconds(0.6)
	assert_true(hand.visible)


func test_low_light_shows_for_a_dark_subject() -> void:
	_lab.set_lamp(false)
	_log.local_aim(_player, _lab.camcorder, true)
	await wait_seconds(0.5)
	var finder: TapeViewfinder = null
	for child: Node in _log.get_children():
		if child is TapeViewfinder:
			finder = child as TapeViewfinder
	assert_true(finder._dark)
	assert_false(finder._locked, "0.3 of 0.9 is below the lock")


# ---- gallery ------------------------------------------------------------------------------------------------

func test_the_gallery_walks_the_tape_and_closes() -> void:
	var first: String = _clip(Filmable.Category.ARMAN_TAPE, 35)
	var second: String = _clip(Filmable.Category.ZORKA, 80)
	var gallery: TapeGallery = TapeGallery.new()
	_log.add_child(gallery)
	gallery.open(_player, _lab.camcorder, _log)
	assert_true(gallery.is_open())
	assert_true(_player.input_locked)
	assert_eq(gallery.index, 1, "the newest first")
	assert_eq(str(gallery.current_clip()["uid"]), second)
	gallery.step(-1)
	assert_eq(str(gallery.current_clip()["uid"]), first)
	gallery.step(-1)
	assert_eq(gallery.index, 0, "stays at the start")
	gallery.step(5)
	assert_eq(gallery.index, 1)
	gallery.press()
	gallery.release()
	assert_false(gallery.is_open(), "a tap closes")
	assert_false(_player.input_locked)


func test_the_delete_flow_asks_twice() -> void:
	_clip(Filmable.Category.ARMAN_TAPE, 35)
	_lab.put_player(Vector3.ZERO, _lab.cow.global_position)
	_log.host_view(1, true)
	_log.host_record(1, true)
	for _i: int in 15:
		_log._host_tick(0.2)
	_log.end_recording(1)
	assert_eq(_log.clips().size(), 2)
	var gallery: TapeGallery = TapeGallery.new()
	_log.add_child(gallery)
	gallery.open(_player, _lab.camcorder, _log)
	gallery.press()
	gallery._process(1.1)
	assert_true(gallery.armed, "first hold: Delete?")
	gallery.release()
	assert_true(gallery.is_open())
	assert_eq(_log.clips().size(), 2)
	gallery.press()
	gallery._process(1.1)
	assert_false(gallery.armed)
	assert_eq(_log.clips().size(), 1, "second hold deletes")
	gallery.release()


func test_a_tap_cancels_the_question_and_armans_tape_cannot_be_deleted() -> void:
	_clip(Filmable.Category.ARMAN_TAPE, 35)
	var gallery: TapeGallery = TapeGallery.new()
	_log.add_child(gallery)
	gallery.open(_player, _lab.camcorder, _log)
	gallery.press()
	gallery._process(1.1)
	assert_false(gallery.armed, "his tape is never offered for deletion")
	gallery.release()
	gallery.close()
	var mine: String = _clip(Filmable.Category.ZORKA, 50)
	var other: TapeGallery = TapeGallery.new()
	_log.add_child(other)
	other.open(_player, _lab.camcorder, _log)
	other.armed = true
	other.press()
	other.release()
	assert_false(other.armed)
	assert_true(other.is_open(), "the tap only cancelled the question")
	assert_false(_log.clip_of(mine).is_empty())


func test_the_gallery_closes_when_the_item_leaves_the_hands() -> void:
	var gallery: TapeGallery = TapeGallery.new()
	_log.add_child(gallery)
	gallery.open(_player, _lab.camcorder, _log)
	_lab.camcorder.release(_player.global_position + Vector3(0.0, 0.5, -0.6), Vector3.ZERO)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_false(gallery.is_open())
	assert_false(_player.input_locked)


func test_stars_follow_quality() -> void:
	assert_eq(TapeGallery.stars_for(0), 0)
	assert_eq(TapeGallery.stars_for(1), 1)
	assert_eq(TapeGallery.stars_for(35), 2)
	assert_eq(TapeGallery.stars_for(80), 4)
	assert_eq(TapeGallery.stars_for(81), 5)
	assert_eq(TapeGallery.stars_for(100), 5)


# ---- upload panel -------------------------------------------------------------------------------------------

func test_the_upload_panel_ticks_at_most_four_and_sends() -> void:
	for index: int in 6:
		_clip(Filmable.Category.ZORKA, 10 + index)
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	var panel: TapeUploadPanel = TapeUploadPanel.new()
	_log.add_child(panel)
	panel.open(_log, screen)
	assert_false(panel.can_send(), "nothing ticked")
	assert_false(panel.send())
	for row: int in 4:
		assert_true(panel.toggle(row))
	assert_false(panel.toggle(4), "a fifth is refused")
	assert_true(panel.toggle(0), "un-tick")
	assert_true(panel.toggle(4))
	assert_false(panel.toggle(99))
	var sent: Array = []
	panel.send_requested.connect(func(uids: Array[String]) -> void: sent.append_array(uids))
	assert_true(panel.send())
	assert_eq(sent.size(), 4)
	assert_false(panel.is_open())


# ---- the PC and the TV ---------------------------------------------------------------------------------------

func test_connect_refusals() -> void:
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	assert_eq(screen.connect_refusal(_player), TapeScreen.MSG_EMPTY_TAPE)
	_clip(Filmable.Category.ZORKA, 80)
	assert_eq(screen.connect_refusal(_player), "")
	screen.power_check = func() -> bool: return false
	assert_eq(screen.connect_refusal(_player), TapeScreen.MSG_NO_POWER)
	screen.power_check = Callable()
	_player.set_dead(true)
	assert_eq(screen.connect_refusal(_player), TapeScreen.MSG_NEED_CAMERA)
	_player.set_dead(false)
	_player.inventory.raise_strap(false)
	assert_eq(screen.connect_refusal(_player), "", "on its strap is enough")
	_lab.camcorder.release(_player.global_position, Vector3.ZERO)
	assert_eq(screen.connect_refusal(_player), TapeScreen.MSG_NEED_CAMERA)


func test_an_upload_takes_the_time_of_its_clips_and_reports_the_verdict() -> void:
	var cow: String = _clip(Filmable.Category.ZORKA, 80)
	var arman: String = _clip(Filmable.Category.ARMAN_TAPE, 35)
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	watch_signals(screen)
	assert_eq(screen.start_upload(1, [cow, arman]), "")
	assert_true(screen.is_busy())
	assert_eq(screen.start_upload(1, [cow]), TapeScreen.MSG_BUSY, "a second request while busy")
	screen._process(3.9)
	assert_true(screen.is_busy(), "2 clips x 2 s = 4 s")
	assert_between(screen.fraction, 0.0, 1.0)
	screen._process(0.2)
	assert_false(screen.is_busy())
	assert_signal_emitted_with_parameters(screen, "upload_done", [[cow, arman] as Array[String], true])


func test_a_weak_upload_does_not_convince() -> void:
	var arman: String = _clip(Filmable.Category.ARMAN_TAPE, 35)
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	watch_signals(screen)
	screen.start_upload(1, [arman])
	screen._process(2.1)
	assert_signal_emitted_with_parameters(screen, "upload_done", [[arman] as Array[String], false])


func test_without_power_the_upload_waits_and_goes_on_when_it_returns() -> void:
	var cow: String = _clip(Filmable.Category.ZORKA, 80)
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	var power: Array[bool] = [true]
	screen.power_check = func() -> bool: return power[0]
	assert_eq(screen.start_upload(1, [cow]), "")
	screen._process(1.0)
	power[0] = false
	screen._process(5.0)
	assert_true(screen.is_busy(), "no power: no progress")
	power[0] = true
	screen._process(1.1)
	assert_false(screen.is_busy())


func test_upload_requests_are_validated() -> void:
	var cow: String = _clip(Filmable.Category.ZORKA, 80)
	var screen: TapeScreen = _screen(TapeScreen.Mode.UPLOAD_PC)
	assert_ne(screen.start_upload(1, []), "", "nothing ticked")
	assert_ne(screen.start_upload(1, [cow, cow]), "", "a clip twice")
	assert_ne(screen.start_upload(1, ["deadbeef"]), "", "no such clip")
	assert_ne(screen.start_upload(1, ["../../x"]), "", "not a uid")
	assert_ne(screen.start_upload(1, [cow, "0000000a", "0000000b", "0000000c", "0000000d"]), "", "more than four")
	assert_ne(screen.start_upload(9, [cow]), "", "no such player")
	_lab.put_player(Vector3(0.0, 0.05, 30.0), Vector3.ZERO)
	assert_ne(screen.start_upload(1, [cow]), "", "too far from the PC")
	assert_false(screen.is_busy())
	var tv: TapeScreen = _screen(TapeScreen.Mode.POLICE_TV)
	_lab.put_player(Vector3.ZERO, _lab.cow.global_position)
	assert_ne(tv.start_upload(1, [cow]), "", "a TV takes no uploads")


func test_the_police_tv_shows_the_best_four_without_cutscenes() -> void:
	var uids: Array[String] = []
	for index: int in 6:
		uids.append(_clip(Filmable.Category.ZORKA, 10 + index * 10))
	var tv: TapeScreen = _screen(TapeScreen.Mode.POLICE_TV)
	watch_signals(tv)
	CutscenePlayer.enabled = false
	tv._on_interacted(_player)
	assert_signal_emitted(tv, "shown")
	var shown: Array = get_signal_parameters(tv, "shown")[0]
	assert_eq(shown, _log.top_uids(4))
	assert_eq(shown.size(), 4)
	assert_false(tv.is_busy())


func test_the_police_tv_plays_the_scene_and_reports_when_it_ends() -> void:
	_clip(Filmable.Category.ZORKA, 80)
	var tv: TapeScreen = _screen(TapeScreen.Mode.POLICE_TV)
	watch_signals(tv)
	CutscenePlayer.enabled = true
	tv._on_interacted(_player)
	assert_true(tv.is_busy())
	assert_signal_not_emitted(tv, "shown")
	tv._on_interacted(_player)
	assert_signal_not_emitted(tv, "shown", "a second hold is refused while it plays")
	var scenes: CutscenePlayer = _lab.world.get_node(^"Cutscenes") as CutscenePlayer
	assert_true(scenes.is_running)
	assert_eq(scenes.scene_id, TapePlayback.SCENE)
	scenes.force_skip()
	await wait_process_frames(2)
	assert_signal_emitted(tv, "shown")
	assert_false(tv.is_busy())


func test_the_playback_view_follows_the_cutscene() -> void:
	var scenes: CutscenePlayer = CutscenePlayer.ensure(_lab.world)
	TapePlayback.attach(scenes, _log)
	CutscenePlayer.enabled = true
	var first: String = _clip(Filmable.Category.ZORKA, 80)
	assert_true(scenes.play(TapePlayback.SCENE, {"uids": [first]}))
	await wait_process_frames(2)
	var view: TapePlaybackView = null
	for child: Node in _log.get_children():
		if child is TapePlaybackView:
			view = child as TapePlaybackView
	assert_not_null(view)
	assert_eq(view.uids, [first] as Array[String])
	scenes.force_skip()
	await wait_process_frames(3)
	assert_false(is_instance_valid(view) and not view.is_queued_for_deletion())
