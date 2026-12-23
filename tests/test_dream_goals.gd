extends GutTest
## The way out of each dream (DreamGoal): a sleeper who only walks to what calls them wakes, in every world and from many
## seeds; the rules of the worlds, the step back, the line of help, and what the host believes.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## 8: under the bridge and by the trees the second place was once looked for without end.
const SEEDS: Array[int] = [3, 8, 42, 90210]
const STEP: float = 1.0 / 60.0
## Longer than this nobody walks (seconds of the dream).
const PATIENCE: float = 170.0
const KEYS: Array[String] = ["F2_DREAM_HINT_BRIDGE", "F2_DREAM_HINT_HOUSE", "F2_DREAM_HINT_FIELD", "F2_DREAM_HINT_TREE"]


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint"]:
		Input.action_release(action)


func _dream(theme: int, number: int) -> Dream:
	var dream: Dream = Dream.create(theme, number, [-1, 0] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	return dream


## Straight to where the way out begins to call.
func _calling(theme: int, number: int) -> Dream:
	var dream: Dream = await _dream(theme, number)
	dream.friends.finish()
	dream._goal_in = 0.01
	await wait_until(func() -> bool: return dream.goal.mark != null, 6.0)
	assert_not_null(dream.goal.mark, dream.theme)
	return dream


## Keeps the sleeper on the line of the way, a little ahead of their feet: they roll on for a moment when a light goes out,
## and from beside the line the straight way to the next bend may lead against a table.
class Follower:
	extends RefCounted
	const BEND: float = 0.12
	const AHEAD: float = 0.3
	var dream: Dream
	var leg: int = 1
	var _mark: Node3D

	func look() -> void:
		var goal: DreamGoal = dream.goal
		if goal.mark == null or goal.way.size() < 2:
			# It went out: one stands and looks for it. (Behind the friends one walks on.)
			if dream.is_realized:
				Input.action_release(&"move_forward")
			return
		Input.action_press(&"move_forward")
		if goal.mark != _mark:
			_mark = goal.mark
			leg = 1
		var feet: Vector3 = dream.walker.position
		while leg < goal.way.size() - 1 and _flat(goal.way[leg] - feet).length() < BEND:
			leg += 1
		var from: Vector3 = _flat(goal.way[leg - 1])
		var end: Vector3 = _flat(goal.way[leg])
		var beside: Vector3 = Geometry3D.get_closest_point_to_segment(_flat(feet), from, end)
		var to: Vector3 = beside.move_toward(end, AHEAD) - _flat(feet)
		if to.length() > 0.05:
			dream.walker.rotation.y = atan2(-to.x, -to.z)

	static func _flat(to: Vector3) -> Vector3:
		return Vector3(to.x, 0.0, to.z)


# ---- the whole way --------------------------------------------------------------------------------------------

func test_who_walks_to_the_fires_gets_out_of_the_bridge() -> void:
	await _walk_all(0)


func test_who_walks_to_the_doors_gets_out_of_the_house() -> void:
	await _walk_all(1)


func test_who_walks_to_the_bell_gets_out_of_the_corn() -> void:
	await _walk_all(2)


func test_who_walks_to_the_cameras_gets_out_from_the_trees() -> void:
	await _walk_all(3)


func _walk_all(theme: int) -> void:
	# Eight times as fast, each step as long as in the game.
	var ticks_before: int = Engine.physics_ticks_per_second
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = ticks_before * 8
	Engine.max_physics_steps_per_frame = 40
	for number: int in SEEDS:
		await _walk_out(theme, number)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = ticks_before
	Engine.max_physics_steps_per_frame = 8


func _walk_out(theme: int, number: int) -> void:
	var dream: Dream = Dream.create(theme, number, [-1, 0] as Array[int])
	add_child(dream)
	await wait_physics_frames(2)
	watch_signals(dream)
	var follower: Follower = Follower.new()
	follower.dream = dream
	var ticks: int = 0
	var knew: int = 0
	var first: int = 0
	var slowest: int = 0
	Input.action_press(&"move_forward")
	while not dream.is_over and ticks * STEP < PATIENCE:
		follower.look()
		await get_tree().physics_frame
		ticks += 1
		if dream.is_realized and knew == 0:
			knew = ticks
		slowest = maxi(slowest, dream.goal.looked_for)
		if dream.goal.mark != null and first == 0:
			first = ticks
	Input.action_release(&"move_forward")
	var place: String = "%s, seed %d" % [dream.theme, number]
	assert_signal_emitted(dream, "found", place)
	if not dream.is_over:
		gut.p("stuck at %s, mark %d, leg %d of %s" % [dream.walker.position, dream.goal.index, follower.leg, dream.goal.way])
	assert_eq(dream.goal.slips, 0, "%s: walking there breaks no rule" % place)
	assert_lt(first * STEP, 6.0, "%s: it calls from the first seconds on" % place)
	assert_between(ticks * STEP, 45.0, 150.0, "%s: 1 to 2.5 minutes" % place)
	assert_lt(slowest * STEP, 2.0, "%s: nobody waits long for the next one" % place)
	gut.p("%s: out after %.0f s, of these %.0f s behind the friends; the next one after %.1f s at most" % [place, ticks * STEP, knew * STEP, slowest * STEP])
	# GUT keeps what is watched as keys of a Dictionary, and a walk over freed keys at one address never ends.
	clear_signal_watcher()
	dream.free()


func test_every_place_it_calls_from_can_be_walked_to() -> void:
	for theme: int in DreamRules.THEMES.size():
		var dream: Dream = await _calling(theme, 5)
		var goal: DreamGoal = dream.goal
		assert_gt(goal.distance(), 8.0, "%s: a way off" % dream.theme)
		assert_eq(goal.way[0], DreamGoal._flat(dream.walker.position), dream.theme)
		for point: Vector3 in goal.way:
			assert_true(dream.world.has_ground(point), "%s ground at %s" % [dream.theme, point])
		dream.free()


func test_no_place_is_too_far_to_call_from() -> void:
	assert_lt(DreamRules.GOAL_STEP + DreamPath.FURTHER + DreamPath.CELL, DreamGoal.TOO_FAR)


# ---- the rules -------------------------------------------------------------------------------------------------

## Stands still and lets the clock of the goal run.
func _let_pass(dream: Dream, seconds: float) -> void:
	for tick: int in ceili(seconds / 0.05):
		if dream.goal.mark != null:
			dream.goal._physics_process(0.05)


func test_a_fire_nobody_comes_to_burns_down_and_costs_a_step() -> void:
	var dream: Dream = await _calling(0, 11)
	dream.goal.index = 2
	watch_signals(dream.goal)
	_let_pass(dream, 20.0)
	assert_signal_not_emitted(dream.goal, "slipped", "there is time")
	_let_pass(dream, 25.0)
	assert_signal_emit_count(dream.goal, "slipped", 1)
	assert_eq(dream.goal.index, 1, "the one before burns again")
	assert_false(dream.is_over, "and nobody dies of it")


func test_looking_back_in_the_house_costs_a_step_and_looking_about_does_not() -> void:
	var dream: Dream = await _calling(1, 11)
	dream.goal.index = 2
	watch_signals(dream.goal)
	var onward: Vector3 = (dream.goal.way[1] - dream.goal.way[0]).normalized()
	dream.walker.rotation.y = atan2(-onward.x, -onward.z)
	_let_pass(dream, 6.0)
	dream.walker.rotation.y += PI / 2.0
	_let_pass(dream, 2.0)
	assert_signal_not_emitted(dream.goal, "slipped")
	dream.walker.rotation.y += PI / 2.0
	_let_pass(dream, 1.0)
	assert_signal_emit_count(dream.goal, "slipped", 1)
	assert_eq(dream.goal.index, 1)


func test_running_in_the_corn_moves_the_bell_and_walking_does_not() -> void:
	var dream: Dream = await _calling(2, 11)
	var goal: DreamGoal = dream.goal
	goal.index = 2
	watch_signals(goal)
	var aside: Vector3 = (goal.way[1] - goal.way[0]).normalized().cross(Vector3.UP)
	for tick: int in 80:
		dream.walker.position += aside * DreamWalker.WALK * 0.05 * (1.0 if tick < 40 else -1.0)
		goal._physics_process(0.05)
	assert_signal_not_emitted(goal, "slipped")
	for tick: int in 80:
		if goal.mark != null:
			dream.walker.position += aside * DreamWalker.RUN * 0.05 * (1.0 if tick < 40 else -1.0)
			goal._physics_process(0.05)
	assert_signal_emit_count(goal, "slipped", 1)
	assert_eq(goal.index, 2, "it rings elsewhere, but no step is lost")


func test_the_shadow_by_the_trees_stands_while_it_is_looked_at() -> void:
	var dream: Dream = await _calling(3, 11)
	var goal: DreamGoalCamera = dream.goal as DreamGoalCamera
	watch_signals(goal)
	_let_pass(dream, 6.0)
	assert_not_null(goal._shadow)
	dream.walker.rotation.y += PI
	await wait_physics_frames(2)
	if dream.world.sees(goal._shadow.position):
		var there: Vector3 = goal._shadow.position
		_let_pass(dream, 2.0)
		assert_eq(goal._shadow.position, there, "held by the look")
	dream.walker.rotation.y += PI
	_let_pass(dream, 12.0)
	assert_signal_emit_count(goal, "slipped", 1, "nobody looked round")


func test_after_three_slips_nothing_stands_in_the_way() -> void:
	var dream: Dream = await _calling(0, 11)
	dream.goal.slips = DreamRules.MAX_SLIPS
	watch_signals(dream.goal)
	_let_pass(dream, 120.0)
	assert_signal_not_emitted(dream.goal, "slipped")


func test_who_wanders_off_is_called_from_nearer() -> void:
	var dream: Dream = await _calling(2, 11)
	dream.walker.place(dream.goal.mark.position + Vector3(DreamGoal.TOO_FAR + 4.0, 0.1, 0.0))
	dream.goal._physics_process(0.05)
	assert_null(dream.goal.mark)
	await wait_until(func() -> bool: return dream.goal.mark != null, 8.0)
	assert_lt(dream.goal.distance(), DreamRules.GOAL_STEP + 2.0)


# ---- the line of help --------------------------------------------------------------------------------------------

func test_a_line_helps_who_makes_no_headway() -> void:
	for theme: int in DreamRules.THEMES.size():
		var dream: Dream = await _calling(theme, 11)
		dream.goal.slips = DreamRules.MAX_SLIPS
		watch_signals(dream.goal)
		_let_pass(dream, DreamRules.HINT_AFTER - 2.0)
		assert_signal_not_emitted(dream.goal, "hint_wanted", dream.theme)
		_let_pass(dream, 4.0)
		assert_signal_emitted_with_parameters(dream.goal, "hint_wanted", [KEYS[theme]])
		assert_eq(dream._hint.text, tr(KEYS[theme]), "shown in the dream, whose HUD is hidden")
		dream.free()


func test_the_lines_exist_in_both_languages() -> void:
	for locale: String in ["en", "ru"]:
		var texts: Translation = load("res://localization/n2.%s.translation" % locale) as Translation
		for key: String in KEYS:
			assert_ne(String(texts.get_message(key)), "", "%s in %s" % [key, locale])


# ---- the host --------------------------------------------------------------------------------------------------

func _asleep() -> DreamDirector:
	var level: Node3D = add_child_autofree(Node3D.new())
	level.name = "DreamGoalLevel"
	Graybox.box(level, Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0), Color.GRAY)
	var me: Player = add_child_autofree(PLAYER.instantiate())
	me.global_position = Vector3(0.0, 0.1, 0.0)
	var dreams: DreamDirector = DreamDirector.create(level)
	await wait_physics_frames(3)
	dreams.sleep(1)
	await wait_physics_frames(5)
	return dreams


func test_the_way_out_wakes_the_sleeper() -> void:
	var dreams: DreamDirector = await _asleep()
	watch_signals(dreams)
	dreams._sleepers[1].asleep_for = 60.0
	dreams.dream.goal.reached_end.emit()
	assert_false(dreams.is_asleep(1))
	assert_eq(get_signal_parameters(dreams, "woke")[1], &"found")
	await wait_seconds(Dream.EYES_SHUT + 0.3)
	assert_null(dreams.dream)


func test_the_host_does_not_believe_a_way_out_found_at_once() -> void:
	var dreams: DreamDirector = await _asleep()
	dreams.dream.goal.is_over = true
	dreams.dream.goal.reached_end.emit()
	assert_true(dreams.is_asleep(1))
	assert_false(dreams.dream.is_over, "the dream goes on")
	assert_false(dreams.dream.goal.is_over)
	assert_false(dreams.dream.walker.frozen)


func test_the_nearer_the_way_out_the_more_happens() -> void:
	var dream: Dream = await _calling(0, 11)
	dream.goal.index = DreamRules.GOAL_MARKS - 1
	dream._call_on(0.016)
	assert_almost_eq(dream.scares.tension, DreamRules.GOAL_TENSION, 0.001)
	assert_lt(DreamRules.scare_period(dream.scares.tension), DreamRules.scare_period(0.0))
