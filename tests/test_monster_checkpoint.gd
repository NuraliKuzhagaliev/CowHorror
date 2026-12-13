extends GutTest
## MA-22 (monster part): monsters and the Director in a checkpoint.

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(Node3D.new())
	await wait_physics_frames(1)


func _cow(at: Vector3) -> Zorka:
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	cow.position = at
	_level.add_child(cow)
	return cow


func test_a_patrolling_cow_comes_back_where_she_was() -> void:
	var cow: Zorka = _cow(Vector3(12.0, 0.0, -7.0))
	var saved: Dictionary = cow.get_state()
	cow.global_position = Vector3(-30.0, 0.0, 30.0)
	cow.set_state(saved)
	assert_almost_eq(cow.global_position, Vector3(12.0, 0.0, -7.0), Vector3(0.01, 0.01, 0.01))
	assert_eq(cow.state, Zorka.State.PATROL)
	assert_true(cow.visible)


func test_a_cow_backstage_stays_backstage_with_her_pause() -> void:
	var cow: Zorka = _cow(Vector3(50.0, 0.0, 50.0))
	cow._enter(Zorka.State.BACKSTAGE, 33.0)
	var saved: Dictionary = cow.get_state()
	cow._enter(Zorka.State.PATROL, 0.0)
	cow.visible = true
	cow.set_state(saved)
	assert_eq(cow.state, Zorka.State.BACKSTAGE)
	assert_false(cow.visible)
	assert_almost_eq(cow._timer, 33.0, 0.01)


func test_a_hunt_in_progress_is_saved_as_a_pause_not_as_a_hunter() -> void:
	var cow: Zorka = _cow(Vector3(1.0, 0.0, 1.0))
	cow._enter(Zorka.State.CHARGE, 2.0)
	var saved: Dictionary = cow.get_state()
	assert_eq(saved["state"], "BACKSTAGE")
	cow.set_state(saved)
	assert_false(cow.is_hunting())


func test_a_broken_save_changes_nothing() -> void:
	var cow: Zorka = _cow(Vector3(3.0, 0.0, 3.0))
	cow.set_state({})
	cow.set_state({"pos": [1.0, "x", 2.0]})
	cow.set_state({"pos": [1.0, NAN, 2.0]})
	assert_almost_eq(cow.global_position, Vector3(3.0, 0.0, 3.0), Vector3(0.01, 0.01, 0.01))


func test_monsters_are_stateful_unless_their_level_places_them() -> void:
	assert_true(_cow(Vector3.ZERO).is_in_group(&"stateful"))
	var farmer: Farmer = Farmer.new()
	_level.add_child(farmer)
	assert_true(farmer.is_in_group(&"stateful"))
	var farm_cow: FarmZorka = FarmZorka.new()
	_level.add_child(farm_cow)
	assert_false(farm_cow.is_in_group(&"stateful"), "the farm resets her in _on_restored")
	var farm_farmer: FarmFarmer = FarmFarmer.new()
	_level.add_child(farm_farmer)
	assert_false(farm_farmer.is_in_group(&"stateful"))
	var ch3_cow: Ch3Zorka = Ch3Zorka.new()
	_level.add_child(ch3_cow)
	assert_false(ch3_cow.is_in_group(&"stateful"))


func test_the_director_keeps_its_scares_across_a_reload() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.next_scare()
	director.next_scare()
	var saved: Dictionary = director.get_state()
	var fresh: MonsterDirector = add_child_autofree(MonsterDirector.new())
	fresh.set_state(saved)
	assert_eq(fresh.next_scare(), MonsterDirector.SCARES[2], "the first two were used")
	assert_eq(fresh.next_scare(), "")


func test_the_director_ignores_junk_scare_keys() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.set_state({"used_scares": ["NOT_A_SCARE", 5, "SCARE_BELL_FAR", "SCARE_BELL_FAR"], "next_scare_in": "x"})
	assert_eq(director._used_scares, ["SCARE_BELL_FAR"])


func test_a_snapshot_holds_the_monsters_and_the_director() -> void:
	var cow: Zorka = _cow(Vector3(5.0, 0.0, 5.0))
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.next_scare()
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	var save: Dictionary = service.snapshot(_level, "cp4_1", Vector3.ZERO, 0)
	assert_true((save["world"] as Dictionary).has(str(_level.get_path_to(cow))))
	assert_eq((save["director"] as Dictionary)["used_scares"], ["SCARE_BELL_FAR"])
