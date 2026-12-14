extends GutTest
## The cow's scripted moves (docs/story/NEW_MECHANICS.md M8.6), the shotgun stagger (M12) and the edge patrol (M17.4),
## with the real node, the real physics frames and a real player.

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
	box.size = Vector3(200.0, 1.0, 200.0)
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
	_player.position = Vector3(60.0, 0.05, 60.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


# ---- the shotgun (M12) -----------------------------------------------------------------------------

func test_a_shot_staggers_her_for_two_seconds_and_she_goes_on() -> void:
	_zorka.investigate(Vector3(0.0, 0.0, -90.0))
	await wait_seconds(1.3)
	assert_eq(_zorka.state, Zorka.State.INVESTIGATE)
	var before: Vector3 = _zorka.global_position
	_zorka.on_shot(Vector3(0.0, 0.0, 10.0))
	assert_true(_zorka.is_staggered())
	await wait_seconds(1.5)
	assert_almost_eq(_zorka.global_position.z, before.z, 0.1, "she stands still while staggered")
	await wait_seconds(1.5)
	assert_false(_zorka.is_staggered())
	assert_lt(_zorka.global_position.z, before.z - 2.0, "she walks on afterwards")
	assert_eq(_zorka.state, Zorka.State.INVESTIGATE, "she resumes her state and does not flee")


func test_a_second_hit_inside_eight_seconds_does_nothing() -> void:
	_zorka.on_shot(Vector3.ZERO)
	assert_eq(_zorka.shots_taken, 1)
	await wait_seconds(2.3)
	_zorka.on_shot(Vector3.ZERO)
	assert_eq(_zorka.shots_taken, 1)
	assert_false(_zorka.is_staggered())
	await wait_seconds(6.0)
	_zorka.on_shot(Vector3.ZERO)
	assert_eq(_zorka.shots_taken, 2, "after the immune time she can be hit again")
	assert_true(_zorka.is_staggered())


func test_a_shot_is_weaker_than_a_flare() -> void:
	_zorka.on_shot(Vector3.ZERO)
	assert_ne(_zorka.state, Zorka.State.STUNNED)
	assert_ne(_zorka.state, Zorka.State.FLEE)
	await wait_seconds(2.3)
	_zorka.on_stunned(5.0)
	assert_eq(_zorka.state, Zorka.State.STUNNED, "a flare still stuns her")


# ---- scripted charge (M8.6) -------------------------------------------------------------------------

func test_a_scripted_charge_winds_up_runs_straight_and_holds() -> void:
	watch_signals(_zorka)
	_zorka.scripted_charge(Vector3(0.0, 0.0, -20.0), 8.5, true)
	assert_true(_zorka.is_scripted())
	assert_eq(_zorka.state, Zorka.State.WINDUP, "the bellow comes first")
	await wait_for_signal(_zorka.script_reached, 6.0)
	assert_signal_emitted(_zorka, "script_reached")
	assert_almost_eq(_zorka.global_position.z, -20.0, 0.9)
	assert_almost_eq(_zorka.global_position.x, 0.0, 0.3, "in a straight line")
	assert_eq(_zorka.state, Zorka.State.RECOVER, "she stands over it")
	var held: Vector3 = _zorka.global_position
	await wait_seconds(3.0)
	assert_eq(_zorka.global_position, held, "held until released")
	assert_true(_zorka.is_scripted())


func test_the_run_takes_the_time_of_its_speed() -> void:
	_zorka.scripted_charge(Vector3(0.0, 0.0, -34.0), 8.5, true)
	var started: float = Time.get_ticks_msec() / 1000.0
	await wait_for_signal(_zorka.script_reached, 8.0)
	var took: float = Time.get_ticks_msec() / 1000.0 - started
	# 0.8 s of bellow + 34 m at 8.5 m/s = 4.8 s.
	assert_between(took, 4.3, 5.8)


func test_release_gives_her_back_and_she_looks_at_the_nearest_player() -> void:
	_zorka.scripted_charge(Vector3(0.0, 0.0, -6.0), 8.5, true)
	await wait_for_signal(_zorka.script_reached, 4.0)
	_zorka.release_script()
	assert_false(_zorka.is_scripted())
	assert_eq(_zorka.state, Zorka.State.ALERT)
	assert_eq(_zorka._goal, _player.global_position)


func test_release_without_a_script_changes_nothing() -> void:
	var before: Zorka.State = _zorka.state
	_zorka.release_script()
	assert_eq(_zorka.state, before)


func test_a_slow_scripted_move_is_a_walk_without_a_bellow() -> void:
	_zorka.scripted_charge(Vector3(0.0, 0.0, -5.0), 1.8, true)
	assert_eq(_zorka.state, Zorka.State.CHARGE)
	await wait_for_signal(_zorka.script_reached, 8.0)
	assert_almost_eq(_zorka.global_position.z, -5.0, 0.9)


func test_a_player_in_the_way_is_shoved_aside_and_never_killed() -> void:
	_player.global_position = Vector3(0.5, 0.05, -10.0)
	await wait_physics_frames(2)
	_zorka.scripted_charge(Vector3(0.0, 0.0, -30.0), 8.5, true)
	await wait_for_signal(_zorka.script_reached, 8.0)
	assert_false(_player.is_dead, "never killed")
	assert_gt(absf(_player.global_position.x), 1.8, "pushed 2 m sideways")
	assert_true(_player.input_locked or _player.global_position.x != 0.5)
	await wait_seconds(1.3)
	assert_false(_player.input_locked, "the lock lasts a second")


func test_the_shove_is_once_per_pass() -> void:
	_player.global_position = Vector3(0.2, 0.05, -10.0)
	await wait_physics_frames(2)
	_zorka.scripted_charge(Vector3(0.0, 0.0, -30.0), 8.5, true)
	await wait_for_signal(_zorka.script_reached, 8.0)
	assert_lt(absf(_player.global_position.x), 2.6, "not thrown far by a second shove")


func test_without_ignore_players_she_kills_what_she_reaches() -> void:
	_player.global_position = Vector3(0.0, 0.05, -10.0)
	await wait_physics_frames(2)
	_zorka.scripted_charge(Vector3(0.0, 0.0, -30.0), 8.5, false)
	await wait_seconds(4.0)
	assert_true(_player.is_dead)


func test_a_flare_and_a_noise_do_not_change_a_scripted_move() -> void:
	_zorka.scripted_charge(Vector3(0.0, 0.0, -30.0), 8.5, true)
	await wait_seconds(1.2)
	_zorka.on_stunned(5.0)
	assert_ne(_zorka.state, Zorka.State.STUNNED)
	_noise.emit(Vector3(40.0, 0.0, 0.0), 80.0, NoiseSystem.Kind.ITEM, 0)
	_zorka.go_backstage(30.0)
	_zorka.investigate(Vector3(40.0, 0.0, 0.0))
	await wait_for_signal(_zorka.script_reached, 8.0)
	assert_almost_eq(_zorka.global_position.z, -30.0, 0.9)


# ---- the edge patrol (M17.4) -------------------------------------------------------------------------

func test_the_edge_patrol_picks_points_between_28_and_34_metres() -> void:
	_zorka.patrol_ring(Vector3.ZERO, 31.0)
	assert_true(_zorka.is_ring_patrolling())
	var angles: Array[float] = []
	for index: int in 300:
		var point: Vector3 = _zorka._next_ring_point()
		var radius: float = Vector2(point.x, point.z).length()
		assert_between(radius, 28.0, 34.0, "point %d" % index)
		angles.append(atan2(point.z, point.x))
	assert_ne(angles[0], angles[10], "she goes round")


func test_the_edge_patrol_goes_round_at_walking_speed() -> void:
	_zorka.global_position = Vector3(31.0, 0.05, 0.0)
	_zorka.patrol_ring(Vector3.ZERO, 31.0)
	_zorka._enter(Zorka.State.PATROL, 0.0)
	var start: Vector3 = _zorka.global_position
	var low: float = INF
	var high: float = 0.0
	for index: int in 20:
		await wait_seconds(1.0)
		var flat: float = Vector2(_zorka.global_position.x, _zorka.global_position.z).length()
		low = minf(low, flat)
		high = maxf(high, flat)
	var travelled: float = _zorka.global_position.distance_to(start)
	assert_gt(travelled, 8.0, "she walks")
	assert_lt(travelled, 20.0 * Zorka.WALK_SPEED + 3.0, "no faster than a walk")
	assert_between(low, 26.0, 36.0)
	assert_between(high, 26.0, 37.0)


func test_the_edge_patrol_stares_for_six_seconds_and_bellows_each_minute() -> void:
	_zorka.patrol_ring(Vector3.ZERO, 31.0)
	_player.global_position = Vector3(5.0, 0.05, 0.0)
	_zorka._ring_stare_at = 0.0
	assert_true(_zorka._ring_patrol(0.1), "it stands to stare")
	assert_eq(_zorka._ring_stare_left, Zorka.RING_STARE_SECONDS)
	assert_between(_zorka._ring_stare_at - _zorka._clock, 46.0, 66.0, "the next stare is 40 to 60 s after the end of this one")
	var stood: int = 0
	while _zorka._ring_stare_left > 0.0 and stood < 100:
		_zorka._ring_patrol(0.1)
		stood += 1
	assert_between(stood, 58, 62, "six seconds of 0.1 s steps")
	assert_false(_zorka._ring_patrol(0.1), "then she walks on")
	_zorka._ring_bellow_at = _zorka._clock
	_zorka._ring_patrol(0.1)
	assert_gt(_zorka._ring_bellow_at, _zorka._clock + 59.0, "one bellow a minute")


func test_the_edge_patrol_ignores_the_directors_dispatch_and_ends_on_zero() -> void:
	_zorka.patrol_ring(Vector3.ZERO, 31.0)
	var goal: Vector3 = _zorka._goal
	_zorka.patrol_towards(Vector3(80.0, 0.0, 80.0))
	assert_eq(_zorka._goal, goal)
	_zorka.patrol_ring(Vector3.ZERO, 0.0)
	assert_false(_zorka.is_ring_patrolling())
