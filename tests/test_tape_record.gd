extends GutTest
## The recording chain on real nodes (the tape lab: a Player with the camcorder, a Filmable cow 14 m away under a lamp):
## the host's request rules, 5 Hz sampling, the clip in the flag, stills, stop on death / drop, battery, cap, phone.

const LAB: PackedScene = preload("res://levels/test/tape_lab.tscn")
const TEMP: String = "user://test_tape_record/"

var _lab: TapeLab
var _log: TapeLog
var _player: Player


func before_each() -> void:
	_lab = add_child_autofree(LAB.instantiate()) as TapeLab
	await wait_physics_frames(8)
	_log = _lab.tape
	_log.stills.root = TEMP
	_player = _lab.player
	_lab.put_player(Vector3.ZERO, _lab.cow.global_position)
	await wait_physics_frames(2)


func after_each() -> void:
	var dir: DirAccess = DirAccess.open(TEMP)
	if dir != null:
		for file: String in dir.get_files():
			dir.remove(file)
	DirAccess.remove_absolute(TEMP)
	ItemTools.clear()
	ItemTools.register_defaults()


## Runs `count` host samples without waiting for real time.
func _tick(count: int) -> void:
	for _i: int in count:
		_log._host_tick(0.2)


func _film(seconds: float) -> void:
	_log.host_view(1, true)
	assert_eq(_log.host_record(1, true), "")
	_tick(int(seconds / 0.2))
	_log.end_recording(1)


func test_the_player_holds_the_camcorder_and_the_handler_is_registered() -> void:
	assert_eq(TapeLog.held_tool(_player), ItemData.Tool.CAMCORDER)
	assert_true(ItemTools.handler_for(ItemData.Tool.CAMCORDER) is CamcorderTool)
	assert_true(CutsceneLibrary.is_registered(TapePlayback.SCENE))


func test_five_seconds_on_a_lit_cow_at_14_m_make_a_clip_in_the_expected_band() -> void:
	_film(5.0)
	var clips: Array[Dictionary] = _log.clips()
	assert_eq(clips.size(), 1)
	var clip: Dictionary = clips[0]
	assert_eq(clip["best"], "ZORKA")
	# fill 0.233 -> size 0.92, framing 1, 3 rays, lit, steady: quality about 90
	assert_between(int(clip["quality"]), 85, 95)
	assert_eq(clip["device"], "cam")
	assert_eq(clip["by"], "CHAR_TIMUR")
	assert_between(float(clip["duration"]), 4.8, 5.2)
	assert_eq(SaveData.clean_clip(clip), clip, "the clip passes the save validation unchanged")


func test_zoom_makes_a_far_cow_good() -> void:
	_lab.put_player(Vector3(0.0, 0.05, 20.0), _lab.cow.global_position)
	await wait_physics_frames(2)
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(15)
	var wide: int = _log._recordings[1].scores().get("ZORKA", 0)
	_log.end_recording(1)
	_log.host_zoom(1, 1)
	_log.host_zoom(1, 1)
	_log.host_zoom(1, 1)
	assert_eq(_log.camera.zoom(), 3.0)
	_log.host_record(1, true)
	_tick(15)
	var zoomed: int = _log._recordings[1].scores().get("ZORKA", 0)
	_log.end_recording(1)
	assert_gt(zoomed, wide, "34 m away: 1x %d, 3x %d" % [wide, zoomed])


func test_a_dark_cow_scores_a_third_and_nightshot_helps_only_close() -> void:
	_lab.set_lamp(false)
	_film(3.0)
	var dark: int = int(_log.clips()[0]["quality"])
	assert_between(dark, 24, 30, "x 0.3")
	_lab.put_player(Vector3(0.0, 0.05, -7.0), _lab.cow.global_position)
	await wait_physics_frames(2)
	_log.host_night(1)
	assert_true(_log.camera.night_shot)
	_film(3.0)
	var night: int = int(_log.clips()[1]["quality"])
	assert_gt(night, dark, "NightShot 0.8 within 8 m")


func test_a_wall_between_lowers_visibility() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(10.0, 1.0, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 0.5, -6.0)
	_lab.world.add_child(wall)
	await wait_physics_frames(2)
	_film(5.0)
	var clips: Array[Dictionary] = _log.clips()
	# the low wall hides the bottom ray of three
	assert_between(int(clips[0]["quality"]), 55, 66, "2/3 visible")


func test_nothing_in_frame_is_not_kept_and_the_player_is_told() -> void:
	_lab.put_player(Vector3.ZERO, Vector3(30.0, 0.0, 10.0))
	await wait_physics_frames(2)
	watch_signals(_player)
	_film(3.0)
	assert_eq(_log.clips().size(), 0)
	assert_signal_emitted_with_parameters(_player, "message_requested", [TapeLog.MSG_EMPTY])


func test_the_viewfinder_must_be_up_to_score() -> void:
	assert_eq(_log.host_record(1, true), "")
	_tick(15)
	_log.end_recording(1)
	assert_eq(_log.clips().size(), 0, "a camera hanging at the side films nothing")


func test_shaking_the_view_lowers_stability() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	for index: int in 15:
		_lab.put_player(Vector3.ZERO, _lab.cow.global_position + Vector3(4.0 if index % 2 == 0 else -4.0, 0.0, 0.0))
		await wait_process_frames(2)
		_log._host_tick(0.2)
	var shaky: int = _log._recordings[1].scores().get("ZORKA", 0)
	_log.end_recording(1)
	assert_lt(shaky, 50)


func test_the_action_window_gives_the_bonus() -> void:
	_lab.cow.category = Filmable.Category.ZORKA_ATTACK
	_lab.cow.action_until = Time.get_ticks_msec() / 1000.0 + 60.0
	_film(5.0)
	assert_eq(_log.clips()[0]["best"], "ZORKA_ATTACK")
	assert_gt(int(_log.clips()[0]["quality"]), 99, "0.9 x 1.3 capped at 100")


func test_requests_are_refused_for_a_dead_unarmed_or_driving_player() -> void:
	_player.set_dead(true)
	assert_eq(_log.host_record(1, true), "", "a dead player: nothing happens")
	assert_false(_log._recordings.has(1))
	_player.set_dead(false)
	_player.inventory.ask_put_away()
	await wait_physics_frames(2)
	assert_eq(_log.host_record(1, true, true), TapeLog.MSG_NOT_HELD, "a phone is not in the hands")
	assert_eq(_log.host_record(7, true), "", "nobody owns peer 7")
	assert_false(_log.host_zoom(7, 1))
	assert_false(_log.host_night(7))


func test_a_driver_cannot_film_but_a_passenger_can() -> void:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	_lab.world.add_child(car)
	await wait_physics_frames(2)
	car.occupants[0] = 1
	assert_eq(_log.host_record(1, true), TapeLog.MSG_DRIVING)
	car.occupants[0] = 0
	car.occupants[1] = 1
	assert_eq(_log.host_record(1, true), "", "seat 1")
	assert_true(_log._recordings.has(1))
	_log.end_recording(1)


func test_an_empty_battery_refuses_but_use_alone_never_empties_it() -> void:
	_log.camera.battery = 0.0
	assert_eq(_log.host_record(1, true), TapeLog.MSG_NO_BATTERY, "only the story takes it down to nothing")
	_log.camera.battery = CamState.LOWEST_BATTERY + 2.0 / CamState.RECORD_SECONDS
	_log.host_view(1, true)
	assert_eq(_log.host_record(1, true), "")
	_tick(15)
	assert_true(_log._recordings.has(1))
	assert_almost_eq(_log.camera.battery, CamState.LOWEST_BATTERY, 0.0001, "there are no batteries to find on the maps")


func test_the_battery_drains_while_recording_and_charges_on_a_powered_dock() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	for _i: int in 10:
		_log._tick_camera(1.0)
	assert_almost_eq(_log.camera.battery, 1.0 - 10.0 / 1200.0, 0.0001)
	_log.end_recording(1)
	_log.host_view(1, false)
	var dock: TapeDock = TapeDock.new()
	_lab.world.add_child(dock)
	dock.global_position = _lab.camcorder.global_position
	await wait_physics_frames(1)
	var before: float = _log.camera.battery
	_log._tick_camera(10.0)
	assert_almost_eq(_log.camera.battery, minf(before + 0.1, 1.0), 0.0001, "+1 % a second")
	dock.powered = false
	before = _log.camera.battery
	_log._tick_camera(10.0)
	assert_eq(_log.camera.battery, before, "no power, no charge")


func test_the_cap_of_24_clips() -> void:
	var list: Array = []
	for index: int in TapeLog.MAX_CLIPS:
		list.append({"uid": "%08x" % index, "chapter": 1, "by": "x", "device": "cam", "at": 1, "duration": 3.0, "scores": {"ZORKA": 10}, "best": "ZORKA", "quality": 10, "stills": 0})
	ChapterDirector.current.set_flag(&"tape", list)
	assert_eq(_log.host_record(1, true), TapeLog.MSG_FULL)


func test_death_ends_the_recording_and_keeps_the_clip() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(15)
	_player.set_dead(true)
	_tick(1)
	assert_false(_log._recordings.has(1))
	assert_eq(_log.recording_peer, 0)
	assert_eq(_log.clips().size(), 1)
	_player.set_dead(false)


func test_dropping_the_camcorder_ends_the_recording() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(10)
	_lab.camcorder.release(_player.global_position + Vector3(0.0, 0.5, -0.6), Vector3.ZERO)
	await wait_physics_frames(2)
	_tick(1)
	assert_false(_log._recordings.has(1))
	assert_eq(_log.clips().size(), 1)


func test_a_player_who_leaves_ends_the_recording() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(10)
	_log._on_peer_left(1)
	assert_false(_log._recordings.has(1))
	assert_eq(_log.clips().size(), 1)


func test_stills_from_the_owner_are_checked_stored_and_counted() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(10)
	var uid: String = _log._recordings[1].uid
	var good: Image = Image.create(160, 120, false, Image.FORMAT_RGB8)
	good.fill(Color(0.5, 0.2, 0.2))
	var pngs: Array = [good.save_png_to_buffer(), PackedByteArray([1, 2]), good.save_png_to_buffer(), PackedByteArray()]
	assert_eq(_log.host_stills(1, uid, pngs), -1, "nothing pending yet: the recording is still running")
	_log.end_recording(1)
	assert_eq(_log.host_stills(2, uid, pngs), -1, "somebody else's clip")
	assert_eq(_log.clips().size(), 1, "headless: the owner had nothing to send, so the clip is in already")
	_log._pending[uid] = {"clip": _log.clips()[0], "peer": 1, "wait": 3.0}
	assert_eq(_log.host_stills(1, uid, pngs), 2, "two good ones of four")
	assert_eq(_log.stills.count(uid), 2)


func test_a_missing_stills_message_does_not_lose_the_clip() -> void:
	_log.host_view(1, true)
	_log.host_record(1, true)
	_tick(10)
	var recording: TapeRecording = _log._recordings[1]
	_log._recordings.erase(1)
	_log._pending[recording.uid] = {"clip": recording.to_clip(0), "peer": 1, "wait": 3.0}
	_log._tick_pending(2.0)
	assert_eq(_log.clips().size(), 0)
	_log._tick_pending(1.5)
	assert_eq(_log.clips().size(), 1, "after the wait the clip is added without stills")


func test_the_tape_survives_a_save_round_trip_and_orphan_stills_go() -> void:
	_film(3.0)
	var uid: String = str(_log.clips()[0]["uid"])
	_log.stills.put(uid, 0, TapeStills.encode(Image.create(160, 120, false, Image.FORMAT_RGB8)))
	_log.stills.write_files(uid)
	var saved: Dictionary = ChapterDirector.current.snapshot()
	var json: Variant = JSON.parse_string(JSON.stringify(saved))
	ChapterDirector.current.restore({"chapter": 1, "story": json["story"]})
	assert_eq(_log.clips().size(), 1)
	assert_eq(str(_log.clips()[0]["uid"]), uid)
	ChapterDirector.current.restore({"chapter": 1, "story": {}})
	assert_eq(_log.clips().size(), 0)
	assert_false(FileAccess.file_exists(TEMP + "%s_0.png" % uid), "the stills of a clip that left the tape are deleted")


func test_deleting_a_clip_needs_the_camcorder_and_spares_armans_tape() -> void:
	var arman: String = _log.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, [] as Array[Image])
	_film(3.0)
	var mine: String = str(_log.clips()[1]["uid"])
	assert_false(_log.host_delete(1, arman), "Arman's tape stays")
	assert_false(_log.host_delete(7, mine), "not a player")
	assert_true(_log.host_delete(1, mine))
	assert_eq(_log.clips().size(), 1)
	assert_false(_log.host_delete(1, "deadbeef"))


func test_a_scripted_clip_keeps_its_stills() -> void:
	var image: Image = Image.create(320, 200, false, Image.FORMAT_RGB8)
	image.fill(Color(0.3, 0.3, 0.5))
	var uid: String = _log.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, [image, image, image, image] as Array[Image])
	assert_eq(int(_log.clip_of(uid)["stills"]), 4)
	assert_not_null(_log.still_texture(uid, 2))
	assert_true(FileAccess.file_exists(TEMP + "%s_3.png" % uid))


func test_phone_clips_are_limited_to_four_per_phone() -> void:
	var phone: ItemData = (load("res://game/items/data/phone.tres") as ItemData).duplicate() as ItemData
	phone.tool = TapeLog.PHONE_TOOL as ItemData.Tool
	var item: WorldItem = load("res://game/items/world_item.tscn").instantiate() as WorldItem
	item.data = phone
	item.position = Vector3(0.0, 0.3, -0.5)
	_lab.world.add_child(item)
	await wait_physics_frames(2)
	_player.inventory.pick_up(item)
	_player.inventory.ask_take_out(item)
	await wait_physics_frames(3)
	assert_eq(TapeLog.held_tool(_player), TapeLog.PHONE_TOOL)
	for index: int in TapeLog.PHONE_MAX_CLIPS:
		_log.host_view(1, true)
		assert_eq(_log.host_record(1, true, true), "", "clip %d" % index)
		_tick(10)
		_log.end_recording(1)
	assert_eq(_log.clips().size(), 4)
	assert_eq(str(_log.clips()[0]["device"]), "phone")
	assert_lt(int(_log.clips()[0]["quality"]), 40, "x 0.4")
	assert_eq(_log.host_record(1, true, true), TapeLog.MSG_PHONE_FULL)


func test_a_phone_recording_stops_after_fifteen_seconds() -> void:
	var phone: ItemData = (load("res://game/items/data/phone.tres") as ItemData).duplicate() as ItemData
	phone.tool = TapeLog.PHONE_TOOL as ItemData.Tool
	var item: WorldItem = load("res://game/items/world_item.tscn").instantiate() as WorldItem
	item.data = phone
	item.position = Vector3(0.0, 0.3, -0.5)
	_lab.world.add_child(item)
	await wait_physics_frames(2)
	_player.inventory.pick_up(item)
	_player.inventory.ask_take_out(item)
	await wait_physics_frames(3)
	_log.host_view(1, true)
	_log.host_record(1, true, true)
	_tick(90)
	assert_false(_log._recordings.has(1))
	assert_lte(float(_log.clips()[0]["duration"]), 15.2)


func test_the_camcorder_handler_asks_the_host_through_the_log() -> void:
	var handler: CamcorderTool = ItemTools.handler_for(ItemData.Tool.CAMCORDER) as CamcorderTool
	_log.local_aim(_player, _lab.camcorder, true)
	await wait_process_frames(2)
	assert_true(_log.view_is_up())
	assert_between(_player.fov_override, 38.0, 39.0, "1x: the vertical field of a 50 degree 4:3 frame")
	handler.secondary(_player, _lab.camcorder, ItemTools.ZOOM_IN)
	assert_eq(_log.camera.zoom(), 1.5)
	handler.aim_changed(_player, _lab.camcorder, true)
	assert_eq(_log.camera.zoom_index, 2, "the right button is a step nearer")
	for press: int in ClipScorer.ZOOM_STEPS.size() - 2:
		handler.aim_changed(_player, _lab.camcorder, true)
	assert_eq(_log.camera.zoom_index, 0, "and round again")
	handler.secondary(_player, _lab.camcorder, ItemTools.CAMERA_MODE)
	assert_true(_log.camera.night_shot)
	_log.local_aim(_player, _lab.camcorder, false)
	await wait_process_frames(2)
	assert_false(_log.view_is_up())
	assert_false(_log.camera.night_shot, "NightShot goes out with the picture")
	assert_eq(_player.fov_override, 0.0)


## There is no button for it: up at the eyes it films what is worth it (the script of 2026-12-25 v23).
func test_it_records_by_itself_while_the_cow_is_in_the_picture() -> void:
	_log.films_by_itself = true
	_tick(5)
	assert_false(_log.is_recording(), "not while it hangs")
	_log.host_view(1, true)
	_tick(20)
	assert_true(_log.is_recording())
	_lab.put_player(Vector3.ZERO, Vector3(40.0, 0.0, 5.0))
	await wait_physics_frames(2)
	_tick(20)
	assert_false(_log.is_recording(), "nothing there any more")
	assert_eq(_log.clips().size(), 1)
	var monster: Node3D = Node3D.new()
	monster.add_to_group(&"monsters")
	_lab.world.add_child(monster)
	monster.global_position = _player.global_position - _player.global_basis.z * 12.0
	_tick(3)
	assert_true(_log.is_recording(), "one of them stands there")
	_log.host_view(1, false)
	assert_false(_log.is_recording(), "lowered: it ends at once")


func test_a_full_tape_gives_up_its_poorest_clip_but_never_armans() -> void:
	_log.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 1, [] as Array[Image])
	var poorest: String = _log.add_scripted_clip(Filmable.Category.ZORKA, 2, [] as Array[Image])
	for index: int in TapeLog.MAX_CLIPS - 2:
		_log.add_scripted_clip(Filmable.Category.ZORKA, 50, [] as Array[Image])
	var list: Array[Dictionary] = _log.clips()
	for clip: Dictionary in list.slice(1):
		clip["by"] = "CHAR_TIMUR"
	ChapterDirector.current.set_flag(TapeLog.FLAG, list)
	_log.films_by_itself = true
	_log.host_view(1, true)
	_tick(2)
	assert_true(_log.is_recording())
	assert_true(_log.clip_of(poorest).is_empty())
	assert_eq(_log.clips().size(), TapeLog.MAX_CLIPS - 1)


func test_night_vision_runs_empty_rests_and_fills_again() -> void:
	var camera: CamState = CamState.new()
	camera.viewfinder_up = true
	camera.night_shot = true
	assert_false(camera.tick_night(CamState.NIGHT_SECONDS - 0.5))
	assert_true(camera.tick_night(1.0), "24 seconds")
	assert_false(camera.night_shot)
	assert_false(camera.can_see_by_night())
	camera.tick_night(CamState.NIGHT_REST)
	assert_false(camera.can_see_by_night(), "rested, but empty")
	camera.tick_night(CamState.NIGHT_REFILL * 0.5)
	assert_true(camera.can_see_by_night())
	assert_almost_eq(camera.night_charge, 0.5, 0.01)


func test_the_viewfinder_cannot_be_up_while_sprinting_climbing_or_driving() -> void:
	assert_true(_log.can_raise(_player))
	_player.is_sprinting = true
	assert_false(_log.can_raise(_player))
	_player.is_sprinting = false
	_player.is_climbing = true
	assert_false(_log.can_raise(_player))
	_player.is_climbing = false
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	_lab.world.add_child(car)
	_player.vehicle = car
	_player.seat = 0
	assert_false(_log.can_raise(_player), "the driver")
	_player.seat = 1
	assert_true(_log.can_raise(_player), "a passenger may film")
	_player.vehicle = null
	_player.set_dead(true)
	assert_false(_log.can_raise(_player))
	_player.set_dead(false)


func test_the_viewfinder_drops_when_the_view_may_not_be_up_and_returns_after() -> void:
	_log.local_aim(_player, _lab.camcorder, true)
	await wait_process_frames(2)
	assert_true(_log.view_is_up())
	_player.set_dead(true)
	await wait_process_frames(2)
	assert_false(_log.view_is_up())
	_player.set_dead(false)
	await wait_process_frames(2)
	assert_true(_log.view_is_up(), "back while the button is still held")
