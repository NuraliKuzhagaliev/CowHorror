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
	assert_eq(StressFx.shake_of(29.0), 0.0)
	assert_eq(StressFx.panic_of(29.0), 0.0)
	assert_gt(StressFx.haze_of(50.0), 0.0)
	assert_gt(StressFx.shake_of(50.0), 0.0)
	assert_eq(StressFx.panic_of(69.0), 0.0, "no sway or double vision before 70")
	assert_gt(StressFx.panic_of(85.0), 0.0)
	assert_gt(StressFx.haze_of(90.0), StressFx.haze_of(50.0))
	assert_gt(StressFx.beat_of(100.0), StressFx.beat_of(30.0))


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
	assert_between(_heart_gives_out_after(SteppeStory.Phase.SEARCH, 30), 1, 20, "in the dark at the top it does")
	assert_eq(_heart_gives_out_after(SteppeStory.Phase.TAPE, 60), -1, "nobody can do anything during the tape")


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
	assert_almost_eq(_scared_by(1), 30.0, 0.01)
	assert_almost_eq(_scared_by(2), 60.0, 0.01, "with a friend everything counts in full")


func test_the_tape_is_a_sharp_picture() -> void:
	var view: ArmanTapeView = ArmanTapeView.new()
	add_child_autofree(view)
	assert_true(view.is_in_group(StressFx.SHARP_GROUP), "the haze of fear stays off it")
