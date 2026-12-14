extends GutTest
## The walkie-talkie rules (docs/story/NEW_MECHANICS.md M14): pure functions first, then the real hub with real items,
## a real player, the noise system and the host's decisions.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DATA: ItemData = preload("res://game/items/data/walkie_talkie.tres")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _player: Player
var _hub: WalkieHub
var _mine: WorldItem
var _heard: Array[Dictionary] = []


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(900.0, 1.0, 900.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_player = PLAYER.instantiate()
	_player.name = "1"
	add_child_autofree(_player)
	_hub = WalkieHub.ensure(get_tree())
	await wait_physics_frames(3)
	_heard.clear()
	_noise.noise_made.connect(func(at: Vector3, radius: float, _kind: int, _peer: int) -> void: _heard.append({"at": at, "radius": radius}))
	_mine = _handset("Mine", Vector3(0.0, 0.2, -1.0))
	_player.inventory.pick_up(_mine)
	await wait_physics_frames(2)


func _handset(item_name: String, at: Vector3) -> WorldItem:
	var walkie: WorldItem = ITEM.instantiate()
	walkie.name = item_name
	walkie.data = DATA
	walkie.position = at
	add_child_autofree(walkie)
	return walkie


func _frames(count: int) -> PackedVector2Array:
	var frames: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var value: float = sin(float(index) * 0.2) * 0.4
		frames.append(Vector2(value, value))
	return frames


# ---- pure rules -------------------------------------------------------------------------------------

func test_static_grows_from_450_to_600_metres() -> void:
	assert_eq(WalkieNet.static_amount(0.0), 0.0)
	assert_eq(WalkieNet.static_amount(450.0), 0.0)
	assert_almost_eq(WalkieNet.static_amount(525.0), 0.5, 0.001)
	assert_eq(WalkieNet.static_amount(600.0), 1.0)
	assert_eq(WalkieNet.static_amount(900.0), 1.0)


func test_the_range_is_six_hundred_metres() -> void:
	assert_true(WalkieNet.in_range(600.0))
	assert_false(WalkieNet.in_range(600.1))


func test_a_handset_receives_only_its_own_channel_charged_and_in_range() -> void:
	assert_true(WalkieNet.receives(1, 1, 0.5, 100.0))
	assert_false(WalkieNet.receives(1, 2, 0.5, 100.0), "other channel")
	assert_false(WalkieNet.receives(1, 1, 0.0, 100.0), "empty battery")
	assert_false(WalkieNet.receives(1, 1, 0.5, 601.0), "too far")


func test_the_battery_is_forty_minutes_of_talking_and_a_dock_gives_one_percent_a_second() -> void:
	assert_almost_eq(WalkieNet.drained(1.0, 2400.0), 0.0, 0.0001)
	assert_almost_eq(WalkieNet.drained(1.0, 60.0), 1.0 - 60.0 / 2400.0, 0.0001)
	assert_eq(WalkieNet.drained(0.001, 100.0), 0.0, "never below zero")
	assert_almost_eq(WalkieNet.charged(0.5, 10.0), 0.6, 0.0001)
	assert_eq(WalkieNet.charged(0.995, 10.0), 1.0, "never above one")


func test_speech_breaks_up_below_ten_percent() -> void:
	assert_true(WalkieNet.chunk_passes(0.1, 0.99))
	assert_true(WalkieNet.chunk_passes(1.0, 0.99))
	assert_true(WalkieNet.chunk_passes(0.05, 0.49), "half a battery of the low band: half the chunks")
	assert_false(WalkieNet.chunk_passes(0.05, 0.51))
	assert_false(WalkieNet.chunk_passes(0.0, 0.0))


func test_static_is_mixed_in_by_the_amount() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var clean: PackedVector2Array = WalkieNet.with_static(_frames(2000), 0.0, rng)
	var noisy: PackedVector2Array = WalkieNet.with_static(_frames(2000), 1.0, rng)
	var clean_level: float = 0.0
	var noisy_level: float = 0.0
	for index: int in 2000:
		clean_level += absf(clean[index].x - _frames(2000)[index].x)
		noisy_level += absf(noisy[index].x - _frames(2000)[index].x)
	assert_gt(noisy_level, clean_level * 5.0, "far away it is mostly noise")
	assert_eq(clean.size(), 2000)


func test_the_band_filter_keeps_the_length_and_removes_a_steady_offset() -> void:
	var offset: PackedVector2Array = PackedVector2Array()
	for index: int in 3000:
		offset.append(Vector2(0.5, 0.5))
	var memory: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
	var out: PackedVector2Array = WalkieNet.band_limit(offset, memory)
	assert_eq(out.size(), 3000)
	assert_lt(absf(out[2999].x), 0.05, "the low end is gone")


# ---- the hub with real items ---------------------------------------------------------------------

func test_the_hub_gives_every_walkie_a_unit_and_finds_the_players_handset() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	assert_not_null(unit)
	assert_eq(WalkieHub.handset_of(get_tree(), 1), unit)
	assert_true(unit.is_carried())
	assert_eq(unit.holder_peer(), 1)


func test_something_that_is_not_a_walkie_has_no_unit() -> void:
	var other: WorldItem = ITEM.instantiate()
	other.data = load("res://game/items/data/battery.tres") as ItemData
	add_child_autofree(other)
	assert_null(WalkieUnit.of(other))
	assert_null(WalkieUnit.of(null))


func test_talking_drains_the_battery_and_stopping_stops_it() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	_hub.request_transmit(true)
	assert_eq(unit.transmitter, 1)
	await wait_seconds(2.0)
	assert_lt(unit.battery, 1.0)
	assert_almost_eq(unit.battery, 1.0 - 2.0 / 2400.0, 0.0006)
	_hub.request_transmit(false)
	assert_eq(unit.transmitter, 0)
	var kept: float = unit.battery
	await wait_seconds(1.0)
	assert_almost_eq(unit.battery, kept, 0.00001, "standby costs nothing")


func test_the_dead_do_not_transmit_and_a_death_stops_a_transmission() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	_hub.request_transmit(true)
	assert_eq(unit.transmitter, 1)
	_deaths.kill(1)
	await wait_physics_frames(3)
	assert_eq(unit.transmitter, 0)
	_hub.request_transmit(true)
	assert_eq(unit.transmitter, 0, "a dead player's walkie is silent")


func test_an_empty_battery_cannot_talk() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	unit.battery = 0.0
	_hub.request_transmit(true)
	assert_eq(unit.transmitter, 0)


func test_the_channel_switches_for_the_holder_only() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	assert_eq(unit.channel, 1)
	_hub.request_channel(String(_mine.get_path()))
	assert_eq(unit.channel, 2)
	_hub.request_channel(String(_mine.get_path()))
	assert_eq(unit.channel, 1)
	var lying: WorldItem = _handset("Lying", Vector3(5.0, 0.2, 0.0))
	await wait_physics_frames(2)
	_hub.request_channel(String(lying.get_path()))
	assert_eq(WalkieUnit.of(lying).channel, 1, "nobody holds it: nobody tunes it")


func test_a_request_with_a_bad_path_does_nothing() -> void:
	_hub.request_channel("")
	_hub.request_channel("/root/Nothing/Here")
	_hub.request_channel("x".repeat(500))
	assert_eq(WalkieUnit.of(_mine).channel, 1)


func test_a_talking_handset_and_each_one_that_hears_it_crackle_six_metres() -> void:
	var near: WorldItem = _handset("Listener", Vector3(30.0, 0.2, 0.0))
	var other: WorldItem = _handset("OtherChannel", Vector3(-30.0, 0.2, 0.0))
	WalkieNet.tune(other, 2)
	await wait_physics_frames(2)
	_hub.request_transmit(true)
	await wait_seconds(1.2)
	var at_talker: int = 0
	var at_listener: int = 0
	var at_other: int = 0
	for noise: Dictionary in _heard:
		if noise["radius"] != WalkieNet.CRACKLE_RADIUS:
			continue
		if (noise["at"] as Vector3).distance_to(_player.global_position) < 3.0:
			at_talker += 1
		if (noise["at"] as Vector3).distance_to(near.global_position) < 1.0:
			at_listener += 1
		if (noise["at"] as Vector3).distance_to(other.global_position) < 1.0:
			at_other += 1
	assert_gt(at_talker, 0, "at the talker")
	assert_gt(at_listener, 0, "at the handset that hears it")
	assert_eq(at_other, 0, "not at the one on the other channel")


func test_voice_reaches_handsets_on_the_channel_in_range_and_not_next_to_the_talker() -> void:
	var far: WorldItem = _handset("Far", Vector3(200.0, 0.2, 0.0))
	var other: WorldItem = _handset("Other", Vector3(210.0, 0.2, 0.0))
	var beyond: WorldItem = _handset("Beyond", Vector3(700.0, 0.2, 0.0))
	var close: WorldItem = _handset("Close", Vector3(4.0, 0.2, 0.0))
	WalkieNet.tune(other, 2)
	await wait_physics_frames(2)
	_hub.request_transmit(true)
	_hub.deliver_voice(1, _player.global_position, _frames(512))
	assert_true(WalkieUnit.of(far).is_receiving(), "same channel, 200 m")
	assert_false(WalkieUnit.of(other).is_receiving(), "other channel")
	assert_false(WalkieUnit.of(beyond).is_receiving(), "700 m is out of range")
	assert_false(WalkieUnit.of(close).is_receiving(), "right next to the talker it would only echo")
	assert_false(WalkieUnit.of(_mine).is_receiving(), "the talker's own handset is not fed")


func test_voice_without_a_transmitting_handset_goes_nowhere() -> void:
	var far: WorldItem = _handset("Far", Vector3(200.0, 0.2, 0.0))
	await wait_physics_frames(2)
	_hub.deliver_voice(1, _player.global_position, _frames(512))
	assert_false(WalkieUnit.of(far).is_receiving())


func test_a_scripted_line_reaches_every_live_handset_on_the_channel() -> void:
	var director: DialogueDirector = add_child_autofree(DialogueDirector.new())
	var lines: Array[String] = []
	director.line_played.connect(func(_who: String, text: String, _colour: Color) -> void: lines.append(text))
	var on_two: WorldItem = _handset("Two", Vector3(3.0, 0.2, 0.0))
	WalkieNet.tune(on_two, 2)
	await wait_physics_frames(2)
	WalkieNet.broadcast(get_tree(), 2, "RADIO_SPEAKER")
	assert_eq(lines.size(), 1, "one handset on channel 2, within earshot")
	WalkieNet.broadcast(get_tree(), 1, "RADIO_SPEAKER")
	assert_eq(lines.size(), 2, "and the player's own on channel 1")
	WalkieNet.broadcast(get_tree(), 3, "RADIO_SPEAKER")
	WalkieNet.broadcast(get_tree(), 1, "")
	assert_eq(lines.size(), 2, "a channel that does not exist and an empty line do nothing")


func test_a_unit_saves_its_channel_and_battery_and_survives_bad_data() -> void:
	var unit: WalkieUnit = WalkieUnit.of(_mine)
	unit.set_channel(2)
	unit.battery = 0.4
	var saved: Dictionary = unit.get_state()
	unit.set_channel(1)
	unit.battery = 1.0
	unit.set_state(saved)
	assert_eq(unit.channel, 2)
	assert_almost_eq(unit.battery, 0.4, 0.0001)
	unit.set_state({"channel": 9, "battery": "full"})
	assert_eq(unit.channel, 2)
	unit.set_state({"channel": 1, "battery": 7.0})
	assert_eq(unit.battery, 1.0)
	unit.set_state({"battery": NAN})
	assert_eq(unit.battery, 1.0)


func test_the_tool_forwards_the_channel_switch_of_the_holder() -> void:
	var tool: WalkieTool = WalkieTool.new()
	assert_eq(tool.tool_kind(), ItemData.Tool.WALKIE)
	tool.use_pressed(_player, _mine)
	await wait_physics_frames(2)
	assert_eq(WalkieUnit.of(_mine).channel, 2)


func test_the_walkie_tool_is_registered_by_default() -> void:
	ItemTools.clear()
	ItemTools.register_defaults()
	assert_true(ItemTools.has_handler(ItemData.Tool.WALKIE))
	assert_true(ItemTools.handler_of(_mine) is WalkieTool)


func test_a_dock_charges_a_handset_standing_in_it_only_while_powered() -> void:
	var power: TowerPower = add_child_autofree(TowerPower.new())
	var dock: WalkieDock = WalkieDock.new()
	dock.power = power
	dock.position = Vector3(50.0, 0.0, 50.0)
	add_child_autofree(dock)
	await wait_physics_frames(60)
	assert_eq(dock.items().size(), 5, "four handsets and the one kept for the call")
	var standing: WalkieUnit = WalkieUnit.of(dock.items()[0])
	var spare: WalkieUnit = WalkieUnit.of(dock.items()[4])
	assert_eq(standing.channel, 1)
	assert_eq(spare.channel, 2)
	standing.battery = 0.5
	await wait_seconds(3.0)
	assert_almost_eq(standing.battery, 0.53, 0.012)
	power.cut()
	var held: float = standing.battery
	await wait_seconds(2.0)
	assert_almost_eq(standing.battery, held, 0.00001, "no power, no charge")
	power.restore()
	_player.inventory.pick_up(dock.items()[1])
	await wait_physics_frames(2)
	assert_false(WalkieUnit.of(dock.items()[1]).docked, "a handset in the hands is not docked")
