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
