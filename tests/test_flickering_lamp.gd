extends GutTest
## The lamp's flicker schedule and its sound files.

const SOUNDS: Array[String] = [
	FlickeringLamp.BUZZ, FlickeringLamp.STUTTER, FlickeringLamp.TICK, FlickeringLamp.DIE,
]


func test_same_seed_gives_the_same_schedule() -> void:
	var first: FlickerPattern = FlickerPattern.new(77)
	var second: FlickerPattern = FlickerPattern.new(77)
	assert_eq(first.cycle_length, second.cycle_length)
	for step: int in 200:
		var time: float = step * 0.1
		assert_eq(first.level_at(time), second.level_at(time), "t=%s" % time)


func test_different_seeds_do_not_blink_together() -> void:
	var first: FlickerPattern = FlickerPattern.new(1)
	var second: FlickerPattern = FlickerPattern.new(2)
	var differing: int = 0
	for step: int in 400:
		if not is_equal_approx(first.level_at(step * 0.05), second.level_at(step * 0.05)):
			differing += 1
	assert_gt(differing, 10)


func test_loop_starts_and_ends_steady() -> void:
	var pattern: FlickerPattern = FlickerPattern.new(5)
	assert_eq(pattern.level_at(0.0), 1.0)
	assert_eq(pattern.level_at(pattern.cycle_length - 0.01), 1.0)
	assert_eq(pattern.level_at(pattern.cycle_length + 0.01), 1.0, "time wraps around")


func test_levels_stay_between_zero_and_one() -> void:
	for seed_value: int in 30:
		var pattern: FlickerPattern = FlickerPattern.new(seed_value)
		for step: int in 360:
			var level: float = pattern.level_at(step * 0.05)
			assert_between(level, 0.0, 1.0)


func test_a_normal_lamp_does_flicker_and_drop_out() -> void:
	var dropped: int = 0
	var dimmed: int = 0
	for seed_value: int in 20:
		var pattern: FlickerPattern = FlickerPattern.new(seed_value)
		for step: int in int(pattern.cycle_length * 100.0):
			var level: float = pattern.level_at(step * 0.01)
			if level < FlickerPattern.OUT_LEVEL:
				dropped += 1
			elif level < 0.6:
				dimmed += 1
	assert_gt(dropped, 0, "some lamps go fully out")
	assert_gt(dimmed, 0, "some lamps dim")


func test_reduced_lamp_never_goes_out_dark_or_fast() -> void:
	for seed_value: int in 30:
		var pattern: FlickerPattern = FlickerPattern.new(seed_value, true)
		assert_gt(pattern.shortest_segment(), 0.4, "no step faster than about 2 per second")
		for step: int in int(pattern.cycle_length * 100.0):
			assert_gte(pattern.level_at(step * 0.01), 0.6, "seed %d" % seed_value)


func test_is_out_matches_the_level() -> void:
	var pattern: FlickerPattern = FlickerPattern.new(3)
	for step: int in 500:
		var time: float = step * 0.03
		assert_eq(pattern.is_out(time), pattern.level_at(time) < FlickerPattern.OUT_LEVEL)


func test_lamp_sound_files_exist_and_load() -> void:
	for path: String in SOUNDS:
		assert_true(ResourceLoader.exists(path), "missing %s" % path)
		assert_not_null(load(path), "cannot load %s" % path)


func test_buzz_is_a_forward_loop() -> void:
	var buzz: AudioStreamWAV = load(FlickeringLamp.BUZZ) as AudioStreamWAV
	assert_not_null(buzz)
	assert_eq(buzz.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_false(buzz.stereo, "mono so the 3D player can place it")


func test_lamp_builds_and_follows_its_light() -> void:
	var lamp: FlickeringLamp = FlickeringLamp.new()
	lamp.name = "TestLamp"
	add_child_autofree(lamp)
	await wait_process_frames(3)
	assert_not_null(lamp.get_node_or_null("Pool"))
	assert_not_null(lamp.get_node_or_null("Tube"))
	var spot: SpotLight3D = lamp.get_node("Pool") as SpotLight3D
	assert_almost_eq(spot.light_energy, lamp.energy * lamp.level, 0.001)


func test_a_dead_lamp_is_dark_and_silent() -> void:
	var lamp: FlickeringLamp = FlickeringLamp.new()
	lamp.name = "DeadTestLamp"
	lamp.lit = false
	add_child_autofree(lamp)
	await wait_process_frames(2)
	assert_eq(lamp.level, 0.0)
	assert_false((lamp.get_node("Pool") as SpotLight3D).visible)
	assert_false((lamp.get_node("Buzz") as AudioStreamPlayer3D).playing)


func test_die_switches_the_lamp_off_for_good() -> void:
	var lamp: FlickeringLamp = FlickeringLamp.new()
	lamp.name = "DyingTestLamp"
	add_child_autofree(lamp)
	await wait_process_frames(2)
	lamp.die()
	await wait_process_frames(2)
	assert_false(lamp.lit)
	assert_eq(lamp.level, 0.0)
