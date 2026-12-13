extends GutTest
## The cow's senses, states and the numbers behind them.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _zorka: Zorka
var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_zorka = Zorka.new()
	_zorka.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(_zorka)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 30.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _place_player(at: Vector3) -> void:
	_player.global_position = at
	await wait_physics_frames(1)


func test_the_difficulty_table_follows_the_design() -> void:
	assert_eq(DifficultyTable.for_players(1).search_seconds, 15.0)
	assert_eq(DifficultyTable.for_players(2).doom_deaths, 1)
	assert_eq(DifficultyTable.for_players(4).hearing_multiplier, 1.15)
	assert_eq(DifficultyTable.for_players(4).cow_sight_seconds, 1.1)
	assert_eq(DifficultyTable.for_players(1).scare_multiplier, 1.0, "solo is not scarier: one difficulty, harder with more players")
	assert_eq(DifficultyTable.for_players(1).flares_in_game, 6)
	assert_eq(DifficultyTable.for_players(9).flares_in_game, 12, "more than four counts as four")
	assert_eq(DifficultyTable.for_players(0).flares_in_game, 6)


func test_the_target_score_uses_the_weights() -> void:
	var loud: Dictionary = {"id": 1, "noise": 1.0, "distance": 30.0}
	assert_almost_eq(TargetSelector.score(loud, 30.0), 0.35, 0.001)
	var near_lit: Dictionary = {"id": 2, "visible": 1.0, "in_light": 1.0, "distance": 0.0}
	assert_almost_eq(TargetSelector.score(near_lit, 30.0), 0.25 + 0.15 + 0.15, 0.001)


func test_the_target_sticks_until_another_clearly_leads_for_a_while() -> void:
	var selector: TargetSelector = TargetSelector.new()
	var a: Dictionary = {"id": 1, "visible": 1.0, "distance": 10.0}
	var b: Dictionary = {"id": 2, "visible": 1.0, "distance": 10.0}
	assert_eq(selector.choose([a, b], 0.0), 1)
	b["noise"] = 0.2
	assert_eq(selector.choose([a, b], 1.0), 1, "a small lead does not switch")
	b["noise"] = 1.0
	b["in_light"] = 1.0
	assert_eq(selector.choose([a, b], 2.0), 1, "a big lead must last")
	assert_eq(selector.choose([a, b], 3.0), 1, "1 s is not enough")
	assert_eq(selector.choose([a, b], 3.6), 2, "1.6 s is")
	assert_eq(selector.choose([], 4.0), 0)


func test_a_short_lead_that_ends_does_not_switch() -> void:
	var selector: TargetSelector = TargetSelector.new()
	var a: Dictionary = {"id": 1, "visible": 1.0, "distance": 10.0}
	var b: Dictionary = {"id": 2, "visible": 1.0, "noise": 1.0, "in_light": 1.0, "distance": 10.0}
	selector.choose([a], 0.0)
	selector.choose([a, b], 1.0)
	b["noise"] = 0.0
	b["in_light"] = 0.0
	selector.choose([a, b], 2.0)
	assert_eq(selector.choose([a, b], 4.0), 1)


func test_sight_cone_and_range() -> void:
	var forward: Vector3 = Vector3.FORWARD
	assert_true(Zorka.notices(forward, Vector3(0, 0, -9.0), false, false))
	assert_false(Zorka.notices(forward, Vector3(0, 0, -12.0), false, false), "too far in the dark")
	assert_true(Zorka.notices(forward, Vector3(0, 0, -18.0), true, false), "a lit player is seen further")
	assert_false(Zorka.notices(forward, Vector3(0, 0, 5.0), false, false), "behind her")
	assert_false(Zorka.notices(forward, Vector3(0, 0, 2.0), false, false), "still behind her")
	assert_true(Zorka.notices(forward, Vector3(0, 0, 2.5), false, true), "a runner is noticed all around")
	assert_false(Zorka.notices(forward, Vector3(0, 0, 4.0), false, true), "but only 3 m")
	assert_false(Zorka.notices(forward, Vector3(8.0, 0, -2.0), false, false), "outside 100 degrees")


func test_she_hears_a_loud_noise_and_goes_to_look() -> void:
	NoiseSystem.report(Vector3(10.0, 0.0, 0.0), 14.0, NoiseSystem.Kind.FOOTSTEP, 1)
	assert_eq(_zorka.state, Zorka.State.ALERT)
	await wait_seconds(Zorka.ALERT_SECONDS + 0.3)
	assert_eq(_zorka.state, Zorka.State.INVESTIGATE)
	assert_lt(_zorka._goal.distance_to(Vector3(10.0, 0.0, 0.0)), Zorka.NOISE_ERROR_MAX + 0.1)
	assert_gt(_zorka._goal.distance_to(Vector3(10.0, 0.0, 0.0)), Zorka.NOISE_ERROR_MIN - 0.1)


func test_a_far_or_quiet_noise_is_ignored() -> void:
	NoiseSystem.report(Vector3(30.0, 0.0, 0.0), 14.0, NoiseSystem.Kind.FOOTSTEP, 1)
	assert_eq(_zorka.state, Zorka.State.PATROL)


func test_she_sees_chases_and_catches_a_player_in_front() -> void:
	_zorka.rotation.y = PI
	await _place_player(Vector3(0.0, 0.05, 6.0))
	await wait_seconds(0.2)
	assert_gt(_zorka.sight_meter, 0.0)
	await wait_seconds(1.6)
	assert_true(
		_zorka.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.SEARCH] or _player.is_dead,
		"she noticed the player"
	)
	await wait_seconds(5.0)
	assert_true(_player.is_dead, "she caught the player")


func test_a_player_behind_her_is_not_seen() -> void:
	_zorka.rotation.y = 0.0
	await _place_player(Vector3(0.0, 0.05, 6.0))
	await wait_seconds(2.0)
	assert_eq(_zorka.sight_meter, 0.0)
	assert_false(_player.is_dead)


func test_a_hidden_player_is_not_seen() -> void:
	_zorka.rotation.y = PI
	await _place_player(Vector3(0.0, 0.05, 6.0))
	_player.hiding.spot = autofree(HideSpot.new())
	await wait_seconds(2.0)
	assert_eq(_zorka.sight_meter, 0.0)


func test_a_flare_stuns_then_she_flees_then_shrugs_flares_off() -> void:
	_zorka.on_stunned(0.3)
	assert_eq(_zorka.state, Zorka.State.STUNNED)
	_zorka.on_stunned(9.0)
	assert_lt(_zorka._timer, 1.0, "a second flare does not extend the stun")
	await wait_seconds(0.6)
	assert_eq(_zorka.state, Zorka.State.FLEE)
	_zorka._timer = 0.0
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.PATROL)
	_zorka.on_stunned(5.0)
	assert_eq(_zorka.state, Zorka.State.PATROL, "immune for 30 s")
	_zorka._immune_until = 0.0
	_zorka.on_stunned(5.0)
	assert_eq(_zorka.state, Zorka.State.STUNNED)


func test_she_gives_up_after_searching() -> void:
	_zorka._last_known = _zorka.global_position
	_zorka._enter(Zorka.State.SEARCH, 0.2)
	await wait_seconds(0.5)
	assert_eq(_zorka.state, Zorka.State.PATROL)


func test_the_bell_is_silent_when_she_listens() -> void:
	NoiseSystem.report(Vector3(10.0, 0.0, 0.0), 14.0, NoiseSystem.Kind.FOOTSTEP, 1)
	await wait_physics_frames(2)
	assert_false(_zorka.bell_ringing, "she stands still to listen")
	await wait_seconds(1.8)
	assert_true(_zorka.bell_ringing, "and rings while she walks")


func test_a_rider_is_reached_from_beside_the_vehicle() -> void:
	await _place_player(Vector3(0.0, 0.05, -2.4))
	assert_false(_zorka._can_reach(_player), "on foot, 2.4 m is out of reach")
	_player.vehicle = Vehicle.create(Vehicle.Kind.CAR)
	assert_true(_zorka._can_reach(_player), "in a car the body keeps her away from the seat, so she reaches further")
	_player.vehicle.free()
	_player.vehicle = null
