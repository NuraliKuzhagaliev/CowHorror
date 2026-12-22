extends GutTest
## Pins the signatures of docs/story/NEW_STORY_PLAN.md section 4 (the contracts the seven parallel packages code
## against), plus the WP0 helpers. A change here is a "requested shared change", never a silent edit.


## True when `object` has a method with this name and exactly this many arguments (default ones count).
func _has_method(object: Object, method_name: String, args: int) -> bool:
	for info: Dictionary in object.get_method_list():
		if info["name"] == method_name:
			return (info["args"] as Array).size() == args
	return false


func _has_signal(object: Object, signal_name: String, args: int) -> bool:
	for info: Dictionary in object.get_signal_list():
		if info["name"] == signal_name:
			return (info["args"] as Array).size() == args
	return false


func _has_property(object: Object, property_name: String) -> bool:
	for info: Dictionary in object.get_property_list():
		if info["name"] == property_name:
			return true
	return false


func _static_method(script: Script, method_name: String, args: int) -> bool:
	for info: Dictionary in script.get_script_method_list():
		if info["name"] == method_name:
			return (info["args"] as Array).size() == args
	return false


func _check_methods(object: Object, spec: Dictionary) -> void:
	for method_name: String in spec:
		assert_true(_has_method(object, method_name, int(spec[method_name])), "%s() with %d args" % [method_name, spec[method_name]])


func _check_signals(object: Object, spec: Dictionary) -> void:
	for signal_name: String in spec:
		assert_true(_has_signal(object, signal_name, int(spec[signal_name])), "signal %s(%d)" % [signal_name, spec[signal_name]])


func _check_properties(object: Object, names: Array) -> void:
	for property_name: String in names:
		assert_true(_has_property(object, property_name), "property " + property_name)


# ---- B: evidence ---------------------------------------------------------------------------------

func test_filmable() -> void:
	var filmable: Filmable = autofree(Filmable.new())
	_check_properties(filmable, ["category", "height", "active", "action_until"])
	assert_eq(Filmable.Category.keys(), ["ARMAN_TAPE", "ZORKA", "ZORKA_ATTACK", "FARMER", "REMAINS", "WRECK"])
	assert_true(_static_method(Filmable, "weight", 1))
	var weights: Array[float] = [1.0, 2.0, 2.5, 1.5, 0.75, 0.5]
	for category: int in weights.size():
		assert_eq(Filmable.weight(category), weights[category])
	assert_eq(Filmable.weight(99), 0.0)
	assert_eq(Filmable.category_from_name("FARMER"), Filmable.Category.FARMER)
	assert_eq(Filmable.category_from_name("NOPE"), -1)


func test_filmable_joins_its_group_and_knows_its_action_window() -> void:
	var filmable: Filmable = add_child_autofree(Filmable.new())
	assert_true(filmable.is_in_group(&"filmables"))
	assert_false(filmable.in_action(10.0))
	filmable.action_until = 12.0
	assert_true(filmable.in_action(10.0))
	assert_false(filmable.in_action(12.0))


func test_tape_log_surface() -> void:
	var log: TapeLog = autofree(TapeLog.new())
	_check_methods(log, {"clips": 0, "add_scripted_clip": 3, "score": 1, "top_uids": 1, "best_quality": 1})
	_check_signals(log, {"clip_added": 1})
	assert_true(_has_property(TapeLog, "current") or TapeLog.current == null)


func test_tape_screen_surface() -> void:
	var screen: TapeScreen = autofree(TapeScreen.new())
	_check_properties(screen, ["mode"])
	_check_signals(screen, {"shown": 1, "upload_done": 2})
	_check_methods(screen, {"is_busy": 0})
	assert_eq(TapeScreen.Mode.keys(), ["POLICE_TV", "UPLOAD_PC"])
	assert_false(screen.is_busy())


func test_tape_verdict_constants_and_rules() -> void:
	assert_eq(TapeVerdict.POLICE_BELIEVE, 220)
	assert_eq(TapeVerdict.MILITARY_SUM, 300)
	assert_eq(TapeVerdict.MILITARY_CLEAR_COW, 75)
	assert_true(_static_method(TapeVerdict, "police_believes", 2))
	assert_true(_static_method(TapeVerdict, "military_convinced", 1))


# ---- C: vehicles, fuel, repair, weapons -----------------------------------------------------------

func test_vehicle_additions() -> void:
	var car: Vehicle = autofree(Vehicle.create(Vehicle.Kind.CAR))
	assert_eq(Vehicle.EngineState.keys(), ["OFF", "CRANKING", "RUNNING", "STALLED"])
	_check_properties(car, ["engine", "can_start", "fuel", "storage"])
	_check_signals(car, {"engine_changed": 1})
	_check_methods(car, {"set_headlights": 1})
	assert_eq(car.engine, Vehicle.EngineState.OFF)


func test_fuel_tank() -> void:
	var tank: FuelTank = autofree(FuelTank.new())
	_check_properties(tank, ["litres", "capacity", "floor_litres"])
	_check_signals(tank, {"emptied": 0})
	_check_methods(tank, {"add": 1})
	tank.capacity = 10.0
	tank.litres = 8.0
	assert_almost_eq(tank.add(5.0), 3.0, 0.0001, "what did not fit")
	assert_almost_eq(tank.litres, 10.0, 0.0001)
	assert_eq(tank.add(-1.0), 0.0)


func test_repair_point() -> void:
	var point: RepairPoint = autofree(RepairPoint.new())
	_check_properties(point, ["prompt_key", "seconds", "assisted", "needs_in_hands", "needs_in_slots", "may_start"])
	_check_signals(point, {"completed": 1})


func test_vehicle_breakable() -> void:
	var gate: VehicleBreakable = add_child_autofree(VehicleBreakable.new())
	assert_eq(gate.min_speed, 5.0)
	assert_eq(gate.damage, 10.0)
	_check_signals(gate, {"broken": 0})
	assert_true(gate.is_in_group(&"stateful"))
	assert_false(gate.try_break(4.9), "too slow")
	assert_true(gate.try_break(5.0))
	assert_true(gate.is_broken)
	assert_eq(gate.get_state(), {"broken": true})
	assert_false(gate.try_break(9.0), "already broken")


func test_car_pursuit_additions() -> void:
	var pursuit: CarPursuit = autofree(CarPursuit.new())
	assert_true(_has_method(pursuit, "begin", 3))
	_check_methods(pursuit, {"shot_hit": 0})
	_check_signals(pursuit, {"gave_up": 0})
	assert_eq(pursuit.road_top_speed, 15.0)
	assert_eq(pursuit.give_up_gap, 60.0)


func test_shotgun_tool() -> void:
	assert_eq(ShotgunTool.PELLETS, 9)
	assert_eq(ShotgunTool.SPREAD_DEG, 3.5)
	assert_eq(ShotgunTool.RANGE, 25.0)
	assert_eq(ShotgunTool.HITS_NEEDED, 3)
	assert_eq(ShotgunTool.NOISE, 60.0)
	assert_eq(ShotgunTool.new().tool_kind(), ItemData.Tool.SHOTGUN)


# ---- D: monsters, power, radio --------------------------------------------------------------------

func test_zorka_additions() -> void:
	var cow: Zorka = autofree(Zorka.new())
	_check_methods(cow, {"on_shot": 1, "scripted_charge": 3, "release_script": 0, "patrol_ring": 2})
	_check_signals(cow, {"script_reached": 0})


func test_light_fear_zone() -> void:
	var zone: LightFearZone = autofree(LightFearZone.new())
	assert_eq(zone.radius, 26.0)
	assert_false(zone.active)
	assert_true(_static_method(LightFearZone, "blocks", 2))
	assert_true(_static_method(LightFearZone, "project", 2))


func test_light_fear_zone_blocks_and_projects_only_while_active() -> void:
	var zone: LightFearZone = add_child_autofree(LightFearZone.new())
	zone.global_position = Vector3(100.0, 0.0, 0.0)
	var inside: Vector3 = Vector3(110.0, 0.0, 0.0)
	assert_false(LightFearZone.blocks(get_tree(), inside), "inactive")
	zone.active = true
	assert_true(LightFearZone.blocks(get_tree(), inside))
	assert_false(LightFearZone.blocks(get_tree(), Vector3(130.0, 0.0, 0.0)))
	var out: Vector3 = LightFearZone.project(get_tree(), inside)
	assert_almost_eq(out.x, 100.0 + 26.0 + LightFearZone.MARGIN, 0.001)
	assert_eq(LightFearZone.project(get_tree(), Vector3(130.0, 0.0, 0.0)), Vector3(130.0, 0.0, 0.0))


func test_tower_power() -> void:
	var power: TowerPower = autofree(TowerPower.new())
	assert_eq(TowerPower.State.keys(), ["ON", "CUT", "RESTORED"])
	_check_properties(power, ["state", "lamps"])
	_check_signals(power, {"state_changed": 1})
	_check_methods(power, {"cut": 0, "restore": 0})


func test_tower_power_goes_on_cut_restored_and_never_back() -> void:
	var power: TowerPower = add_child_autofree(TowerPower.new())
	var lamp: OmniLight3D = add_child_autofree(OmniLight3D.new())
	power.lamps.append(lamp)
	power.restore()
	assert_eq(power.state, TowerPower.State.ON, "nothing to restore yet")
	power.cut()
	assert_eq(power.state, TowerPower.State.CUT)
	assert_false(lamp.visible)
	power.restore()
	assert_eq(power.state, TowerPower.State.RESTORED)
	assert_true(lamp.visible)
	power.cut()
	assert_eq(power.state, TowerPower.State.RESTORED, "power never fails again")


func test_fuse_panel_line_sync_time_relay() -> void:
	var panel: FusePanel = autofree(FusePanel.new())
	_check_properties(panel, ["is_open", "is_on", "relay_left"])
	var sync: LineSync = autofree(LineSync.new())
	assert_eq(LineSync.WINDOW, 2.0)
	assert_eq(LineSync.RESET_SECONDS, 10.0)
	_check_signals(sync, {"success": 0, "tripped": 0})
	_check_methods(sync, {"panels": 0})
	assert_true(_static_method(TimeRelay, "step", 2))
	assert_eq(TimeRelay.step(10.0, 3.0), 7.0)
	assert_eq(TimeRelay.step(1.0, 3.0), 0.0)


func test_walkie_net_and_dock() -> void:
	assert_true(_static_method(WalkieNet, "broadcast", 3))
	var dock: WalkieDock = autofree(WalkieDock.new())
	assert_eq(dock.handsets, 4)


# ---- WP0 helpers ----------------------------------------------------------------------------------

func test_the_new_tools_are_on_the_enum_after_the_old_ones() -> void:
	assert_eq(ItemData.Tool.keys(), ["NONE", "FLARE_PISTOL", "FLARE_AMMO", "FIRECRACKER", "BATTERY", "CAMCORDER", "SHOTGUN", "SHELLS", "WALKIE", "PHONE", "EAT", "TORCH"])


func test_item_tools_registry() -> void:
	assert_true(_static_method(ItemTools, "register", 2))
	assert_true(_static_method(ItemTools, "handler_for", 1))
	var handler: ItemTools.Handler = ItemTools.Handler.new()
	for method_name: String in ["use_pressed", "use_released", "aim_changed", "secondary"]:
		assert_true(_has_method(handler, method_name, {"use_pressed": 2, "use_released": 2, "aim_changed": 3, "secondary": 3}[method_name]), method_name)


func test_search_spot_notebook_stamina_player_cutscene_additions() -> void:
	var spot: SearchSpot = autofree(SearchSpot.new())
	_check_properties(spot, ["items", "searched", "prompt_key"])
	_check_signals(spot, {"searched_by": 2})
	var book: Notebook = autofree(Notebook.new())
	_check_methods(book, {"set_page": 4})
	var stamina: Stamina = autofree(Stamina.new())
	_check_methods(stamina, {"add": 1})
	var player: Player = autofree(preload("res://game/player/player.tscn").instantiate())
	_check_properties(player, ["view_yaw_offset", "fov_override"])
	assert_true(_static_method(CutsceneLibrary, "register", 2))
	assert_true(_static_method(CutsceneLibrary, "is_registered", 1))


func test_death_director_and_save_data_additions() -> void:
	var deaths: DeathDirector = autofree(DeathDirector.new())
	_check_properties(deaths, ["permanent"])
	_check_signals(deaths, {"team_wiped": 0})
	assert_eq(SaveData.VERSION, 2)
	assert_true(_static_method(SaveData, "clean_clip", 1))
	assert_true(_static_method(SaveData, "is_safe_still_path", 1))
