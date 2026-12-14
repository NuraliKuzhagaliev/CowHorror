extends GutTest
## The story's own scenes (docs/CUTSCENES.md): the story waits while one plays, the opening comes before
## the ride, Arman's loss replaces his old lines, the chapter ends only after its fade, and the ending
## beat of chapter 5 lasts as long as its scene. Scenes are switched on here; elsewhere they are off.

const LEVEL: PackedScene = preload("res://levels/ch1_steppe/ch1_steppe.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.25

var _level: Node3D
var _story: Ch1Story
var _arman: ScriptedMover
var _player: Player
var _director: ChapterDirector
var _requested: Array[int] = []
var _cutscenes: CutscenePlayer


## The level stands without a player (the story does not tick without one); each test adds the player
## when it wants the story to run.
func before_each() -> void:
	SeedService.seed_value = 4242
	CutscenePlayer.enabled = true
	_requested.clear()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	_director = add_child_autofree(ChapterDirector.new())
	_director.profile_path = "user://test_cutscene_story_profile.cfg"  # never the real profile
	_director.level_requested.connect(func(index: int) -> void: _requested.append(index))
	_level = add_child_autofree(LEVEL.instantiate())
	_story = _level.get("story") as Ch1Story
	_arman = _level.get_node("Arman") as ScriptedMover
	_cutscenes = CutscenePlayer.ensure(_level)
	await wait_physics_frames(1)


func after_each() -> void:
	DirAccess.remove_absolute("user://test_cutscene_story_profile.cfg")
	CutscenePlayer.enabled = false
	if _cutscenes != null and is_instance_valid(_cutscenes):
		_cutscenes.cancel()


func _add_player() -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.0, 0.5, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(2)


## The story is past its opening, as in a game that was loaded.
func _past_the_opening() -> void:
	_story._started = true
	_story._opening_played = true


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_arman.advance(STEP)
		_story.tick(STEP)
		left -= STEP


func test_the_opening_plays_before_the_ride_and_the_story_waits() -> void:
	await _add_player()
	assert_true(_cutscenes.is_running)
	assert_eq(_cutscenes.scene_id, CutsceneLibrary.CH1_OPENING)
	_run(5.0)
	assert_false(_arman.is_moving, "Arman has not started riding")
	assert_eq(_story.phase_time, 0.0, "the story clock stands still")
	_cutscenes.force_skip()
	_run(1.0)
	assert_true(_arman.is_moving, "the ride begins when the scene is over")


func test_the_opening_is_not_repeated() -> void:
	await _add_player()
	_cutscenes.force_skip()
	_run(2.0)
	assert_false(_cutscenes.is_running)
	_run(2.0)
	assert_false(_cutscenes.is_running)


func test_without_scenes_the_story_starts_at_once() -> void:
	CutscenePlayer.enabled = false
	await _add_player()
	_run(1.0)
	assert_false(_cutscenes.is_running)
	assert_true(_arman.is_moving)


func test_arman_is_lost_in_a_scene_that_carries_his_last_lines() -> void:
	_past_the_opening()
	await _add_player()
	_story._enter(Ch1Story.Phase.WATCH, true)
	_story._watch = _story._timeline(Ch1Rules.WATCH_STEPS)
	_story._watch.skip_to(Ch1Rules.SKIP_TARGET)
	_story._do_watch_step(&"line_16")
	assert_true(_cutscenes.is_running)
	assert_eq(_cutscenes.scene_id, CutsceneLibrary.CH1_ARMAN_TAKEN)
	assert_true(_story._taken_scene)
	assert_does_not_have(_story.narrator.heard, "C1_ARM_016", "the scene shows the line, the narrator stays quiet")
	_story._do_watch_step(&"line_17")
	assert_does_not_have(_story.narrator.heard, "C1_ARM_017")
	_cutscenes.force_skip()
	assert_eq(_story.phase, Ch1Story.Phase.WAIT_SEARCH, "the old lines and the bell are skipped, the search wait begins")


func test_the_chapter_ends_after_the_fade() -> void:
	_past_the_opening()
	await _add_player()
	watch_signals(_story)
	_story._enter(Ch1Story.Phase.DONE)
	assert_signal_emitted(_story, "chapter_completed")
	assert_true(_cutscenes.is_running)
	assert_eq(_cutscenes.scene_id, CutsceneLibrary.CH1_TO_CH2)
	assert_eq(_director.chapter, 1, "not yet")
	assert_eq(_requested.size(), 0)
	_cutscenes.force_skip()
	assert_eq(_director.chapter, 2)
	assert_eq(_requested, [Chapters.level_index(2)] as Array[int])


func test_a_player_is_free_during_the_fade_to_the_next_chapter() -> void:
	_past_the_opening()
	await _add_player()
	_story._enter(Ch1Story.Phase.DONE)
	assert_true(_cutscenes.is_running)
	assert_false(_player.input_locked, "the fade does not take the camera")


# ---- the ending beat of chapter 5 -----------------------------------------------------------

func test_the_end_beat_lasts_as_long_as_the_ending_scene() -> void:
	var finale: Ch5Finale = add_child_autofree(Ch5Finale.new())
	CutscenePlayer.enabled = false
	assert_eq(finale._end_beat_seconds(), float(Ch5Rules.FINALE["end_beat"]), "without scenes the old 6 s beat")
	CutscenePlayer.enabled = true
	assert_almost_eq(finale._end_beat_seconds(), CutsceneLibrary.seconds_of(CutsceneLibrary.END_A), 0.01)
	assert_gt(finale._end_beat_seconds(), float(Ch5Rules.FINALE["end_beat"]))


func test_the_car_stands_still_for_the_ending_without_breaking_its_steering() -> void:
	var finale: Ch5Finale = add_child_autofree(Ch5Finale.new())
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(car)
	await wait_physics_frames(2)
	for other: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if other != car:
			other.remove_from_group(&"vehicles")
	finale.vehicle = car
	finale._stop_the_car()
	assert_gt(car.max_speed, 0.0, "a zero top speed would make the steering divide by zero")
	assert_lt(car.max_speed, 0.1)
	await wait_physics_frames(3)
	assert_false(is_nan(car.rotation.y))
	assert_false(is_nan(car.global_position.x))


func test_finishing_the_game_ends_a_scene_that_is_still_running() -> void:
	var finale: Ch5Finale = add_child_autofree(Ch5Finale.new())
	finale._cutscenes.start_local(CutsceneLibrary.END_B, {"car": Vector3.ZERO})
	assert_true(finale._cutscenes.is_running)
	finale._finish()
	assert_false(finale._cutscenes.is_running)
