extends GutTest
## Hiding checks, the Director and the herd.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _zorka: Zorka
var _player: Player
var _spot: HideSpot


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
	_player.position = Vector3(0.0, 0.05, 40.0)
	add_child_autofree(_player)
	_spot = HideSpot.new()
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	_spot.add_child(interactable)
	_spot.position = Vector3(0.0, 0.0, 5.0)
	add_child_autofree(_spot)
	await wait_physics_frames(3)


func _hide(with_cue: bool) -> void:
	_spot._apply_enter.rpc(1)
	_player.hiding.has_cue = with_cue
	await wait_physics_frames(1)


func _search_near_the_spot() -> void:
	_zorka.rotation.y = 0.0
	_zorka._last_known = _zorka.global_position
	_zorka._enter(Zorka.State.SEARCH, 10.0)


func test_a_cued_hiding_spot_is_checked_and_the_player_dies() -> void:
	await _hide(true)
	_zorka.roll_override = 0.0
	_search_near_the_spot()
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)
	await wait_seconds(3.0)
	assert_true(_player.is_dead)


func test_a_spot_without_a_cue_is_safe() -> void:
	await _hide(false)
	_zorka.roll_override = 0.0
	_search_near_the_spot()
	await wait_seconds(1.0)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT)
	assert_false(_player.is_dead)


func test_the_check_can_miss_by_chance() -> void:
	await _hide(true)
	_zorka.roll_override = 0.99
	_search_near_the_spot()
	await wait_seconds(1.0)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT)


func test_no_checks_in_chapter_three() -> void:
	await _hide(true)
	_zorka.checks_enabled = false
	_zorka.roll_override = 0.0
	_search_near_the_spot()
	await wait_seconds(1.0)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT)


func test_a_distant_noise_pulls_her_off_the_check() -> void:
	await _hide(true)
	_zorka.roll_override = 0.0
	_search_near_the_spot()
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)
	NoiseSystem.report(Vector3(-8.0, 0.0, 0.0), 30.0, NoiseSystem.Kind.ITEM, 0)
	assert_eq(_zorka.state, Zorka.State.ALERT)
	await wait_seconds(2.0)
	assert_false(_player.is_dead)


func test_noise_made_while_hiding_is_a_cue() -> void:
	await _hide(false)
	NoiseSystem.report(Vector3(0.0, 0.0, 6.0), 30.0, NoiseSystem.Kind.GASP, 1)
	assert_true(_player.hiding.has_cue)


func test_the_same_spot_three_times_is_a_cue() -> void:
	for round: int in 3:
		_player.hiding.begin(_spot, 0)
		_player.hiding.spot = null
		if round < 2:
			assert_false(_player.hiding.has_cue)
	assert_true(_player.hiding.has_cue)


func test_the_pause_length_follows_the_table() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.difficulty = DifficultyTable.for_players(4)
	assert_eq(director.pause_seconds(0.0), 30.0)
	assert_eq(director.pause_seconds(1.0), 50.0)


func test_each_scare_event_plays_once() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var seen: Array[String] = []
	for i: int in 5:
		var key: String = director.next_scare()
		if key != "":
			seen.append(key)
	assert_eq(seen.size(), MonsterDirector.SCARES.size())
	assert_eq(director.next_scare(), "")


func test_a_long_chase_ends_with_a_rest_backstage() -> void:
	var backstage: Marker3D = add_child_autofree(Marker3D.new())
	backstage.position = Vector3(-30.0, 0.0, -30.0)
	backstage.add_to_group(&"backstage_points")
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.zorka = _zorka
	_zorka._enter(Zorka.State.CHASE, 0.0)
	director._apply_peak_rule(MonsterDirector.LONG_CHASE_SECONDS + 1.0)
	assert_eq(_zorka.state, Zorka.State.BACKSTAGE)
	assert_false(_zorka.visible)
	assert_lt(_zorka.global_position.x, -20.0)
	_zorka._timer = 0.0
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.PATROL)
	assert_true(_zorka.visible)


func test_menace_rises_when_chased_and_falls_after() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.zorka = _zorka
	_zorka._enter(Zorka.State.CHASE, 0.0)
	_zorka.selector.current = 1
	var players: Array[Player] = [_player]
	director._update_menace(players, 1.0)
	assert_eq(director.menace_of(1), MonsterDirector.RISE_CHASED)
	_zorka._enter(Zorka.State.PATROL, 0.0)
	director._update_menace(players, 1.0)
	assert_eq(director.menace_of(1), MonsterDirector.RISE_CHASED - MonsterDirector.FALL)


func test_the_idle_cow_is_sent_to_the_zone_not_the_spot() -> void:
	var point: Marker3D = add_child_autofree(Marker3D.new())
	point.position = Vector3(20.0, 0.0, 30.0)
	point.add_to_group(&"patrol_points")
	_zorka.patrol_towards(Vector3(18.0, 0.0, 27.0))
	assert_eq(_zorka._goal, Vector3(20.0, 0.0, 30.0))


func test_the_herd_cow_alarm_rules() -> void:
	var near: Vector3 = Vector3(0.0, 0.0, -3.0)
	assert_true(HerdCow.alarms(near, true, false, Vector3.FORWARD), "running")
	assert_true(HerdCow.alarms(near, false, true, Vector3.FORWARD), "a light in her face")
	assert_false(HerdCow.alarms(near, false, true, Vector3.RIGHT), "a light elsewhere")
	assert_false(HerdCow.alarms(near, false, false, Vector3.FORWARD), "walking quietly")
	assert_false(HerdCow.alarms(Vector3(0.0, 0.0, -6.0), true, false, Vector3.FORWARD), "too far")


func test_a_cow_moos_and_the_moo_is_heard() -> void:
	var cow: HerdCow = add_child_autofree(HerdCow.new())
	cow.position = Vector3(10.0, 0.0, 0.0)
	await wait_physics_frames(2)
	watch_signals(_noise)
	cow._on_noise(Vector3(10.0, 0.0, 1.0), 6.0, NoiseSystem.Kind.ITEM, 1)
	assert_signal_emitted(_noise, "noise_made")
	assert_eq(get_signal_parameters(_noise, "noise_made", 0)[1], HerdCow.MOO_RADIUS)
	assert_eq(_zorka.state, Zorka.State.ALERT, "the moo draws Zorka")


func test_a_hidden_player_is_not_caught_by_walking_up_to_the_spot() -> void:
	await _hide(false)
	await wait_seconds(HideController.ENTER_SECONDS + 0.1)
	_player.global_position = _spot.global_position
	_zorka.global_position = _spot.global_position + Vector3(0.0, 0.0, 1.0)
	_zorka._enter(Zorka.State.CHASE, 0.0)
	_zorka._last_known = _spot.global_position
	await wait_seconds(1.0)
	assert_false(_player.is_dead)


func test_a_player_above_her_is_out_of_reach() -> void:
	_player.global_position = Vector3(0.0, 2.5, 0.5)
	await wait_physics_frames(1)
	assert_false(_zorka._can_reach(_player), "a hayloft above her is safe")
	_player.global_position = Vector3(0.0, 0.05, 0.5)
	await wait_physics_frames(1)
	assert_true(_zorka._can_reach(_player))


func test_a_wall_between_stops_the_gore() -> void:
	var wall: StaticBody3D = add_child_autofree(StaticBody3D.new())
	wall.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 0.1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, 0.75)
	_player.global_position = Vector3(0.0, 0.05, 1.2)
	await wait_physics_frames(2)
	assert_false(_zorka._can_reach(_player))


func test_investigating_ends_even_if_the_goal_cannot_be_reached() -> void:
	_zorka._goal = Vector3(0.0, 0.0, -90.0)
	_zorka._enter(Zorka.State.INVESTIGATE, 0.3)
	await wait_seconds(0.6)
	assert_eq(_zorka.state, Zorka.State.SEARCH)
	assert_eq(_zorka._last_known, Vector3(0.0, 0.0, -90.0), "she searches where the noise was")


func test_a_noise_at_the_checked_spot_does_not_save_the_hider() -> void:
	await _hide(true)
	_zorka.roll_override = 0.0
	_search_near_the_spot()
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)
	NoiseSystem.report(_spot.global_position, 30.0, NoiseSystem.Kind.GASP, 1)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)


func test_the_peak_comes_from_a_real_chase() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.zorka = _zorka
	_zorka._enter(Zorka.State.CHASE, 0.0)
	_zorka.selector.current = 1
	var players: Array[Player] = [_player]
	var seconds: float = 0.0
	while director.menace_of(1) <= MonsterDirector.PEAK_MENACE and seconds < 60.0:
		director._update_menace(players, 0.5)
		seconds += 0.5
	assert_gt(seconds, 20.0, "a chase is not cut short at once")
	assert_lt(seconds, 40.0, "but the peak comes before the long-chase limit")


func test_menace_of_the_dead_is_forgotten() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.zorka = _zorka
	director._menace[7] = 90.0
	director._update_menace([_player] as Array[Player], 0.1)
	assert_false(director._menace.has(7))


func test_she_leaves_for_backstage_only_when_unseen() -> void:
	var backstage: Marker3D = add_child_autofree(Marker3D.new())
	backstage.position = Vector3(-30.0, 0.0, -30.0)
	backstage.add_to_group(&"backstage_points")
	_player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_physics_frames(2)
	_zorka.go_backstage(30.0)
	assert_ne(_zorka.state, Zorka.State.BACKSTAGE, "the player sees her")
	_player.global_position = Vector3(0.0, 0.05, 60.0)
	await wait_physics_frames(3)
	assert_eq(_zorka.state, Zorka.State.BACKSTAGE)


func test_her_voice_follows_her_state() -> void:
	_zorka._enter(Zorka.State.ALERT, 5.0)
	await wait_physics_frames(2)
	assert_true(_zorka.sound_log.has("bellow"), "a bellow when alerted")
	_zorka.sound_log.clear()
	_zorka._goal = Vector3(0.0, 0.0, -30.0)
	_zorka._enter(Zorka.State.INVESTIGATE, 20.0)
	await wait_seconds(1.5)
	assert_true(_zorka.sound_log.has("bell"), "the bell rings while she walks")
	_zorka._enter(Zorka.State.SEARCH, 5.0)
	_zorka._last_known = _zorka.global_position
	await wait_seconds(0.5)
	assert_true(_zorka.sound_log.has("breath"), "heavy breathing while she hunts")
	_zorka.sound_log.clear()
	_zorka._enter(Zorka.State.STUNNED, 5.0)
	await wait_seconds(1.0)
	assert_false(_zorka.sound_log.has("bell"), "silent when she stands still")


func test_the_bell_stops_when_she_stops_to_listen() -> void:
	_zorka._enter(Zorka.State.PATROL, 0.0)
	_zorka._patrol_until = 1000.0
	await wait_seconds(1.0)
	assert_false(_zorka.sound_log.has("bell"))


func test_a_charge_is_announced_by_a_bellow() -> void:
	_zorka._enter(Zorka.State.WINDUP, 1.0)
	await wait_physics_frames(2)
	assert_true(_zorka.sound_log.has("bellow"))


func test_a_herd_cow_moo_sounds() -> void:
	var cow: HerdCow = add_child_autofree(HerdCow.new())
	await wait_physics_frames(2)
	cow._moo(1)
	assert_eq(cow.moo_count, 1)


func test_the_director_also_pressures_and_limits_the_farmer() -> void:
	_zorka.queue_free()
	await wait_physics_frames(2)
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(0.0, 0.05, 36.0)
	add_child_autofree(farmer)
	await wait_physics_frames(2)
	var players: Array[Player] = [_player] as Array[Player]
	director._update_menace(players, 1.0)
	assert_gt(director.menace_of(_player.get_multiplayer_authority()), 0.0, "the farmer 4 m away builds menace")
	farmer.state = Zorka.State.CHASE
	director._apply_peak_rule(MonsterDirector.LONG_CHASE_SECONDS + 1.0)
	assert_false(farmer.is_hunting(), "a long chase ends for him too (backstage once nobody watches)")


func test_the_monster_that_started_hunting_later_yields() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(30.0, 0.05, 0.0)
	add_child_autofree(farmer)
	await wait_physics_frames(2)
	_zorka.state = Zorka.State.CHASE
	director._enforce_single_hunter()
	farmer.state = Zorka.State.CHASE
	director._clock = 5.0
	director._enforce_single_hunter()
	assert_true(_zorka.is_hunting(), "the cow began first and keeps the hunt")
	assert_false(farmer.is_hunting())


func test_after_a_death_she_stands_and_flares_do_nothing() -> void:
	_deaths.is_doomed = true
	assert_true(_zorka._is_doom())
	_zorka.state = Zorka.State.CHASE
	_zorka.velocity = Vector3(3.0, 0.0, 1.0)
	await wait_physics_frames(4)
	assert_almost_eq(Vector2(_zorka.velocity.x, _zorka.velocity.z).length(), 0.0, 0.01, "nobody is hunted while the team goes back")
	_zorka.on_stunned(5.0)
	assert_ne(_zorka.state, Zorka.State.STUNNED, "a flare does nothing now")
	_deaths.is_doomed = false
	assert_false(_zorka._is_doom())
