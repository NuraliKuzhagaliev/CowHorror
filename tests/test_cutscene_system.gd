extends GutTest
## The cutscene system (game/cutscene/): the step runner, the skip rule, locking and giving back the
## stage, cleanup, and that every peer builds the same scene.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(Node3D.new())
	# The flashlight prop of chapter 1, which the scene of Arman's loss toggles.
	var torch: Node3D = Node3D.new()
	torch.name = "PropFlashlight"
	_level.add_child(torch)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(3.0, 0.5, 4.0)
	_level.add_child(_player)
	await wait_physics_frames(2)


func _make() -> CutscenePlayer:
	return CutscenePlayer.ensure(_level)


## A small scene for the player tests: camera, line, fade, figure.
func _scene() -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(&"test")
	s.camera(Vector3(0.0, 2.0, 5.0), Vector3.ZERO, 0.0, 50.0)
	s.fade(1.0, 0.0)
	s.at(0.2).subtitle("C1_SPK_ARMAN", "C1_ARM_016", 1.0)
	s.at(0.3).spawn(&"man", &"arman", Vector3(0.0, 0.0, -3.0))
	s.at(0.6)
	return s


# ---- the script and the runner (no nodes) --------------------------------------------------

func test_a_script_places_steps_at_the_cursor() -> void:
	var s: CutsceneScript = CutsceneScript.new(&"x")
	s.camera(Vector3.ZERO, Vector3.FORWARD).wait(1.5).fade(1.0, 0.5).wait(2.0)
	assert_eq(s.steps.size(), 2)
	assert_eq(s.steps[0].at, 0.0)
	assert_eq(s.steps[1].at, 1.5)
	assert_almost_eq(s.duration(), 3.5, 0.0001, "the cursor after the last wait ends the scene")


func test_the_duration_covers_a_long_last_step() -> void:
	var s: CutsceneScript = CutsceneScript.new(&"x")
	s.at(1.0).camera(Vector3.ZERO, Vector3.FORWARD, 6.0)
	assert_almost_eq(s.duration(), 7.0, 0.0001)


func test_the_runner_fires_each_step_once_in_time_order() -> void:
	var s: CutsceneScript = CutsceneScript.new(&"x")
	s.at(2.0).fade(1.0, 1.0)
	s.at(0.5).camera(Vector3.ZERO, Vector3.FORWARD)
	s.at(0.5).subtitle("A", "B", 1.0)
	var runner: CutsceneRunner = CutsceneRunner.new(s)
	assert_eq(runner.advance(0.4).size(), 0)
	var first: Array[CutsceneStep] = runner.advance(0.2)
	assert_eq(first.size(), 2)
	assert_eq(first[0].kind, CutsceneStep.CAMERA, "ties keep the written order")
	assert_eq(first[1].kind, CutsceneStep.SUBTITLE)
	assert_eq(runner.advance(0.2).size(), 0, "nothing fires twice")
	assert_eq(runner.advance(5.0).size(), 1)
	assert_true(runner.is_done())
	assert_eq(runner.advance(1.0).size(), 0)


func test_a_big_frame_does_not_lose_steps() -> void:
	var s: CutsceneScript = CutsceneScript.new(&"x")
	for index: int in 10:
		s.at(float(index)).fade(0.0, 0.0)
	var runner: CutsceneRunner = CutsceneRunner.new(s)
	assert_eq(runner.advance(100.0).size(), 10)


func test_a_scene_with_nothing_in_it_ends_at_once() -> void:
	var runner: CutsceneRunner = CutsceneRunner.new(CutsceneScript.new(&"empty"))
	runner.advance(0.0)
	assert_true(runner.is_done())


func test_a_skip_returns_only_the_steps_that_must_still_run() -> void:
	var s: CutsceneScript = CutsceneScript.new(&"x")
	s.at(1.0).subtitle("A", "B", 1.0)
	s.at(2.0).world("N", "visible", true)
	s.at(3.0).npc(&"m", &"free")
	s.at(4.0).camera(Vector3.ZERO, Vector3.FORWARD)
	var runner: CutsceneRunner = CutsceneRunner.new(s)
	runner.advance(1.5)
	var rest: Array[CutsceneStep] = runner.skip()
	assert_eq(rest.size(), 2, "the world change and the figure's removal")
	assert_eq(rest[0].kind, CutsceneStep.WORLD)
	assert_eq(rest[1].kind, CutsceneStep.NPC)
	assert_true(runner.is_done())
	assert_true(runner.skipped)
	assert_eq(runner.skip().size(), 0, "a second skip does nothing")


# ---- the skip rule -----------------------------------------------------------------------

func test_the_scene_is_skipped_only_when_every_player_holds_the_key() -> void:
	var holders: Dictionary = {}
	assert_false(CutscenePlayer.all_hold(holders, [1] as Array[int]))
	holders[1] = true
	assert_true(CutscenePlayer.all_hold(holders, [1] as Array[int]), "solo: the one player")
	assert_false(CutscenePlayer.all_hold(holders, [1, 7, 9] as Array[int]), "two peers still do not hold")
	holders[7] = true
	assert_false(CutscenePlayer.all_hold(holders, [1, 7, 9] as Array[int]))
	holders[9] = true
	assert_true(CutscenePlayer.all_hold(holders, [1, 7, 9] as Array[int]))
	assert_false(CutscenePlayer.all_hold(holders, [] as Array[int]), "nobody at all is not everybody")


func test_the_key_must_be_held_without_a_break() -> void:
	var held: float = 0.0
	held = CutscenePlayer.next_hold(held, true, 0.5)
	held = CutscenePlayer.next_hold(held, true, 0.5)
	assert_almost_eq(held, 1.0, 0.0001)
	assert_eq(CutscenePlayer.next_hold(held, false, 0.1), 0.0, "letting go starts over")
	assert_lt(CutscenePlayer.next_hold(0.0, true, 0.1), CutscenePlayer.HOLD_SECONDS)


func test_the_host_skips_when_the_only_player_holds() -> void:
	var cutscenes: CutscenePlayer = _make()
	assert_true(cutscenes.start_local(&"ch1_opening"))
	cutscenes._set_holder(1, true)
	assert_false(cutscenes.is_running, "the host alone in the session: everybody holds")
	assert_eq(CutscenePlayer.running_count, 0)


func test_a_scene_that_cannot_be_skipped_ignores_the_holders() -> void:
	var cutscenes: CutscenePlayer = _make()
	assert_true(cutscenes.start_local(&"ch1_to_ch2", {"origin": Vector3.ZERO}))
	cutscenes._set_holder(1, true)
	assert_true(cutscenes.is_running)
	cutscenes.cancel()


func test_the_host_can_end_a_scene_for_everybody() -> void:
	var cutscenes: CutscenePlayer = _make()
	watch_signals(cutscenes)
	assert_true(cutscenes.play(&"ch1_opening"))
	assert_true(cutscenes.is_running)
	cutscenes.force_skip()
	assert_false(cutscenes.is_running)
	assert_signal_emitted_with_parameters(cutscenes, "finished", [&"ch1_opening", true])


# ---- running a scene ------------------------------------------------------------------------

func test_a_scene_takes_the_stage_and_gives_it_back() -> void:
	var hud: Control = add_child_autofree(Control.new())
	hud.add_to_group(CutscenePlayer.HUD_GROUP)
	var own_camera: Camera3D = _player.get_node("%Camera") as Camera3D
	assert_true(own_camera.current)
	var yaw: float = _player.rotation.y
	var cutscenes: CutscenePlayer = _make()
	watch_signals(cutscenes)
	assert_true(cutscenes.start_local(&"ch1_arman_taken"))
	assert_true(cutscenes.is_running)
	assert_eq(CutscenePlayer.running_count, 1)
	assert_true(CutscenePlayer.is_any_running())
	assert_true(cutscenes.camera.current, "the scene camera is the view")
	assert_false(hud.visible, "the HUD is hidden")
	assert_true(_player.input_locked, "nobody walks")
	_player.rotation.y = 1.0
	cutscenes.cancel()
	assert_false(cutscenes.is_running)
	assert_true(own_camera.current, "the player's own view is back")
	assert_true(hud.visible)
	assert_false(_player.input_locked)
	assert_almost_eq(_player.rotation.y, yaw, 0.0001, "the turn made during the scene is undone")
	assert_eq(CutscenePlayer.running_count, 0)
	assert_signal_emitted(cutscenes, "cancelled")


func test_the_bodies_stay_where_they_are_and_nobody_is_hurt() -> void:
	var cutscenes: CutscenePlayer = _make()
	var at: Vector3 = _player.global_position
	cutscenes.start_local(&"ch1_arman_taken")
	for index: int in 20:
		await wait_physics_frames(1)
		cutscenes._process(0.5)
	assert_false(_player.is_dead)
	assert_almost_eq(_player.global_position.x, at.x, 0.01)
	assert_almost_eq(_player.global_position.z, at.z, 0.01)


func test_a_rider_stays_locked_after_the_scene() -> void:
	_player.input_locked = true
	var cutscenes: CutscenePlayer = _make()
	cutscenes.start_local(&"ch1_arman_taken")
	cutscenes.cancel()
	assert_true(_player.input_locked, "what the player had before is what comes back")


func test_steps_do_what_they_say() -> void:
	var cutscenes: CutscenePlayer = _make()
	cutscenes.start_local(&"ch1_opening")
	assert_almost_eq(cutscenes.overlay.cover_alpha, 1.0, 0.001, "black from the very first frame")
	assert_almost_eq(cutscenes.camera.global_position.x, 6.0, 0.01, "the first shot is a cut")
	cutscenes._process(1.0)
	await wait_process_frames(2)
	assert_ne(cutscenes.overlay.title_text, "", "the card is typed")
	cutscenes.cancel()


func test_a_scene_spawns_and_removes_a_figure_and_a_subtitle_shows() -> void:
	var cutscenes: CutscenePlayer = _make()
	cutscenes.start_local(&"ch1_arman_taken")
	cutscenes._process(0.1)
	assert_true(cutscenes.figures.has(&"arman"))
	var arman: ArmanNpc = cutscenes.figures[&"arman"] as ArmanNpc
	cutscenes._process(1.6)
	assert_ne(cutscenes.overlay.subtitle_text, "")
	cutscenes._process(8.5)
	assert_true(arman.is_dead, "he falls when the bell rings")
	cutscenes._process(3.5)
	assert_false(cutscenes.figures.has(&"arman"), "gone at the end")
	cutscenes.cancel()


func test_the_scene_plays_to_its_end_by_itself() -> void:
	var cutscenes: CutscenePlayer = _make()
	watch_signals(cutscenes)
	cutscenes.start_local(&"ch1_arman_taken")
	var left: float = CutsceneLibrary.seconds_of(CutsceneLibrary.CH1_ARMAN_TAKEN) + 1.0
	while left > 0.0 and cutscenes.is_running:
		cutscenes._process(0.25)
		left -= 0.25
	assert_false(cutscenes.is_running)
	assert_signal_emitted_with_parameters(cutscenes, "finished", [CutsceneLibrary.CH1_ARMAN_TAKEN, false])
	assert_eq(CutscenePlayer.running_count, 0)


func test_the_world_step_changes_a_node_of_the_level() -> void:
	var cutscenes: CutscenePlayer = _make()
	# The scene of Arman's loss hides the flashlight in the grass until he has dropped his own.
	var torch: Node3D = _level.get_node("PropFlashlight") as Node3D
	cutscenes.start_local(&"ch1_arman_taken")
	assert_false(torch.visible, "Arman still holds the torch")
	cutscenes._process(10.5)
	assert_true(torch.visible, "and it lies in the grass once he has fallen")
	cutscenes.cancel()


func test_a_second_scene_cannot_start_over_a_running_one() -> void:
	var cutscenes: CutscenePlayer = _make()
	assert_true(cutscenes.start_local(&"ch1_opening"))
	assert_false(cutscenes.start_local(&"ch1_arman_taken"))
	assert_false(cutscenes.play(&"ch1_arman_taken"))
	cutscenes.cancel()


func test_an_unknown_scene_does_not_start() -> void:
	var cutscenes: CutscenePlayer = _make()
	assert_false(cutscenes.play(&"no_such_scene"))
	assert_false(cutscenes.is_running)


func test_a_scene_without_the_camera_leaves_the_player_free() -> void:
	var hud: Control = add_child_autofree(Control.new())
	hud.add_to_group(CutscenePlayer.HUD_GROUP)
	var cutscenes: CutscenePlayer = _make()
	assert_true(cutscenes.start_local(&"ch1_to_ch2", {"origin": Vector3.ZERO}))
	assert_null(cutscenes.camera)
	assert_true(hud.visible)
	assert_false(_player.input_locked)
	cutscenes.cancel()


# ---- cleanup ---------------------------------------------------------------------------------

func test_freeing_the_level_mid_scene_gives_everything_back() -> void:
	var hud: Control = add_child_autofree(Control.new())
	hud.add_to_group(CutscenePlayer.HUD_GROUP)
	var own_camera: Camera3D = _player.get_node("%Camera") as Camera3D
	var cutscenes: CutscenePlayer = _make()
	cutscenes.start_local(&"ch1_arman_taken")
	assert_eq(CutscenePlayer.running_count, 1)
	_player.get_parent().remove_child(_player)
	var holder: Node3D = add_child_autofree(Node3D.new())
	holder.add_child(_player)
	_level.queue_free()
	await wait_process_frames(2)
	assert_eq(CutscenePlayer.running_count, 0, "the count is back to zero")
	assert_true(hud.visible)
	assert_false(_player.input_locked)
	assert_true(own_camera.current)
	_level = null


func test_the_host_leaving_ends_the_scene_on_a_client() -> void:
	var cutscenes: CutscenePlayer = _make()
	watch_signals(cutscenes)
	cutscenes.start_local(&"ch1_opening")
	cutscenes._on_host_left()
	assert_false(cutscenes.is_running)
	assert_signal_emitted(cutscenes, "cancelled")
	assert_signal_not_emitted(cutscenes, "finished")


func test_cancel_is_safe_to_repeat() -> void:
	var cutscenes: CutscenePlayer = _make()
	cutscenes.cancel()
	cutscenes.start_local(&"ch1_opening")
	cutscenes.cancel()
	cutscenes.cancel()
	assert_eq(CutscenePlayer.running_count, 0)


# ---- the scenes themselves -----------------------------------------------------------------

func test_every_scene_builds_and_has_a_length() -> void:
	for id: StringName in CutsceneLibrary.IDS:
		var built: CutsceneScript = CutsceneLibrary.build(id, {"car": Vector3(1.0, 0.0, 2.0)})
		assert_not_null(built, "scene %s" % id)
		assert_gt(built.duration(), 2.0, "scene %s lasts" % id)
		assert_eq(built.id, id)
	assert_null(CutsceneLibrary.build(&"nothing"))


func test_every_peer_builds_the_same_scene_from_the_same_arguments() -> void:
	var args: Dictionary = {"car": Vector3(12.0, 0.0, 640.0), "solo": false, "speaker": "CHAR_KIRA", "colour": Color(1.0, 0.85, 0.45), "origin": Vector3(5.0, 0.0, 1.0)}
	for id: StringName in CutsceneLibrary.IDS:
		var host: CutsceneScript = CutsceneLibrary.build(id, args.duplicate())
		var client: CutsceneScript = CutsceneLibrary.build(id, args.duplicate())
		assert_eq(host.signature(), client.signature(), "scene %s" % id)
		assert_eq(host.steps.size(), client.steps.size())


func test_other_arguments_make_another_scene() -> void:
	var near: CutsceneScript = CutsceneLibrary.build(CutsceneLibrary.END_A, {"car": Vector3.ZERO})
	var far: CutsceneScript = CutsceneLibrary.build(CutsceneLibrary.END_A, {"car": Vector3(50.0, 0.0, 0.0)})
	assert_ne(near.signature(), far.signature())
	var solo: CutsceneScript = CutsceneLibrary.build(CutsceneLibrary.END_A, {"solo": true})
	var group: CutsceneScript = CutsceneLibrary.build(CutsceneLibrary.END_A, {"solo": false})
	assert_ne(solo.signature(), group.signature(), "the solo line differs")


func test_the_ending_scene_follows_the_ending() -> void:
	assert_eq(CutsceneLibrary.ending_id(&"A"), CutsceneLibrary.END_A)
	assert_eq(CutsceneLibrary.ending_id(&"B"), CutsceneLibrary.END_B)
	assert_eq(CutsceneLibrary.ending_id(&"C"), CutsceneLibrary.END_C)


func test_no_scene_shows_a_monster() -> void:
	# GDD section 2: a monster is never shown in a cutscene before the players met it in play.
	var allowed: Array[StringName] = CutsceneProps.KINDS
	for id: StringName in CutsceneLibrary.IDS:
		var built: CutsceneScript = CutsceneLibrary.build(id, {})
		for step: CutsceneStep in built.steps:
			if step.kind == CutsceneStep.SPAWN:
				assert_has(allowed, step.args["prop"], "scene %s uses a placeholder prop" % id)
				assert_ne(step.args["prop"], &"farmer")
				assert_ne(step.args["prop"], &"zorka")
	# The opening and the loss of Arman come before any meeting: there is no cow-shaped prop in them.
	for id: StringName in [CutsceneLibrary.CH1_OPENING, CutsceneLibrary.CH1_ARMAN_TAKEN]:
		for step: CutsceneStep in CutsceneLibrary.build(id, {}).steps:
			if step.kind == CutsceneStep.SPAWN:
				assert_ne(step.args["prop"], &"cow_shape", "no cow before the players have met her")


func test_every_line_and_card_of_every_scene_is_translated() -> void:
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for id: StringName in CutsceneLibrary.IDS:
			for step: CutsceneStep in CutsceneLibrary.build(id, {}).steps:
				var keys: Array[String] = []
				if step.kind == CutsceneStep.SUBTITLE:
					keys.append(String(step.args["speaker"]))
					keys.append(String(step.args["text"]))
				elif step.kind == CutsceneStep.TITLE and String(step.args["text"]) != "":
					keys.append(String(step.args["text"]))
				for key: String in keys:
					assert_ne(TranslationServer.translate(key), key, "%s in %s (scene %s)" % [key, locale, id])
	assert_ne(TranslationServer.translate("CUT_SKIP_HINT"), "CUT_SKIP_HINT")
	TranslationServer.set_locale("en")


func test_a_scene_is_skippable_unless_it_says_otherwise() -> void:
	assert_true(CutsceneLibrary.build(CutsceneLibrary.CH1_OPENING).skippable)
	assert_false(CutsceneLibrary.build(CutsceneLibrary.CH1_TO_CH2).skippable)
	assert_true(CutsceneLibrary.build(CutsceneLibrary.CH1_ARMAN_TAKEN).takes_camera)
	assert_false(CutsceneLibrary.build(CutsceneLibrary.CH2_TO_CH3).takes_camera)
