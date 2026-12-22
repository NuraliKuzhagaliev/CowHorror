extends GutTest
## Permanent death (the mechanism; no chapter uses it since 2026-12-22): no doom, no revive, a wipe once, dead_chars in the flags and in the save.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _deaths: DeathDirector
var _story: ChapterDirector
var _service: CheckpointService
var _players: Array[Player] = []


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_deaths = add_child_autofree(DeathDirector.new())
	_story = add_child_autofree(ChapterDirector.new())
	_story.profile_path = "user://test_death_permanent_profile.cfg"
	_service = add_child_autofree(CheckpointService.new())
	_players.clear()
	SaveData.remove(SaveData.PATH)


func after_each() -> void:
	SaveData.remove(SaveData.PATH)
	DirAccess.remove_absolute(_story.profile_path)


func _team(size: int) -> void:
	for i: int in size:
		var player: Player = PLAYER.instantiate()
		player.name = str(i + 1)
		player.character = i
		player.position = Vector3(i * 1.0, 0.05, 0.0)
		add_child_autofree(player)
		_players.append(player)
	await wait_physics_frames(2)


func _enter_forest() -> void:
	_story.restore({"chapter": 4, "evidence": [], "story": {}, "deaths": 0})
	_deaths.permanent = true


func test_no_chapter_lets_the_team_go_on_without_the_dead() -> void:
	for chapter: int in Chapters.count():
		assert_false(Chapters.is_permadeath(chapter + 1))
	_story.restore({"chapter": 4, "evidence": [], "story": {}, "deaths": 0})
	assert_false(_deaths.permanent)


func test_three_of_four_dead_is_no_doom_and_no_wipe() -> void:
	await _team(4)
	_enter_forest()
	watch_signals(_deaths)
	for peer: int in [1, 2, 3]:
		_deaths.kill(peer)
	assert_false(_deaths.is_doomed)
	assert_signal_not_emitted(_deaths, "doom_changed")
	assert_signal_not_emitted(_deaths, "team_wiped")
	assert_signal_not_emitted(_deaths, "restart_requested")


func test_everybody_dead_is_one_wipe() -> void:
	await _team(2)
	_enter_forest()
	watch_signals(_deaths)
	_deaths.kill(1)
	_deaths.kill(2)
	assert_signal_emit_count(_deaths, "team_wiped", 1)
	_deaths.kill(2)
	assert_signal_emit_count(_deaths, "team_wiped", 1, "not twice")


func test_a_solo_death_is_a_wipe_not_a_reload() -> void:
	await _team(1)
	_enter_forest()
	watch_signals(_deaths)
	_deaths.kill(1)
	assert_signal_emit_count(_deaths, "team_wiped", 1)
	await wait_seconds(0.2)
	assert_signal_not_emitted(_deaths, "restart_requested")


func test_a_checkpoint_revives_nobody_in_the_forest_but_everybody_elsewhere() -> void:
	await _team(2)
	_enter_forest()
	_deaths.kill(1)
	_deaths.on_checkpoint(Vector3.ZERO)
	assert_true(_players[0].is_dead)
	_story.restore({"chapter": 3, "evidence": [], "story": {}, "deaths": 0})
	_deaths.on_checkpoint(Vector3.ZERO)
	await wait_physics_frames(2)
	assert_false(_players[0].is_dead)


func test_the_dead_are_written_to_the_flags_once() -> void:
	await _team(3)
	_enter_forest()
	_deaths.kill(2)
	_deaths.kill(2)
	_deaths.kill(3)
	assert_eq(_story.flag(&"dead_chars"), ["CHAR_ALINA", "CHAR_DANIL"])


func test_the_save_file_is_patched_at_once_and_only_in_its_story_part() -> void:
	await _team(2)
	_enter_forest()
	var level: Node3D = add_child_autofree(Node3D.new())
	_service.last = _service.snapshot(level, "cp4_1", Vector3(0.0, 0.5, 0.0), 11)
	SaveData.write(_service.last)
	_deaths.kill(2)
	var loaded: Dictionary = SaveData.load_save(SaveData.PATH, 12)
	assert_true(loaded["ok"])
	var story: Dictionary = ((loaded["save"] as Dictionary)["flags"] as Dictionary)["story"]
	assert_eq(story["dead_chars"], ["CHAR_ALINA"])
	assert_eq((loaded["save"] as Dictionary)["checkpoint_id"], "cp4_1", "the world is still the checkpoint's")
	assert_eq(((_service.last["flags"] as Dictionary)["story"] as Dictionary)["dead_chars"], ["CHAR_ALINA"])


func test_dead_stay_dead_after_a_restore() -> void:
	await _team(3)
	_story.restore({"chapter": 4, "evidence": [], "story": {"dead_chars": ["CHAR_ALINA"]}, "deaths": 0})
	_deaths.reset()
	assert_false(_players[1].is_dead)
	_deaths.apply_saved_dead()
	assert_true(_players[1].is_dead)
	assert_false(_players[0].is_dead)
	assert_false(_players[2].is_dead)


func test_an_ordinary_death_writes_nobody_off() -> void:
	await _team(2)
	watch_signals(_deaths)
	_deaths.kill(2)
	assert_false(_deaths.is_doomed, "one of two is alive")
	_deaths.kill(1)
	assert_true(_deaths.is_doomed)
	assert_signal_not_emitted(_deaths, "team_wiped")
	assert_null(_story.flag(&"dead_chars", null), "nothing is written")
