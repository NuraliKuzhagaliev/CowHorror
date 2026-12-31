extends GutTest
## The rule of the marks told without a word (DreamLesson): Arman goes to the right one at the first fork, looks where it
## points, goes there and is gone; he waits for whoever does not look, but not for ever; the marks answer whoever is right.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HOUSE: int = 1
## Where one stands when one understands, in each world, and which way one looks.
const PLACES: Array[Vector3] = [Vector3(0.0, 0.1, -17.0), Vector3(-14.5, 0.1, -16.0), Vector3(0.0, 0.1, -13.0), Vector3(2.4, 0.1, -23.0)]

var _ticks_before: int = Engine.physics_ticks_per_second


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = _ticks_before
	Engine.max_physics_steps_per_frame = 8


func _hurry() -> void:
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = _ticks_before * 6
	Engine.max_physics_steps_per_frame = 30


## The friends are gone and the first fork stands.
func _at_the_first_fork(theme: int, knows: bool = false) -> Dream:
	var dream: Dream = Dream.create(theme, 11, [-1, 0] as Array[int], knows)
	add_child_autofree(dream)
	await wait_physics_frames(3)
	dream.walker.place(PLACES[theme])
	dream.walker.rotation.y = PI / 2.0 if theme == HOUSE else 0.0
	dream.friends.finish()
	await wait_until(func() -> bool: return dream.lesson.stage != DreamLesson.Stage.WAIT, 14.0)
	assert_eq(dream.lesson.stage, DreamLesson.Stage.READ if knows else DreamLesson.Stage.COME, dream.theme)
	return dream


## Eyes that follow him, and feet that stay near him.
func _watch(dream: Dream) -> void:
	if dream.lesson.arman == null:
		return
	var to: Vector3 = DreamWay.flat(dream.lesson.arman.position - dream.walker.position)
	if to.length() > 7.0 and dream.theme != &"house":
		dream.walker.place(dream.walker.position + to.normalized() * 0.1)
	dream.walker.rotation.y = atan2(-to.x, -to.z)


func test_he_walks_to_the_right_mark_looks_where_it_points_goes_there_and_is_gone() -> void:
	_hurry()
	for theme: int in 4:
		var dream: Dream = await _at_the_first_fork(theme)
		watch_signals(dream)
		var lesson: DreamLesson = dream.lesson
		var came_from: Vector3 = DreamWay.flat(lesson.arman.position - dream.walker.position)
		assert_lt(came_from.dot(dream.walker.forward()), 0.0, "%s: out of the dark behind them, nobody sees him come" % dream.theme)
		var right: Vector3 = dream.way.right_place()
		var points: Vector3 = dream.way.right_way()
		var stood: Vector3 = Vector3.INF
		var looked: float = -1.0
		for tick: int in 2400:
			if lesson.is_over():
				break
			_watch(dream)
			if lesson.stage == DreamLesson.Stage.READ:
				stood = lesson.arman.position
				looked = maxf(looked, (-lesson.arman.basis.z).dot(points))
			await get_tree().physics_frame
		assert_lt(DreamWay.flat(stood - right).length(), 2.0, "%s: beside the right one" % dream.theme)
		assert_gt(looked, 0.97, "%s: he looks where it points" % dream.theme)
		assert_true(lesson.is_over(), "%s: he is gone" % dream.theme)
		assert_null(lesson.arman)
		assert_signal_emitted(dream, "taught", dream.theme)
		assert_true(dream.way.right_place().is_equal_approx(right), "%s: the mark is still there for the sleeper" % dream.theme)
		dream.friends.finish()
		await wait_physics_frames(60)
		assert_null(lesson.arman, "never again in this dream")
		clear_signal_watcher()
		dream.free()


func test_he_waits_for_who_does_not_look_but_not_for_ever() -> void:
	_hurry()
	for theme: int in [0, 2, 3]:
		var dream: Dream = await _at_the_first_fork(theme)
		var lesson: DreamLesson = dream.lesson
		for tick: int in 600:
			_watch(dream)
			if lesson.stage == DreamLesson.Stage.COME and not lesson._is_behind_them() and DreamWay.flat(lesson.arman.position - dream.walker.position).length() > 4.5:
				break
			await get_tree().physics_frame
		# They turn their back to him, whatever he does.
		var here: Vector3 = lesson.arman.position
		var to: Vector3 = DreamWay.flat(here - dream.walker.position)
		dream.walker.rotation.y = atan2(to.x, to.z)
		await wait_seconds(DreamLesson.PATIENCE * 0.6)
		assert_lt(lesson.arman.position.distance_to(here), 0.3, "%s: he waits, with his light" % dream.theme)
		var ticks: int = 0
		while not lesson.is_over() and ticks < 60 * 30:
			ticks += 1
			await get_tree().physics_frame
		assert_true(lesson.is_over(), "%s: and then goes on without them" % dream.theme)
		dream.free()


func test_in_a_later_dream_he_stands_there_already_and_only_looks() -> void:
	_hurry()
	for theme: int in 4:
		var dream: Dream = await _at_the_first_fork(theme, true)
		var lesson: DreamLesson = dream.lesson
		assert_lt(DreamWay.flat(lesson.arman.position - dream.way.right_place()).length(), 2.0, dream.theme)
		assert_gt((-lesson.arman.basis.z).dot(dream.way.right_way()), 0.97, "%s: he looks that way" % dream.theme)
		var ticks: int = 0
		while not lesson.is_over() and ticks < 60 * 12:
			_watch(dream)
			ticks += 1
			await get_tree().physics_frame
		assert_true(lesson.is_over(), dream.theme)
		assert_lt(ticks / 60.0, 8.0, "%s: shorter" % dream.theme)
		dream.free()


func test_who_is_shaken_awake_meanwhile_dreams_of_him_no_longer() -> void:
	for theme: int in 4:
		var dream: Dream = await _at_the_first_fork(theme)
		watch_signals(dream)
		dream.set_pressure(0.2)
		assert_not_null(dream.lesson.arman, "a touch does not wake")
		dream.set_pressure(0.6)
		assert_true(dream.lesson.is_over(), dream.theme)
		assert_null(dream.lesson.arman)
		assert_signal_not_emitted(dream, "taught", "he had shown nothing yet")
		assert_true(dream.way.right_place().is_finite(), "the way is there still")
		assert_false(dream.scares.is_waiting and dream.lesson.arman != null)
		clear_signal_watcher()
		dream.free()


func test_shaken_before_the_fork_there_is_no_lesson_at_all() -> void:
	var dream: Dream = Dream.create(3, 11, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	dream.set_pressure(0.6)
	assert_true(dream.is_realized)
	assert_true(dream.lesson.is_over())


func test_he_stands_still_while_the_game_is_paused() -> void:
	var dream: Dream = await _at_the_first_fork(2)
	await wait_physics_frames(30)
	var here: Vector3 = dream.lesson.arman.position
	var spent: float = dream.scale_of_it.known_for
	get_tree().paused = true
	for frame: int in 30:
		await get_tree().process_frame
	assert_eq(dream.lesson.arman.position, here)
	assert_eq(dream.scale_of_it.known_for, spent)
	get_tree().paused = false
	await wait_physics_frames(20)
	assert_ne(dream.lesson.arman.position, here, "and goes on afterwards")


func test_who_is_at_the_mark_before_him_sees_him_go_on_from_there() -> void:
	var dream: Dream = await _at_the_first_fork(3)
	var way: Vector3 = dream.way.right_way()
	dream.walker.place(dream.way.right_place() + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return dream.way.right_marks == 1, 2.0)
	assert_eq(dream.lesson.stage, DreamLesson.Stage.GO)
	await wait_until(func() -> bool: return dream.lesson.is_over(), 9.0)
	assert_true(dream.lesson.is_over())
	assert_ne(way, Vector3.ZERO)


func test_who_runs_into_a_false_one_meanwhile_is_left_alone_by_him() -> void:
	var dream: Dream = await _at_the_first_fork(3)
	for mark: DreamMark in (dream.way as DreamWayOpen).marks:
		if not mark.is_right:
			dream.walker.place(mark.position + Vector3.UP * 0.1)
			break
	await wait_until(func() -> bool: return dream.way.false_marks == 1, 2.0)
	assert_true(dream.lesson.is_over())


func test_at_the_first_fork_the_right_one_points_clearly_sideways() -> void:
	for theme: int in [0, 2, 3]:
		for number: int in [3, 8, 11, 42, 90210]:
			var dream: Dream = Dream.create(theme, number, [-1] as Array[int])
			add_child(dream)
			await wait_physics_frames(3)
			dream.walker.place(PLACES[theme])
			dream.friends.finish()
			await wait_until(func() -> bool: return dream.way.is_first_fork(), 14.0)
			var comes: Vector3 = DreamWay.flat(dream.way.right_place() - dream.walker.position).normalized()
			assert_between(absf(comes.angle_to(dream.way.right_way())), 0.6, 2.4, "%s, seed %d" % [dream.theme, number])
			if theme != 2:
				assert_true(dream.world.is_clear(dream.walker.position + Vector3.UP * DreamWalker.EYE, dream.way.right_place() + Vector3.UP * 1.3), "%s, seed %d: seen from there" % [dream.theme, number])
			if dream.way is DreamWayOpen and theme != 2:
				var way: DreamWayOpen = dream.way as DreamWayOpen
				assert_true(way._is_pointed_at(way.right_place(), way._ahead[1]), "%s, seed %d: nothing hides what it points at" % [dream.theme, number])
			dream.free()


# ---- the answer ------------------------------------------------------------------------------------------------------

func test_a_right_mark_answers_and_the_next_one_greets_from_where_it_points() -> void:
	for theme: int in [0, 2, 3]:
		var dream: Dream = await _at_the_first_fork(theme)
		dream.lesson.stop()
		var way: DreamWayOpen = dream.way as DreamWayOpen
		var right: DreamMark = way.right_mark()
		right.is_kept = true
		var points: Vector3 = right.onward
		dream.walker.place(right.position - points * 1.2 + Vector3.UP * 0.1)
		dream.walker.rotation.y = atan2(-points.x, -points.z)
		await wait_until(func() -> bool: return way.right_marks == 1, 2.0)
		assert_true(right.is_answering(), dream.theme)
		var brightest: float = 0.0
		var nodded: float = 1.0
		for tick: int in 100:
			brightest = maxf(brightest, right.lamp.get_meta(&"energy"))
			nodded = minf(nodded, right.looks_to().normalized().dot(points))
			await get_tree().physics_frame
		assert_gt(brightest, DreamMark.ENERGY[dream.theme].y * 1.5, "%s: it flares" % dream.theme)
		assert_gt(right.looks_to().normalized().dot(points), 0.98, "%s: and shows the way" % dream.theme)
		if theme == 0:
			assert_almost_eq(right.looks_to().length(), DreamMark.ANSWER_LEAN, 0.05, "the flame leans over")
		else:
			assert_lt(nodded, 0.5, "%s: it has looked at them first" % dream.theme)
		if theme == 3:
			assert_eq(right.lamp.light_color, DreamMark.WHITE)
		await wait_until(func() -> bool: return way.right_mark() != null and way.right_mark()._greets_for > 0.0, 8.0)
		assert_not_null(way.right_mark(), dream.theme)
		assert_gt(way.right_mark()._greets_for, 0.0, "%s: the next one is lit" % dream.theme)
		for mark: DreamMark in way.marks:
			if not mark.is_right:
				assert_lt(mark.light_now(), 0.01, "%s: and no other" % dream.theme)
		await wait_seconds(DreamMark.ANSWERS + DreamMark.DIES_IN)
		assert_almost_eq(float(right.lamp.get_meta(&"energy")), 0.0, 0.01, "%s: then it goes out" % dream.theme)
		dream.free()


func test_after_a_false_one_nothing_greets() -> void:
	var dream: Dream = await _at_the_first_fork(3)
	dream.lesson.stop()
	var way: DreamWayOpen = dream.way as DreamWayOpen
	dream.walker.place(way.marks.filter(func(mark: DreamMark) -> bool: return not mark.is_right)[0].position + Vector3.UP * 0.1)
	await wait_until(func() -> bool: return way.false_marks == 1 and not way.marks.is_empty(), 14.0)
	assert_eq(way.right_mark().is_greeting(), false)


func test_the_right_door_opens_a_hands_breadth_for_who_stops_before_it_and_a_false_one_does_not() -> void:
	var dream: Dream = await _at_the_first_fork(HOUSE)
	dream.lesson.stop()
	var way: DreamWayHouse = dream.way as DreamWayHouse
	var house: DreamHouse = dream.world.scenery as DreamHouse
	var door: DreamDoor = house.doors[way.right_door]
	var false_key: Vector3i = house.kinds.find_key(DreamDoor.Kind.FALSE)
	for key: Vector3i in [false_key, way.right_door] as Array[Vector3i]:
		dream.walker.place(way._place_of(key, -1.0) + Vector3.UP * 0.1)
		dream.walker.rotation.y = 0.0 if key.z < 0 else PI
		await wait_seconds(0.8)
		assert_false(house.doors[key].is_open)
		assert_eq(house.doors[key].is_answering(), key == way.right_door)
	assert_almost_eq(door._hinge.rotation.y, DreamDoor.ANSWER_ANGLE, 0.02)
	assert_eq(door.lit, 1.0, "its light stays")
	# Whoever goes away has it fall to again.
	dream.walker.place(way._place_of(way.right_door, -1.0) + Vector3(5.0, 0.1, 0.0))
	await wait_seconds(1.6)
	assert_false(door.is_answering())
	assert_almost_eq(door._hinge.rotation.y, 0.0, 0.02)


func test_a_barrel_that_has_gone_out_keeps_no_glow_inside() -> void:
	var dream: Dream = await _at_the_first_fork(0)
	dream.lesson.stop()
	var mark: DreamMark = (dream.way as DreamWayOpen).marks[0]
	mark.is_kept = true
	assert_gt(mark._embers.emission_energy_multiplier, 0.9)
	mark.spend()
	await wait_seconds(DreamMark.DIES_IN + 0.2)
	assert_eq(mark._embers.albedo_color * Color(1.0, 1.0, 1.0, 0.0), Color(0.0, 0.0, 0.0, 0.0))
	assert_eq(mark._embers.emission_energy_multiplier, 0.0)


# ---- the sleeper's machine --------------------------------------------------------------------------------------------

func test_the_sleepers_machine_remembers_who_has_been_shown_it() -> void:
	var level: Node3D = add_child_autofree(Node3D.new())
	level.name = "DreamLessonLevel"
	Graybox.box(level, Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0), Color.GRAY)
	var me: Player = add_child_autofree(PLAYER.instantiate())
	me.global_position = Vector3(0.0, 0.1, 0.0)
	var dreams: DreamDirector = DreamDirector.create(level)
	await wait_physics_frames(3)
	dreams.sleep(1)
	await wait_physics_frames(3)
	assert_false(dreams.dream.knows_the_rule)
	dreams.dream.taught.emit()
	dreams.reset()
	await wait_physics_frames(3)
	dreams.sleep(1)
	await wait_physics_frames(3)
	assert_true(dreams.dream.knows_the_rule, "the next dream shows it shorter, also after a checkpoint")
