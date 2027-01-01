extends GutTest
## What the truck needs and a player has lost (`LostThings`): the notebook tells where it lies, the late hint too, a torch
## makes it glint, and when nobody finds it the farmer hangs it on the nail of whoever lost it.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
const DANIL: int = 2
const YARD: Vector3 = Vector3(60.0, 0.1, -20.0)
const FAR_OFF: Vector3 = Vector3(120.0, 0.1, -60.0)

var _level: Node3D
var _player: Player
var _friend: Player
var _lost: LostThings
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_lost = _level.lost
	_player = add_child_autofree(PLAYER.instantiate())
	_player.character = 1
	_player.global_position = YARD
	_friend = PLAYER.instantiate()
	_friend.name = str(FRIEND)
	_friend.character = DANIL
	_friend.set_multiplayer_authority(FRIEND)
	add_child_autofree(_friend)
	_friend.global_position = YARD + Vector3(3.0, 0.0, 0.0)
	await wait_physics_frames(4)
	_story().set_physics_process(false)
	_level.pickup._apply_uncovered()
	_story()._write_checklist()
	_story()._begin_search(FarmHunters.REST_AT)
	# He is awake and minds his own business, a long way from everybody.
	_farmer().set_physics_process(false)
	# Its clock is the test's.
	_lost.set_physics_process(false)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _story() -> FarmsteadStory:
	return _level.story as FarmsteadStory


func _farmer() -> FarmsteadFarmer:
	return _level.hunters.farmer as FarmsteadFarmer


func _item(called: String) -> WorldItem:
	return _level.parts[called] as WorldItem


## This player loses it here, as somebody who is caught does.
func _lose(called: String, player: Player, at: Vector3 = YARD) -> void:
	_item(called).take(player)
	_lost.tick(0.0)
	player.global_position = at
	await wait_physics_frames(2)
	player.inventory.drop_all()
	await wait_seconds(0.7)
	_lost.tick(0.0)


func _leave() -> void:
	_player.global_position = FAR_OFF
	_friend.global_position = FAR_OFF + Vector3(2.0, 0.0, 0.0)
	_player.rotation.y = -PI / 2.0
	_friend.rotation.y = -PI / 2.0
	await wait_physics_frames(2)


func _told() -> Array:
	return Notebook.current.page(FarmsteadStory.TRUCK_PAGE).get("lines", []) as Array


func _place_of(called: String) -> String:
	for line: Dictionary in _told():
		if line["codes"]["thing"] == _item(called).data.name_key:
			return line["codes"]["place"]
	return ""


# ---- at once ---------------------------------------------------------------------------------------------------------

func test_the_notebook_says_where_the_keys_of_the_caught_one_lie() -> void:
	_lost.tick(0.0)
	assert_eq(_told(), [], "nothing is astray yet")
	watch_signals(_item("pickup_keys"))
	await _lose("pickup_keys", _player, Vector3(46.0, 0.1, -20.0))
	assert_signal_emitted(_item("pickup_keys"), "made_noise", "a friend near hears it fall")
	assert_eq(_place_of("pickup_keys"), "FST_BY_COWSHED")
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		var words: String = Notebook.render(Notebook.current.page(FarmsteadStory.TRUCK_PAGE))
		assert_string_contains(words, tr("ITEM_CAR_KEYS") + ": " + tr("FST_BY_COWSHED"))
		assert_false(words.contains("FST_") or words.contains("{"), words)
	TranslationServer.set_locale(before)
	_item("pickup_keys").take(_friend)
	_lost.tick(0.0)
	assert_eq(_told(), [], "somebody has them")


func test_a_part_put_down_by_choice_is_told_of_too_and_a_bottle_is_not() -> void:
	var bottle: WorldItem = (_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["BottleWoodpile"]
	bottle.take(_player)
	await _lose("pickup_jack", _player, Vector3(94.4, 0.1, -71.8))
	assert_eq(_place_of("pickup_jack"), "FST_AT_GARAGE")
	assert_eq(_told().size(), 1)


func test_what_is_on_the_truck_is_not_missed() -> void:
	await _lose("wrench", _player)
	assert_eq(_place_of("wrench"), "FST_BY_COWSHED" if FarmPlaces.name_at(_item("wrench").global_position) == "FST_BY_COWSHED" else FarmPlaces.name_at(_item("wrench").global_position))
	assert_ne(_place_of("wrench"), "")
	_level.pickup.done[int(FarmsteadRules.Step.NUTS)] = true
	_lost.tick(0.0)
	assert_eq(_told(), [], "the nuts are off: nobody needs the spanner")


func test_every_place_has_a_name_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in FarmPlaces.names() + [LostThings.LINE, LostThings.TIDIED]:
			assert_ne(tr(key), key, "%s %s" % [locale, key])
	TranslationServer.set_locale(before)
	assert_eq(FarmPlaces.name_at(Vector3(64.8, 3.7, -40.6)), "FST_AT_UPSTAIRS")
	assert_eq(FarmPlaces.name_at(Vector3(64.8, -1.7, -41.2)), "FST_AT_CELLAR")
	assert_eq(FarmPlaces.name_at(Vector3(83.0, -2.8, -92.0)), "FST_AT_BASEMENT")
	assert_eq(FarmPlaces.name_at(Vector3(30.3, -3.0, -57.0)), "FST_AT_TUNNELS")
	assert_eq(FarmPlaces.name_at(Vector3(76.0, 0.0, 2.0)), "FST_BY_FENCE_HOLE")


# ---- the late hint -------------------------------------------------------------------------------------------------------

func _hint() -> void:
	_story().hints.reset()
	_story()._hint_if_stuck(1.0)
	_story()._hint_if_stuck(StepHints.WAIT)


func test_the_late_hint_never_sends_them_where_the_thing_is_not_any_more() -> void:
	for step: FarmsteadRules.Step in [FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BATTERY, FarmsteadRules.Step.JACK_UP,
			FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON, FarmsteadRules.Step.JACK_DOWN, FarmsteadRules.Step.BELT]:
		_level.pickup.done[int(step)] = true
	watch_signals(Notebook.current)
	_hint()
	assert_signal_emitted_with_parameters(Notebook.current, "hint_given", ["F2_HINT_FIND_KEYS", {}])
	_item("pickup_keys").take(_player)
	await wait_physics_frames(1)
	assert_eq(_story().stuck_hint(), "", "somebody has them: nobody is sent upstairs")
	await _lose("pickup_keys", _player, Vector3(46.0, 0.1, -20.0))
	_hint()
	assert_signal_emitted_with_parameters(Notebook.current, "hint_given", [LostThings.LINE, {"thing": "ITEM_CAR_KEYS", "place": "FST_BY_COWSHED"}])
	assert_signal_emit_count(Notebook.current, "hint_given", 2)


func test_a_carried_part_is_passed_over_for_the_next_one() -> void:
	var step: Dictionary = FarmsteadRules.Step
	assert_eq(FarmsteadRules.stuck_hint({}, false, [&"fuel"] as Array[StringName]), "F2_HINT_FIND_BATTERY")
	assert_eq(FarmsteadRules.stuck_hint({step.JACK_UP: true}, false, [&"spanner"] as Array[StringName]), "")
	_item("pickup_jack").take(_player)
	assert_false(_lost.carried_parts().has(&"wheel"), "the wheel itself is still to be found")
	_item("pickup_wheel").take(_friend)
	assert_true(_lost.carried_parts().has(&"wheel"))


# ---- in the light ----------------------------------------------------------------------------------------------------------

func test_it_glints_in_the_beam_of_a_torch_and_only_there() -> void:
	await _lose("pickup_keys", _player)
	var at: Vector3 = ItemGlint.top_of(_item("pickup_keys"))
	assert_eq(ItemGlint.light_on(get_tree(), at), 0.0, "in the dark there is nothing")
	var torch: Flashlight = _player.flashlight
	torch.set_process(false)
	torch.set_physics_process(false)
	torch.top_level = true
	torch.visible = true
	torch.look_at_from_position(at + Vector3(0.0, 1.5, 8.5), at)
	assert_between(ItemGlint.light_on(get_tree(), at), 0.4, 0.9, "from nearly nine metres")
	torch.look_at_from_position(at + Vector3(0.0, 1.5, 3.0), at)
	assert_almost_eq(ItemGlint.light_on(get_tree(), at), 1.0, 0.01)
	torch.look_at_from_position(at + Vector3(0.0, 1.5, 3.0), at + Vector3(4.0, 0.0, 0.0))
	assert_eq(ItemGlint.light_on(get_tree(), at), 0.0, "beside the beam")
	torch.look_at_from_position(at + Vector3(0.0, 1.5, 12.0), at)
	assert_eq(ItemGlint.light_on(get_tree(), at), 0.0, "too far off")


func test_only_what_is_astray_may_glint() -> void:
	var glint: ItemGlint = _item("pickup_keys").get_node(^"Glint") as ItemGlint
	_lost.set_physics_process(true)
	await wait_seconds(0.7)
	assert_false(glint.is_wanted, "on its nail in the house it does not")
	await _lose("pickup_keys", _player)
	await wait_seconds(0.7)
	assert_true(glint.is_wanted)
	_item("pickup_keys").take(_friend)
	await wait_seconds(0.7)
	assert_false(glint.is_wanted)


## From the first cage: through its bars in the beam of a torch, and faintly in the light of the bulb without one.
func test_on_the_board_it_glints_through_the_bars_and_in_the_light_of_the_bulb() -> void:
	_lost.set_physics_process(true)
	_lost.lost_by["pickup_keys"] = _player.character
	_lost._tidy("pickup_keys")
	await wait_seconds(0.7)
	var glint: ItemGlint = _item("pickup_keys").get_node(^"Glint") as ItemGlint
	var at: Vector3 = ItemGlint.top_of(_item("pickup_keys"))
	assert_true(glint.is_wanted)
	var bulb: LampFlicker = _level.farm.find_child(HerdBoard.LAMP, true, false).get_node(^"Light") as LampFlicker
	bulb.set_process(false)
	bulb.show_lit(false)
	assert_eq(_level.board.lamplight_on(at), 0.0, "the bulb is dark just now")
	bulb.show_lit(true)
	assert_eq(_level.board.lamplight_on(at), HerdBoard.LAMPLIGHT)
	await wait_seconds(0.3)
	assert_almost_eq(glint._lit, HerdBoard.LAMPLIGHT, 0.01, "without any torch")
	bulb.show_lit(false)
	var torch: Flashlight = _player.flashlight
	torch.set_process(false)
	torch.set_physics_process(false)
	torch.top_level = true
	torch.visible = true
	torch.look_at_from_position(_level.cages.bed(0) + Vector3.UP * 1.5, at)
	assert_gt(ItemGlint.light_on(get_tree(), at), 0.9, "a torch in the first cage")
	torch.look_at_from_position(at + Vector3(0.0, 0.0, 6.0), at)
	assert_eq(ItemGlint.light_on(get_tree(), at), 0.0, "not through the wall")
	_item("pickup_keys").take(_friend)
	await wait_seconds(0.7)
	assert_false(glint.lamplight.is_valid(), "in a hand it hangs no more")


# ---- after a while ------------------------------------------------------------------------------------------------------------

func test_after_three_minutes_alone_it_hangs_under_the_number_of_whoever_lost_it() -> void:
	await _lose("pickup_keys", _friend)
	_lost.tick(LostThings.TIDIES_AFTER * 2.0)
	assert_false(_item("pickup_keys").is_hung, "they stand beside it")
	await _leave()
	_lost.tick(LostThings.TIDIES_AFTER - 1.0)
	assert_false(_item("pickup_keys").is_hung)
	watch_signals(Notebook.current)
	_lost.tick(1.5)
	assert_true(_item("pickup_keys").is_hung)
	assert_signal_emitted_with_parameters(Notebook.current, "hint_given", [LostThings.TIDIED, {}])
	assert_eq(_place_of("pickup_keys"), FarmPlaces.BY_THE_BOARD)
	var board: HerdBoard = _level.board
	var nail: Vector3 = board.global_transform * HerdBoard._nail_of(EarTag.number_of(DANIL).to_int())
	assert_lt(_item("pickup_keys").global_position.distance_to(nail), 0.12)
	var hangs: Vector3 = _item("pickup_keys").global_position
	await wait_seconds(0.4)
	assert_eq(_item("pickup_keys").global_position, hangs, "it does not fall")
	_item("pickup_keys")._on_interacted(_player)
	assert_eq(_item("pickup_keys").state, WorldItem.State.HELD, "and is taken like any thing")
	assert_false(_item("pickup_keys").is_hung)


func test_the_heavy_ones_stand_under_the_board_side_by_side() -> void:
	for called: String in ["pickup_battery", "pickup_wheel", "pickup_jack", "pickup_fuel"]:
		_lost.lost_by[called] = DANIL
		_lost._tidy(called)
	for called: String in ["pickup_belt", "wrench", "pickup_keys"]:
		_lost.lost_by[called] = DANIL
		_lost._tidy(called)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var bounds: Array[AABB] = []
	for called: String in ["pickup_battery", "pickup_wheel", "pickup_jack", "pickup_fuel"]:
		var item: WorldItem = _item(called)
		var box: AABB = item.global_transform * AABB(-item.data.size / 2.0, item.data.size)
		assert_between(box.position.y, -0.12, 0.12, "%s stands on the floor" % called)
		for other: AABB in bounds:
			assert_false(box.grow(-0.02).intersects(other), "%s is clear of the others" % called)
		bounds.append(box)
	for called: String in LostThings.NEEDED_FOR:
		var item: WorldItem = _item(called)
		var eyes: Vector3 = _level.board.global_transform * Vector3(0.0, -0.1, 1.6)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, item.global_position, 5))
		assert_eq(hit.get("collider"), item, "%s is taken from before the board" % called)
		assert_eq(_place_of(called), FarmPlaces.BY_THE_BOARD)


func test_beside_the_truck_and_in_somebodys_sight_he_leaves_it() -> void:
	await _lose("pickup_jack", _player, Vector3(94.4, 0.1, -71.8))
	await _leave()
	_player.global_position = Vector3(20.0, 0.1, -20.0)
	_friend.global_position = Vector3(20.0, 0.1, -22.0)
	_lost.tick(1000.0)
	assert_false(_item("pickup_jack").is_hung, "the team keeps its things by the truck")
	await _lose("pickup_keys", _player, Vector3(60.0, 0.1, -20.0))
	_player.global_position = Vector3(60.0, 0.1, 40.0) * Vector3(1.0, 1.0, -1.0) + Vector3(0.0, 0.0, 38.0)
	_friend.global_position = _player.global_position + Vector3(1.0, 0.0, 0.0)
	_player.rotation.y = 0.0
	await wait_physics_frames(2)
	assert_gt(_player.global_position.distance_to(_item("pickup_keys").global_position), LostThings.NOBODY_WITHIN)
	assert_true(_lost._is_watched(_item("pickup_keys").global_position))
	_lost.tick(1000.0)
	assert_false(_item("pickup_keys").is_hung, "somebody has it before their eyes")
	_player.rotation.y = PI
	_friend.rotation.y = PI
	await wait_physics_frames(2)
	_lost.tick(0.5)
	assert_true(_item("pickup_keys").is_hung, "they have turned round")


func test_not_while_somebody_awake_has_the_board_before_their_eyes_but_past_a_sleeper() -> void:
	await _lose("pickup_keys", _friend)
	await _leave()
	_player.global_position = _level.cages.bed(0)
	_player.rotation.y = PI
	_level.cages.inside[1] = 0
	await wait_physics_frames(2)
	assert_true(_lost._is_board_watched(), "a prisoner opposite")
	_lost.tick(1000.0)
	assert_false(_item("pickup_keys").is_hung)
	_player.is_asleep = true
	_lost.tick(0.5)
	assert_true(_item("pickup_keys").is_hung, "asleep they see nothing, and wake to it")
	_player.is_asleep = false


func test_whoever_has_left_the_game_is_still_known_by_their_number() -> void:
	await _lose("pickup_belt", _friend)
	await _leave()
	remove_child(_friend)
	_lost.tick(LostThings.TIDIES_AFTER)
	assert_true(_item("pickup_belt").is_hung)
	var nail: Vector3 = _level.board.global_transform * HerdBoard._nail_of(EarTag.number_of(DANIL).to_int())
	assert_lt(absf(_item("pickup_belt").global_position.x - nail.x), 0.1)
	add_child(_friend)


func test_two_caught_together_each_find_their_own_nail() -> void:
	_item("pickup_keys").take(_player)
	_item("pickup_belt").take(_friend)
	_lost.tick(0.0)
	_player.inventory.drop_all()
	_friend.inventory.drop_all(true)
	await wait_seconds(0.7)
	await _leave()
	_lost.tick(LostThings.TIDIES_AFTER)
	assert_true(_item("pickup_keys").is_hung and _item("pickup_belt").is_hung)
	assert_gt(absf(_item("pickup_keys").global_position.x - _item("pickup_belt").global_position.x), 0.25)


func test_a_real_catch_out_of_a_hiding_place_leaves_the_keys_on_the_open_floor() -> void:
	var spot: HideSpot = _level.get_node(^"HideBedroomWardrobe") as HideSpot
	await wait_until(func() -> bool: return NavigationServer3D.map_get_iteration_id(_level.hunters.farmer_map) > 1, 6.0)
	_item("pickup_keys").take(_player)
	spot._apply_enter(1)
	await wait_physics_frames(3)
	_farmer().global_position = spot.exit_position()
	_farmer()._catch(_player)
	assert_eq(_item("pickup_keys").state, WorldItem.State.IN_WORLD)
	await wait_seconds(0.7)
	_level.carry.drop()
	var fall: SoftFall = SoftFall.new(_level.get_world_3d(), get_tree(), _level.hunters.farmer_map)
	assert_false(fall.is_in_a_hide(_item("pickup_keys").global_position))
	assert_true(fall.is_good(_item("pickup_keys").global_position - Vector3.UP * 0.02))
	assert_eq(FarmPlaces.name_at(_item("pickup_keys").global_position), "FST_AT_UPSTAIRS")


func test_the_keys_he_left_in_his_den_are_his_own_affair() -> void:
	_level.under.belt._apply_at(UndergroundRules.KeyAt.DEN)
	_item("pickup_keys").release(SteppeKit.marker(_level.farm, BeltKey.DEN_MARK) + Vector3.UP * 0.1, Vector3.ZERO)
	await wait_seconds(0.5)
	await _leave()
	_lost.tick(1000.0)
	assert_eq(_told(), [])
	assert_false(_item("pickup_keys").is_hung)


# ---- a checkpoint -----------------------------------------------------------------------------------------------------------------

func test_a_checkpoint_keeps_what_hangs_on_the_board_and_who_lost_what() -> void:
	await _lose("pickup_keys", _friend)
	await _lose("pickup_jack", _player)
	await _leave()
	_lost.tick(100.0)
	_lost._tidy("pickup_keys")
	var hangs: Transform3D = _item("pickup_keys").global_transform
	# Through the text of a save file, as in the game.
	var saved: Dictionary = JSON.parse_string(JSON.stringify({
		"keys": _item("pickup_keys").get_state(), "jack": _item("pickup_jack").get_state(), "lost": _lost.get_state(), "book": Notebook.current.snapshot(),
	}))
	_item("pickup_keys").take(_player)
	_item("pickup_jack").take(_player)
	_lost.tick(0.0)
	_item("pickup_keys").set_state(saved["keys"])
	_item("pickup_jack").set_state(saved["jack"])
	_lost.set_state(saved["lost"])
	Notebook.current.restore(saved["book"])
	assert_true(_item("pickup_keys").is_hung)
	assert_almost_eq(_item("pickup_keys").global_position, hangs.origin, Vector3.ONE * 0.001)
	assert_almost_eq(_item("pickup_keys").global_basis.z, hangs.basis.z, Vector3.ONE * 0.001)
	assert_eq(_place_of("pickup_keys"), FarmPlaces.BY_THE_BOARD)
	assert_eq(int(_lost.lost_by["pickup_keys"]), DANIL)
	assert_almost_eq(_lost.alone_for["pickup_jack"], 100.0, 0.01)
	await _leave()
	await wait_seconds(0.5)
	_lost.tick(LostThings.TIDIES_AFTER - 99.0)
	assert_true(_item("pickup_jack").is_hung, "its clock went on")


func test_a_damaged_save_harms_nothing() -> void:
	_lost.set_state({"alone_for": [], "lost_by": {"pickup_keys": "x", "wrench": 99.0}})
	assert_eq(_lost.lost_by, {"wrench": 3})
	_item("pickup_belt").set_state({"state": 0, "pos": [60.0, 0.5, -20.0], "hung": [NAN, 0.0, 0.0, 1.0]})
	assert_false(_item("pickup_belt").is_hung)
	Notebook.current.restore({"entries": [{"title": "F2_NOTE_TITLE", "text": "F2_NOTE_TEXT", "codes": {}, "lines": [3, {"text": 4}, "x"]}]})
	assert_string_contains(Notebook.render(Notebook.current.entries[0]), tr("F2_NOTE_TEXT").get_slice("\n", 1).right(4))


## Ten minutes without the key: on 2 January 2027 the game of four friends closed itself at this very second.
func test_the_hint_about_the_key_comes_and_nothing_breaks() -> void:
	_story().phase = FarmsteadStory.Phase.KEY
	assert_eq(_story().stuck_hint(), "F2_HINT_KEY_BACK")
	assert_eq(typeof(_story().call(&"_astray_for_the_hint")), TYPE_DICTIONARY)
	watch_signals(Notebook.current)
	_story()._hint_if_stuck(1.0)
	_story()._hint_if_stuck(StepHints.WAIT)
	assert_signal_emitted_with_parameters(Notebook.current, "hint_given", ["F2_HINT_KEY_BACK", {}])
