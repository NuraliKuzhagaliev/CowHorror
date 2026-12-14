extends GutTest
## ClipScorer: every factor of docs/story/NEW_MECHANICS.md M3 at its breakpoints, the 3 s window, the action bonus
## and the two worked examples of the document.

func _ctx(overrides: Dictionary = {}) -> Dictionary:
	var base: Dictionary = {
		"distance": 25.0, "angle": 0.0, "hfov": 50.0, "height": 2.2, "clear_rays": 3, "lit": true, "night": false,
		"omega": 10.0, "zoom": 1.0, "walking": false, "vehicle": false, "phone": false,
	}
	base.merge(overrides, true)
	return base


func test_field_of_view_shrinks_with_zoom_and_the_vertical_one_is_4_by_3() -> void:
	assert_almost_eq(ClipScorer.hfov(50.0, 4.0), 12.5, 0.001)
	assert_almost_eq(ClipScorer.vfov(50.0), 38.6, 0.1)
	assert_almost_eq(ClipScorer.vfov(12.5), 9.37, 0.05)
	assert_eq(ClipScorer.ZOOM_STEPS.size(), 8)


func test_framing_is_full_in_the_core_and_falls_to_a_third_at_the_edge() -> void:
	assert_eq(ClipScorer.framing(0.0, 50.0), 1.0)
	assert_eq(ClipScorer.framing(7.5, 50.0), 1.0, "30 % of the half field")
	assert_almost_eq(ClipScorer.framing(25.0, 50.0), 0.3, 0.0001)
	assert_almost_eq(ClipScorer.framing(16.25, 50.0), 0.65, 0.001, "half way between core and edge")
	assert_eq(ClipScorer.framing(25.1, 50.0), 0.0)
	assert_true(ClipScorer.in_frame(25.0, 50.0))
	assert_false(ClipScorer.in_frame(25.01, 50.0))


func test_size_breakpoints() -> void:
	var tall: float = ClipScorer.vfov(50.0)
	assert_eq(ClipScorer.size_factor(tall * 0.049, tall), 0.0)
	assert_almost_eq(ClipScorer.size_factor(tall * 0.05, tall), 0.0, 0.0001)
	assert_almost_eq(ClipScorer.size_factor(tall * 0.15, tall), 0.5, 0.0001)
	assert_almost_eq(ClipScorer.size_factor(tall * 0.25, tall), 1.0, 0.0001)
	assert_eq(ClipScorer.size_factor(tall * 0.8, tall), 1.0)
	assert_eq(ClipScorer.size_factor(tall * 0.81, tall), 0.7, "overfilled")


func test_visibility_is_the_share_of_clear_rays() -> void:
	assert_eq(ClipScorer.visibility(3), 1.0)
	assert_almost_eq(ClipScorer.visibility(2), 2.0 / 3.0, 0.0001)
	assert_eq(ClipScorer.visibility(0), 0.0)


func test_light_lit_nightshot_and_dark() -> void:
	assert_eq(ClipScorer.light(true, false, 40.0), 1.0)
	assert_eq(ClipScorer.light(false, true, 8.0), 0.8)
	assert_eq(ClipScorer.light(false, true, 8.1), 0.3, "NightShot does nothing beyond 8 m")
	assert_eq(ClipScorer.light(false, false, 2.0), 0.3)


func test_stability_breakpoints_and_modifiers() -> void:
	assert_eq(ClipScorer.stability(20.0, 1.0, false, false), 1.0)
	assert_almost_eq(ClipScorer.stability(70.0, 1.0, false, false), 0.65, 0.0001)
	assert_almost_eq(ClipScorer.stability(120.0, 1.0, false, false), 0.3, 0.0001)
	assert_almost_eq(ClipScorer.stability(500.0, 1.0, false, false), 0.3, 0.0001)
	assert_almost_eq(ClipScorer.stability(10.0, 4.0, false, false), 1.0, 0.0001, "10 x 1.45 = 14.5 is still steady")
	assert_lt(ClipScorer.stability(20.0, 8.0, false, false), 1.0, "zoom amplifies the shake")
	assert_almost_eq(ClipScorer.stability(5.0, 1.0, true, false), 0.9, 0.0001)
	assert_almost_eq(ClipScorer.stability(5.0, 1.0, false, true), 0.7, 0.0001)
	assert_almost_eq(ClipScorer.stability(5.0, 1.0, true, true), 0.63, 0.0001)


func test_a_phone_counts_forty_percent() -> void:
	assert_eq(ClipScorer.device_factor(true), 0.4)
	assert_eq(ClipScorer.device_factor(false), 1.0)


func test_worked_example_the_cow_at_25_m_in_a_lit_area_is_quality_40() -> void:
	assert_almost_eq(ClipScorer.angular_height(2.2, 25.0), 5.04, 0.02)
	var q: float = ClipScorer.sample_quality(_ctx())
	assert_almost_eq(q, 0.4, 0.01)
	var series: PackedFloat32Array = PackedFloat32Array()
	series.resize(15)
	series.fill(q)
	var quality: int = ClipScorer.clip_quality(series, PackedByteArray())
	assert_eq(quality, 40)
	assert_eq(roundi(quality * Filmable.weight(Filmable.Category.ZORKA)), 80, "80 points")


func test_worked_example_the_same_cow_at_4x_zoom_is_quality_100() -> void:
	var q: float = ClipScorer.sample_quality(_ctx({"hfov": 12.5, "zoom": 4.0}))
	assert_eq(q, 1.0)
	var series: PackedFloat32Array = PackedFloat32Array()
	series.resize(15)
	series.fill(q)
	assert_eq(ClipScorer.clip_quality(series, PackedByteArray()), 100)


func test_out_of_range_or_frame_is_zero() -> void:
	assert_eq(ClipScorer.sample_quality(_ctx({"distance": 60.1})), 0.0)
	assert_eq(ClipScorer.sample_quality(_ctx({"angle": 26.0})), 0.0)
	assert_gt(ClipScorer.sample_quality(_ctx({"distance": 12.0})), 0.0)


func test_all_factors_multiply() -> void:
	var clear: float = ClipScorer.sample_quality(_ctx({"distance": 12.0}))
	assert_almost_eq(ClipScorer.sample_quality(_ctx({"distance": 12.0, "clear_rays": 2})), clear * 2.0 / 3.0, 0.001)
	assert_almost_eq(ClipScorer.sample_quality(_ctx({"distance": 12.0, "lit": false})), clear * 0.3, 0.001)
	assert_almost_eq(ClipScorer.sample_quality(_ctx({"distance": 12.0, "phone": true})), clear * 0.4, 0.001)
	assert_almost_eq(ClipScorer.sample_quality(_ctx({"distance": 12.0, "vehicle": true})), clear * 0.7, 0.001)


func test_the_best_three_second_window_counts() -> void:
	var series: PackedFloat32Array = PackedFloat32Array()
	for index: int in 40:
		series.append(1.0 if index >= 20 and index < 35 else 0.0)
	assert_eq(ClipScorer.clip_quality(series, PackedByteArray()), 100, "15 perfect samples in a row")
	var scattered: PackedFloat32Array = PackedFloat32Array()
	for index: int in 40:
		scattered.append(1.0 if index % 2 == 0 else 0.0)
	assert_eq(ClipScorer.clip_quality(scattered, PackedByteArray()), 53, "8 of 15 in the best window")


func test_a_short_clip_scales_by_its_duration() -> void:
	var series: PackedFloat32Array = PackedFloat32Array()
	series.resize(5)
	series.fill(1.0)
	assert_eq(ClipScorer.clip_quality(series, PackedByteArray()), 33, "1 s of 3 s")
	assert_eq(ClipScorer.clip_quality(PackedFloat32Array(), PackedByteArray()), 0)


func test_an_action_overlap_gives_130_percent_capped_at_100() -> void:
	var series: PackedFloat32Array = PackedFloat32Array()
	series.resize(15)
	series.fill(0.5)
	var action: PackedByteArray = PackedByteArray()
	action.resize(15)
	assert_eq(ClipScorer.clip_quality(series, action), 50)
	action[7] = 1
	assert_eq(ClipScorer.clip_quality(series, action), 65)
	series.fill(0.9)
	assert_eq(ClipScorer.clip_quality(series, action), 100, "capped")


func test_an_action_outside_the_best_window_gives_nothing() -> void:
	var series: PackedFloat32Array = PackedFloat32Array()
	for index: int in 40:
		series.append(0.8 if index < 15 else 0.1)
	var action: PackedByteArray = PackedByteArray()
	action.resize(40)
	action[35] = 1
	assert_eq(ClipScorer.clip_quality(series, action), 80)


func test_the_team_score_sums_the_best_per_category_times_weight() -> void:
	var list: Array[Dictionary] = [
		{"scores": {"ARMAN_TAPE": 35}}, {"scores": {"ZORKA": 40}}, {"scores": {"ZORKA": 100}},
		{"scores": {"ZORKA_ATTACK": 100}}, {"scores": {"FARMER": 100}}, {"scores": {"REMAINS": 100}}, {"scores": {"WRECK": 100}},
	]
	assert_eq(TapeLog.score_of(list), 760, "35 + 200 + 250 + 150 + 75 + 50")
	var believe: Array[Dictionary] = [{"scores": {"ZORKA_ATTACK": 60}}, {"scores": {"ZORKA": 40}}]
	assert_eq(TapeLog.score_of(believe), 230, "the farmer's death at 60 plus a decent cow clip: believed")
	assert_true(TapeVerdict.police_believes(220, true))
	assert_false(TapeVerdict.police_believes(219, true))
	assert_false(TapeVerdict.police_believes(760, false), "nobody watched")
