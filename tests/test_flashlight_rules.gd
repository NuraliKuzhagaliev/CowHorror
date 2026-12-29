extends GutTest
## MA-22 (flashlight part) and the flashlight rules of GDD 10 / MOVEMENT_CONTROLS 5: charge drain, the
## battery refill, the low-charge dim and flicker, the phone when no flashlight works, lit detection, hiding, and the
## battery level that a checkpoint saves and a reload puts back.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SANDBOX: PackedScene = preload("res://levels/sandbox/sandbox.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const BATTERY: ItemData = preload("res://game/items/data/battery.tres")

var _player: Player
var _light: Flashlight


func before_each() -> void:
	SeedService.seed_value = 99
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_light = _player.get_node(^"%Flashlight") as Flashlight
	await wait_physics_frames(2)


func test_the_beam_is_18_m_and_34_degrees_and_a_charge_lasts_four_and_a_half_minutes() -> void:
	assert_eq(_light.spot_range, 18.0)
	assert_eq(_light.spot_angle, 34.0)
	assert_eq(Flashlight.BATTERY_SECONDS, 270.0)
	assert_true(_light.shadow_enabled or not Settings.flashlight_shadows(), "it casts shadows when the quality allows")


func test_it_only_drains_while_on_and_never_recharges_by_itself() -> void:
	_light.set_on(false)
	_light._process(30.0)
	assert_eq(_light.charge, 1.0, "off: no drain")
	_light.set_on(true)
	_light._process(Flashlight.BATTERY_SECONDS * 0.1)
	assert_almost_eq(_light.charge, 0.9, 0.001)
	_light.set_on(false)
	_light._process(600.0)
	assert_almost_eq(_light.charge, 0.9, 0.001, "switched off it never refills by waiting")


func test_below_15_percent_it_dims_and_flickers_and_at_zero_it_goes_out_for_good() -> void:
	_light.set_on(true)
	_light.charge = 0.5
	_light._process(0.01)
	assert_eq(_light.light_energy, Flashlight.FULL_ENERGY)
	assert_eq(_light.spot_range, Flashlight.FULL_RANGE)
	_light.charge = 0.14
	var seen: Dictionary = {}
	for tick: int in 60:
		_light._process(0.05)
		seen[snappedf(_light.light_energy, 0.01)] = true
	assert_gt(seen.size(), 1, "the dim beam flickers")
	for energy: float in seen:
		assert_lte(energy, Flashlight.LOW_ENERGY + 0.001)
	watch_signals(_player)
	_light.charge = 0.0001
	_light._process(0.05)
	assert_false(_light.is_on, "dead")
	assert_signal_emitted_with_parameters(_player, "message_requested", [Flashlight.MSG_DEAD])
	_light.set_on(true)
	assert_false(_light.is_on, "and it does not come back")
	_light.drain(100.0)
	assert_eq(_light.charge, 0.0, "the charge never goes below zero")


func test_it_flickers_when_a_monster_is_within_ten_metres_only() -> void:
	var monster: Node3D = Node3D.new()
	monster.add_to_group(Flashlight.MONSTER_GROUP)
	add_child_autofree(monster)
	_light.set_on(true)
	monster.global_position = _light.global_position + Vector3(0.0, 0.0, 14.0)
	assert_false(_light.is_monster_near())
	monster.global_position = _light.global_position + Vector3(0.0, 0.0, 9.0)
	assert_true(_light.is_monster_near())


func test_a_monster_backstage_or_hidden_does_not_make_the_beam_flicker() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	cow.global_position = _light.global_position + Vector3(0.0, 0.0, 6.0)
	cow.visible = true
	assert_true(_light.is_monster_near(), "a cow on stage 6 m away")
	cow._enter(Zorka.State.BACKSTAGE, 30.0)
	assert_false(_light.is_monster_near(), "backstage state")
	cow._enter(Zorka.State.PATROL, 0.0)
	cow.visible = false
	assert_false(_light.is_monster_near(), "hidden node")


func test_a_teammates_low_battery_flickers_on_my_screen_from_the_synced_level() -> void:
	_light.set_on(true)
	_light._net_charge(0.05)
	var seen: Array[float] = []
	for i: int in 20:
		_light._process(0.07)
		seen.append(_light.light_energy)
	assert_true(seen.min() < Flashlight.LOW_ENERGY * 0.5, "the flicker dips")


func test_a_player_with_the_light_on_is_lit_for_monsters_and_hiding_puts_it_out() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	var offset: Vector3 = Vector3(0.0, 0.0, -15.0)
	assert_false(cow.sees_player(offset, false, false), "15 m in the dark is beyond her 10 m")
	assert_true(cow.sees_player(offset, true, false), "lit, she sees 20 m")
	_light.set_on(true)
	assert_true(_light.is_on)
	_light.locked_off = true
	_light.set_on(true)
	assert_false(_light.is_on, "locked off while hiding: not lit")


func test_a_dead_player_has_no_light() -> void:
	_light.set_on(true)
	_player.set_dead(true)
	assert_false(_light.is_on)
	_light.set_on(true)
	assert_false(_light.is_on)


func test_a_spare_battery_adds_half_and_never_more_than_full() -> void:
	_light.charge = 0.2
	_player.inventory._apply_recharge(Inventory.BATTERY_REFILL)
	assert_almost_eq(_light.charge, 0.7, 0.001)
	_player.inventory._apply_recharge(Inventory.BATTERY_REFILL)
	assert_eq(_light.charge, 1.0)


func test_the_charge_is_part_of_the_inventory_snapshot() -> void:
	_light.charge = 0.37
	var snapshot: Dictionary = _player.inventory.snapshot(self)
	assert_almost_eq(float(snapshot["flashlight"]), 0.37, 0.0001)
	var through_json: Dictionary = JSON.parse_string(JSON.stringify(snapshot)) as Dictionary
	_light.charge = 0.0
	_player.inventory.restore_from(self, through_json)
	assert_almost_eq(_light.charge, 0.37, 0.001, "a reload gives back what the checkpoint had")


func test_a_damaged_save_cannot_break_the_restore() -> void:
	_light.charge = 0.6
	for junk: Variant in ["full", [], null, INF, NAN, -3.0, 7.0]:
		_player.inventory.restore_from(self, {"slots": [], "heavy": "", "flashlight": junk})
	assert_between(_light.charge, 0.0, 1.0)
	_light.charge = 0.6
	_player.inventory.restore_from(self, {"slots": [], "heavy": ""})
	assert_eq(_light.charge, 0.6, "an old save without the key leaves the battery alone")


func test_a_failed_attempt_does_not_burn_the_budget_with_a_real_checkpoint() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	add_child_autofree(Notebook.new())
	var level: Node = add_child_autofree(SANDBOX.instantiate())
	await wait_physics_frames(2)
	_light.charge = 0.8
	var snapshot: Dictionary = service.snapshot(level, "cp1_1", Vector3(0.0, 0.0, 9.0), 0)
	assert_true(SaveData.is_valid(snapshot))
	_light.set_on(true)
	_light._process(Flashlight.BATTERY_SECONDS * 0.5)
	assert_almost_eq(_light.charge, 0.3, 0.001, "half the battery burnt in the failed attempt")
	service.restore(level, JSON.parse_string(JSON.stringify(snapshot)) as Dictionary)
	await wait_physics_frames(2)
	assert_almost_eq(_light.charge, 0.8, 0.001)


func test_the_owner_publishes_the_level_only_when_it_changed_enough() -> void:
	_light._synced_charge = 1.0
	_light._sync_clock = 0.0
	_light.charge = 0.9995
	_light._publish_charge(0.1)
	assert_eq(_light._synced_charge, 1.0, "a tiny change is not sent")
	_light.charge = 0.8
	_light._publish_charge(0.1)
	assert_eq(_light._synced_charge, 0.8)


func test_a_level_from_the_network_is_clamped_and_junk_is_ignored() -> void:
	_light._net_charge(0.42)
	assert_almost_eq(_light.charge, 0.42, 0.0001)
	_light._net_charge(NAN)
	assert_almost_eq(_light.charge, 0.42, 0.0001)
	_light._net_charge(5.0)
	assert_eq(_light.charge, 1.0)


func _torch(charge: float) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.name = "Torch%d" % get_child_count()
	item.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
	item.position = Vector3(0.0, 0.5, -1.0)
	add_child_autofree(item)
	item.charge = charge
	return item


func test_without_a_flashlight_the_key_lights_the_phone() -> void:
	_light.toggle()
	assert_false(_light.is_on)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE)
	assert_true(_player.pocket_light.visible)
	_light.toggle()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)


func test_a_carried_flashlight_shines_with_its_own_charge_and_takes_it_along() -> void:
	var weak: WorldItem = _torch(0.2)
	var good: WorldItem = _torch(0.6)
	_player.inventory.pick_up(weak)
	_player.inventory.pick_up(good)
	assert_eq(_light.item, weak, "the first one found is in the hand")
	assert_true(_light.is_out)
	assert_false(_light.is_on, "and dark")
	_light.stow()
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_light.toggle()
	assert_true(_light.is_on)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE, "one light at a time")
	assert_eq(_light.item, good, "out of the pocket comes the fuller one")
	_light._process(Flashlight.BATTERY_SECONDS * 0.1)
	assert_almost_eq(good.charge, 0.5, 0.001)
	good.release(Vector3(0.0, 0.5, -1.0), Vector3.ZERO)
	assert_false(_light.is_on, "dropped, it no longer lights the way")
	assert_almost_eq(float(good.get_state()["charge"]), 0.5, 0.001, "a save keeps its charge")
	_light.toggle()
	assert_eq(_light.item, weak)


func test_a_dead_flashlight_is_passed_over_and_a_battery_wakes_it() -> void:
	var dead: WorldItem = _torch(0.0)
	_player.inventory.pick_up(dead)
	_light.toggle()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE)
	_player.inventory._apply_recharge(Inventory.BATTERY_REFILL)
	assert_almost_eq(dead.charge, 0.5, 0.001)
	_light.toggle()
	assert_true(_light.is_on)


func test_the_beam_sinks_every_so_often_and_sooner_when_nearly_empty() -> void:
	seed(5)
	var contact: TorchContact = TorchContact.new()
	for _try: int in 50:
		contact.plan(1.0)
		assert_between(contact.until_next, 30.0, 46.0)
		contact.plan(0.0)
		assert_between(contact.until_next, 10.0, 16.0)
	assert_almost_eq(TorchContact.shake_needed(1.0), 1.5, 0.001)
	assert_almost_eq(TorchContact.shake_needed(0.0), 3.4, 0.001)


func test_a_sunk_beam_glimmers_until_it_is_shaken_long_enough() -> void:
	var torch: WorldItem = _torch(1.0)
	_player.inventory.pick_up(torch)
	_light.toggle()
	_light.contact.until_next = 0.0
	_light._process(0.02)
	assert_true(_light.needs_shaking())
	for _step: int in 100:
		_light._process(0.1)
	assert_lt(_light.light_energy, Flashlight.FULL_ENERGY * 0.2, "it stays down by itself")
	for _step: int in 14:
		_light.shake(true, 0.1)
	assert_true(_light.needs_shaking(), "not yet")
	for _step: int in 3:
		_light.shake(true, 0.1)
	_light.shake(false, 0.1)
	assert_false(_light.needs_shaking())
	_light._process(0.6)
	assert_almost_eq(_light.light_energy, Flashlight.FULL_ENERGY, 0.01)
	assert_false(_light.is_shaking)


func test_quite_empty_the_hero_throws_it_away() -> void:
	var torch: WorldItem = _torch(1.0)
	_player.inventory.pick_up(torch)
	_light.toggle()
	_light.charge = 0.00001
	_light._process(0.05)
	assert_false(_light.is_on)
	assert_true(_light.is_in_hand(), "a moment longer in the hand")
	_light._process(Flashlight.THROW_AFTER)
	assert_false(_light.is_in_hand())
	assert_eq(torch.state, WorldItem.State.CONSUMED)
	assert_false(_player.inventory.carries(torch))
	var thrown: Array[Node] = get_children().filter(func(node: Node) -> bool: return node is ThrownAway)
	assert_eq(thrown.size(), 1)
	thrown[0].free()


func test_the_three_makes_shine_each_in_its_way() -> void:
	for id: StringName in ItemCatalog.FLASHLIGHTS:
		assert_eq(ItemCatalog.data(id).tool, ItemData.Tool.TORCH)
		assert_true(ItemCatalog.CARRIED_ON.has(id))
		var torch: WorldItem = _torch(1.0)
		torch.data = ItemCatalog.data(id)
		_player.inventory.pick_up(torch)
		_light.use(torch)
		assert_eq(_light.kind(), id)
		assert_eq(_light.spot_range, float(Flashlight.MAKES[id]["range"]))


func test_pocket_lights_go_out_in_a_hiding_place() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_light.locked_off = true
	_player.pocket_light._process(0.02)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)


func test_spares_come_out_one_by_one_unseen() -> void:
	var places: Array[Vector3] = [Vector3(1.0, 0.5, 0.0), Vector3(30.0, 0.5, 0.0), Vector3(60.0, 0.5, 0.0)]
	var spares: FlashlightSpares = FlashlightSpares.create(self, places)
	autofree(spares)
	await wait_physics_frames(1)
	assert_true(spares.items[0].dormant and spares.items[1].dormant)
	assert_eq(spares.battery_dead(Vector3.ZERO), spares.items[1], "the nearest one nobody stands by")
	assert_false(spares.items[1].dormant)
	assert_eq(spares.battery_dead(Vector3.ZERO), spares.items[1], "one lying near is enough")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(spares.get_state())) as Dictionary
	assert_eq(spares.first(), spares.items[0])
	spares.set_state(saved)
	assert_true(spares.items[0].dormant, "a checkpoint shuts away what came later")
	assert_false(spares.items[1].dormant)
	spares.items[1].take(_player)
	assert_eq(spares.battery_dead(Vector3(30.0, 0.0, 0.0)), spares.items[2], "taken: the next one")


func test_a_snack_makes_faster_and_the_sprint_cheaper_for_its_time() -> void:
	var stamina: Stamina = autofree(Stamina.new())
	stamina.feed(0.15, 40.0, 0.5, 60.0)
	assert_almost_eq(stamina.haste_factor(), 1.15, 0.001)
	stamina.tick(1.0, true)
	assert_almost_eq(stamina.value, Stamina.MAXIMUM - stamina.drain_per_second * 0.5, 0.01)
	stamina.tick(40.0, false)
	assert_eq(stamina.haste_factor(), 1.0)
	assert_almost_eq(stamina.thrift_factor(), 0.5, 0.001)
	stamina.tick(20.0, false)
	assert_eq(stamina.thrift_factor(), 1.0)


func test_nobody_holds_a_light_with_something_heavy_in_both_hands() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE)
	_player.inventory.model.heavy = "Battery"
	_player.pocket_light._process(0.1)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE, "it is put away")
	watch_signals(_player)
	_player.pocket_light.toggle(PocketLight.Kind.PHONE)
	_player.flashlight.toggle()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	assert_false(_player.flashlight.is_on)
	assert_signal_emitted(_player, "message_requested", "and one is told why")
	_player.inventory.model.heavy = ""
	_player.pocket_light.toggle(PocketLight.Kind.PHONE)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE, "the hands are free again")


## The lighter is gone from the story: what an older save, an older key file or an older peer says of it is passed over.
func test_a_lighter_of_older_saves_is_passed_over() -> void:
	assert_null(ItemCatalog.data(&"lighter"))
	assert_null(ShopService.item_of_row([0, "lighter", 0.4]))
	assert_false(ControlBindings.REBINDABLE.has(&"lighter"))
	assert_false(InputMap.has_action(&"lighter"))
	_player.inventory.restore_from(self, {"slots": [], "heavy": "", "lighter": 0.4})
	assert_eq("".join(_player.inventory.model.slots), "", "nothing in the pockets")
	assert_false(_player.inventory.snapshot(self).has("lighter"))
	_player.pocket_light._apply_kind(1, false, true)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
