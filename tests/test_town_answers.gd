extends GutTest
## The evening by the river and the station answer (docs/CHAPTER1_ALIVE.md, step 6): the lamps before whoever rides first,
## the quiet pass by the bench, a fall that costs nothing, the town that is lived in, and the locusts at the window.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 0.1

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	_story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(4)


func after_all() -> void:
	_player.free()
	_level.free()


func _team() -> Array[Player]:
	return [_player]


func _put_at_z(z: float) -> void:
	_player.global_position = Vector3(_player.global_position.x, _player.global_position.y, z)
	_player.reset_physics_interpolation()


# ---- the lamps ------------------------------------------------------------------------------------------------------

func test_the_lamps_of_the_park_come_on_before_whoever_rides_first() -> void:
	var lamps: RideLamps = _story.lamps
	lamps.set_physics_process(false)
	assert_gt(lamps.posts.size(), 8, "a row of them along the river")
	var was: int = lamps.burning
	assert_lt(was, lamps.posts.size(), "most are dark at the start")
	var next: Node3D = lamps.posts[was]
	assert_false(RoadLamps.lights_of(next)[0].visible, "the next one is dark")
	watch_signals(lamps)
	_story.friend.global_position.z = 500.0
	_put_at_z(next.global_position.z + RideLamps.AHEAD - 1.0)
	lamps.look(_team())
	assert_gt(lamps.burning, was, "it comes on before the rider")
	assert_signal_emitted(lamps, "came_on_for_a_player")
	await wait_seconds(1.3)
	assert_true(RoadLamps.lights_of(next)[0].visible, "and stays on")
	var burns: int = lamps.burning
	_put_at_z(_level.spawn_point.z)
	lamps.look(_team())
	assert_eq(lamps.burning, burns, "none goes out when they turn back")


func test_the_lamps_are_not_for_them_when_arman_is_first() -> void:
	var lamps: RideLamps = _story.lamps
	lamps.set_physics_process(false)
	if lamps.burning >= lamps.posts.size():
		fail_test("no dark lamp left to try")
		return
	var next: Node3D = lamps.posts[lamps.burning]
	watch_signals(lamps)
	_story.friend.global_position.z = next.global_position.z + RideLamps.AHEAD - 2.0
	_put_at_z(_story.friend.global_position.z + 6.0)
	lamps.look(_team())
	assert_signal_not_emitted(lamps, "came_on_for_a_player")
	assert_gt(lamps.burning, 0)


func test_he_speaks_of_the_lamps_once_and_not_by_the_bench() -> void:
	_story.phase = RiversideStory.Phase.RIDE
	_story.talk.stop()
	_story._is_traitor_said = false
	_story._on_lamps_for_them(_player, 1)
	assert_false(_story._is_traitor_said, "one lamp is chance")
	_story._on_lamps_for_them(_player, RiversideStory.LAMPS_IN_A_ROW)
	assert_true(_story._is_traitor_said)
	assert_false(_story.talk.is_over(), "he says it")
	_story.talk.stop()


# ---- the bench ------------------------------------------------------------------------------------------------------

func test_past_the_two_on_the_bench_nobody_answers_a_bell_and_both_look_after_who_rings() -> void:
	var hush: BenchHush = _story.hush
	var bench: Vector3 = _level.couple.global_position
	hush.step = BenchHush.Step.BEFORE
	_story.friend.global_position = bench + Vector3(-4.0, 0.0, BenchHush.FROM + 5.0)
	_put_at_z(bench.z + BenchHush.FROM + 8.0)
	hush.tick(_team(), TICK)
	assert_eq(hush.step, BenchHush.Step.BEFORE, "not yet")
	_story.friend.global_position.z = bench.z + BenchHush.FROM - 1.0
	hush.tick(_team(), TICK)
	assert_true(hush.is_quiet())
	assert_false(_story.bell.answers, "Arman's bell keeps still")
	_player.global_position = bench + Vector3(-4.0, 0.0, 6.0)
	var couple: BenchCouple = _level.couple
	var before: Vector3 = couple.poses[BenchCouple.KARINA].face
	hush.noise(1)
	assert_eq(hush.rung, 1)
	for step: int in 8:
		await wait_physics_frames(4)
	var now: Vector3 = couple.poses[BenchCouple.KARINA].face
	assert_gt(before.distance_to(now), 0.3, "her head goes round")
	_put_at_z(bench.z - BenchHush.PAST - 1.0)
	_story.friend.global_position.z = bench.z - BenchHush.PAST - 3.0
	hush.tick(_team(), TICK)
	assert_eq(hush.step, BenchHush.Step.OVER)
	assert_true(_story.bell.answers, "past them it rings again")
	hush.noise(1)
	assert_eq(hush.rung, 1, "nobody turns when it is over")


func test_the_hush_ends_though_somebody_stays_behind() -> void:
	var hush: BenchHush = _story.hush
	hush.step = BenchHush.Step.BEFORE
	_story.friend.global_position.z = _level.couple.global_position.z + 10.0
	_put_at_z(_level.couple.global_position.z + 40.0)
	hush.tick(_team(), TICK)
	assert_true(hush.is_quiet())
	hush.tick(_team(), BenchHush.AT_MOST)
	assert_eq(hush.step, BenchHush.Step.OVER)
	assert_true(_story.bell.answers)


# ---- the fall -------------------------------------------------------------------------------------------------------

func test_the_wheels_go_only_on_loose_ground_with_the_handlebar_over() -> void:
	assert_true(BikeSpill.skids(&"grass", 6.0, 1.0, true, false), "the brake with the handlebar over")
	assert_false(BikeSpill.skids(&"asphalt", 8.0, 1.0, true, false), "the path holds")
	assert_false(BikeSpill.skids(&"grass", 6.0, 0.2, true, false), "straight on it only brakes")
	assert_false(BikeSpill.skids(&"grass", 6.0, 1.0, false, false), "without the brake at an easy pace")
	assert_true(BikeSpill.skids(&"grass", BikeSpill.RECKLESS + 0.1, 1.0, false, false), "at full speed")
	assert_false(BikeSpill.skids(&"grass", BikeSpill.UNTIL - 0.1, 1.0, true, true), "slow, it catches itself")


func test_a_fall_costs_nothing_and_the_bike_is_whole() -> void:
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	_put_at_z(_level.spawn_point.z)
	bike.return_to(_level.spawn_point + Vector3(0.0, 0.2, 0.0))
	bike.seat(_player)
	await wait_physics_frames(3)
	assert_eq(bike.driver(), 1)
	watch_signals(bike.spill)
	bike.recent_speed = 6.0
	bike.spill._fall(1)
	assert_signal_emitted_with_parameters(bike.spill, "fell", [1])
	assert_eq(bike.driver(), 0, "off the saddle")
	assert_false(_player.is_dead)
	assert_false(bike.is_wrecked, "nothing breaks")
	await wait_physics_frames(4)
	assert_true(bike.spill.lies(), "the bike lies in the grass")
	await wait_seconds(BikeSpill.AGAIN_AFTER)
	bike.seat(_player)
	await wait_physics_frames(3)
	assert_false(bike.spill.lies(), "taken again it stands")
	bike.release_rider(1)


func test_nobody_falls_who_does_not_ride_that_bike() -> void:
	var bike: Vehicle = _level.get_node(^"Bike1") as Vehicle
	watch_signals(bike.spill)
	bike.recent_speed = 6.0
	bike.spill._fall(1)
	bike.spill._fall(0)
	assert_signal_not_emitted(bike.spill, "fell")


## The host tells everybody of a skid: no oftener than a wheel can lock again, and only of one that can be.
func test_a_skid_is_told_only_when_it_can_be_one_and_not_all_the_time() -> void:
	var bike: Vehicle = _level.get_node(^"Bike2") as Vehicle
	bike.return_to(_level.spawn_point + Vector3(0.0, 0.2, 0.0))
	bike.seat(_player)
	await wait_physics_frames(3)
	var spill: BikeSpill = bike.spill
	bike.recent_speed = 6.0
	spill._skid(7)
	assert_lt(spill._skid_ms, 0, "not the one who rides it")
	bike.recent_speed = BikeSpill.LEAST - 0.5
	spill._skid(1)
	assert_lt(spill._skid_ms, 0, "as good as standing")
	bike.recent_speed = 6.0
	bike.is_outing = false
	spill._skid(1)
	assert_lt(spill._skid_ms, 0, "the easy evening is over")
	bike.is_outing = true
	spill._skid(1)
	var first: int = spill._skid_ms
	assert_gt(first, 0)
	await wait_seconds(0.1)
	bike.recent_speed = 6.0
	spill._skid(1)
	assert_eq(spill._skid_ms, first, "not again at once")
	await wait_seconds(BikeSpill.SKIDS_AGAIN_AFTER)
	bike.recent_speed = 6.0
	spill._skid(1)
	assert_gt(spill._skid_ms, first)
	bike.release_rider(1)


func test_he_has_a_word_for_a_fall_only_on_a_ride_and_not_by_the_bench() -> void:
	_story._is_grass_said = false
	_story.talk.stop()
	_story.phase = RiversideStory.Phase.RIDE
	_story.hush.step = BenchHush.Step.QUIET
	_story.on_spilled(1)
	assert_false(_story._is_grass_said, "he has asked them to be quiet")
	_story.hush.step = BenchHush.Step.OVER
	for phase: RiversideStory.Phase in [RiversideStory.Phase.GATHER, RiversideStory.Phase.SHOPPING, RiversideStory.Phase.INSIDE, RiversideStory.Phase.TO_SKIP] as Array[RiversideStory.Phase]:
		_story.phase = phase
		_story.on_spilled(1)
		assert_false(_story._is_grass_said, str(RiversideStory.Phase.find_key(phase)))
	_story.phase = RiversideStory.Phase.TO_BRIDGE
	_story.on_spilled(1)
	assert_true(_story._is_grass_said)
	_story.talk.stop()


# ---- the town -------------------------------------------------------------------------------------------------------

func test_somebody_is_at_home_behind_some_windows() -> void:
	var town: TownLife = _level.town
	assert_between(town.windows.size(), 40, 900, "televisions")
	var shown: MultiMeshInstance3D = town.get_node(^"Windows") as MultiMeshInstance3D
	assert_eq(town.find_children("*", "Light3D", true, false).size(), 0, "they are no lights")
	assert_eq(shown.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func test_the_yards_are_heard_one_after_another() -> void:
	var town: TownLife = _level.town
	var was: int = town.heard
	town._hear_a_yard(Vector3(-20.0, 1.7, 300.0))
	var first: Vector3 = town.last_yard
	town._hear_a_yard(Vector3(-20.0, 1.7, 300.0))
	assert_eq(town.heard, was + 2)
	assert_gt(first.distance_to(town.last_yard), 10.0, "not twice from one place")
	assert_lt(first.x, -50.0, "from between the houses")


func test_cars_are_heard_and_hoot_no_oftener_than_they_may() -> void:
	var traffic: CityTraffic = _level.get(&"_evening_traffic") as CityTraffic
	var sound: TrafficSound = traffic.get_node(^"TrafficSound") as TrafficSound
	assert_eq(sound.find_children("*", "AudioStreamPlayer3D", true, false).size(), TrafficSound.VOICES)
	var car: CityTraffic.Car = (traffic.lanes.values()[0] as CityTraffic.Lane).cars[0]
	sound._rests.clear()
	var was: int = sound.hooted
	sound.hoot(car)
	sound.hoot(car)
	assert_eq(sound.hooted, was + 1)


func test_the_people_by_the_river_stand_on_the_ground_and_go_with_the_evening() -> void:
	var folk: RiverFolk = _level.folk
	await wait_physics_frames(3)
	for man: Node3D in folk.fishermen:
		assert_between(man.global_position.y, -4.3, 0.5, "%s on the bank" % man.name)
	var from: float = folk.walker.global_position.z
	folk.is_walking = true
	await wait_seconds(1.0)
	assert_gt(absf(folk.walker.global_position.z - from), 0.6, "he comes along the walkway")
	folk.set_shown(false)
	assert_false(folk.is_visible_in_tree())
	folk.set_shown(true)


# ---- the locusts ----------------------------------------------------------------------------------------------------

func test_the_locusts_follow_the_evening_and_never_go_back() -> void:
	assert_eq(WindowLocusts.stage_at(RiversideStory.Phase.FAR_RIDE), WindowLocusts.Stage.NONE)
	assert_eq(WindowLocusts.stage_at(RiversideStory.Phase.SHOPPING), WindowLocusts.Stage.FEW)
	assert_eq(WindowLocusts.stage_at(RiversideStory.Phase.PAYING), WindowLocusts.Stage.FEW)
	assert_eq(WindowLocusts.stage_at(RiversideStory.Phase.PAID), WindowLocusts.Stage.MANY)
	assert_eq(WindowLocusts.stage_at(RiversideStory.Phase.TO_BRIDGE), WindowLocusts.Stage.CLOUD)
	var locusts: WindowLocusts = _story.locusts
	locusts.reach(WindowLocusts.Stage.MANY)
	locusts.reach(WindowLocusts.Stage.FEW)
	assert_eq(locusts.stage, WindowLocusts.Stage.MANY)


func test_none_sits_where_he_stands_at_the_glass() -> void:
	for place: Vector3 in _story.locusts._places:
		var is_first: bool = _story.locusts._places.find(place) < WindowLocusts.FEW
		assert_true(is_first or place.x > 1577.0 or absf(place.x - CashierScare.AT_THE_GLASS.x) > WindowLocusts.KEEPS_OFF, str(place))


func test_when_the_lamp_dies_they_are_gone() -> void:
	var locusts: WindowLocusts = _story.locusts
	var far: Node3D = _level.get_node(^"RiversideFar") as Node3D
	far.visible = true
	locusts._apply(WindowLocusts.Stage.CLOUD, true)
	await wait_process_frames(2)
	assert_almost_eq(locusts.cloud, 1.0, 0.05)
	assert_almost_eq(locusts.sitting, float(WindowLocusts.MANY), 1.0)
	locusts._lamp.visible = false
	await wait_seconds(WindowLocusts.SCATTERS + 0.4)
	assert_eq(locusts.cloud, 0.0)
	assert_eq(locusts.sitting, 0.0)
	locusts._lamp.visible = true
	far.visible = false


# ---- a thing held out to Arman --------------------------------------------------------------------------------------

func test_he_says_once_what_a_thing_is_good_for() -> void:
	var goods: ShownGoods = _story.goods_talk
	var friend: RoadFriend = _story.friend
	friend.dismount(Transform3D(Basis.IDENTITY, friend.global_position + Vector3(1.0, 0.0, 0.0)))
	_story.phase = RiversideStory.Phase.SHOPPING
	_story.talk.stop()
	_player.global_position = friend.global_position + Vector3(0.0, 0.1, 1.4)
	assert_eq(goods.good_in_hand(_player), -1, "empty hands")
	var water: WorldItem = Graybox.item(_level, "ShownWater", ShopGoods.data(ShopGoods.Good.WATER), _player.global_position)
	await wait_physics_frames(2)
	_player.inventory.pick_up(water)
	await wait_physics_frames(3)
	assert_eq(goods.good_in_hand(_player), ShopGoods.Good.WATER)
	assert_ne(goods.collision_layer, 0, "E on him")
	_story.phase = RiversideStory.Phase.CAUGHT
	goods._on_shown(_player)
	assert_eq(goods.shown.size(), 0, "not while the cashier has them")
	_story.phase = RiversideStory.Phase.SHOPPING
	goods._on_shown(_player)
	assert_eq(goods.shown, PackedInt32Array([ShopGoods.Good.WATER]))
	_story.talk.tick(TICK, friend.global_position)
	assert_has(_story.narrator.heard, "SHOP_SAYS_%d" % ShopGoods.Good.WATER)
	await wait_physics_frames(3)
	assert_eq(goods.collision_layer, 0, "no second time")
	var saved: Variant = JSON.parse_string(JSON.stringify(goods.get_state()))
	goods.set_state({"shown": "rubbish"})
	assert_eq(goods.shown.size(), 0)
	goods.set_state(saved as Dictionary)
	assert_eq(goods.shown, PackedInt32Array([ShopGoods.Good.WATER]), "a save remembers it")
	water.queue_free()


func test_each_good_of_the_shop_has_his_word_and_the_cashiers() -> void:
	for good: int in ShopGoods.ALL:
		for key: String in ["SHOP_SAYS_%d" % good, "SHOP_GRUMBLE_%d" % good]:
			for locale: String in ["en", "ru"]:
				var line: String = _line(key, locale)
				assert_ne(line, key, "%s in %s" % [key, locale])


func _line(key: String, locale: String) -> String:
	var was: String = TranslationServer.get_locale()
	TranslationServer.set_locale(locale)
	var line: String = TranslationServer.translate(key)
	TranslationServer.set_locale(was)
	return line
