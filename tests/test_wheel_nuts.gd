extends GutTest
## The rusted nuts of the farmer's truck (WheelNuts, FarmPickup): the pull is one movement, the spanner stays on the nut it
## undoes, only a nut that cracks loose is heard far away, and what is undone stays undone.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const STEPS: int = 1480

var _pickup: FarmPickup
var _player: Player
var _noises: Array[float] = []


func _build() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	add_child_autofree(ground)
	ground.global_position = FarmPickup.AT * Vector3(1.0, 0.0, 1.0) + Vector3.DOWN * 0.5
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	level.name = "NutsLevel"
	_pickup = FarmPickup.create(level, StandardMaterial3D.new())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.global_position = _pickup.vehicle.global_transform * Vector3(1.95, 0.0, 1.9)
	await wait_physics_frames(3)


func _spanner() -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.name = "SpannerOfTheTest"
	item.data = N2Items.data(FarmPickup.SPANNER)
	add_child_autofree(item)
	return item


func test_the_pull_is_one_movement_and_never_goes_back_before_it_breaks() -> void:
	var last: Transform3D = WheelNuts.spanner_at(0.0)
	var worst: float = 0.0
	for step: int in range(1, STEPS + 1):
		var now: Transform3D = WheelNuts.spanner_at(float(step) / STEPS)
		worst = maxf(worst, now.origin.distance_to(last.origin))
		last = now
	# A step is 5 ms: the quickest swing goes no faster than 8 m/s.
	assert_lt(worst, 0.04, "no jump anywhere")
	for index: int in WheelNuts.COUNT:
		var from: float = WheelNuts.begins(index, WheelNuts.Part.FIGHTS)
		var to: float = WheelNuts.begins(index, WheelNuts.Part.BREAKS)
		assert_almost_eq(WheelNuts.handle(from + 0.0001).x, WheelNuts.BEGINS, 0.6)
		assert_almost_eq(WheelNuts.handle(to - 0.0001).x, WheelNuts.BEGINS + WheelNuts.CREEPS, 0.6, "it creeps, no more")
		assert_eq(WheelNuts.undone(index, to), 0.0, "and the nut has not moved yet")
		assert_almost_eq(WheelNuts.undone(index, WheelNuts.begins(index, WheelNuts.Part.FALLS)), 1.0, 0.001)


func test_the_jaw_stays_on_the_nut_while_it_fights_and_breaks() -> void:
	for index: int in WheelNuts.COUNT:
		for through: float in [0.05, 0.5, 0.95]:
			var done: float = lerpf(WheelNuts.begins(index, WheelNuts.Part.FIGHTS), WheelNuts.begins(index, WheelNuts.Part.SPINS), through)
			var jaw: Vector3 = WheelNuts.spanner_at(done) * WheelNuts.JAW
			var nut: Vector3 = WheelNuts.seat(index) + Vector3.RIGHT * WheelNuts.COMES_OUT * WheelNuts.undone(index, done)
			assert_lt(Vector2(jaw.y - nut.y, jaw.z - nut.z).length(), 0.005)
			assert_lt(absf(jaw.x - nut.x), WheelNuts.NUT_DEPTH / 2.0, "on it, not before it")


func test_what_gives_one_away() -> void:
	var cracks: int = 0
	var squeals: int = 0
	var last: float = 0.0
	for one: JobMotion.Beat in WheelNuts.beats():
		assert_between(one.at, 0.0, 1.0)
		assert_true(one.sound == "" or WorldSfx.has(one.sound), one.sound)
		if one.loud >= WheelNuts.CRACK_HEARD:
			assert_eq(one.sound, "nut_crack", "nothing else is heard that far")
			cracks += 1
		elif one.loud == WheelNuts.SQUEAL_HEARD:
			squeals += 1
	assert_eq(cracks, 4)
	assert_eq(squeals, 8)


func test_two_nuts_off_one_goes_away_and_comes_back_and_they_are_still_off() -> void:
	await _build()
	_pickup._apply_all(false, [FarmsteadRules.Step.JACK_UP])
	var spanner: WorldItem = _spanner()
	_player.inventory.pick_up(spanner)
	await wait_seconds(0.4)
	var point: RepairPoint = _pickup._points[FarmsteadRules.Step.NUTS]
	var hold: Interactable = point.interactable()
	hold.set_holding(_player, true)
	var two_off: float = WheelNuts.begins(1, WheelNuts.Part.FALLS)
	await wait_until(func() -> bool: return hold.progress > two_off + 0.03, 6.0)
	hold.set_holding(_player, false)
	await wait_seconds(1.0)
	var nuts: WheelNuts = _pickup._nuts
	var off: int = 0
	for index: int in WheelNuts.COUNT:
		if nuts._nuts[index].global_position.y < _pickup.vehicle.global_position.y + 0.1:
			off += 1
	assert_eq(off, 2, "two lie on the floor")
	assert_false(nuts._squeal.playing, "nobody pulls, nothing squeals")
	hold.set_holding(_player, true)
	await wait_until(func() -> bool: return _pickup.done.has(int(FarmsteadRules.Step.NUTS)), 8.0)
	assert_true(_pickup.done.has(int(FarmsteadRules.Step.NUTS)))
	assert_eq(spanner.state, WorldItem.State.HELD, "the spanner is still theirs")


func test_without_the_spanner_in_the_hand_it_says_so() -> void:
	await _build()
	_pickup._apply_all(false, [FarmsteadRules.Step.JACK_UP])
	watch_signals(_player)
	assert_false(_pickup._points[FarmsteadRules.Step.NUTS].check(_player))
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FEEL_MSG_NEED_SPANNER"])
	for locale: String in ["en", "ru"]:
		Settings.choose_language(locale)
		for key: String in ["FEEL_PROMPT_NUTS", "FEEL_MSG_NEED_SPANNER", "FEEL_MSG_NUTS_FIRST", "FEEL_HINT_NUTS"]:
			assert_ne(tr(key), key, "%s %s" % [locale, key])
	Settings.choose_language("en")


func test_a_save_from_before_there_were_nuts() -> void:
	await _build()
	_pickup._apply_all(false, [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.WHEEL_ON])
	assert_true(_pickup.done.has(int(FarmsteadRules.Step.NUTS)))
	assert_eq(FarmsteadRules.refusal(FarmsteadRules.Step.JACK_DOWN, _pickup.done), "")
