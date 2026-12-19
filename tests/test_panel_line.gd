extends GutTest
## The three fuse panels and the line (docs/story/NEW_MECHANICS.md M15): the 2.0 s window, the trip and its reset, the
## relays for a player who walks the line alone, saving, noise and the cow drawn to an arc. Time is driven by hand
## (`advance` and `_physics_process` with exact steps) so every edge is exact.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 1.0 / 60.0

var _noise: NoiseSystem
var _deaths: DeathDirector
var _line: LineSync
var _power: TowerPower
var _a: FusePanel
var _b: FusePanel
var _c: FusePanel
var _player: Player
var _heard: Array[Dictionary] = []


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(600.0, 1.0, 600.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_power = add_child_autofree(TowerPower.new())
	_line = add_child_autofree(LineSync.new())
	_line.power = _power
	_line.set_physics_process(false)
	_a = _panel("PanelA", "A", Vector3(40.0, 0.7, 0.0))
	_b = _panel("PanelB", "B", Vector3(-40.0, 0.7, 0.0))
	_c = _panel("PanelC", "C", Vector3(0.0, 0.7, 40.0))
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(40.0, 0.05, 2.0)
	add_child_autofree(_player)
	_power.cut()
	_heard.clear()
	_noise.noise_made.connect(func(at: Vector3, radius: float, _kind: int, _peer: int) -> void: _heard.append({"at": at, "radius": radius}))
	await wait_physics_frames(3)


func _panel(node_name: String, letter: String, at: Vector3) -> FusePanel:
	var panel: FusePanel = FusePanel.build(self, node_name, letter, at)
	autofree(panel)
	panel.set_physics_process(false)
	return panel


func _stand_at(panel: FusePanel) -> void:
	_player.global_position = panel.global_position + Vector3(0.0, -0.65, 2.0)


## One exact step of the clock for the line and every panel.
func _tick(seconds: float, step: float = 0.1) -> void:
	var left: float = seconds
	while left > 0.0001:
		var dt: float = minf(step, left)
		for panel: FusePanel in [_a, _b, _c]:
			panel._physics_process(dt)
		_line.advance(dt)
		left -= dt


# ---- the window -------------------------------------------------------------------------------------

func test_all_three_inside_the_window_restores_the_power() -> void:
	watch_signals(_line)
	assert_true(_a.throw_on())
	_tick(1.0)
	assert_true(_b.throw_on())
	_tick(0.9)
	assert_true(_c.throw_on())
	assert_signal_emitted(_line, "success")
	assert_signal_not_emitted(_line, "tripped")
	assert_true(_line.solved)
	assert_eq(_power.state, TowerPower.State.RESTORED)
	assert_true(_a.is_on and _b.is_on and _c.is_on)


func test_a_throw_exactly_at_two_seconds_still_counts() -> void:
	watch_signals(_line)
	_a.throw_on()
	_b.throw_on()
	_tick(2.0)
	assert_signal_not_emitted(_line, "tripped", "nothing happens at 2.0")
	assert_true(_c.throw_on())
	assert_signal_emitted(_line, "success")


func test_one_tick_after_two_seconds_trips_the_line() -> void:
	watch_signals(_line)
	_a.throw_on()
	_b.throw_on()
	_tick(2.0)
	assert_signal_not_emitted(_line, "tripped")
	_tick(TICK, TICK)
	assert_signal_emitted(_line, "tripped")
	assert_false(_a.is_on or _b.is_on or _c.is_on, "every panel is off again")
	assert_false(_line.solved)
	assert_eq(_power.state, TowerPower.State.CUT)


func test_a_manual_throw_two_point_one_seconds_late_trips() -> void:
	watch_signals(_line)
	_a.throw_on()
	_b.throw_on()
	_tick(2.1)
	assert_signal_emitted(_line, "tripped")
	assert_false(_c.throw_on(), "the late one is refused: the breaker is resetting")
	assert_signal_not_emitted(_line, "success")


func test_a_trip_clears_every_relay_and_rests_the_breaker_for_ten_seconds() -> void:
	_stand_at(_c)
	_c.request_relay(100.0)
	assert_gt(_c.relay_left, 0.0)
	_a.throw_on()
	_tick(2.2)
	assert_eq(_c.relay_left, 0.0, "the relay is cleared")
	assert_between(_c.reset_left, LineSync.RESET_SECONDS - 0.5, LineSync.RESET_SECONDS)
	assert_false(_a.throw_on(), "switches refuse during the reset")
	_tick(9.5)
	assert_false(_a.throw_on())
	_tick(0.6)
	assert_true(_a.throw_on(), "after ten seconds it works again")


func test_retries_are_unlimited() -> void:
	for attempt: int in 3:
		_a.throw_on()
		_tick(2.2)
		_tick(10.2)
	assert_false(_line.solved)
	_a.throw_on()
	_b.throw_on()
	_c.throw_on()
	assert_true(_line.solved)


func test_the_cow_is_drawn_to_the_loudest_arc() -> void:
	var cow: Zorka = add_child_autofree(Zorka.new())
	cow.position = Vector3(0.0, 0.05, -80.0)
	await wait_physics_frames(2)
	_a.throw_on()
	_tick(2.2)
	assert_eq(cow.state, Zorka.State.ALERT)
	assert_lt(cow._goal.distance_to(_a.global_position), 0.1, "she goes to look at panel A")


func test_an_arc_is_heard_thirty_metres_only_where_a_panel_was_on() -> void:
	_a.throw_on()
	_heard.clear()
	_tick(2.2)
	var arcs: int = 0
	for noise: Dictionary in _heard:
		if noise["radius"] == FusePanel.ARC_NOISE:
			arcs += 1
			assert_lt((noise["at"] as Vector3).distance_to(_a.global_position), 1.0)
	assert_eq(arcs, 1)


func test_a_throw_makes_a_ten_metre_clack() -> void:
	_heard.clear()
	_a.throw_on()
	var clacks: int = _heard.filter(func(noise: Dictionary) -> bool: return noise["radius"] == FusePanel.SWITCH_NOISE).size()
	assert_eq(clacks, 1)


# ---- relays -----------------------------------------------------------------------------------------

func test_a_relay_throws_the_switch_at_the_exact_second() -> void:
	_stand_at(_a)
	_a.request_relay(10.0)
	assert_eq(_a.relay_left, 10.0)
	assert_eq(_a.lamp_state(), "relay")
	_tick(9.9)
	assert_false(_a.is_on)
	assert_gt(_a.relay_left, 0.0)
	_tick(0.15)
	assert_true(_a.is_on)
	assert_eq(_a.lamp_state(), "on")
	assert_eq(_a.relay_left, 0.0)


func test_three_relays_set_to_the_same_time_throw_together_and_succeed() -> void:
	watch_signals(_line)
	for panel: FusePanel in [_a, _b, _c]:
		_stand_at(panel)
		panel.request_relay(30.0)
	_tick(30.2)
	assert_signal_emitted(_line, "success")
	assert_signal_not_emitted(_line, "tripped")


func test_relays_that_differ_by_more_than_two_seconds_trip() -> void:
	watch_signals(_line)
	for index: int in 3:
		var panel: FusePanel = [_a, _b, _c][index]
		_stand_at(panel)
		panel.request_relay(30.0 + index * 5.0)
	_tick(35.2)
	assert_signal_emitted(_line, "tripped")


func test_the_relay_accepts_ten_to_two_hundred_forty_in_steps_of_five() -> void:
	assert_true(FusePanel.valid_seconds(10.0))
	assert_true(FusePanel.valid_seconds(240.0))
	assert_true(FusePanel.valid_seconds(125.0))
	for bad: float in [0.0, 5.0, 7.0, 12.5, 245.0, -10.0, 1000.0, NAN, INF]:
		assert_false(FusePanel.valid_seconds(bad), "%s" % bad)


func test_a_bad_relay_request_is_ignored() -> void:
	_stand_at(_a)
	_a.request_relay(7.0)
	_a.request_relay(NAN)
	assert_eq(_a.relay_left, 0.0)
	_player.global_position = _a.global_position + Vector3(20.0, -0.65, 0.0)
	_a.request_relay(60.0)
	assert_eq(_a.relay_left, 0.0, "too far from the panel")
	_stand_at(_a)
	_deaths.kill(1)
	await wait_physics_frames(2)
	_a.request_relay(60.0)
	assert_eq(_a.relay_left, 0.0, "a dead player sets nothing")


func test_a_running_relay_is_stopped_by_the_dial_and_a_dead_setter_does_not_stop_it() -> void:
	_stand_at(_a)
	_a.request_relay(60.0)
	_a._on_dial(_player)
	assert_eq(_a.relay_left, 0.0, "E on a running relay cancels it")
	_a.request_relay(60.0)
	_deaths.kill(1)
	await wait_physics_frames(2)
	_tick(10.0)
	assert_almost_eq(_a.relay_left, 50.0, 0.01, "a relay set by somebody who died still runs")


func test_a_relay_runs_with_the_door_closed_and_ticks_three_metres() -> void:
	_stand_at(_a)
	_a.request_relay(60.0)
	assert_false(_a.is_open)
	_heard.clear()
	_tick(2.2)
	assert_lt(_a.relay_left, 58.0)
	var ticks: int = _heard.filter(func(noise: Dictionary) -> bool: return noise["radius"] == FusePanel.TICK_NOISE).size()
	assert_gt(ticks, 0)


func test_a_manual_throw_before_the_relay_ends_starts_the_window_at_the_throw() -> void:
	_stand_at(_a)
	_a.request_relay(60.0)
	_tick(5.0)
	_a._apply_on.rpc(false)
	assert_true(_a.throw_on())
	assert_eq(_a.relay_left, 0.0, "the relay is gone")
	assert_true(_line.window_open)
	assert_eq(_line.elapsed, 0.0)


func test_the_solo_plan_walks_the_line_in_time() -> void:
	# The map of chapter 4 (docs/story/NEW_STORY_SPEC.md 4.1): A (150,-380), B (-170,-230), C (120,-150), walking 3.74 m/s.
	var points: Array[Vector2] = [Vector2(150.0, -380.0), Vector2(-170.0, -230.0), Vector2(120.0, -150.0)]
	var walks: Array[float] = []
	for index: int in 2:
		walks.append(points[index].distance_to(points[index + 1]) / 3.74)
	assert_between(walks[0], 90.0, 100.0)
	assert_between(walks[1], 75.0, 85.0)
	var plan: Array[float] = LineSync.solo_plan(240.0, walks)
	assert_eq(plan[0], 240.0)
	assert_eq(plan[1], 145.0)
	assert_eq(plan[2], 65.0)
	# He sets each relay when he arrives: the times a relay fires are arrival + setting.
	var arrival: float = 0.0
	var fires: Array[float] = [plan[0]]
	for index: int in 2:
		arrival += walks[index]
		fires.append(arrival + plan[index + 1])
	var spread: float = fires.max() - fires.min()
	assert_lt(spread, LineSync.WINDOW, "the three fire inside the window: spread %.2f s" % spread)


func test_the_solo_plan_never_leaves_the_dial() -> void:
	var plan: Array[float] = LineSync.solo_plan(30.0, [100.0, 100.0] as Array[float])
	for seconds: float in plan:
		assert_between(seconds, 10.0, 240.0)


func test_a_solo_player_runs_the_whole_plan_through_the_real_panels() -> void:
	watch_signals(_line)
	var walks: Array[float] = [94.0, 80.0]
	var plan: Array[float] = LineSync.solo_plan(240.0, walks)
	var stops: Array[FusePanel] = [_a, _b, _c]
	for index: int in 3:
		_stand_at(stops[index])
		stops[index].request_relay(plan[index])
		if index < 2:
			_tick(walks[index])
	_tick(70.0)
	assert_signal_emitted(_line, "success")
	assert_signal_not_emitted(_line, "tripped")


# ---- the latch and the switch ---------------------------------------------------------------------

func test_the_switch_needs_the_door_open() -> void:
	_a._on_switch(_player)
	assert_false(_a.is_on, "closed: nothing")
	_a._on_latch(_player)
	assert_true(_a.is_open)
	_a._on_switch(_player)
	assert_true(_a.is_on)
	_a._on_switch(_player)
	assert_true(_a.is_on, "already on stays on")
	_a._on_latch(_player)
	assert_false(_a.is_open)


func test_the_latch_makes_a_six_metre_noise() -> void:
	_heard.clear()
	_a._on_latch(_player)
	assert_eq(_heard.filter(func(noise: Dictionary) -> bool: return noise["radius"] == FusePanel.LATCH_NOISE).size(), 1)


func test_the_lamps_show_red_amber_green() -> void:
	assert_eq(_a.lamp_state(), "off")
	_stand_at(_a)
	_a.request_relay(20.0)
	assert_eq(_a.lamp_state(), "relay")
	_a._apply_relay.rpc(0.0, 0.0)
	_a.throw_on()
	assert_eq(_a.lamp_state(), "on")


func test_the_prompts_follow_the_state() -> void:
	var latch: Interactable = _a.get_node(^"Door/Interactable") as Interactable
	assert_eq(latch.prompt_key, "PANEL_PROMPT_OPEN")
	_a._on_latch(_player)
	assert_eq(latch.prompt_key, "PANEL_PROMPT_CLOSE")
	var dial: Interactable = _a.get_node(^"Dial/Interactable") as Interactable
	assert_eq(dial.prompt_key, "PANEL_PROMPT_RELAY")
	_stand_at(_a)
	_a.request_relay(20.0)
	assert_eq(dial.prompt_key, "PANEL_PROMPT_RELAY_STOP")
	var switch: Interactable = _a.get_node(^"Switch/Interactable") as Interactable
	assert_eq(switch.kind, Interactable.Kind.HOLD)
	assert_eq(switch.hold_seconds, 0.5)


func test_the_line_lists_the_panels_in_a_stable_order() -> void:
	var names: Array[String] = []
	for panel: FusePanel in _line.panels():
		names.append(String(panel.name))
	assert_eq(names, ["PanelA", "PanelB", "PanelC"])
	assert_eq(LineSync.of(get_tree()), _line)


func test_the_line_monitor_lists_every_panel() -> void:
	_stand_at(_b)
	_b.request_relay(145.0)
	_c.throw_on()
	var text: String = FuseDialUi.status_text(get_tree(), _a)
	assert_string_contains(text, ">A   --")
	assert_string_contains(text, " B   145 s")
	assert_string_contains(text, " C   ON")


func test_the_dial_opens_at_the_time_left_on_the_longest_other_relay() -> void:
	_stand_at(_a)
	_a.request_relay(145.0)
	_tick(1.0)
	_stand_at(_b)
	var dial: FuseDialUi = FuseDialUi.new()
	dial.setup(_b, _player)
	add_child_autofree(dial)
	assert_eq(dial._seconds, 145.0, "snapped to the 5 s step of what is left")
	assert_eq(dial._value.text, tr("UI_SECONDS") % 145)
	dial._change(1000.0)
	assert_eq(dial._seconds, 240.0)
	dial._change(-1000.0)
	assert_eq(dial._seconds, 10.0)
	assert_true(_player.input_locked)
	dial.queue_free()
	await wait_physics_frames(2)
	assert_false(_player.input_locked)


# ---- saving -----------------------------------------------------------------------------------------

func test_a_reload_keeps_the_latch_and_forgets_relays_and_half_done_syncs() -> void:
	_a._on_latch(_player)
	_stand_at(_b)
	_b.request_relay(100.0)
	var saved: Dictionary = _a.get_state()
	var saved_b: Dictionary = _b.get_state()
	_a._on_latch(_player)
	_a.throw_on()
	_a.set_state(saved)
	_b.set_state(saved_b)
	assert_true(_a.is_open)
	assert_false(_a.is_on, "the switch goes back to off")
	assert_eq(_b.relay_left, 0.0, "relays are cleared")
	_line.set_state({"solved": true})
	assert_true(_line.solved)
	_line.set_state({"solved": "yes"})
	assert_false(_line.solved)


func test_a_solved_line_is_restored_with_its_panels_on() -> void:
	_a.set_state({"open": true, "on": true})
	assert_true(_a.is_on and _a.is_open)


func test_tower_power_state_survives_a_reload_and_restored_is_for_good() -> void:
	_power.set_state({"state": TowerPower.State.RESTORED})
	assert_eq(_power.state, TowerPower.State.RESTORED)
	_power.set_state({"state": TowerPower.State.CUT})
	assert_eq(_power.state, TowerPower.State.RESTORED)
	_power.set_state({"state": 99})
	_power.set_state({"state": "dark"})
	assert_eq(_power.state, TowerPower.State.RESTORED)
