extends GutTest
## The farm level as built: shells chapter 5 relies on, the herd, the seeded things, resources, and the
## navigation rules (Zorka cannot enter the house, the farmer can, the coal chute is closed to both).

const LEVEL: PackedScene = preload("res://levels/farm/farm.tscn")

var _level: Node3D
var _noise: NoiseSystem
var _deaths: DeathDirector
var _book: Notebook


func before_all() -> void:
	SeedService.seed_value = 4242
	_noise = NoiseSystem.new()
	_deaths = DeathDirector.new()
	_book = Notebook.new()
	add_child(_noise)
	add_child(_deaths)
	add_child(_book)
	_level = LEVEL.instantiate()
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()
	_noise.free()
	_deaths.free()
	_book.free()


func _path_end(map: RID, from: Vector3, to: Vector3) -> Vector3:
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, from)
	var goal: Vector3 = NavigationServer3D.map_get_closest_point(map, to)
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, goal, true)
	return path[path.size() - 1] if path.size() > 0 else start


func _path_length(map: RID, from: Vector3, to: Vector3) -> float:
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, from), NavigationServer3D.map_get_closest_point(map, to), true)
	var length: float = 0.0
	for i: int in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


func test_the_level_keeps_the_names_and_the_spawn_chapter_five_needs() -> void:
	assert_eq(_level.spawn_point, FarmLayout.SPAWN_CH4)
	for node_name: String in ["PoliceCar", "KremenTruck", "GeneratorShed", "MachineryShed", "Gatehouse", "Gate", "FeedingBell", "WaterTower", "Silo"]:
		assert_not_null(_level.get_node_or_null(node_name), node_name)
	assert_true(_level.get_node("Gate") is StaticBody3D, "the gate is a movable body")
	assert_almost_eq((_level.get_node("PoliceCar") as Node3D).position, FarmLayout.POLICE_CAR, Vector3(0.01, 0.01, 0.01))
	assert_almost_eq((_level.get_node("Gatehouse") as Node3D).position, FarmLayout.GATEHOUSE_CENTRE, Vector3(0.01, 0.01, 0.01))
	assert_almost_eq((_level.get_node("Gate") as Node3D).position.x, FarmLayout.GATE_CENTRE.x, 0.01)


func test_the_barn_has_sixteen_cows_and_the_tags_follow_the_seed() -> void:
	var barn: FarmBarn = _level.barn
	assert_eq(barn.cows.size(), 16)
	var tags: Array[int] = Ch4Rules.ear_tags(4242)
	for i: int in 6:
		assert_eq(barn.cows[i].ear_tag, tags[i])
	var typed: String = ""
	for cow: int in Ch4Rules.chosen_cows(4242):
		typed += str(barn.cows[cow].ear_tag)
	assert_eq(barn.tank_lock.expected_code(), typed, "the lock wants the three tags in order")


func test_the_fuse_cabinet_labels_match_what_the_slots_accept() -> void:
	var order: Array[StringName] = Ch4Rules.label_order(4242)
	for i: int in 3:
		var slot: ColourSocket = _level.barn.sockets[i]
		assert_eq(slot.colour, order[i])
		assert_eq(slot.accepts, FarmBarn.fuse_for(order[i]))
		assert_eq(slot.wrong_kinds.size(), 2)
		assert_false(slot.wrong_kinds.has(slot.accepts))
	assert_almost_eq((_level.get_node("FuseBox") as Node3D).position, FarmLayout.FUSE_BOX, Vector3(0.01, 0.01, 0.01))


func test_the_loft_fuse_and_the_canister_lie_at_their_seeded_spots() -> void:
	var loft: Vector3 = FarmBarn.FUSE_B_SPOTS[Ch4Rules.fuse_b_spot(4242, 3)]
	assert_lt(_level.barn.fuse_b.global_position.distance_to(loft), 0.6)
	var spot: Vector3 = Ch4Rules.CANISTER_SPOTS[Ch4Rules.canister_spot(4242)]
	assert_lt(_level.power.canister.global_position.distance_to(spot), 0.6)


func test_the_desk_lock_wants_the_seeded_date() -> void:
	assert_eq(_level.house.desk_lock.expected_code(), Ch4Rules.date_code(4242))
	var setup: Dictionary = Ch4Rules.date_setup(4242)
	assert_eq(_level.house.photo.extra_codes["date"], setup["photo"])
	assert_eq(_level.house.calendar.extra_codes["day"], String(setup["calendar"]).left(2))


func test_resources_are_placed_for_each_team_size() -> void:
	for team: int in [1, 2, 3, 4]:
		var holder: Node3D = add_child_autofree(Node3D.new())
		var statics: Node3D = Node3D.new()
		holder.add_child(statics)
		var resources: FarmResources = FarmResources.new()
		holder.add_child(resources)
		resources.build(GrayBuilder.new(holder, statics), team)
		assert_eq(resources.flares.size(), team, "flares for %d" % team)
		assert_eq(resources.batteries.size(), 2 * team)
		assert_eq(resources.firecrackers.size(), 2 * team)


func test_the_start_kit_lies_at_the_spawn() -> void:
	assert_not_null(_level.get_node_or_null("Kit_flare_pistol_0"))
	assert_not_null(_level.get_node_or_null("Kit_flare_round_0"))


func test_the_ground_has_the_cellar_pit_and_stairs_lead_down() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var over_slab: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(34.0, 10.0, -47.0), Vector3(34.0, -10.0, -47.0), 1)
	assert_almost_eq(float(space.intersect_ray(over_slab)["position"].y), 0.0, 0.05, "the house floor")
	var in_den: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(34.0, -1.0, -36.0), Vector3(34.0, -10.0, -36.0), 1)
	assert_almost_eq(float(space.intersect_ray(in_den)["position"].y), -4.0, 0.05, "the cellar floor")
	var on_stairs: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(28.0, 10.0, -39.0), Vector3(28.0, -10.0, -39.0), 1)
	var hit: Dictionary = space.intersect_ray(on_stairs)
	assert_almost_eq(float(hit["position"].y), -2.0, 0.3, "the ramp halfway down")


func test_zorka_has_no_path_into_the_house_or_the_cellar() -> void:
	var map: RID = _level.monsters.zorka.nav_map
	var yard: Vector3 = Vector3(34.0, 0.0, -22.0)
	for inside: Vector3 in [Vector3(34.0, 0.0, -47.0), Vector3(28.0, 0.0, -34.0), Vector3(39.0, 0.0, -36.0), Vector3(41.0, 0.0, -47.0)]:
		assert_gt(_path_end(map, yard, inside).distance_to(inside), 3.0, "no way to %s" % inside)
	assert_gt(_path_end(map, yard, Vector3(28.0, -4.0, -44.0)).distance_to(Vector3(28.0, -4.0, -44.0)), 3.0, "nor to the cellar")


func test_zorka_can_enter_the_barn_through_the_far_end_doorway_but_not_its_rooms() -> void:
	var map: RID = _level.monsters.zorka.nav_map
	var inside: Vector3 = Vector3(0.0, 0.0, -10.0)
	assert_lt(_path_end(map, Vector3(0.0, 0.0, 8.0), inside).distance_to(inside), 1.5, "she walks in through the 2.4 m doorway")
	var office: Vector3 = Vector3(10.0, 0.0, -4.0)
	assert_gt(_path_end(map, Vector3(0.0, 0.0, 8.0), office).distance_to(office), 2.0, "the office door is 1 m")
	var hatch_room: Vector3 = Vector3(10.0, 0.0, -12.0)
	assert_gt(_path_end(map, Vector3(17.0, 0.0, -9.0), hatch_room).distance_to(hatch_room), 2.0, "the hatch is 1 m")


func test_the_farmer_fits_through_the_one_metre_doors_of_his_house() -> void:
	var map: RID = _level.monsters.farmer.nav_map
	for target: Vector3 in [Vector3(34.0, 0.0, -47.0), Vector3(28.0, 0.0, -34.0), Vector3(41.0, 0.0, -47.0), Vector3(28.0, -4.0, -44.0), Vector3(36.0, -4.0, -49.0)]:
		assert_lt(_path_end(map, Vector3(34.0, 0.0, -22.0), target).distance_to(target), 1.5, "he reaches %s" % target)


func test_nobody_reaches_the_cellar_by_the_chute_roof() -> void:
	# The coal chute is closed to the farmer by its low roof: from the den the way to the trench is the long way round.
	var map: RID = _level.monsters.farmer.nav_map
	var direct: float = Vector3(26.0, -4.0, -50.0).distance_to(Vector3(19.0, -1.5, -50.0))
	assert_gt(_path_length(map, Vector3(26.0, -4.0, -50.0), Vector3(19.0, -1.5, -50.0)), direct * 3.0)


func test_every_patrol_point_is_reachable_by_its_monster() -> void:
	var zorka: FarmZorka = _level.monsters.zorka
	for node: Node in get_tree().get_nodes_in_group(&"zorka_points"):
		var spot: Vector3 = (node as Node3D).global_position
		assert_lt(_path_end(zorka.nav_map, FarmMonsters.ZORKA_START, spot).distance_to(spot), 2.0, "zorka point %s" % spot)
	var farmer: FarmFarmer = _level.monsters.farmer
	for node: Node in get_tree().get_nodes_in_group(&"farmer_points"):
		var spot: Vector3 = (node as Node3D).global_position
		assert_lt(_path_end(farmer.nav_map, FarmMonsters.FARMER_HOUSE, spot).distance_to(spot), 2.0, "farmer point %s" % spot)


func test_monsters_use_their_own_zones() -> void:
	var zorka: FarmZorka = _level.monsters.zorka
	zorka.zones = Ch4Rules.ZORKA_ZONES_EARLY
	zorka._pick_patrol_goal()
	var allowed: Array[Node3D] = ZoneRoute.points(get_tree(), &"zorka_points", zorka.zones)
	assert_gt(allowed.size(), 5)
	var goals: Array[Vector3] = []
	for node: Node3D in allowed:
		goals.append(node.global_position)
	assert_true(goals.has(zorka._goal), "her goal is a yard point")
	assert_false(_level.monsters.farmer.is_active, "the farmer is not in the world yet")
	assert_false(_level.monsters.farmer.visible)


func test_the_hatch_and_the_far_end_doorway_are_open_and_the_front_doors_shut() -> void:
	assert_false((_level.barn.hatch as Door).is_locked)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var north: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.5, -20.0), Vector3(0.0, 1.5, -40.0), 1)
	assert_false(space.intersect_ray(north).is_empty(), "the front doors are shut")
	var south: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.5, -2.0), Vector3(0.0, 1.5, 10.0), 1)
	assert_true(space.intersect_ray(south).is_empty(), "the far-end doorway is open")
