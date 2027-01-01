extends GutTest
## The stress (fear) meter of the owner's spec of 2026-12-21: the bands, the ebb, the frights, the heart attack, and
## what the screen and the camera do at each band.


func test_bands_follow_the_spec() -> void:
	assert_eq(StressMeter.band_of(0.0), StressMeter.Band.CALM)
	assert_eq(StressMeter.band_of(29.9), StressMeter.Band.CALM)
	assert_eq(StressMeter.band_of(30.0), StressMeter.Band.UNEASY)
	assert_eq(StressMeter.band_of(70.0), StressMeter.Band.UNEASY)
	assert_eq(StressMeter.band_of(70.1), StressMeter.Band.PANIC)
	assert_eq(StressMeter.band_of(100.0), StressMeter.Band.PANIC)


func test_a_fright_adds_and_the_value_stays_within_0_and_100() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(40.0)
	assert_eq(meter.value, 40.0)
	meter.add(500.0)
	assert_eq(meter.value, 100.0)
	meter.add(-1000.0)
	assert_eq(meter.value, 0.0)
	meter.add(NAN)
	meter.add(INF)
	assert_eq(meter.value, 0.0)


func test_it_ebbs_by_itself_only_after_a_quiet_while() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(50.0)
	meter.tick(StressMeter.CALM_DELAY - 0.5, 0.0)
	assert_eq(meter.value, 50.0, "no ebb right after a fright")
	for _i: int in 20:
		meter.tick(0.5, 0.0)
	assert_lt(meter.value, 50.0)
	assert_gt(meter.value, 0.0, "it ebbs slowly")


func test_it_ebbs_twice_as_fast_as_at_first() -> void:
	# The owner's note of 2026-12-22: fear falls twice as fast as the first 1.2 a second.
	assert_almost_eq(StressMeter.CALM_PER_SECOND, 2.4, 0.001)
	var meter: StressMeter = StressMeter.new()
	meter.add(60.0)
	meter.tick(StressMeter.CALM_DELAY, 0.0)
	var start: float = meter.value
	meter.tick(10.0, 0.0)
	assert_almost_eq(start - meter.value, 24.0, 0.01)


func test_a_shield_takes_a_share_off_every_fright_for_a_while() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.shield(0.2, 30.0)
	assert_true(meter.is_shielded())
	meter.add(50.0)
	assert_almost_eq(meter.value, 40.0, 0.01, "a fright of 50 counts as 40")
	meter.add(-100.0)
	assert_eq(meter.value, 0.0, "relief is never cut")
	meter.tick(10.0, 1.0)
	assert_almost_eq(meter.value, 8.0, 0.01, "steady fear counts less too")
	meter.tick(25.0, 0.0)
	assert_false(meter.is_shielded(), "it wears off")
	var before: float = meter.value
	meter.add(10.0)
	assert_almost_eq(meter.value - before, 10.0, 0.01, "and frights count in full again")


func test_a_shield_ending_inside_a_tick_covers_only_its_part() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.shield(0.5, 1.0)
	meter.tick(10.0, 1.0)
	assert_almost_eq(meter.value, 9.5, 0.01)


func test_shields_do_not_add_up_or_mix() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.shield(0.15, 60.0)
	meter.tick(20.0, 0.0)
	meter.shield(0.15, 60.0)
	assert_almost_eq(meter.shield_left, 60.0, 0.001, "the same snack again renews the time, no more")
	meter.shield(0.1, 90.0)
	assert_almost_eq(meter.shield_share, 0.15, 0.001, "a weaker snack does nothing while a stronger one lasts")
	assert_almost_eq(meter.shield_left, 60.0, 0.001)
	meter.shield(0.3, 30.0)
	assert_almost_eq(meter.shield_share, 0.3, 0.001, "a stronger one takes over")
	assert_almost_eq(meter.shield_left, 30.0, 0.001, "with its own time")
	# QA 2026-12-22: cheap seeds must not stretch an energy drink's shield.
	var drink: StressMeter = StressMeter.new()
	drink.shield(0.3, 90.0)
	drink.tick(80.0, 0.0)
	drink.shield(0.1, 60.0)
	drink.tick(30.0, 0.0)
	assert_false(drink.is_shielded(), "the drink's shield ran out on time")
	meter.shield(5.0, 1.0e6)
	assert_almost_eq(meter.shield_share, StressMeter.SHIELD_MAX, 0.001)
	assert_almost_eq(meter.shield_left, StressMeter.SHIELD_MAX_SECONDS, 0.001)
	meter.shield(NAN, 10.0)
	meter.shield(-1.0, 10.0)
	assert_almost_eq(meter.shield_share, StressMeter.SHIELD_MAX, 0.001, "nonsense changes nothing")
	meter.reset()
	assert_false(meter.is_shielded(), "a new life starts unshielded")


func test_steady_pressure_raises_it_and_keeps_it_from_ebbing() -> void:
	var meter: StressMeter = StressMeter.new()
	for _i: int in 20:
		meter.tick(1.0, StressDirector.dark_pressure(true, false))
	assert_almost_eq(meter.value, 20.0 * StressDirector.DARK_PER_SECOND, 0.01)


func test_held_at_the_top_too_long_the_heart_gives_out_once() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(100.0)
	var attacks: int = 0
	for _i: int in int(StressMeter.HEART_SECONDS * 10.0) + 20:
		if meter.tick(0.1, 5.0):
			attacks += 1
	assert_eq(attacks, 1)
	assert_true(meter.failed)


func test_a_short_spell_at_the_top_is_survived() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(100.0)
	for _i: int in int(StressMeter.HEART_SECONDS * 5.0):
		assert_false(meter.tick(0.1, 5.0))
	meter.add(-40.0)
	for _i: int in 200:
		assert_false(meter.tick(0.1, 0.0))
	assert_false(meter.failed)


func test_reset_brings_calm() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(100.0)
	for _i: int in 200:
		meter.tick(0.1, 5.0)
	meter.reset()
	assert_eq(meter.value, 0.0)
	assert_false(meter.failed)


func test_dark_frightens_less_with_a_friend_light_and_not_at_all_in_light() -> void:
	assert_eq(StressDirector.dark_pressure(false, false), 0.0)
	assert_gt(StressDirector.dark_pressure(true, false), StressDirector.dark_pressure(true, true))
	assert_gt(StressDirector.dark_pressure(true, true), 0.0)


func test_a_hunt_frightens_more_near_and_not_beyond_reach() -> void:
	assert_gt(StressDirector.hunt_pressure(2.0), StressDirector.hunt_pressure(25.0))
	assert_eq(StressDirector.hunt_pressure(StressDirector.HUNT_REACH + 1.0), 0.0)


func test_scary_sounds_are_known_by_name() -> void:
	assert_gt(StressDirector.sound_fright(AiSfx.file("scream_toilet")), 20.0)
	assert_gt(StressDirector.sound_fright("ai:cow_far"), 0.0)
	assert_gt(StressDirector.sound_fright(StoryNarrator.BELL), 0.0)
	assert_eq(StressDirector.sound_fright("click"), 0.0)
	assert_eq(StressDirector.sound_fright("res://assets/audio/sfx/lib/door_open.ogg"), 0.0)


func test_a_fright_is_felt_less_far_away_and_not_past_its_reach() -> void:
	assert_eq(StressDirector.felt(20.0, 0.0, 30.0), 20.0)
	assert_almost_eq(StressDirector.felt(20.0, 30.0, 30.0), 10.0, 0.001)
	assert_eq(StressDirector.felt(20.0, 31.0, 30.0), 0.0)


func test_the_screen_is_clear_below_30_hazy_between_and_panics_above_70() -> void:
	assert_eq(StressFx.haze_of(10.0), 0.0)
	assert_eq(StressFx.haze_of(32.0), 0.0, "a little fear clouds nothing")
	assert_eq(StressFx.haze_of(100.0), 1.0, "the top is as strong as ever")
	assert_eq(StressFx.shake_of(29.0), 0.0)
	assert_eq(StressFx.panic_of(29.0), 0.0)
	assert_gt(StressFx.haze_of(50.0), 0.0)
	assert_gt(StressFx.shake_of(50.0), 0.0)
	assert_eq(StressFx.panic_of(69.0), 0.0, "no sway or double vision before 70")
	assert_gt(StressFx.panic_of(85.0), 0.0)
	assert_gt(StressFx.haze_of(90.0), StressFx.haze_of(50.0))
	assert_gt(StressFx.beat_of(100.0), StressFx.beat_of(30.0))


func test_the_haze_lifts_for_a_scene_that_must_be_seen_and_comes_back() -> void:
	var fx: StressFx = StressFx.new()
	add_child_autofree(fx)
	fx.clear_eyes(1.0)
	for step: int in 9:
		fx._process(0.1)
	assert_almost_eq(fx._dimness, StressFx.CLEAR_LEFT, 0.001, "hardly any haze is left")
	for step: int in 9:
		fx._process(0.1)
	assert_eq(fx._dimness, 1.0, "and it is back")


func test_the_bar_turns_from_pale_to_blood_red() -> void:
	assert_eq(StressFx.bar_colour(10.0), StressFx.CALM_COLOUR)
	assert_gt(StressFx.bar_colour(100.0).r, StressFx.bar_colour(100.0).g * 4.0)


func test_the_heartbeat_sound_is_built() -> void:
	var sound: AudioStreamWAV = StressFx.heartbeat_sound()
	assert_gt(sound.data.size(), 1000)
	assert_gt(sound.get_length(), 0.1)


## Seconds until the heart of a lone player, already at the top and in the dark, gives out in this phase (-1: it holds).
func _heart_gives_out_after(phase: SteppeStory.Phase, seconds: int) -> int:
	var director: StressDirector = StressDirector.new()
	add_child_autofree(director)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	director.set_physics_process(false)
	director.forced_active = true
	director.active = true
	director._story_phase = int(phase)
	director._meter(1).add(StressMeter.MAXIMUM)
	watch_signals(director)
	for second: int in seconds:
		director._physics_process(1.0)
		if get_signal_emit_count(director, "heart_attack") > 0:
			return second + 1
	return -1


func test_no_heart_gives_out_while_the_tape_plays() -> void:
	assert_between(_heart_gives_out_after(SteppeStory.Phase.SEARCH, 30), 4, 8, "in the dark at the top it does")
	assert_eq(_heart_gives_out_after(SteppeStory.Phase.TAPE, 60), -1, "nobody can do anything during the tape")


func test_one_scare_to_the_top_never_kills_by_itself() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.add(100.0)
	for _i: int in 200:
		assert_false(meter.tick(0.1, 0.0))
	assert_lt(meter.value, 100.0)


func test_steady_fear_stops_at_its_ceiling_but_a_scare_goes_past_it() -> void:
	var meter: StressMeter = StressMeter.new()
	for _i: int in 600:
		assert_false(meter.tick(0.5, 4.0, 90.0))
	assert_almost_eq(meter.value, 90.0, 0.01)
	meter.add(8.0)
	assert_almost_eq(meter.value, 98.0, 0.01)


func test_the_meter_wakes_at_the_bridge_once_and_the_save_knows_it() -> void:
	var story: ChapterDirector = add_child_autofree(ChapterDirector.new())
	story.profile_path = "user://test_stress_profile.cfg"
	var director: StressDirector = _lone_player_director()
	assert_false(director.is_revealed())
	director.add_stress(1, 30.0)
	assert_eq(director.value_of(1), 0.0, "nothing frightens before the bridge")
	director.reveal(45.0)
	assert_eq(director.value_of(1), 45.0)
	director.reveal(45.0)
	assert_eq(director.value_of(1), 45.0, "only once")
	assert_true(bool(story.snapshot()["story"][String(StressDirector.FLAG_REVEALED)]))


func _lone_player_director() -> StressDirector:
	var director: StressDirector = StressDirector.new()
	add_child_autofree(director)
	director.set_physics_process(false)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	return director


## A stand-in hunter for the simulation.
class Hunter extends Node3D:
	func is_hunting() -> bool:
		return true


## Solo through the night steppe: every scare of its story, a far call or a bell every 40 s, two chases of 45 s with the
## cow 5 m behind, and no lamp anywhere. Returns the highest stress and the second the heart gave out (-1: it held).
func _walk_the_steppe(light: PocketLight.Kind, seconds: int) -> Vector2:
	var director: StressDirector = _lone_player_director()
	director.forced_active = true
	var player: Player = Graybox.players(get_tree())[0]
	player.pocket_light.shine(light)
	watch_signals(director)
	var cow: Hunter = Hunter.new()
	add_child_autofree(cow)
	cow.global_position = player.global_position + Vector3(0.0, 0.0, 5.0)
	var scares: Dictionary[int, float] = {90: 40.0, 120: 25.0, 140: 20.0, 200: 10.0}
	var top: float = 0.0
	for tick: int in seconds * 4:
		var second: int = tick / 4
		if tick % 4 == 0:
			if scares.has(second):
				director.add_stress(1, scares[second])
			elif second % 40 == 39:
				director.add_stress(1, StressDirector.SOUND_FRIGHTS["bellow"])
			var chased: bool = (second >= 240 and second < 285) or (second >= 420 and second < 465)
			if chased != cow.is_in_group(&"monsters"):
				if chased:
					cow.add_to_group(&"monsters")
				else:
					cow.remove_from_group(&"monsters")
		director._physics_process(0.25)
		top = maxf(top, director.value_of(1))
		if get_signal_emit_count(director, "heart_attack") > 0:
			return Vector2(top, second)
	return Vector2(top, -1.0)


func test_alone_in_the_dark_steppe_the_phone_is_enough() -> void:
	var walk: Vector2 = _walk_the_steppe(PocketLight.Kind.PHONE, 600)
	gut.p("steppe by the phone: top %.0f" % walk.x)
	assert_eq(walk.y, -1.0, "the heart holds")
	assert_gt(walk.x, StressMeter.PANIC_FROM, "but it is frightening")


func test_alone_in_the_pitch_dark_the_heart_gives_out_in_the_end() -> void:
	var walk: Vector2 = _walk_the_steppe(PocketLight.Kind.NONE, 600)
	gut.p("steppe with no light: the heart gave out at %.0f s" % walk.y)
	assert_gt(walk.y, 90.0, "there is time to think of the phone")


func _scared_by(players: int) -> float:
	var director: StressDirector = StressDirector.new()
	add_child_autofree(director)
	director.set_physics_process(false)
	director.active = true
	var team: Array[Player] = []
	for peer: int in range(1, players + 1):
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = str(peer)
		add_child(player)
		team.append(player)
	director.add_stress(1, 40.0)
	director.frighten(team[0].global_position, 20.0, 10.0)
	var value: float = director.value_of(1)
	for player: Player in team:
		player.free()
	return value


func test_a_lone_player_feels_half_of_every_fright() -> void:
	assert_almost_eq(_scared_by(1), 30.0 * StressDirector.GAIN, 0.01)
	assert_almost_eq(_scared_by(2), 60.0 * StressDirector.GAIN, 0.01, "with a friend everything counts in full")


## The owner's note of 2026-12-23: the bar fills 10 % slower, by frights and by steady fear; it ebbs as before.
func test_the_bar_fills_ten_per_cent_slower() -> void:
	assert_almost_eq(_scared_by(2), 54.0, 0.01, "60 points of frights")
	var director: StressDirector = _lone_player_director()
	director.forced_active = true
	var hunter: Hunter = Hunter.new()
	add_child_autofree(hunter)
	hunter.add_to_group(&"monsters")
	hunter.global_position = Graybox.players(get_tree())[0].global_position + Vector3(0.0, 0.0, 5.0)
	for i: int in 10:
		director._physics_process(0.1)
	var written: float = director._pressure(Graybox.players(get_tree())[0], Graybox.players(get_tree())).x
	assert_almost_eq(director.value_of(1), written * StressDirector.ALONE_SHARE * 0.9, 0.05, "a second of being hunted")
	director.relieve(1, 1.0)
	assert_almost_eq(director.value_of(1), written * StressDirector.ALONE_SHARE * 0.9 - 1.0, 0.05, "relief counts in full")


func test_the_tape_is_a_sharp_picture() -> void:
	var view: ArmanTapeView = ArmanTapeView.new()
	add_child_autofree(view)
	assert_true(view.is_in_group(StressFx.SHARP_GROUP), "the haze of fear stays off it")


func test_a_pounding_heart_does_not_calm_down_before_its_time() -> void:
	var meter: StressMeter = StressMeter.new()
	meter.pound(65.0, 60.0)
	assert_eq(meter.value, 65.0)
	meter.add(20.0)
	meter.add(-80.0)
	assert_eq(meter.value, 65.0, "a sweet brings it down to there and no further")
	for second: int in 59:
		meter.tick(1.0, 0.0)
	assert_true(meter.is_pounding())
	assert_eq(meter.value, 65.0)
	for second: int in 10:
		meter.tick(1.0, 0.0)
	assert_false(meter.is_pounding())
	assert_lt(meter.value, 50.0)
	meter.pound(65.0, 60.0)
	meter.reset()
	assert_false(meter.is_pounding(), "a checkpoint takes it away")
