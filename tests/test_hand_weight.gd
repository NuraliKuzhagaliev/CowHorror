extends GutTest
## The weight of what a hand holds (HandWeight, ItemMatter): nothing trails on a steady walk, a heavy thing swings past its
## place after a sharp turn and a light one does not, and it is the same swing at any frame rate.

## A hand in front of the eyes goes round with them at this distance (metres).
const ARM: float = 0.48
const TURN_SECONDS: float = 0.15


## Turns the view by 90 degrees and stops; returns how far to the side the thing is seen, frame by frame, after the stop.
func _turn(kg: float, rate: float, seconds: float = 0.8) -> Array[float]:
	var weight: HandWeight = HandWeight.new()
	var out: Array[float] = []
	var time: float = 0.0
	for frame: int in int(rate * (0.3 + TURN_SECONDS + seconds)):
		time = frame / rate
		var angle: float = PI / 2.0 * clampf((time - 0.3) / TURN_SECONDS, 0.0, 1.0)
		weight.step(Vector3(sin(angle), 0.0, -cos(angle)) * ARM, kg, 1.0 / rate)
		if time > 0.3 + TURN_SECONDS:
			# To the right of the way it went is ahead of the hand.
			out.append(weight.offset.z)
	return out


func _peak(of: Array[float]) -> float:
	var most: float = 0.0
	for value: float in of:
		most = maxf(most, absf(value))
	return most


func test_on_a_steady_run_nothing_trails_behind() -> void:
	for kg: float in [0.05, 0.9, 11.0]:
		var weight: HandWeight = HandWeight.new()
		for frame: int in 120:
			weight.step(Vector3(0.0, 0.0, -5.2 * frame / 60.0), kg, 1.0 / 60.0)
		assert_lt(weight.offset.length(), 0.001, "%s kg" % kg)


func test_a_heavy_thing_swings_past_its_place_and_a_light_one_does_not() -> void:
	# After the stop it runs on (forward of the turn), then comes back past its place: that second swing is the weight.
	var heavy: float = _turn(4.0, 60.0).min()
	var light: float = _turn(0.05, 60.0).min()
	var heavy_ahead: float = _turn(4.0, 60.0).max()
	gut.p("4 kg: %.1f mm ahead, %.1f mm back; 0.05 kg: %.1f mm back" % [heavy_ahead * 1000.0, heavy * 1000.0, light * 1000.0])
	assert_gt(heavy_ahead, 0.02)
	assert_lt(heavy, -0.008, "it comes back past its place")
	assert_gt(light, -0.003, "keys do not")


func test_the_heavier_the_further_and_never_past_the_limit() -> void:
	var last: float = 0.0
	for kg: float in [0.05, 0.5, 0.9, 2.0, 4.2]:
		var most: float = _peak(_turn(kg, 60.0))
		assert_gt(most, last, "%s kg" % kg)
		assert_lte(most, HandWeight.limit(kg) + 0.0001)
		last = most
	assert_lt(HandWeight.limit(19.0), 0.0551)


func test_the_same_swing_at_any_frame_rate() -> void:
	for kg: float in [0.15, 0.9, 11.0]:
		var at_60: float = _peak(_turn(kg, 60.0))
		for rate: float in [30.0, 144.0]:
			var there: float = _peak(_turn(kg, rate))
			assert_almost_eq(there, at_60, at_60 * 0.1 + 0.001, "%s kg at %d frames" % [kg, int(rate)])


func test_lifted_off_it_pulls_the_arm_down_and_comes_up_past_its_place() -> void:
	var weight: HandWeight = HandWeight.new()
	weight.step(Vector3.ZERO, 11.0, 1.0 / 60.0)
	weight.load_up(11.0)
	var lowest: float = 0.0
	var highest: float = 0.0
	for frame: int in 60:
		weight.step(Vector3.ZERO, 11.0, 1.0 / 60.0)
		lowest = minf(lowest, weight.offset.y)
		highest = maxf(highest, weight.offset.y)
	assert_lt(lowest, -0.04)
	assert_gt(highest, 0.005)
	assert_lt(weight.offset.length(), 0.006, "a second later it hangs still")


func test_a_jump_to_another_place_is_no_push() -> void:
	var weight: HandWeight = HandWeight.new()
	weight.step(Vector3.ZERO, 4.0, 1.0 / 60.0)
	weight.step(Vector3(30.0, 0.0, 0.0), 4.0, 1.0 / 60.0)
	weight.step(Vector3(30.0, 0.0, 0.0), 4.0, 1.0 / 60.0)
	assert_eq(weight.offset, Vector3.ZERO)


func test_a_thing_that_hangs_stays_behind_with_its_lower_end() -> void:
	var weight: HandWeight = HandWeight.new()
	weight.offset = Vector3(0.05, 0.0, 0.0)
	assert_gt((weight.swing() * Vector3.DOWN).x, 0.1, "it trails to where it is behind")
	assert_almost_eq((weight.swing() * Vector3.DOWN).z, 0.0, 0.001)


func test_every_thing_weighs_something_and_a_lift_is_a_lift() -> void:
	for file: String in ResourceLoader.list_directory(ItemCatalog.DIR):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemCatalog.DIR + file) as ItemData
		if data == null:
			continue
		assert_gt(ItemMatter.kg(data), 0.0, file)
		assert_true(not data.is_heavy or ItemMatter.is_a_lift(data), "%s takes both arms" % file)
	assert_true(ItemMatter.is_a_lift(ItemCatalog.data(&"pickup_fuel")))
	assert_false(ItemMatter.is_a_lift(ItemCatalog.data(&"wrench")))
