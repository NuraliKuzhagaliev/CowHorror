extends GutTest
## What is wrong in the picture behind the menu: it comes and goes by itself, never flashes, and holds still for whoever
## has asked for soft scares.

const STEP: float = 0.05

var _haunt: MenuHaunt
var _scares: int


func before_each() -> void:
	_scares = Settings.scares
	_haunt = _seeded(7)


func after_each() -> void:
	Settings.scares = _scares


func _seeded(from: int) -> MenuHaunt:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = from
	return MenuHaunt.new(dice)


func _sit(seconds: float, each: Callable = Callable()) -> void:
	for step: int in int(seconds / STEP):
		_haunt.advance(STEP)
		if each.is_valid():
			each.call((step + 1) * STEP)


func test_somebody_stands_there_from_the_first_picture() -> void:
	assert_eq(_haunt.figure, MenuHaunt.Figure.FAR)
	assert_false(_haunt.is_dark)


func test_in_ten_minutes_all_of_it_has_happened() -> void:
	watch_signals(_haunt)
	var stood: Dictionary[MenuHaunt.Figure, bool] = {}
	_sit(600.0, func(_at: float) -> void: stood[_haunt.figure] = true)
	assert_eq(stood.size(), 3, "far, near and gone")
	for what: String in ["drop_fell", "light_failed", "light_returned", "something_passed", "tape_tore"]:
		assert_signal_emitted(_haunt, what)


func test_the_light_never_changes_more_than_twice_in_a_second() -> void:
	for from: int in 6:
		_haunt = _seeded(from)
		var changes: Array[float] = []
		var was: Array[bool] = [false]
		_sit(400.0, func(at: float) -> void:
			if _haunt.is_dark != was[0]:
				was[0] = _haunt.is_dark
				changes.append(at))
		assert_gt(changes.size(), 2)
		for index: int in range(2, changes.size()):
			assert_gt(changes[index] - changes[index - 2], 1.0)


func test_it_comes_past_only_when_nobody_stands_there_and_seldom() -> void:
	for from: int in 6:
		_haunt = _seeded(from)
		var clock: Array[float] = [0.0]
		var passes: Array[float] = []
		_haunt.something_passed.connect(func(_seconds: float) -> void:
			passes.append(clock[0])
			assert_eq(_haunt.figure, MenuHaunt.Figure.AWAY)
			assert_false(_haunt.is_dark))
		_sit(700.0, func(at: float) -> void: clock[0] = at)
		assert_gt(passes.size(), 0)
		assert_gte(passes[0], MenuHaunt.PASS_AFTER)
		for index: int in range(1, passes.size()):
			assert_gte(passes[index] - passes[index - 1], MenuHaunt.PASS_AGAIN - STEP)


func test_soft_scares_leave_the_blood_and_a_quiet_figure() -> void:
	_haunt.is_gentle = true
	watch_signals(_haunt)
	var came_near: Array[bool] = [false]
	_sit(600.0, func(_at: float) -> void: came_near[0] = came_near[0] or _haunt.figure == MenuHaunt.Figure.NEAR)
	assert_false(came_near[0])
	assert_signal_emitted(_haunt, "drop_fell")
	assert_signal_emitted(_haunt, "figure_moved")
	for what: String in ["light_failed", "something_passed", "tape_tore"]:
		assert_signal_not_emitted(_haunt, what)


func test_a_drop_only_ever_goes_down() -> void:
	var last: Array[float] = [-1.0]
	_sit(60.0, func(_at: float) -> void:
		var now: float = _haunt.drop()
		if now >= 0.0 and last[0] >= 0.0:
			assert_gte(now, last[0])
		last[0] = now)


func test_the_stage_passes_it_on_and_listens_to_the_setting() -> void:
	var stage: MenuStage = add_child_autofree(MenuStage.create(MenuPlace.Place.ROAD)) as MenuStage
	assert_true(stage.is_in_group(MenuStage.GROUP), "where the sounds find it")
	watch_signals(stage)
	for pair: Array in [["drop_fell", []], ["light_failed", [2.0]], ["light_returned", []], ["something_passed", [1.0]], ["tape_tore", [0.3]]]:
		stage.haunt.callv(&"emit_signal", [pair[0]] + (pair[1] as Array))
		assert_signal_emitted(stage, pair[0] as String)
	Settings.scares = Settings.Scares.SOFT
	Settings.applied.emit()
	assert_true(stage.haunt.is_gentle)
	Settings.scares = Settings.Scares.FULL
	Settings.applied.emit()
	assert_false(stage.haunt.is_gentle)


func test_where_friends_meet_the_lamp_stays_lit_on_them() -> void:
	var stage: MenuStage = add_child_autofree(MenuStage.create(MenuPlace.Place.LOBBY)) as MenuStage
	assert_true(stage.haunt.is_gentle)


func test_every_place_has_its_darkness_and_its_figures() -> void:
	for place: MenuPlace.Place in MenuPlace.Place.values() as Array[MenuPlace.Place]:
		assert_eq(Vector2i(MenuPlace.dark(place).get_size()), MenuStage.PICTURE)
		for is_near: bool in [false, true] as Array[bool]:
			assert_eq(MenuPlace.figure(place, is_near).get_width(), MenuStage.LIFE_WIDTH)
		assert_eq(MenuPlace.glass(place).get_size(), MenuStage.GLASS.size)


## However it lies there: the quietest word of the camcorder can be read on the lightest of it.
func test_the_blood_on_the_glass_leaves_the_words_alone() -> void:
	for place: MenuPlace.Place in [MenuPlace.Place.ROAD, MenuPlace.Place.LOBBY] as Array[MenuPlace.Place]:
		var blood: Image = MenuPlace.glass(place).get_image()
		blood.decompress()
		var lightest: float = 0.0
		for y: int in blood.get_height():
			for x: int in blood.get_width():
				var there: Color = blood.get_pixel(x, y)
				lightest = maxf(lightest, CameraPanel.GLASS.lerp(Color(there, 1.0), there.a).srgb_to_linear().get_luminance())
		for word: Color in [TapeDraw.INK, TapeDraw.AMBER, CameraPanel.QUIET, CameraPanel.OFF] as Array[Color]:
			assert_gte((word.srgb_to_linear().get_luminance() + 0.05) / (lightest + 0.05), 4.5, str(word))
