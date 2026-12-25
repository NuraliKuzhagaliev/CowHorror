extends GutTest
## The silver lighter (PocketLighter): it burns 150 seconds in all, the flame goes down with the gas, a full one catches at
## once, an empty one is thrown away for good, others can use a bit of it, and a checkpoint knows how much was left.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _lighter: PocketLighter


func before_each() -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_lighter = _player.lighter
	await wait_physics_frames(2)


## Draws it and strikes until it burns.
func _light_it() -> void:
	if _player.pocket_light.kind != PocketLight.Kind.LIGHTER:
		_lighter.press()
	for _try: int in 60:
		_lighter._try_to_light(PocketLighter.STRIKE_EVERY)
		if _lighter.is_burning:
			return


func test_everybody_has_a_full_one_from_the_start() -> void:
	assert_true(_lighter.has_gas())
	assert_eq(_lighter.gas, 1.0)
	assert_true(ItemCatalog.has(_player, ItemCatalog.LIGHTER))
	assert_eq(PocketLighter.who_has_gas([_player] as Array[Player]), [_player] as Array[Player])


func test_the_key_draws_it_and_it_shines_only_when_it_has_caught() -> void:
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.LIGHTER)
	assert_false(_player.pocket_light.is_shining(), "the lid is only opening")
	_light_it()
	assert_true(_lighter.is_burning)
	_lighter._show(0.2, true)
	assert_true(_player.pocket_light.is_shining())
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	assert_false(_lighter.is_burning)


func test_one_light_at_a_time() -> void:
	_light_it()
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_false(_lighter.is_burning, "the phone puts it away")
	assert_true(_player.pocket_light.is_shining())
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.LIGHTER)


func test_it_burns_a_hundred_and_fifty_seconds_and_only_while_lit() -> void:
	_lighter._process(20.0)
	assert_eq(_lighter.gas, 1.0, "in the pocket nothing is used")
	_light_it()
	_lighter._burn(75.0)
	assert_almost_eq(_lighter.gas, 0.5, 0.001)
	assert_eq(PocketLighter.BURN_SECONDS, 150.0)


func test_the_flame_and_the_chance_to_catch_go_down_with_the_gas_and_the_wind() -> void:
	assert_eq(PocketLighter.flame_size(1.0, 0.0, 0.0), 1.0)
	assert_lt(PocketLighter.flame_size(0.1, 0.0, 0.0), 0.6)
	assert_gt(PocketLighter.flame_size(0.0, 0.0, 0.0), 0.3)
	assert_lt(PocketLighter.flame_size(1.0, 1.0, 0.35), 0.5, "running in the wind")
	assert_eq(PocketLighter.catch_chance(1.0, 0.35), 1.0, "a full one catches at once")
	assert_lt(PocketLighter.catch_chance(0.05, 0.35), 0.35)
	assert_almost_eq(PocketLighter.catch_chance(0.0, 1.0), 0.2, 0.001, "never hopeless")


func test_empty_it_is_thrown_away_for_good() -> void:
	watch_signals(_player)
	_light_it()
	_lighter._burn(PocketLighter.BURN_SECONDS)
	assert_false(_lighter.has_gas())
	assert_false(ItemCatalog.has(_player, ItemCatalog.LIGHTER))
	assert_signal_emitted_with_parameters(_player, "message_requested", [PocketLighter.MSG_EMPTY])
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.LIGHTER, "still in the hand for two dry strikes")
	_lighter._die(PocketLighter.THROW_AFTER)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	var thrown: Array[Node] = _player.get_parent().get_children().filter(func(node: Node) -> bool: return node is ThrownAway)
	assert_eq(thrown.size(), 1)
	thrown[0].free()
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	assert_signal_emitted_with_parameters(_player, "message_requested", [PocketLighter.MSG_NONE])


func test_a_repair_uses_a_bit_of_it_without_taking_it_out() -> void:
	for _tick: int in 60:
		_lighter.spend(0.1)
	assert_almost_eq(_lighter.gas, 1.0 - 6.0 / PocketLighter.BURN_SECONDS, 0.004)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	_lighter.spend(NAN)
	_lighter.spend(-50.0)
	assert_almost_eq(_lighter.gas, 1.0 - 6.0 / PocketLighter.BURN_SECONDS, 0.004, "nonsense changes nothing")


func test_a_checkpoint_gives_back_the_gas_and_even_a_thrown_away_one() -> void:
	_lighter.gas = 0.4
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_player.inventory.snapshot(self))) as Dictionary
	_lighter._burn(PocketLighter.BURN_SECONDS)
	_lighter._dying = -1.0
	assert_true(_lighter.is_gone)
	_player.inventory.restore_from(self, saved)
	assert_true(_lighter.has_gas())
	assert_almost_eq(_lighter.gas, 0.4, 0.001)
	for junk: Variant in ["full", [], null, NAN, INF]:
		_player.inventory.restore_from(self, {"slots": [], "heavy": "", "lighter": junk})
	assert_almost_eq(_lighter.gas, 0.4, 0.001)


func test_hiding_and_death_put_it_out() -> void:
	_light_it()
	_player.set_dead(true)
	_player.pocket_light._process(0.1)
	assert_false(_lighter.is_burning)
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)


func test_the_model_has_what_the_flame_needs() -> void:
	var model: Node3D = add_child_autofree(ItemCatalog.data(ItemCatalog.LIGHTER).model.instantiate()) as Node3D
	var look: LighterLook = LighterLook.dress(model, 1)
	assert_not_null(look)
	look.strike()
	look.show_flame(1.0, 0.0, true, 1.0)
	assert_almost_eq((model.find_child("item_lighter_lid", true, false) as Node3D).rotation.z, LighterLook.LID_OPEN, 0.001)


func test_the_next_level_keeps_the_gas() -> void:
	_lighter.gas = 0.25
	var rows: Array = ShopService.pockets_of([_player] as Array[Player])
	assert_true(rows.has([_player.character, "lighter", 0.25]))


func test_nobody_holds_a_light_with_something_heavy_in_both_hands() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE)
	_player.inventory.model.heavy = "Battery"
	_player.pocket_light._process(0.1)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE, "it is put away")
	watch_signals(_player)
	_player.pocket_light.toggle(PocketLight.Kind.PHONE)
	_player.flashlight.toggle()
	_lighter.press()
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	assert_false(_player.flashlight.is_on)
	assert_signal_emitted(_player, "message_requested", "and one is told why")
	_player.inventory.model.heavy = ""
	_player.pocket_light.toggle(PocketLight.Kind.PHONE)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE, "the hands are free again")


func test_the_beam_goes_out_when_something_heavy_is_taken() -> void:
	_player.flashlight.set_on(true)
	assert_true(_player.flashlight.is_on)
	_player.inventory.model.heavy = "Battery"
	_player.inventory.changed.emit()
	assert_false(_player.flashlight.is_on)
	_player.inventory.model.heavy = ""
