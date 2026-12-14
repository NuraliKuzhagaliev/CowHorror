extends GutTest
## The pure rules of chapter 3 (N3Rules): fuel numbers, the verdict edges, the attack timeline, the restore mapping.


func test_the_seed_picks_one_of_three_sheds_and_every_shed_comes_up() -> void:
	var seen: Dictionary[int, bool] = {}
	for seed_value: int in range(1, 200):
		var shed: int = N3Rules.canister_shed(seed_value)
		assert_between(shed, 0, N3Rules.CANISTER_SHEDS.size() - 1)
		assert_eq(shed, N3Rules.canister_shed(seed_value), "same seed, same shed")
		seen[shed] = true
	assert_eq(seen.size(), 3, "every shed is possible")


func test_six_litres_is_enough_and_five_point_nine_is_not() -> void:
	assert_true(N3Rules.fuel_ready(6.0))
	assert_true(N3Rules.fuel_ready(10.0))
	assert_false(N3Rules.fuel_ready(5.9))
	assert_false(N3Rules.fuel_ready(0.0))


func test_both_fuel_routes_reach_the_needed_litres() -> void:
	assert_true(N3Rules.fuel_ready(N3Rules.CAN_FULL_LITRES), "the full canister alone")
	assert_true(N3Rules.fuel_ready(N3Rules.SIPHON_LITRES), "hose + empty canister + siphon")


func test_the_police_believe_at_220_and_not_at_219_and_not_without_a_showing() -> void:
	assert_eq(N3Rules.verdict_for(220, true), N3Rules.Verdict.BELIEVE)
	assert_eq(N3Rules.verdict_for(219, true), N3Rules.Verdict.SCEPTICAL)
	assert_eq(N3Rules.verdict_for(760, false), N3Rules.Verdict.SCEPTICAL, "nothing shown, nothing believed")
	assert_eq(N3Rules.verdict_for(0, true), N3Rules.Verdict.SCEPTICAL)


func test_the_attack_starts_when_everybody_is_near_the_niva_or_after_30_seconds() -> void:
	var niva: Vector3 = Vector3(114.0, 0.0, -540.0)
	assert_true(N3Rules.attack_due([Vector3(110.0, 0.0, -535.0)] as Array[Vector3], niva, 1.0))
	assert_false(N3Rules.attack_due([Vector3(110.0, 0.0, -535.0), Vector3(114.0, 0.0, -500.0)] as Array[Vector3], niva, 1.0), "one is still far")
	assert_true(N3Rules.attack_due([Vector3(114.0, 0.0, -500.0)] as Array[Vector3], niva, 30.0), "the time ran out")
	assert_false(N3Rules.attack_due([] as Array[Vector3], niva, 5.0), "nobody alive: no attack yet")


func test_the_uaz_is_a_target_only_within_60_m_of_the_post() -> void:
	assert_true(N3Rules.uaz_is_target(N3Rules.POST_CENTRE + Vector3(0.0, 0.0, 59.0)))
	assert_false(N3Rules.uaz_is_target(N3Rules.POST_CENTRE + Vector3(0.0, 0.0, 61.0)))


func test_the_attack_is_safe_for_players_until_t27() -> void:
	assert_true(N3Rules.attack_is_safe(26.9))
	assert_false(N3Rules.attack_is_safe(27.0))


func test_the_attack_timeline_is_ordered_and_ends_with_the_release_at_27() -> void:
	var last: float = -1.0
	for entry: Dictionary in N3Rules.ATTACK_TIMELINE:
		assert_gte(float(entry["t"]), last, "ordered")
		last = float(entry["t"])
	assert_eq(N3Rules.ATTACK_TIMELINE[N3Rules.ATTACK_TIMELINE.size() - 1]["id"], &"release")
	assert_almost_eq(last, N3Rules.ATTACK_SAFE_UNTIL, 0.001)
	var by_id: Dictionary[StringName, float] = {}
	for entry: Dictionary in N3Rules.ATTACK_TIMELINE:
		by_id[entry["id"] as StringName] = float(entry["t"])
	assert_almost_eq(by_id[&"charge_uaz"], 3.0, 0.001)
	assert_almost_eq(by_id[&"gore_sadykov"], 8.0, 0.001)
	assert_almost_eq(by_id[&"bek_run"], 9.0, 0.001)
	assert_almost_eq(by_id[&"gore_bekov"], 13.0, 0.001)


func test_the_hint_ladder_has_three_rungs_at_180_360_600_seconds() -> void:
	assert_eq(N3Rules.hint_rung(179.0), 0)
	assert_eq(N3Rules.hint_rung(180.0), 1)
	assert_eq(N3Rules.hint_rung(360.0), 2)
	assert_eq(N3Rules.hint_rung(600.0), 3)


func test_a_restore_replays_the_walk_out_and_the_talk_never_the_verdict() -> void:
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.ATTACK)), N3Rules.Phase.WALK_OUT)
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.RUN)), N3Rules.Phase.WALK_OUT)
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.WALK_OUT)), N3Rules.Phase.WALK_OUT)
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.VERDICT)), N3Rules.Phase.POST)
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.REFUEL)), N3Rules.Phase.REFUEL)
	assert_eq(N3Story.restored_phase(int(N3Rules.Phase.ARRIVE)), N3Rules.Phase.ARRIVE)
	assert_eq(N3Story.restored_phase(999), N3Rules.Phase.WALK_OUT, "a broken value is the latest phase")


func test_the_reward_is_the_planners_flares_and_shells() -> void:
	assert_eq(ResourcePlanner.reward_flares(N3Rules.CHAPTER), 2)
	assert_eq(ResourcePlanner.shells(N3Rules.CHAPTER, true), 6, "2 in the shop and 4 from the police")
	var total: int = 0
	for reward: Dictionary in N3Rules.REWARDS:
		if reward["item"] == "shell":
			total += int(reward["count"])
	assert_eq(total, ResourcePlanner.POLICE_SHELLS)
