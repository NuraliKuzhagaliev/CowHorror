extends GutTest
## The way out of each dream (DreamWay): whoever reads the marks right walks out of every world, from many seeds; what the
## marks tell; what a false one costs; and how a dream ends at the top and at the bottom of its scale.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SEEDS: Array[int] = [3, 8, 42, 90210]
const STEP: float = 1.0 / 60.0
## Longer than this nobody walks (seconds of the dream).
const PATIENCE: float = 150.0

var _ticks_before: int = Engine.physics_ticks_per_second


func after_each() -> void:
	Input.action_release(&"move_forward")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = _ticks_before
	Engine.max_physics_steps_per_frame = 8


## Eight times as fast, each step as long as in the game.
func _hurry() -> void:
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = _ticks_before * 8
	Engine.max_physics_steps_per_frame = 40


func _dream(theme: int, number: int) -> Dream:
	var dream: Dream = Dream.create(theme, number, [-1, 0] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	return dream


## The friends are gone, the first fork stands.
func _at_a_fork(theme: int, number: int) -> Dream:
	var dream: Dream = await _dream(theme, number)
	dream.friends.finish()
	dream.scares.is_quiet = true
	if dream.theme == &"house":
		dream.walker.place(Vector3(-20.0, 0.1, -16.0))
	await wait_until(func() -> bool: return dream.way.right_place().is_finite(), 12.0)
	assert_true(dream.way.right_place().is_finite(), "%s has a fork" % dream.theme)
	return dream


## Walks to the right mark as somebody would who reads them: never through a wall, never over a hole.
class Reader:
	extends RefCounted
	var dream: Dream
	var _path: DreamPath
	var _points: PackedVector3Array = PackedVector3Array()
	var _leg: int = 1
	var _goals: Array[Vector3] = []
	var _for: Vector3 = Vector3.INF

	func tick() -> void:
		var right: Vector3 = dream.way.right_place()
		if right.is_finite() and right != _for:
			_for = right
			_goals = _goals_to(right)
			_path = null
			_points.clear()
		if _goals.is_empty() and dream.theme == &"house" and dream.way.right_marks + dream.way.false_marks == 0 and _for == Vector3.INF:
			# Round the corner and by the hall into the first corridor.
			_goals = [Vector3(0.0, 0.0, -22.0), Vector3(-14.0, 0.0, -22.0), Vector3(-14.05, 0.0, -16.0), Vector3(-19.0, 0.0, -16.0)]
			_for = Vector3.ZERO
		walk()

	## Along what is found of the way to the first goal; without one they stand.
	func walk() -> void:
		if _goals.is_empty():
			Input.action_release(&"move_forward")
			return
		var feet: Vector3 = DreamWay.flat(dream.walker.position)
		if feet.distance_to(_goals[0]) < 0.35:
			_goals.remove_at(0)
			_points.clear()
			return
		if _points.is_empty():
			_look(feet)
			return
		while _leg < _points.size() - 1 and _points[_leg].distance_to(feet) < 0.12:
			_leg += 1
		var beside: Vector3 = Geometry3D.get_closest_point_to_segment(feet, _points[_leg - 1], _points[_leg])
		var to: Vector3 = beside.move_toward(_points[_leg], 0.3) - feet
		if to.length() > 0.05:
			dream.walker.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")

	## Through a door one goes straight: up to it, in, and by the room behind it out into the next corridor.
	func _goals_to(right: Vector3) -> Array[Vector3]:
		var way: DreamWayHouse = dream.way as DreamWayHouse
		if way == null:
			return [right]
		var key: Vector3i = way.right_door
		var beyond: Vector3i = Vector3i(key.x, key.y + key.z, -key.z)
		return [way._place_of(key, -0.6), way._place_of(key, 0.8), way._place_of(beyond, 0.8), way._place_of(beyond, -0.7)]

	func _look(feet: Vector3) -> void:
		Input.action_release(&"move_forward")
		if feet.distance_to(_goals[0]) < 1.8 and dream.way is DreamWayHouse:
			_points = PackedVector3Array([feet, _goals[0]])
			_leg = 1
			return
		if _path == null:
			_path = DreamPath.to(dream.world, feet, _goals[0], DreamPath.FINE)
		if _path.advance():
			_points = _path.way()
			_leg = 1
			if _points.size() < 2:
				_points = PackedVector3Array([feet, _goals[0]])
			_path = null


func test_who_follows_the_fires_gets_out_of_the_bridge() -> void:
	await _walk_all(0)


func test_who_follows_the_doors_gets_out_of_the_house() -> void:
	await _walk_all(1)


func test_who_follows_the_scarecrows_gets_out_of_the_corn() -> void:
	await _walk_all(2)


func test_who_follows_the_cameras_gets_out_from_the_trees() -> void:
	await _walk_all(3)


func _walk_all(theme: int) -> void:
	_hurry()
	for number: int in SEEDS:
		await _walk_out(theme, number)


func _walk_out(theme: int, number: int) -> void:
	var dream: Dream = Dream.create(theme, number, [-1, 0] as Array[int])
	add_child(dream)
	await wait_physics_frames(2)
	watch_signals(dream)
	var reader: Reader = Reader.new()
	reader.dream = dream
	var ticks: int = 0
	var knew: int = 0
	Input.action_press(&"move_forward")
	while not dream.is_over and ticks * STEP < PATIENCE:
		if dream.is_realized:
			knew = knew if knew > 0 else ticks
			reader.tick()
		await get_tree().physics_frame
		ticks += 1
	Input.action_release(&"move_forward")
	var place: String = "%s, seed %d" % [dream.theme, number]
	assert_signal_emitted(dream, "found", place)
	assert_true(dream.scale_of_it.is_out(), place)
	if not dream.is_over:
		gut.p("stuck at %s, %d marks, right %s, goals %s, points %s" % [dream.walker.position, dream.way.right_marks, dream.way.right_place(), reader._goals, reader._points])
	# Round a trunk or a hole this one walks blindly: now and then into a false mark.
	assert_lt(dream.way.false_marks, 2, place)
	assert_lt((ticks - knew) * STEP, 100.0, "%s: there is time to look and to err" % place)
	gut.p("%s: out after %.0f s, %.0f s behind the friends, %d marks, scale %.0f" % [place, ticks * STEP, knew * STEP, dream.way.right_marks, dream.scale_of_it.value])
	# GUT keeps what is watched as keys of a Dictionary, and a walk over freed keys at one address never ends.
	clear_signal_watcher()
	dream.free()


# ---- what the marks tell -----------------------------------------------------------------------------------------

func test_a_right_mark_points_to_the_next_right_one_and_the_false_ones_look_at_the_sleeper() -> void:
	for theme: int in [0, 2, 3]:
		var dream: Dream = await _at_a_fork(theme, 11)
		var way: DreamWayOpen = dream.way as DreamWayOpen
		assert_between(way.marks.size(), 2, 3, dream.theme)
		var right: Array[DreamMark] = way.marks.filter(func(mark: DreamMark) -> bool: return mark.is_right)
		assert_eq(right.size(), 1, dream.theme)
		await wait_seconds(DreamMark.JERKS.y + 0.1)
		for mark: DreamMark in way.marks:
			var to_sleeper: Vector3 = DreamWay.flat(dream.walker.position - mark.position).normalized()
			if theme == 0:
				var lean: Vector3 = (mark._flames[0].material_override as ShaderMaterial).get_shader_parameter(&"lean_to")
				assert_almost_eq(lean.length(), DreamMark.FIRST_LEAN if mark.is_right else 0.0, 0.01, "the first fork is plainer")
				assert_eq(mark._crackle != null, mark.is_right, "a false one does not crackle")
			elif not mark.is_right:
				assert_gt(mark.looks_to().dot(to_sleeper), 0.95, "%s: it looks at them" % dream.theme)
			else:
				assert_gt(mark.looks_to().dot(mark.onward), 0.99, dream.theme)
		var pointed: Vector3 = right[0].onward
		var at: Vector3 = right[0].position
		dream.walker.place(at + Vector3.UP * 0.1)
		await wait_until(func() -> bool: return way.right_marks == 1 and way.right_place().is_finite(), 8.0)
		assert_gt(DreamWay.flat(way.right_place() - at).normalized().dot(pointed), 0.99, "%s: there it is" % dream.theme)
		if theme == 0:
			for mark: DreamMark in way.marks:
				if mark.is_right:
					assert_almost_eq(mark.looks_to().length(), DreamMark.LEAN, 0.01, "from the second on less plain")
		dream.free()


func test_right_and_false_marks_are_lit_alike() -> void:
	for theme: int in [0, 2, 3]:
		var dream: Dream = await _at_a_fork(theme, 5)
		dream.lesson.stop()
		var brightest: Dictionary[bool, float] = {true: 0.0, false: 0.0}
		for tick: int in 130:
			for mark: DreamMark in (dream.way as DreamWayOpen).marks:
				mark._physics_process(0.05)
				brightest[mark.is_right] = maxf(brightest[mark.is_right], mark.lamp.get_meta(&"energy"))
		assert_eq(brightest[true], brightest[false], dream.theme)
		dream.free()


func test_chance_says_where_the_right_one_stands() -> void:
	var places: Dictionary[Vector3, bool] = {}
	for time: int in 12:
		var dream: Dream = await _dream(2, 7)
		dream.friends.finish()
		places[(dream.way as DreamWayField)._ahead[0]] = true
		dream.free()
	assert_gt(places.size(), 1, "the same world, another way")


func test_every_mark_can_be_walked_to_and_none_stands_on_top_of_the_sleeper() -> void:
	for theme: int in [0, 2, 3]:
		for number: int in [5, 6, 7]:
			var dream: Dream = await _at_a_fork(theme, number)
			for mark: DreamMark in (dream.way as DreamWayOpen).marks:
				assert_true(dream.world.has_ground(mark.position), "%s %d" % [dream.theme, number])
				assert_gt(mark.position.distance_to(DreamWay.flat(dream.walker.position)), 5.9, dream.theme)
			dream.free()


func test_under_the_doors_there_is_light_with_and_without_legs() -> void:
	var dream: Dream = await _at_a_fork(1, 11)
	var house: DreamHouse = dream.world.scenery as DreamHouse
	var kinds: Array = house.kinds.values()
	assert_eq(kinds.count(DreamDoor.Kind.RIGHT), 1)
	assert_between(kinds.count(DreamDoor.Kind.FALSE), 1, 2)
	for key: Vector3i in house.kinds:
		var door: DreamDoor = house.doors[key]
		assert_eq(door.key.y, -1, "in this corridor")
		assert_true(door._strip.visible)
		assert_eq(door._strip_look.uv1_offset.x > 0.4, door.kind == DreamDoor.Kind.FALSE)
	var locked: Array[Vector3i] = house.standing().keys().filter(func(key: Vector3i) -> bool: return key.y == -1 and not house.kinds.has(key))
	assert_gt(locked.size(), 0)
	_stand_before(dream, locked[0])
	for tick: int in 20:
		dream.way._physics_process(0.05)
	assert_false(house.doors[locked[0]].is_open, "locked")


func _stand_before(dream: Dream, key: Vector3i) -> void:
	dream.walker.place((dream.way as DreamWayHouse)._place_of(key, -0.45) + Vector3.UP * 0.1)
	dream.walker.rotation.y = 0.0 if key.z < 0 else PI


# ---- what comes of them ------------------------------------------------------------------------------------------

func test_a_false_mark_costs_twenty_and_something_leaps_out() -> void:
	var dream: Dream = await _at_a_fork(3, 11)
	var way: DreamWayOpen = dream.way as DreamWayOpen
	var wrong: DreamMark = way.marks.filter(func(mark: DreamMark) -> bool: return not mark.is_right)[0]
	dream.walker.place(wrong.position + Vector3.UP * 0.1)
	await wait_physics_frames(3)
	assert_eq(way.false_marks, 1)
	assert_eq(dream.scale_of_it.value, -DreamScale.FALSE_MARK)
	assert_eq(dream.scares.ghost_count(), 1)
	assert_true(way.marks.is_empty(), "that fork is over")
	await wait_until(func() -> bool: return dream.scares.ghost_count() == 0, 4.0)
	assert_eq(dream.scale_of_it.value, -DreamScale.FALSE_MARK, "its scare is in the price")
	assert_false(dream.is_over, "nobody dies of it")
	await wait_until(func() -> bool: return not way.marks.is_empty(), 12.0)
	assert_false(way.marks.is_empty(), "the dream adds another fork")


func test_a_false_door_lets_somebody_out_and_slams_again() -> void:
	var dream: Dream = await _at_a_fork(1, 11)
	var house: DreamHouse = dream.world.scenery as DreamHouse
	var key: Vector3i = house.kinds.find_key(DreamDoor.Kind.FALSE)
	_stand_before(dream, key)
	await wait_until(func() -> bool: return dream.way.false_marks == 1, 2.0)
	assert_eq(dream.way.false_marks, 1)
	assert_true(house.doors[key].is_open)
	assert_eq(dream.scares.ghost_count(), 1)
	await wait_until(func() -> bool: return not house.doors[key].is_open, 3.0)
	assert_false(house.doors[key].is_open)
	assert_eq(house.doors[key].kind, DreamDoor.Kind.LOCKED)
	await wait_until(func() -> bool: return dream.way.right_place().is_finite(), 6.0)
	assert_true(dream.way.right_place().is_finite(), "light under another door")


func test_the_top_of_the_scale_wakes_calmly_and_the_bottom_kills() -> void:
	var dream: Dream = await _at_a_fork(3, 11)
	watch_signals(dream)
	dream.scale_of_it.value = 95.0
	dream.way.reached.emit(true, Vector3.INF)
	await wait_seconds(DreamRules.OUT_AFTER + 0.2)
	assert_signal_emitted(dream, "found")
	var other: Dream = await _dream(3, 12)
	watch_signals(other)
	other.friends.finish()
	other.scale_of_it.value = -100.0
	await wait_until(func() -> bool: return other.is_over, DreamRules.DOOM_AFTER.y + 12.0)
	assert_signal_emitted(other, "died")
	assert_signal_not_emitted(other, "found")


func test_who_wanders_off_finds_a_fork_there() -> void:
	var dream: Dream = await _at_a_fork(3, 11)
	var way: DreamWayOpen = dream.way as DreamWayOpen
	way.right_marks = 1
	dream.walker.place(Vector3(70.0, 0.1, -70.0))
	await wait_seconds(DreamWay.LOST_SECONDS + 0.5)
	await wait_until(func() -> bool: return way.right_place().is_finite(), 10.0)
	assert_lt(way.right_place().distance_to(DreamWay.flat(dream.walker.position)), 22.0)


func test_the_next_right_one_is_seen_from_the_one_before() -> void:
	for number: int in [3, 7, 8, 42]:
		var dream: Dream = await _at_a_fork(0, number)
		dream.lesson.stop()
		var way: DreamWayOpen = dream.way as DreamWayOpen
		for fork: int in 3:
			await wait_until(func() -> bool: return way.right_place().is_finite(), 8.0)
			if not way.right_place().is_finite():
				break
			var here: Vector3 = way.right_place().move_toward(DreamWay.flat(dream.walker.position), DreamWayOpen.REACHED - 0.3)
			dream.walker.place(here + Vector3.UP * 0.1)
			await wait_until(func() -> bool: return way.right_marks == fork + 1, 2.0)
			await wait_until(func() -> bool: return way.right_place().is_finite(), 8.0)
			assert_true(dream.world.is_clear(here + Vector3.UP * DreamWalker.EYE, way.right_place() + Vector3.UP * 1.3), "seed %d, fork %d: no pillar in between" % [number, fork + 2])
		dream.free()


func test_a_right_one_that_stays_hidden_comes_anew_where_it_is_seen() -> void:
	var dream: Dream = await _at_a_fork(0, 11)
	dream.lesson.stop()
	var way: DreamWayOpen = dream.way as DreamWayOpen
	var hidden: Vector3 = way.right_place()
	for pillar: Vector2i in (dream.world.scenery as DreamBridge).pillars:
		var middle: Vector3 = Vector3(pillar.x, 0.0, pillar.y)
		var behind: Vector3 = middle + (middle - hidden).normalized() * 1.7
		if behind.distance_to(hidden) < 20.0 and dream.world.is_ground(behind, 0.4) and not way._is_seen_from(behind, hidden) \
				and way.marks.all(func(mark: DreamMark) -> bool: return mark.position.distance_to(behind) > 4.0):
			dream.walker.place(behind + Vector3.UP * 0.1)
			break
	assert_false(way._is_seen_from(DreamWay.flat(dream.walker.position), hidden), "behind a pillar")
	way.is_shown = true
	way._unseen_for = DreamWayOpen.UNSEEN_SECONDS
	await wait_physics_frames(3)
	assert_eq(way.right_place(), hidden, "while Arman stands there it waits")
	way.is_shown = false
	way._unseen_for = DreamWayOpen.UNSEEN_SECONDS
	await wait_until(func() -> bool: return way.right_place().is_finite() and way.right_place() != hidden, 8.0)
	assert_true(way._is_seen_from(DreamWay.flat(dream.walker.position), way.right_place()), "now it is in sight")
	assert_eq(way.false_marks, 0, "and it costs nothing")


# ---- the host ----------------------------------------------------------------------------------------------------

func _asleep() -> DreamDirector:
	var level: Node3D = add_child_autofree(Node3D.new())
	level.name = "DreamWayLevel"
	Graybox.box(level, Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0), Color.GRAY)
	var me: Player = add_child_autofree(PLAYER.instantiate())
	me.global_position = Vector3(0.0, 0.1, 0.0)
	var dreams: DreamDirector = DreamDirector.create(level)
	await wait_physics_frames(3)
	dreams.sleep(1)
	await wait_physics_frames(5)
	return dreams


func test_the_eyes_stay_shut_until_the_dream_is_there() -> void:
	for theme: int in 4:
		var dream: Dream = Dream.create(theme, 5, [-1, 0] as Array[int], false, true)
		add_child(dream)
		assert_eq(dream._screen.get_shader_parameter(&"shut"), 1.0)
		assert_eq(dream.world.piece_count(), 1, "only the ground under the feet: no frame is long")
		await wait_physics_frames(3)
		assert_eq(dream._screen.get_shader_parameter(&"shut"), 1.0, "%s: still shut" % dream.theme)
		await wait_physics_frames(12)
		assert_true(dream.world.stands(), dream.theme)
		assert_not_null(dream._sky.get_shader_parameter(&"sky_b"))
		await wait_seconds(Dream.EYES_OPEN + 0.1)
		assert_almost_eq(float(dream._screen.get_shader_parameter(&"shut")), 0.0, 0.001, "and open")
		assert_almost_eq(dream.walker.position.y, 0.0, 0.2, "nobody has fallen")
		dream.free()


func test_the_way_out_wakes_the_sleeper() -> void:
	var dreams: DreamDirector = await _asleep()
	watch_signals(dreams)
	dreams._sleepers[1].asleep_for = 60.0
	dreams.dream.fade_out()
	dreams.dream.found.emit()
	assert_false(dreams.is_asleep(1))
	assert_eq(get_signal_parameters(dreams, "woke")[1], &"found")
	await wait_seconds(Dream.EYES_SHUT + 0.3)
	assert_null(dreams.dream)


func test_the_host_does_not_believe_a_way_out_found_at_once() -> void:
	var dreams: DreamDirector = await _asleep()
	dreams.dream.scale_of_it.value = 100.0
	dreams.dream.fade_out()
	dreams.dream.found.emit()
	assert_true(dreams.is_asleep(1))
	assert_false(dreams.dream.is_over, "the dream goes on")
	assert_false(dreams.dream.walker.frozen)
	assert_gt(dreams.dream._out_in, 0.0, "and says so again a little later")
