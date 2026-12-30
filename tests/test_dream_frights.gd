extends GutTest
## The great frights of the dreams (DreamFright): each can come in its world, strikes, and leaves everything as it was; it costs
## nothing on the scale; none comes twice in a dream, or into the lesson, a trap, the end or a pause; now and then a silence is
## for nothing. And what the small ones and the faces before one's eyes (DreamLunge) leave behind: nothing.

const PLACES: Array[Vector3] = [Vector3(0.0, 0.0, -17.0), Vector3(-14.5, 0.0, -16.0), Vector3(0.0, 0.0, -13.0), Vector3(2.4, 0.0, -23.0)]

var _dream: Dream
var _struck: int = 0


func before_each() -> void:
	DreamFrights.forget()


func after_each() -> void:
	Input.action_release(&"move_forward")
	Engine.time_scale = 1.0
	get_tree().paused = false


## A dream in which nothing comes but what the test asks for.
func _asleep(theme: int) -> void:
	_dream = Dream.create(theme, 11, [-1, 0] as Array[int], true)
	add_child_autofree(_dream)
	await wait_physics_frames(3)
	_dream.walker.place(PLACES[theme])
	_dream.friends.finish()
	_dream.lesson.stop()
	_dream.scares.is_quiet = true
	_dream.frights.prepare_all()
	_dream.frights.set_physics_process(false)
	await wait_physics_frames(2)
	_dream.frights.is_held = false
	_struck = 0
	_dream.frights.struck.connect(func() -> void: _struck += 1)


func _fright(kind: String) -> DreamFright:
	for fright: DreamFright in _dream.frights._waiting:
		if (fright.get_script() as Script).get_global_name() == kind:
			return fright
	return null


## Without asking whether the place is right for it.
func _begin(fright: DreamFright) -> void:
	_dream.frights._was_nothing = true
	_dream.frights._begin(fright)
	_dream.frights.set_physics_process(true)


func _stand(at: Vector3, look: Vector3) -> void:
	_dream.walker.place(at + Vector3.UP * 0.1)
	_dream.walker.rotation.y = atan2(-look.x, -look.z)


func _picture() -> Dictionary:
	var world: DreamWorld = _dream.world
	return {
		"camera": _dream.walker.camera.current, "mask": _dream.walker.camera.cull_mask, "black": world.is_black, "gloom": world.least_gloom,
		"tape": _dream.frights._waiting[0].screen.get_shader_parameter(&"tape") if not _dream.frights._waiting.is_empty() else 0.0,
		"out": world.scenery.lamps.filter(func(lamp: Variant) -> bool: return is_instance_valid(lamp) and bool((lamp as Node).get_meta(DreamWorld.OUT, false))).size(),
	}


func _visible_figures() -> int:
	return _dream.frights.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return (node is DreamFigure or node is DreamCreature) and (node as Node3D).visible).size()


## Runs to its end; true when it has struck.
func _to_its_end(seconds: float, each: Callable = Callable()) -> bool:
	for tick: int in int(seconds * 60.0):
		if _dream.frights.current == null:
			break
		if each.is_valid():
			each.call()
		await get_tree().physics_frame
	assert_null(_dream.frights.current, "it is over")
	return _struck > 0


func _check(kind: String, before: Dictionary, scale: float) -> void:
	assert_eq(_struck, 1, "%s strikes once" % kind)
	assert_eq(_visible_figures(), 0, "%s: nobody stays" % kind)
	var after: Dictionary = _picture()
	before.erase("tape")
	after.erase("tape")
	assert_eq(after, before, "%s: lamps, camera and air are as before" % kind)
	assert_almost_eq(_dream.scale_of_it.value, scale, 1.5, "%s costs nothing but the time" % kind)
	assert_eq(_dream.frights.left(), 0, "%s was the one of this dream" % kind)


# ---- each of them -------------------------------------------------------------------------------------------------

func test_the_fire_goes_out_and_a_face_comes() -> void:
	await _asleep(0)
	await wait_until(func() -> bool: return _dream.way.right_place().is_finite(), 12.0)
	var fright: DreamFrightFire = _fright("DreamFrightFire") as DreamFrightFire
	var found: bool = false
	for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
		for turn: int in 8:
			var off: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * 5.0
			_stand(mark.position - off, off)
			await wait_physics_frames(2)
			if not found and fright.may_begin():
				found = true
				break
		if found:
			break
	assert_true(found, "there is a place for it")
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	var mark: DreamMark = fright._mark
	_begin(fright)
	var was_out: Array[bool] = [false]
	await _to_its_end(9.0, func() -> void: was_out[0] = was_out[0] or not mark.is_burning())
	assert_true(was_out[0], "the fire went out")
	_check("DreamFrightFire", before, scale)
	assert_true(mark.is_burning(), "and burns again")


func test_one_leans_out_from_behind_a_pillar() -> void:
	await _asleep(0)
	_stand(Vector3(2.2, 0.0, -13.5), Vector3.FORWARD)
	Input.action_press(&"move_forward")
	var fright: DreamFright = _fright("DreamFrightPillar")
	await wait_until(func() -> bool: return fright.may_begin(), 5.0)
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	await _to_its_end(6.0)
	_check("DreamFrightPillar", before, scale)


func test_the_lamps_go_out_one_after_the_other() -> void:
	await _asleep(1)
	var fright: DreamFrightLamps = _fright("DreamFrightLamps") as DreamFrightLamps
	var found: bool = false
	for row: int in [-1, -2, 1, 2]:
		for x: float in [-22.0, -30.0, 22.0, -14.0]:
			for look: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
				if not found:
					_stand(Vector3(x, 0.0, row * 16.0), look)
					await wait_seconds(0.5)
					found = fright.may_begin()
	assert_true(found, "there is a corridor for it")
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	var changes: Array[float] = []
	var gone: Array[int] = [0]
	await _to_its_end(12.0, func() -> void:
		if fright._gone != gone[0]:
			gone[0] = fright._gone
			changes.append(fright.clock))
	for index: int in range(1, changes.size()):
		assert_gt(changes[index] - changes[index - 1], 0.5, "no more than two changes of light a second")
	_check("DreamFrightLamps", before, scale)


func test_the_door_behind_them_shows_the_room_they_are_in() -> void:
	await _asleep(1)
	var reader: Object = (load("res://tests/test_dream_way.gd").get(&"Reader") as GDScript).new()
	reader.set(&"dream", _dream)
	var fright: DreamFrightDoor = _fright("DreamFrightDoor") as DreamFrightDoor
	Engine.time_scale = 3.0
	for tick: int in 4000:
		reader.call(&"tick")
		if (_dream.way as DreamWayHouse).door_behind() != null and fright.may_begin():
			break
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	Input.action_release(&"move_forward")
	assert_true(fright.may_begin(), "through the first right door there is a place for it")
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	var was_open: Array[bool] = [false]
	await _to_its_end(14.0, func() -> void:
		was_open[0] = was_open[0] or fright._hole.visible
		if fright.clock > 1.5 and not fright.has_struck and fright._slammed_at < 0.0:
			var to: Vector3 = fright._door_at() - _dream.walker.position
			_dream.walker.rotation.y = atan2(-to.x, -to.z))
	assert_true(was_open[0])
	_check("DreamFrightDoor", before, scale)
	assert_eq(fright._view.render_target_update_mode, SubViewport.UPDATE_DISABLED, "the second picture is drawn no more")


func test_the_scarecrow_behind_comes_nearer_each_time() -> void:
	await _asleep(2)
	_dream.walker.place(Vector3(0.0, 0.1, 3.0))
	_dream.walker.rotation.y = 0.0
	Input.action_press(&"move_forward")
	var fright: DreamFrightCrow = _fright("DreamFrightCrow") as DreamFrightCrow
	for tick: int in 600:
		_dream.frights._remember()
		if _dream.walker.position.z < -9.0 and fright.may_begin():
			break
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	assert_true(fright.may_begin())
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	var gaps: Array[float] = []
	var at: Array[Vector3] = [Vector3.INF]
	await _to_its_end(25.0, func() -> void:
		if at[0].distance_to(fright._crow.position) > 0.5 and fright._crow.visible:
			at[0] = fright._crow.position
			gaps.append(fright.gap(at[0]))
		var is_back: bool = fright._seen < DreamFrightCrow.LOOKED + 0.2 and fright.clock > 0.5
		var to: Vector3 = fright._crow.position - _dream.walker.position
		_dream.walker.rotation.y = atan2(-to.x, -to.z) + (0.0 if is_back else PI))
	assert_eq(gaps.size(), DreamFrightCrow.PLACES.size())
	for index: int in range(1, gaps.size()):
		assert_lt(gaps[index], gaps[index - 1] - 0.8, "nearer")
	_check("DreamFrightCrow", before, scale)


func test_who_never_looks_round_has_the_scarecrow_at_their_back_all_the_same() -> void:
	await _asleep(2)
	var fright: DreamFrightCrow = _fright("DreamFrightCrow") as DreamFrightCrow
	for step: int in 30:
		_dream.frights.trail.append(Vector3(0.0, 0.0, -13.0 + 0.5 * (30 - step)))
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	await _to_its_end(DreamFrightCrow.CREAKS * DreamFrightCrow.PATIENCE + 3.0)
	_check("DreamFrightCrow", before, scale)


func test_a_scarecrow_has_left_its_post() -> void:
	await _asleep(2)
	await wait_until(func() -> bool: return _dream.way.right_place().is_finite(), 12.0)
	var fright: DreamFrightPost = _fright("DreamFrightPost") as DreamFrightPost
	var mark: DreamMark = (_dream.way as DreamWayOpen).marks.filter(func(one: DreamMark) -> bool: return not one.is_right)[0]
	for distance: float in [6.0, 5.0, 4.0]:
		if fright._mark != null:
			break
		_stand(mark.position + mark.looks_to() * distance, -mark.looks_to())
		await wait_seconds(0.8)
		_stand(_dream.walker.position * Vector3(1.0, 0.0, 1.0), mark.looks_to())
		await wait_physics_frames(2)
		fright.may_begin()
	assert_eq(fright._mark, mark, "looked at, and turned away from")
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	await _to_its_end(14.0, func() -> void:
		if fright.clock > 0.5:
			var to: Vector3 = mark.position - _dream.walker.position
			_dream.walker.rotation.y = atan2(-to.x, -to.z))
	_check("DreamFrightPost", before, scale)


func test_armans_camera_shows_them_from_behind_three_times() -> void:
	await _asleep(3)
	var fright: DreamFrightFilm = _fright("DreamFrightFilm") as DreamFrightFilm
	fright.on_reached(true)
	fright.on_reached(true)
	assert_null(fright._mark, "no camera: nothing to be filmed by")
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	for view: int in 3:
		await wait_until(func() -> bool: return (_dream.way as DreamWayOpen).right_mark() != null, 14.0)
		var mark: DreamMark = (_dream.way as DreamWayOpen).right_mark()
		(_dream.way as DreamWayOpen).last_right = mark
		fright._reached = DreamFrightFilm.EVERY - 1
		fright.on_reached(true)
		fright._since = DreamFrightFilm.AFTER.x + 0.1
		assert_eq(fright._mark, mark)
		_stand(mark.position + Vector3.FORWARD * 5.0, Vector3.FORWARD)
		_dream.frights.set_physics_process(false)
		_begin(fright)
		await wait_physics_frames(3)
		assert_false(_dream.walker.camera.current, "the picture is that of the camera")
		await _to_its_end(4.0)
		_dream.frights.set_physics_process(false)
		assert_true(_dream.walker.camera.current)
		assert_eq(_struck, 1 if view == 2 else 0, "only the third time he comes to the lens")
	_check("DreamFrightFilm", before, scale)


func test_one_falls_out_of_the_tree() -> void:
	await _asleep(3)
	var fright: DreamFright = _fright("DreamFrightHanging")
	var trees: Dictionary[Vector2i, Vector3] = (_dream.world.scenery as DreamTree).trees
	for piece: Vector2i in trees:
		_stand(trees[piece] + Vector3(0.0, 0.0, 4.0), Vector3(0.25, 0.0, -1.0))
		await wait_physics_frames(3)
		if fright.may_begin():
			break
	var before: Dictionary = _picture()
	var scale: float = _dream.scale_of_it.value
	_begin(fright)
	await _to_its_end(6.0)
	_check("DreamFrightHanging", before, scale)


# ---- when they come -------------------------------------------------------------------------------------------------

func test_held_back_what_has_not_struck_is_broken_off_and_may_come_later() -> void:
	await _asleep(1)
	var before: Dictionary = _picture()
	var fright: DreamFrightLamps = _fright("DreamFrightLamps") as DreamFrightLamps
	fright._lamps = _dream.world.scenery.lamps.duplicate()
	_begin(fright)
	await wait_seconds(2.0)
	assert_ne(_picture(), before, "it has begun")
	_dream._is_trapped = true
	await wait_physics_frames(4)
	assert_null(_dream.frights.current)
	assert_eq(_picture(), before, "all as it was")
	assert_eq(_dream.frights.left(), 2, "it may come another time")
	assert_eq(_struck, 0)


func test_the_next_time_the_same_dream_has_the_other_one() -> void:
	await _asleep(1)
	var first: DreamFright = _dream.frights._waiting[0]
	var kind: StringName = DreamFrights._kind(first)
	_dream.frights.current = first
	first.has_struck = false
	_dream.frights._end()
	assert_eq(_dream.frights.left(), 2, "broken off: nothing is used up")
	DreamFrights._last[&"house"] = kind
	await _asleep(1)
	assert_eq(_dream.frights.left(), 1)
	assert_ne(DreamFrights._kind(_dream.frights._waiting[0]), kind)
	await _asleep(0)
	assert_eq(_dream.frights.left(), 2, "another dream does not mind")


func test_none_comes_into_the_lesson_a_trap_or_the_end() -> void:
	_dream = Dream.create(0, 11, [-1, 0] as Array[int])
	add_child_autofree(_dream)
	await wait_physics_frames(3)
	assert_false(_dream.frights.is_physics_processing(), "while the friends walk ahead")
	_dream.friends.finish()
	await wait_until(func() -> bool: return _dream.lesson.arman != null, 14.0)
	assert_true(_dream.frights.is_held, "while Arman shows it")
	_dream.lesson.stop()
	await wait_physics_frames(3)
	assert_false(_dream.frights.is_held)
	_dream._is_trapped = true
	await wait_physics_frames(3)
	assert_true(_dream.frights.is_held, "in a trap")
	_dream._is_trapped = false
	await wait_physics_frames(3)
	assert_false(_dream.frights.is_held)
	_dream.scale_of_it.value = DreamScale.DEAD
	await wait_until(func() -> bool: return _dream.follower._end >= 0.0, 12.0)
	assert_true(_dream.frights.is_held, "at the end")


func test_it_waits_while_the_game_is_paused() -> void:
	await _asleep(3)
	_begin(_fright("DreamFrightHanging"))
	await wait_physics_frames(5)
	var clock: float = _dream.frights.current.clock
	get_tree().paused = true
	await get_tree().create_timer(0.4, true).timeout
	assert_almost_eq(_dream.frights.current.clock, clock, 0.05)
	get_tree().paused = false
	await wait_physics_frames(3)
	assert_gt(_dream.frights.current.clock, clock)


func test_some_silences_are_for_nothing_but_never_two_in_a_row() -> void:
	await _asleep(3)
	var fright: DreamFright = _fright("DreamFrightHanging")
	var nothing: int = 0
	var in_a_row: int = 0
	for turn: int in 80:
		_dream.frights._begin(fright)
		var is_nothing: bool = _dream.frights.current == null
		in_a_row = in_a_row + 1 if is_nothing else 0
		assert_lt(in_a_row, 2)
		nothing += int(is_nothing)
		_dream.frights.current = null
		fright.leave()
	assert_between(nothing, 6, 40)


# ---- the small ones ----------------------------------------------------------------------------------------------------

func test_a_runner_is_gone_after_his_face_and_the_one_at_the_back_after_a_glimpse() -> void:
	await _asleep(0)
	var jumps: Array[int] = [0]
	_dream.scares.happened.connect(func(kind: StringName, _at: Vector3) -> void: jumps[0] += int(kind == &"jump"))
	_dream.scares.leap(Vector3.INF)
	assert_eq(_dream.scares.ghost_count(), 1)
	await wait_until(func() -> bool: return _dream.scares.ghost_count() == 0, 4.0)
	assert_eq(_dream.scares.ghost_count(), 0)
	assert_eq(jumps[0], 1, "one sound, at the last step")
	assert_eq(_dream.scares.get_children().filter(func(node: Node) -> bool: return (node is DreamLunge or node is DreamFigure) and not node.is_queued_for_deletion()).size(), 0)


func test_nobody_stands_there_before_the_lamps_go_out() -> void:
	await _asleep(1)
	_stand(Vector3(-20.0, 0.0, -16.0), Vector3.LEFT)
	await wait_seconds(0.5)
	_dream.scares.scare(0.45)
	assert_eq(_dream.scares.ghost_count(), 1)
	var figure: DreamFigure = _dream.scares._ghosts[0].figure
	assert_false(figure.visible)
	await wait_seconds(0.5)
	assert_false(figure.visible, "in the dark neither")
	await wait_until(func() -> bool: return figure.visible, 3.0)
	assert_true(figure.visible, "but when they burn again")
	await wait_until(func() -> bool: return _dream.scares.ghost_count() == 0, 2.0)
	assert_eq(_dream.scares.ghost_count(), 0)


func test_every_character_has_a_face_to_lose() -> void:
	for who: int in range(-1, Player.BODY_MODELS.size()):
		var figure: DreamFigure = DreamFigure.hollow(who)
		add_child_autofree(figure)
		await wait_process_frames(2)
		assert_eq(figure._hollow[0].get_shader_parameter(&"drained"), 0.0, "like themselves at first")
		figure.gape(1.0, 0.5)
		assert_eq(figure._hollow[0].get_shader_parameter(&"drained"), 1.0)
		var eyes: Vector3 = figure.eyes_at() - figure.global_position
		assert_between(eyes.y, 1.35, 1.8, "eyes of %d" % who)
		assert_lt(eyes.z, 0.0, "it looks ahead, %d" % who)
