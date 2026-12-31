extends GutTest
## Nobody can look away for a few seconds (`LookLock`): the view is drawn to the point and let go again.

func test_the_view_is_drawn_to_the_point_and_let_go() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	var lock: LookLock = LookLock.create(self)
	autofree(lock)
	var point: Vector3 = Vector3(10.0, 4.0, 10.0)
	lock.hold_on(point, 2.0)
	await wait_seconds(1.4)
	assert_true(lock.is_on())
	var view: Transform3D = player.view_transform()
	assert_lt((-view.basis.z).angle_to(point - view.origin), 0.08, "eyes on it")
	await wait_seconds(0.9)
	assert_false(lock.is_on())
	player.turn_view(1.0, 0.0)
	await wait_seconds(0.2)
	view = player.view_transform()
	assert_gt((-view.basis.z).angle_to(point - view.origin), 0.7, "free again")


func test_a_broken_call_does_nothing() -> void:
	var lock: LookLock = LookLock.create(self)
	autofree(lock)
	lock._apply_hold(Vector3(NAN, 0.0, 0.0), 3.0)
	assert_false(lock.is_on())
	lock._apply_hold(Vector3.ONE, INF)
	assert_false(lock.is_on())
	lock._apply_hold(Vector3.ONE, 900.0)
	assert_lte(lock._left, LookLock.LONGEST)


## A soft hold turns the head from rest to rest, gives the mouse back gently, and is there in the time it was given.
func test_a_soft_pull_begins_slowly_and_gets_there() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	var lock: LookLock = LookLock.create(self)
	autofree(lock)
	await wait_physics_frames(4)
	var point: Vector3 = Vector3(10.0, 2.0, -0.5)
	lock.hold_on(point, 3.0, 0.0, 0.9)
	var whole: float = _off(player, point)
	await wait_seconds(0.12)
	assert_gt(_off(player, point), whole * 0.85, "no jolt at the start")
	await wait_seconds(1.1)
	assert_lt(_off(player, point), 0.05, "eyes on it")
	lock.hold_on(Vector3(-10.0, 2.0, 0.5), 5.0, 0.0, 0.9)
	assert_gt(lock._soft, 1.1, "far to turn: no faster, but longer")


## Whoever runs on while the head is turned round would run the wrong way.
func test_the_feet_stand_as_long_as_they_are_asked_to() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	var lock: LookLock = LookLock.create(self)
	autofree(lock)
	await wait_physics_frames(2)
	lock.hold_on(Vector3(10.0, 2.0, 0.0), 0.4, 0.0, 0.3, true)
	assert_true(player.feet_locked)
	await wait_seconds(0.6)
	assert_false(player.feet_locked)
	lock.hold_on(Vector3(10.0, 2.0, 0.0), 3.0, 0.0, 0.3, true)
	remove_child(lock)
	assert_false(player.feet_locked, "the level went in the middle of it")


func _off(player: Player, point: Vector3) -> float:
	var view: Transform3D = player.view_transform()
	return (-view.basis.z).angle_to(point - view.origin)


## In a seat the head does not go round over the back: from over one shoulder to the other it turns past the front.
func test_a_rider_turns_past_the_front() -> void:
	assert_almost_eq(LookLock.way_round(-2.9, -2.8), TAU - 2.8, 0.001, "from the right shoulder to the left")
	assert_almost_eq(LookLock.way_round(-0.5, 1.2), 1.2, 0.001, "the short way where it is free")
	assert_almost_eq(LookLock.way_round(2.0, 1.1), 1.1, 0.001, "straight behind there is no other way")
