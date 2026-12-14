extends GutTest
## The level of chapter 4 as built: the forest, the tower, the kiosks, the markers, the navigation and the parked cow.

var _h: N4Harness


func before_each() -> void:
	_h = add_child_autofree(N4Harness.new())
	await _h.start()


func after_each() -> void:
	_h.finish()


func test_the_forest_has_about_3500_trunks_and_a_free_trail() -> void:
	var trees: PackedVector2Array = N4Rules.tree_positions()
	assert_between(trees.size(), 3000, 4200)
	assert_eq(_h.level.forest.tree_count, trees.size())
	for index: int in range(0, trees.size(), 7):
		var spot: Vector2 = trees[index]
		assert_gt(spot.distance_to(Vector2(0.0, N4Rules.TOWER.z)), N4Rules.CLEARING_RADIUS, "no trunk in the clearing")
	for z: float in range(-5, -255, -5):
		for tree: Vector2 in trees:
			if absf(tree.y - float(z)) < 3.0:
				assert_gt(absf(tree.x - N4Rules.trail_x(float(z))), N4Rules.TRAIL_WIDTH, "trail is clear at z %d" % z)


func test_trunks_are_deterministic_and_keep_off_the_panels() -> void:
	assert_eq(N4Rules.tree_positions(), N4Rules.tree_positions())
	for tree: Vector2 in N4Rules.tree_positions():
		for panel: Vector3 in N4Rules.PANELS:
			assert_gt(tree.distance_to(Vector2(panel.x, panel.z)), 8.0)


func test_the_named_parts_exist() -> void:
	for node_name: String in ["Station", "Zorka", "Stepanych", "StepanychBody", "BodyProp", "LineSync", "Story", "Narrator", "Checkpoint0", "Checkpoint1", "Checkpoint2", "StepanychWalkie"]:
		assert_not_null(_h.level.get_node_or_null(NodePath(node_name)), node_name)
	assert_eq(_h.level.forest.panels.size(), 3)
	assert_eq(get_tree().get_nodes_in_group(FusePanel.GROUP).size(), 3)
	assert_eq(_h.level.line_sync.panels().map(func(p: FusePanel) -> String: return String(p.name)), ["PanelA", "PanelB", "PanelC"])


func test_the_panels_stand_where_the_spec_puts_them() -> void:
	var expected: Array[float] = [192.0, 173.0, 163.0]
	var distances: Array[float] = N4Rules.panel_distances()
	for index: int in 3:
		assert_almost_eq(distances[index], expected[index], 1.5)
		var panel: FusePanel = _h.level.forest.panels[index]
		assert_lt(panel.global_position.distance_to(N4Rules.PANELS[index] + Vector3(0.0, 1.3, 0.0)), 1.6)


func test_the_cow_is_parked_until_the_story_wakes_her() -> void:
	var cow: Zorka = _h.level.zorka
	assert_false(cow.visible)
	assert_eq(cow.collision_layer, 0)
	assert_true(MonsterDirector.current.scripted, "the Director keeps quiet")
	assert_false(_h.story.zorka_active)


func test_the_cabin_is_lit_with_hot_coffee_and_food() -> void:
	assert_eq(_h.station.cabin_lamps.size(), 2)
	for lamp: OmniLight3D in _h.station.cabin_lamps:
		assert_true(lamp.visible)
	assert_true(_h.station.kettle_steam.emitting)
	assert_not_null(_h.station.get_node_or_null(^"KitchenTable"))
	assert_true(_h.station.zone.active, "the light holds the cow off from the start")
	assert_eq(_h.station.zone.radius, 26.0)
	assert_eq(_h.station.pool.size.x, 72.0)
	assert_eq(_h.station.floods.size(), 4)


func test_the_locker_and_the_supplies_follow_the_resource_table() -> void:
	var names: Array[String] = []
	for item: WorldItem in _h.station.supplies:
		names.append(String(item.name))
	assert_eq(names.filter(func(n: String) -> bool: return n.begins_with("LockerFlare")).size(), ResourcePlanner.flares(4, 1))
	assert_has(names, "LockerPistol")
	assert_eq(names.filter(func(n: String) -> bool: return n.begins_with("Supply_battery")).size(), ResourcePlanner.batteries(4, 1))
	assert_eq(names.filter(func(n: String) -> bool: return n.begins_with("Supply_bottle")).size(), 2)
	assert_eq(names.filter(func(n: String) -> bool: return n.begins_with("Supply_hand_flare")).size(), 2)
	assert_true(_h.station.locker.items.has(&"LockerPistol"))


func test_hiding_places_exist_as_the_spec_lists_them() -> void:
	assert_eq(_h.level.forest.hide_spots.size(), N4Rules.FALLEN_TRUNKS)
	assert_eq(_h.level.forest.thickets.size(), N4Rules.THICKETS)
	assert_eq(get_tree().get_nodes_in_group(&"hide_spots").size(), N4Rules.FALLEN_TRUNKS)
	for index: int in 3:
		assert_not_null(_h.level.get_node_or_null(NodePath("HighSeat%d/Platform" % index)))
	assert_eq(get_tree().get_nodes_in_group(&"patrol_points").size(), N4Rules.patrol_points().size())
	assert_eq(get_tree().get_nodes_in_group(&"backstage_points").size(), 4)


func test_the_body_beside_panel_a_is_filmable_remains_with_a_torch() -> void:
	var filmable: Filmable = _h.level.get_node(^"StepanychBody/BodyFilmable") as Filmable
	assert_eq(filmable.category, Filmable.Category.REMAINS)
	var body_at: Vector3 = N4Rules.PANELS[0] + N4Rules.BODY_OFFSET
	for kiosk: Node3D in _h.level.forest.kiosks:
		assert_gt(kiosk.global_position.distance_to(body_at), 3.2, "the body is outside the kiosk walls")


func test_the_cow_can_walk_from_the_trail_head_to_the_tower() -> void:
	# The map syncs on a thread: it takes real time, not game time, to take the 18,000 polygons in.
	await get_tree().create_timer(3.0, true, false, true).timeout

	var map: RID = _h.level.forest.region.get_navigation_map()
	NavigationServer3D.map_force_update(map)
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, Vector3(0.0, 0.0, -20.0), Vector3(60.0, 0.0, -300.0), true)
	assert_gt(path.size(), 1, "a path through the trunks exists")
	var closest: float = path[path.size() - 1].distance_to(Vector3(60.0, 0.0, -300.0))
	assert_lt(closest, 4.0)


func test_the_cow_cannot_path_into_the_cabin() -> void:
	# The map syncs on a thread: it takes real time, not game time, to take the 18,000 polygons in.
	await get_tree().create_timer(3.0, true, false, true).timeout

	var map: RID = _h.level.forest.region.get_navigation_map()
	NavigationServer3D.map_force_update(map)
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, Vector3(0.0, 0.0, -230.0), Vector3(0.0, 0.0, -262.0), true)
	if path.is_empty():
		pass_test("no path at all")
		return
	assert_gt(path[path.size() - 1].distance_to(Vector3(0.0, 0.0, -262.0)), 2.0, "the closed 1 m door keeps her out")
