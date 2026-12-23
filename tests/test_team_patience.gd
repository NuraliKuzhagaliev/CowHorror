extends GutTest
## Waiting for the team: everybody, or part of it for long enough, and never an empty place.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _patience: TeamPatience


func before_each() -> void:
	_patience = TeamPatience.new()


func _player(peer: int, at: Vector3) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.set_multiplayer_authority(peer)
	add_child_autofree(made)
	made.set_physics_process(false)
	made.global_position = at
	return made


func test_the_whole_team_is_ready_at_once() -> void:
	var team: Array[Player] = [_player(1, Vector3.ZERO)]
	assert_true(_patience.is_ready(team, Vector3.ZERO, 5.0, 0.1))


func test_nobody_there_waits_for_ever() -> void:
	var team: Array[Player] = [_player(1, Vector3(90.0, 0.0, 0.0))]
	for step: int in 20:
		assert_false(_patience.is_ready(team, Vector3.ZERO, 5.0, TeamPatience.SECONDS))


func test_the_missing_one_is_brought_after_a_while() -> void:
	var late: Player = _player(1, Vector3(90.0, 0.0, 0.0))
	var team: Array[Player] = [_player(2, Vector3(1.0, 0.0, 0.0)), late]
	assert_false(_patience.is_ready(team, Vector3.ZERO, 5.0, TeamPatience.SECONDS - 1.0))
	assert_true(_patience.is_ready(team, Vector3.ZERO, 5.0, 1.5))
	assert_lt(late.global_position.distance_to(Vector3.ZERO), 5.0)


## Somebody looking round the map is not torn away from it: a hint, and four minutes.
func test_an_active_one_is_left_to_explore() -> void:
	var late: Player = _player(1, Vector3(90.0, 0.0, 0.0))
	var team: Array[Player] = [_player(2, Vector3(1.0, 0.0, 0.0)), late]
	watch_signals(late)
	var seconds: int = 0
	while seconds < 600 and not _patience.is_ready(team, Vector3.ZERO, 5.0, 1.0):
		seconds += 1
		# A few steps, or only a look, every 20 seconds.
		if seconds % 40 == 0:
			late.global_position.x += 1.0
		elif seconds % 20 == 0:
			late.set_pitch(late.get_pitch() + 0.1)
		if seconds == int(TeamPatience.HINT_SECONDS) - 2:
			assert_signal_not_emitted(late, "message_requested")
	assert_almost_eq(float(seconds), TeamPatience.ACTIVE_SECONDS, 2.0, "brought at last")
	assert_lt(late.global_position.distance_to(Vector3.ZERO), 5.0)
	assert_signal_emitted_with_parameters(late, "message_requested", [TeamPatience.MSG_TEAM_WAITS])
	assert_signal_emit_count(late, "message_requested", 1, "not more often than once a minute (of real time)")


func test_one_who_stops_moving_is_idle_from_then_on() -> void:
	var late: Player = _player(1, Vector3(90.0, 0.0, 0.0))
	var team: Array[Player] = [_player(2, Vector3(1.0, 0.0, 0.0)), late]
	_patience.is_ready(team, Vector3.ZERO, 5.0, 30.0)
	late.global_position.x += 5.0
	assert_false(_patience.is_ready(team, Vector3.ZERO, 5.0, 1.0))
	assert_false(_patience.is_ready(team, Vector3.ZERO, 5.0, TeamPatience.SECONDS - 1.0))
	assert_true(_patience.is_ready(team, Vector3.ZERO, 5.0, 1.5))


func test_the_idle_one_is_brought_and_the_active_one_is_not() -> void:
	var idle: Player = _player(1, Vector3(90.0, 0.0, 0.0))
	var active: Player = _player(3, Vector3(-90.0, 0.0, 0.0))
	var team: Array[Player] = [_player(2, Vector3(1.0, 0.0, 0.0)), idle, active]
	for second: int in 50:
		active.global_position.z += 0.5
		assert_false(_patience.is_ready(team, Vector3.ZERO, 5.0, 1.0))
	assert_lt(idle.global_position.distance_to(Vector3.ZERO), 5.0)
	assert_gt(active.global_position.distance_to(Vector3.ZERO), 80.0)


## Brought once and still not moving: nobody waits for them a second time. Moving again makes them one of the team.
func test_whoever_was_brought_is_not_waited_for_again() -> void:
	var late: Player = _player(1, Vector3(90.0, 0.0, 0.0))
	var first: Player = _player(2, Vector3(1.0, 0.0, 0.0))
	var team: Array[Player] = [first, late]
	_patience.is_ready(team, Vector3.ZERO, 5.0, TeamPatience.SECONDS)
	assert_eq(_patience.awake(team), [first] as Array[Player])
	first.global_position = Vector3(0.0, 0.0, 60.0)
	assert_true(_patience.is_ready(team, Vector3(0.0, 0.0, 60.0), 5.0, 0.1), "brought along at once")
	assert_lt(late.global_position.distance_to(first.global_position), 5.0)
	late.global_position += Vector3(6.0, 0.0, 0.0)
	assert_eq(_patience.awake(team).size(), 2, "back at the keyboard")
