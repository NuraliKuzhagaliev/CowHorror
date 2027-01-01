extends GutTest
## Chapter 1, the ride after the locusts (RoadEvents): the bus stop where everybody kills their own light, the lamps that
## die after that by themselves, the dead air, and the lamps that go out behind the last of them up to the thorns.

const STEP: float = 0.1
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory
var _events: RoadEvents
var _said: Array[String] = []


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_events = _story.events
	_said.clear()
	_events.says.connect(func(beats: Array) -> void: _said.append(str(beats[0][1])))
	await wait_physics_frames(4)


func _rider_at(x: float, peer: int = 1) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	add_child_autofree(player)
	player.set_physics_process(false)
	TeamBikes.of(_level).settle()
	var bike: Vehicle = _story._bikes()[peer - 1]
	bike.set_physics_process(false)
	bike.seat(player)
	_put(player, x)
	return player


func _put(player: Player, x: float) -> void:
	player.global_position = Vector3(x, 6.0, 0.0)


func _tick(team: Array[Player], seconds: float, is_silent: bool = true) -> void:
	for step: int in roundi(seconds / STEP):
		_events.tick(STEP, team, is_silent)


func _at_the_bus_stop() -> Array[Player]:
	_story.friend.place(Vector3(RoadEvents.BUS_STOP_X, 5.5, 0.0), -PI / 2.0)
	_story.friend.speed = 0.0
	return [_rider_at(RoadEvents.BUS_STOP_X - 6.0)]


func test_the_lamps_stand_in_a_row_and_the_bus_stop_has_its_own() -> void:
	var lamps: RoadLamps = _story.lamps
	assert_gt(lamps.posts.size(), 15)
	for index: int in lamps.posts.size() - 1:
		assert_lt(lamps.posts[index].global_position.x, lamps.posts[index + 1].global_position.x)
	assert_not_null(lamps.at(RoadLamps.BUS_STOP))
	assert_false(RoadLamps.lights_of(lamps.at(RoadLamps.BUS_STOP)).is_empty(), "it burns")
	assert_null(lamps.at(77))


func test_he_stops_there_and_only_until_he_has_filmed_the_dark() -> void:
	var way: PackedVector3Array = _story.ground_route(_story.road_way())
	var along: float = _events.holds_him_at(way)
	assert_almost_eq(PathWalker.point_at(way, along).x, RoadEvents.BUS_STOP_X, 2.0)
	_events.state = RoadEvents.State.GOING_OUT
	assert_eq(_events.holds_him_at(way), INF)


func test_he_asks_once_he_stands_and_nobody_speaks() -> void:
	var team: Array[Player] = _at_the_bus_stop()
	_tick(team, 0.5, false)
	assert_eq(_events.state, RoadEvents.State.WAITING, "somebody is speaking")
	_story.friend.speed = 4.0
	_tick(team, 0.5)
	assert_eq(_events.state, RoadEvents.State.WAITING, "he still rides")
	_story.friend.speed = 0.0
	_put(team[0], RoadEvents.BUS_STOP_X - 40.0)
	_tick(team, 0.5)
	assert_eq(_events.state, RoadEvents.State.WAITING, "nobody is there")
	_put(team[0], RoadEvents.BUS_STOP_X + 25.0)
	_tick(team, RoadEvents.ASKS_ANYWAY + 0.3)
	assert_eq(_events.state, RoadEvents.State.ASKED, "somebody far ahead is not waited for for ever")
	_events.state = RoadEvents.State.WAITING
	_events.clock = 0.0
	_said.clear()
	_put(team[0], RoadEvents.BUS_STOP_X - 6.0)
	_tick(team, 0.2)
	assert_eq(_events.state, RoadEvents.State.ASKED)
	assert_eq(_said, ["C1_KILL"] as Array[String])


func test_the_dark_comes_by_their_own_hand() -> void:
	var team: Array[Player] = _at_the_bus_stop()
	var lamp: BikeLamp = Vehicle.of_peer(1, get_tree()).lamp
	_tick(team, 3.0)
	assert_eq(_events.state, RoadEvents.State.ASKED, "the lamp of the bike still burns")
	assert_true(RoadEvents.has_light(team[0]))
	assert_false(_story.friend.lamp().is_lit, "his own went first")
	lamp.press()
	assert_false(RoadEvents.has_light(team[0]))
	_tick(team, 0.2)
	assert_eq(_events.state, RoadEvents.State.DARK, "at once with the last light")
	assert_false("C1_CHICKEN" in _said)


## Two keys work at the lamp of a bike (F every light, L the lamp): neither brings it back before he says so.
func test_while_he_waits_for_the_dark_both_keys_only_put_out() -> void:
	var team: Array[Player] = _at_the_bus_stop()
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	_tick(team, 0.2)
	assert_eq(_events.state, RoadEvents.State.ASKED)
	assert_true(bike.press_light_key(team[0]))
	assert_false(bike.lamp.is_lit)
	bike.press_light_key(team[0])
	assert_false(bike.lamp.is_lit, "the same key again")
	bike.set_headlights(true)
	assert_false(bike.lamp.is_lit, "the other key")
	_tick(team, 0.9)
	assert_eq(_events.state, RoadEvents.State.DARK)
	bike.press_light_key(team[0])
	assert_false(bike.lamp.is_lit, "nor while the lamps die")
	while not "C1_LIGHTS_ON" in _said and _events.state == RoadEvents.State.DARK:
		_tick(team, STEP)
	bike.press_light_key(team[0])
	assert_true(bike.lamp.is_lit, "lights on, he says")


func test_a_light_left_on_is_mocked_and_not_waited_for_for_ever() -> void:
	var team: Array[Player] = _at_the_bus_stop()
	watch_signals(_events)
	_tick(team, 0.2)
	_tick(team, 4.0, false)
	assert_eq(_events.state, RoadEvents.State.ASKED, "while he still asks nobody is late")
	_tick(team, RoadEvents.CHICKEN_AFTER + 0.3)
	assert_eq(_said.count("C1_CHICKEN"), 1)
	assert_signal_emitted_with_parameters(_events, "hints", [1, false])
	_tick(team, RoadEvents.GIVE_UP_AFTER)
	assert_eq(_said.count("C1_CHICKEN"), 1)
	assert_gte(_events.state, RoadEvents.State.DARK)


## The bus stop's lamp first, then those behind them, the farthest first, and on over their heads; the air is dead by then.
func test_the_lamps_die_towards_them() -> void:
	var team: Array[Player] = _at_the_bus_stop()
	Vehicle.of_peer(1, get_tree()).lamp.press()
	_tick(team, 0.9)
	assert_eq(_events.state, RoadEvents.State.DARK)
	var order: Array[int] = []
	while _events.state == RoadEvents.State.DARK:
		_tick(team, STEP)
		for index: int in _story.lamps.out:
			if not order.has(index):
				order.append(index)
		if order.size() > 1:
			assert_eq(_events.hush, 1.0, "not a sound is left before the first of them goes")
	assert_eq(order[0], RoadLamps.BUS_STOP, "that one nobody touched")
	assert_eq(order.size(), 1 + RoadEvents.DYING.size())
	for index: int in range(2, order.size()):
		assert_eq(order[index], order[index - 1] + 1, "one after another along the road")
	assert_true(_events.is_in_group(MusicDirector.SILENCE))
	assert_eq(_level.call(&"hush_share"), 1.0)
	assert_eq(_said.slice(-3), ["C1_DARK", "C1_LAMPS", "C1_LIGHTS_ON"] as Array[String])
	assert_true(_story.friend.lamp().is_lit)
	await wait_seconds(RoadLamps.DIES_IN + 0.2)
	for light: Light3D in RoadLamps.lights_of(_story.lamps.at(order[3])):
		assert_false(light.visible)


## Behind the last of them, each time closer; the last two in front of the first, and then the thorns.
func test_every_lamp_goes_out_behind_them_until_one_does_before_them() -> void:
	var team: Array[Player] = [_rider_at(-40.0), _rider_at(-46.0, 2)]
	_events.skip(true)
	_story.lamps.set_dark([10, 11, 12, 13, 14, 15] as Array[int], false)
	_events.state = RoadEvents.State.GOING_OUT
	var behind: Array[float] = []
	var known: int = _story.lamps.out.size()
	while team[0].global_position.x < 172.0:
		for player: Player in team:
			_put(player, player.global_position.x + 5.5 * STEP)
		_events.tick(STEP, team, true)
		if _story.lamps.out.size() > known:
			known = _story.lamps.out.size()
			var died: int = _story.lamps.out.keys()[-1]
			behind.append(team[1].global_position.x - _story.lamps.posts[died].global_position.x)
	assert_eq(behind.size(), 6)
	for index: int in 4:
		assert_gt(behind[index], 0.0, "behind the last of them")
		if index > 0:
			assert_lt(behind[index], behind[index - 1], "each time closer")
	assert_lt(behind[4], 0.0, "before their eyes")
	assert_lt(behind[5], 0.0)
	assert_eq(_events.state, RoadEvents.State.PAST)
	assert_eq(_said, ["C1_ONE_BY_ONE", "C1_IN_FRONT"] as Array[String])


func test_whoever_begins_after_it_finds_it_dark() -> void:
	_story.set_state({"phase": 4})
	assert_eq(_events.state, RoadEvents.State.PAST)
	assert_eq(_events.hush, 1.0, "before the scream the air is dead")
	for index: int in _story.lamps.posts.size():
		var x: float = _story.lamps.posts[index].global_position.x
		assert_eq(_story.lamps.out.has(index), x > -200.0 and x < 181.0, "lamp at %.0f" % x)
	_story.set_state({"phase": 9})
	assert_eq(_events.hush, 0.0, "after it the wind is back")


func test_a_lamp_that_was_dead_comes_on_again() -> void:
	_events.skip(false)
	var index: int = _story.lamps.nearest_to(146.0)
	_story.lamps.come_on(index)
	assert_false(_story.lamps.out.has(index))
	await wait_seconds(RoadLamps.BLINKS[-1] + 0.2)
	for light: Light3D in RoadLamps.lights_of(_story.lamps.at(index)):
		assert_true(light.visible)
		assert_gt(light.light_energy, 0.1)
