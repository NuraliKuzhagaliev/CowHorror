extends GutTest
## Chapter 2 on the artist's farm with one player: the meeting, the repair, the cages, the corn, the gate and the end.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = _level.spawn_point
	await wait_physics_frames(4)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _story() -> FarmsteadStory:
	return _level.story as FarmsteadStory


## Takes the part and does its step, as a hold that ran out.
func _install(step: FarmsteadRules.Step) -> void:
	var needed: ItemData = FarmPickup.item_for(step)
	if needed != null and _player.inventory.find_item(needed) == null:
		for item: WorldItem in _level.parts.values():
			if item.data == needed:
				item._on_interacted(_player)
	await wait_physics_frames(2)
	_level.pickup.complete_step(_player, step)
	await wait_physics_frames(2)


func test_the_rules_of_the_repair() -> void:
	var step: Dictionary = FarmsteadRules.Step
	assert_eq(FarmsteadRules.refusal(step.WHEEL_ON, {}), "F2_MSG_JACK_FIRST")
	assert_eq(FarmsteadRules.refusal(step.WHEEL_ON, {step.JACK_UP: true}), "FEEL_MSG_NUTS_FIRST")
	assert_eq(FarmsteadRules.refusal(step.JACK_DOWN, {step.JACK_UP: true}), "FEEL_MSG_NUTS_FIRST", "the first thing that is not done")
	assert_eq(FarmsteadRules.refusal(step.JACK_DOWN, {step.JACK_UP: true, step.NUTS: true}), "F2_MSG_ON_FIRST")
	assert_eq(FarmsteadRules.refusal(step.BELT, {}), "", "the parts go in in any order")
	assert_eq(FarmsteadRules.parts_in({step.WHEEL_ON: true}).size(), 0, "a wheel on the jack is not in yet")
	assert_eq(FarmsteadRules.corn_at(_level.gap_point), FarmsteadRules.Corn.SAFE)
	assert_eq(_level.hunters.corn_for(_player), FarmsteadRules.Corn.SAFE, "on the way in the field is not hers")
	assert_eq(FarmsteadRules.corn_at(Vector3(76.0, 0.0, 20.0)), FarmsteadRules.Corn.WARNING)
	assert_eq(FarmsteadRules.corn_at(Vector3(76.0, 0.0, 30.0)), FarmsteadRules.Corn.DEADLY)
	assert_gt(FarmsteadRules.by_parts(FarmsteadRules.LOOK_EVERY, 0), FarmsteadRules.by_parts(FarmsteadRules.LOOK_EVERY, 4))


func test_every_text_of_the_chapter_is_translated() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in ["F2_GRP_IN_BATTERY", "F2_GRP_IN_WHEEL", "F2_GRP_IN_BELT", "F2_GRP_IN_KEYS", "F2_GRP_IN_FUEL", "F2_OBJ_IN", "F2_OBJ_LOOK", "F2_OBJ_OUT", "F2_OBJ_KEY", "F2_PROMPT_FUEL", "F2_HINT_FIND_FUEL", "F2_NOTE_TEXT", "F2_MSG_CAGE", "F2_MSG_CAGE_WAIT", "F2_MSG_FRIEND_CAGED", "F2_FARMER", "F2_IT_NO_MORE", "F2_MSG_CORN"]:
			assert_ne(tr(key), key, "%s %s" % [locale, key])
	TranslationServer.set_locale(before)


func test_the_man_with_the_sack_crosses_the_yard_and_then_the_farmer_walks() -> void:
	assert_false(_level.hunters.farmer.is_active, "nobody hunts before the meeting")
	_player.global_position = Vector3(76.0, 0.3, -3.0)
	await wait_physics_frames(4)
	assert_eq(_story().phase, FarmsteadStory.Phase.LOOK, "nobody is at home")
	assert_false(_level.walk.visible or _level.hunters.farmer.is_active)
	_player.global_position = FarmPickup.AT + Vector3(-3.0, 0.3, 0.5)
	_level.pickup._apply_uncovered()
	await wait_physics_frames(4)
	assert_eq(_story().phase, FarmsteadStory.Phase.LOOK, "the tarp alone does not call him")
	_level.pickup.vehicle.occupants[0] = 1
	await wait_physics_frames(4)
	_level.pickup.vehicle.occupants[0] = 0
	assert_eq(_story().phase, FarmsteadStory.Phase.MEETING)
	assert_true(_level.walk.visible)
	_level.walk._walked = SackWalk.length()
	await wait_physics_frames(4)
	assert_eq(_story().phase, FarmsteadStory.Phase.MEETING, "he lays it down first (test_farm_sack.gd)")
	await wait_seconds(SackWalk.LAY_SECONDS + SackWalk.RISE_SECONDS)
	assert_eq(_story().phase, FarmsteadStory.Phase.SEARCH)
	assert_true(_level.hunters.farmer.is_active)
	assert_false(_level.walk.visible)


## With a node for the part under the ground the last part calls for it, and the key put back opens the drive out.
func test_the_part_under_the_ground_lies_between_the_last_part_and_the_start() -> void:
	_story().has_underground = true
	watch_signals(_story())
	_story()._begin_search(FarmHunters.REST_AT)
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.Step.values():
		_level.pickup._apply_step(step)
	assert_eq(_story().phase, FarmsteadStory.Phase.CAPTURE)
	assert_signal_emitted(_story(), "all_parts_in")
	_story().captured_all()
	assert_eq(_story().phase, FarmsteadStory.Phase.BASEMENT)
	assert_false(_level.pickup.done.has(FarmsteadRules.Step.KEYS), "he has taken the key")
	_story().out_of_basement()
	assert_eq(_story().phase, FarmsteadStory.Phase.KEY)
	_level.pickup._apply_step(FarmsteadRules.Step.KEYS)
	assert_eq(_story().phase, FarmsteadStory.Phase.START)


func test_the_way_of_the_sack_is_clear_of_walls() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for index: int in SackWalk.WAY.size() - 1:
		for height: float in [0.6, 1.6]:
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				SackWalk.WAY[index] + Vector3.UP * height, SackWalk.WAY[index + 1] + Vector3.UP * height, 1)
			var hit: Dictionary = space.intersect_ray(ray)
			assert_true(hit.is_empty(), "leg %d at %.1f m: %s" % [index, height, hit.get("position", "")])


func test_the_farmer_finds_a_way_to_every_place() -> void:
	await wait_physics_frames(10)
	var map: RID = _level.hunters.farmer_map
	# A wall may stand between the end of the way and the place: what counts is how far it ends from where one stands there.
	for spot: Vector3 in [Vector3(42.2, 0.1, -5.6), Vector3(42.0, 0.1, -19.6), Vector3(33.0, 0.1, -26.0)]:
		var into: PackedVector3Array = NavigationServer3D.map_get_path(map, FarmHunters.REST_AT, spot, true)
		assert_gt(into.size(), 1, "cowshed %s" % spot)
		if into.size() > 1:
			assert_lt(into[into.size() - 1].distance_to(spot), 0.5, "cowshed %s" % spot)
	for mark: String in ["farmer_patrol_01", "farmer_patrol_05", "farmer_patrol_07", "farmer_patrol_11", "farmer_patrol_13", "marker_bedroom_door",
			"marker_cellar_hatch", "marker_friend_body", "part_spawn_fanbelt_01", "part_spawn_jack_01", "part_spawn_wheel_01"]:
		var to: Vector3 = SteppeKit.marker(_level.farm, mark)
		var way: PackedVector3Array = NavigationServer3D.map_get_path(map, FarmHunters.REST_AT, to, true)
		assert_gt(way.size(), 1, mark)
		if way.size() > 1:
			assert_lt(way[way.size() - 1].distance_to(to), 2.5, mark)


func test_the_farmer_gets_over_the_threshold_into_the_house() -> void:
	# The navigation server builds the map on a thread of its own: on a busy machine it takes more than a few ticks.
	var map: RID = _level.hunters.farmer_map
	await wait_until(func() -> bool: return NavigationServer3D.map_get_path(map, Vector3(75.2, 0.1, -39.6), Vector3(69.0, 0.6, -39.7), true).size() > 2, 5.0)
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	_story().set_physics_process(false)
	_level.hunters.wake_farmer(Vector3(75.2, 0.3, -39.6))
	farmer._goal = Vector3(69.0, 0.6, -39.7)
	farmer._enter(Zorka.State.INVESTIGATE, 20.0)
	await wait_until(func() -> bool: return farmer.global_position.x < 71.5, 12.0)
	assert_lt(farmer.global_position.x, 71.5, "through the door")
	assert_almost_eq(farmer.global_position.y, 0.6, 0.1, "on the floor of the house")


func test_the_whole_repair_the_third_crank_and_the_gate_end_the_chapter() -> void:
	# Without the part under the ground (test_farm_under.gd): from the last part straight to the start.
	_story().has_underground = false
	_story()._begin_search(FarmHunters.REST_AT)
	_level.hunters.farmer.is_out_of_play = func(_who: int) -> bool: return true
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 3.0)
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in [FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BELT, FarmsteadRules.Step.KEYS, FarmsteadRules.Step.BATTERY,
			FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON, FarmsteadRules.Step.JACK_DOWN]:
		await _install(step)
	assert_eq(_level.pickup.parts(), 5)
	assert_eq(_story().phase, FarmsteadStory.Phase.START)
	var truck: PickupTruck = _level.pickup.vehicle
	_player.global_position = truck.to_global(Vector3(-1.6, 0.2, -0.1))
	await wait_physics_frames(2)
	truck._on_interacted(_player)
	assert_eq(_player.vehicle, truck, "he sits in it")
	await wait_until(func() -> bool: return truck.moves.is_empty(), 5.0)
	for attempt: int in 3:
		assert_eq(_story().phase, FarmsteadStory.Phase.START, "try %d" % (attempt + 1))
		truck._begin_crank()
		await wait_seconds(VehicleRules.CRANK_SECONDS + 0.2)
	assert_eq(_story().phase, FarmsteadStory.Phase.ESCAPE, "it runs at the third try")
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	farmer.global_position = FarmPickup.AT + Vector3(0.0, 0.1, 6.0)
	await wait_physics_frames(2)
	for ram: int in GarageGate.HITS:
		_level.garage_gate._apply_hits(ram + 1, true)
	_level.gate._apply_hits(YardGate.HITS, true)
	await wait_physics_frames(3)
	assert_false(farmer.is_at_the_last(), "with the truck still by the garage he does not run ahead to the gate")
	truck.global_position = Vector3(141.5, 0.3, -70.0)
	await wait_seconds(2.0)
	assert_gt(farmer.global_position.x, FarmPickup.AT.x + 5.0, "he runs after them, nobody puts him there")
	truck.release_rider(1)
	await wait_physics_frames(3)
	assert_false(farmer.is_at_the_last(), "somebody got out: he hunts again")
	await wait_until(func() -> bool: return truck.moves.is_empty(), 5.0)
	truck._on_interacted(_player)
	await wait_until(func() -> bool: return truck.moves.is_empty(), 5.0)
	truck.global_position = Vector3(154.0, 0.3, -71.5)
	await wait_physics_frames(3)
	assert_eq(_level.finale.stage, FarmFinale.Stage.STORM, "out of the gate the weather turns (test_farm_finale.gd)")


## The owner's three tries: the wheel on, the jack left under the truck. It does not start and says why; with the jack
## down it coughs twice and runs at the third.
func test_a_jack_left_under_it_says_so_and_then_it_starts() -> void:
	# Without the part under the ground (test_farm_under.gd): from the last part straight to the start.
	_story().has_underground = false
	_story()._begin_search(FarmHunters.REST_AT)
	_level.hunters.farmer.is_out_of_play = func(_who: int) -> bool: return true
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 3.0)
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in [FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BELT, FarmsteadRules.Step.KEYS, FarmsteadRules.Step.BATTERY,
			FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON]:
		await _install(step)
	var truck: PickupTruck = _level.pickup.vehicle
	_player.global_position = truck.to_global(Vector3(-1.6, 0.2, -0.1))
	await wait_physics_frames(2)
	truck._on_interacted(_player)
	await wait_until(func() -> bool: return truck.moves.is_empty(), 5.0)
	watch_signals(_player)
	for attempt: int in 3:
		truck._begin_crank()
		await wait_seconds(VehicleRules.CRANK_SECONDS + 0.2)
	assert_eq(truck.engine, Vehicle.EngineState.OFF)
	assert_signal_emit_count(_player, "message_requested", 3)
	for index: int in 3:
		assert_signal_emitted_with_parameters(_player, "message_requested", ["F2_WONT_JACK"], index)
	assert_eq(truck.coughs_left, FarmsteadRules.COUGHS, "a try that cannot start is not one of the three")
	await _install(FarmsteadRules.Step.JACK_DOWN)
	for attempt: int in 3:
		truck._begin_crank()
		await wait_seconds(VehicleRules.CRANK_SECONDS + 0.2)
	for index: int in [3, 4]:
		assert_signal_emitted_with_parameters(_player, "message_requested", ["VEH_MSG_COUGH"], index)
	assert_eq(_story().phase, FarmsteadStory.Phase.ESCAPE, "it runs at the third try")


func test_ten_minutes_with_the_jack_under_it_bring_the_hint() -> void:
	_story()._begin_search(FarmHunters.REST_AT)
	_level.hunters.farmer.is_out_of_play = func(_who: int) -> bool: return true
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON]:
		await _install(step)
	watch_signals(Notebook.current)
	_story().set_physics_process(false)
	_story().tick(StepHints.WAIT - 1.0)
	assert_signal_not_emitted(Notebook.current, "hint_given")
	_story().tick(1.5)
	assert_signal_emitted_with_parameters(Notebook.current, "hint_given", ["F2_HINT_JACK_DOWN", {}])
	await _install(FarmsteadRules.Step.JACK_DOWN)
	_story().tick(StepHints.AGAIN + 1.0)
	assert_signal_emit_count(Notebook.current, "hint_given", 1, "the jack is down: a new step, a new clock")


func test_the_farmer_does_not_break_a_cage() -> void:
	_player.global_position = _level.cages.bed(0)
	_level.cages.shut_in(1, 0)
	await wait_physics_frames(4)
	var door: Door = _level.farm.get_node(^"BarnCage1") as Door
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	_level.hunters.wake_farmer(door.global_position + Vector3(0.5, 0.1, 1.1))
	farmer.rotation.y = 0.0
	farmer._goal = door.global_position + Vector3(0.5, 0.1, -1.5)
	farmer._enter(Zorka.State.INVESTIGATE, 20.0)
	await wait_seconds(Farmer.BREAK_SECONDS + 1.5)
	assert_true(door.is_locked and not door.is_open)


func test_a_prisoner_who_leaves_the_game_leaves_an_open_cage() -> void:
	_level.cages.shut_in(7, 1)
	var door: Door = _level.farm.get_node(^"BarnCage2") as Door
	assert_true(door.is_locked)
	_level.cages._on_peer_left(7)
	assert_false(door.is_locked)


## All the parts were carried to the garage before the tarp came off: he is awake all the same.
func test_the_last_part_during_the_meeting_wakes_the_farmer() -> void:
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 3.0)
	_level.pickup._apply_uncovered()
	_story()._enter(FarmsteadStory.Phase.MEETING)
	_level.walk.play()
	for step: FarmsteadRules.Step in [FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BELT, FarmsteadRules.Step.KEYS, FarmsteadRules.Step.BATTERY,
			FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON, FarmsteadRules.Step.JACK_DOWN]:
		await _install(step)
	assert_eq(_story().phase, FarmsteadStory.Phase.CAPTURE)
	assert_true(_level.hunters.farmer.is_active)
	assert_false(_level.walk.is_playing)


func test_the_point_in_the_corn_never_replaces_the_last_one() -> void:
	assert_true(CheckpointService.is_step_back(FarmsteadStory.CP_START, "cp2_0"))


func test_the_start_of_the_search_is_a_checkpoint() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	_story()._enter(FarmsteadStory.Phase.MEETING)
	_story()._on_sack_delivered()
	assert_eq(service.last.get("checkpoint_id", ""), FarmsteadStory.CP_SEARCH)
	assert_false(CheckpointService.is_step_back(FarmsteadStory.CP_SEARCH, "cp2_1"), "the first part saves after it")
	assert_true(CheckpointService.is_step_back(FarmsteadStory.CP_SEARCH, "cp2_0"))


func test_four_can_get_up_by_the_truck_and_at_the_gate() -> void:
	var gate: Vector3 = _level.story._gate.global_position * Vector3(1.0, 0.0, 1.0) + FarmsteadStory.GET_UP_AT_GATE
	for place: Vector3 in [FarmsteadStory.SPAWN_BY_TRUCK, gate]:
		for slot: int in 4:
			var at: Vector3 = place + Vector3.RIGHT * DeathDirector.SPAWN_SPACING * slot
			assert_true(_player.fits_at(at), "%s, slot %d" % [at, slot])
			assert_eq(FarmsteadRules.corn_at(at), FarmsteadRules.Corn.SAFE)


func test_the_open_gate_raises_the_dead() -> void:
	var friend: Player = PLAYER.instantiate()
	friend.name = "2"
	add_child_autofree(friend)
	friend.global_position = _player.global_position + Vector3.RIGHT * 2.0
	await wait_physics_frames(2)
	_story()._enter(FarmsteadStory.Phase.ESCAPE)
	DeathDirector.current.kill(1)
	assert_eq(DeathDirector.current.dead_count(), 1)
	_level.gate._apply_hits(YardGate.HITS, true)
	await wait_physics_frames(2)
	assert_eq(DeathDirector.current.dead_count(), 0)


func test_a_wrecked_truck_sends_the_team_back_to_the_checkpoint() -> void:
	watch_signals(DeathDirector.current)
	_story()._begin_search(FarmHunters.REST_AT)
	_story()._enter(FarmsteadStory.Phase.ESCAPE)
	_level.pickup.vehicle.hurt(1000.0)
	await wait_seconds(FarmsteadStory.LOST_AFTER + DeathDirector.FADE_SECONDS + 0.3)
	assert_signal_emit_count(DeathDirector.current, "restart_requested", 1)


func test_he_comes_for_the_truck_while_the_team_drives_off() -> void:
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	farmer.is_out_of_play = func(_who: int) -> bool: return true
	_story()._begin_search(Vector3(80.0, 0.1, -60.0))
	_story()._enter(FarmsteadStory.Phase.ESCAPE)
	var before: float = farmer.global_position.distance_to(FarmPickup.AT)
	await wait_seconds(5.0)
	assert_lt(farmer.global_position.distance_to(FarmPickup.AT), before - 3.0)


## A save written before the shotgun was taken out of the game names it as searched for, carried and lying about.
func test_a_save_with_the_old_shotgun_loads_without_it() -> void:
	var truck: Vehicle = _level.pickup.vehicle
	var saved: Dictionary = truck.get_state()
	saved["cabin"] = true
	truck.set_state(saved)
	assert_false(_level.has_node(^"Shotgun"))
	assert_null(ItemCatalog.data(&"shotgun"))
	assert_null(ItemCatalog.data(&"shell"))
	_player.inventory.restore_from(_level, {"slots": ["Shotgun", "PickupShell0"], "heavy": "", "flashlight": 1.0})
	for path: String in _player.inventory.model.slots:
		assert_eq(path, "", "nothing in the backpack")
	assert_push_error_count(0)


func test_the_driver_looks_out_under_the_roof_of_the_cab() -> void:
	var truck: PickupTruck = _level.pickup.vehicle
	truck._on_interacted(_player)
	assert_null(_player.vehicle, "not through the tarp")
	_level.pickup._apply_uncovered()
	_player.global_position = truck.to_global(Vector3(-1.6, 0.2, -0.1))
	await wait_physics_frames(2)
	truck._on_interacted(_player)
	await wait_until(func() -> bool: return truck.moves.is_empty(), 5.0)
	await wait_seconds(0.5)
	var camera: Camera3D = _player.find_children("*", "Camera3D", true, false)[0] as Camera3D
	var eye: float = camera.global_position.y - truck.global_position.y
	assert_between(eye, 1.55, 1.95)


func test_the_corn_warns_and_then_she_kills() -> void:
	_player.global_position = Vector3(76.0, 0.4, -3.0)
	await wait_physics_frames(3)
	_player.global_position = Vector3(76.0, 0.4, 19.0)
	await wait_physics_frames(3)
	assert_false(_level.hunters.cow.visible)
	_player.global_position = Vector3(76.0, 0.4, 29.0)
	await wait_physics_frames(3)
	assert_true(_level.hunters.cow.visible, "she comes out of the corn")
	await wait_until(func() -> bool: return _player.is_dead, 6.0)
	assert_true(_player.is_dead)


## At every side and corner of the field she finds a place nobody sees, with a way to the player.
func test_she_can_come_for_somebody_all_round_the_farm() -> void:
	_story().set_physics_process(false)
	var hunters: FarmHunters = _level.hunters
	var team: Array[Player] = [_player]
	for spot: Vector3 in [Vector3(76.0, 0.6, 27.0), Vector3(167.0, 0.6, -60.0), Vector3(76.0, 0.6, -137.0), Vector3(-27.0, 0.6, -60.0),
			Vector3(167.0, 0.6, 27.0), Vector3(-27.0, 0.6, -137.0)]:
		_player.global_position = spot
		for turn: int in 4:
			_player.rotation.y = turn * PI / 2.0
			_player.reset_physics_interpolation()
			await wait_physics_frames(2)
			var at: Vector3 = hunters._out_of_the_corn(_player, team)
			assert_true(at.is_finite(), "at %s looking %d" % [spot, turn * 90])
			if at.is_finite():
				assert_false(hunters.stage.is_watched(team, at), "at %s looking %d: %s" % [spot, turn * 90, at])


func test_a_checkpoint_puts_the_repair_back_and_frees_everybody() -> void:
	_story()._begin_search(FarmHunters.REST_AT)
	_level.pickup._apply_uncovered()
	_level.pickup._apply_step(FarmsteadRules.Step.BELT)
	var pickup_state: Dictionary = _level.pickup.get_state()
	var story_state: Dictionary = _story().get_state()
	_level.pickup._apply_step(FarmsteadRules.Step.KEYS)
	_level.cages.count_catch(1)
	_level.cages.shut_in(1, 0)
	_level.pickup.set_state(pickup_state)
	_story().set_state(story_state)
	assert_eq(_level.pickup.parts(), 1)
	assert_false(_level.pickup.is_covered)
	assert_eq(_story().phase, FarmsteadStory.Phase.SEARCH)
	assert_false(_level.cages.is_held(1))
	assert_true(_level.cages.catches.is_empty(), "he begins to count again")


func test_the_dead_cows_turn_their_heads() -> void:
	var head: Node3D = _level.heads._heads[0]
	var point: Vector3 = Vector3(38.0, 1.5, -20.0)
	_level.heads.look_at_point(point)
	await wait_seconds(0.7)
	var aim: float = head.global_basis.x.normalized().dot((point - head.global_position).normalized())
	assert_gt(aim, 0.97, "the snout points at the player")
