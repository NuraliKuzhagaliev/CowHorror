extends GutTest
## Vehicle damage, ramming, chase speed matching, rubber band, generator and herd colours.


func _vehicle(kind: Vehicle.Kind) -> Vehicle:
	return add_child_autofree(Vehicle.create(kind))


func test_damage_wrecks_a_vehicle_and_throws_everyone_out() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
	player.name = "1"
	add_child_autofree(player)
	car._on_interacted(player)
	assert_eq(car.driver(), 1)
	car.hurt(40.0)
	assert_eq(car.health, 60.0)
	assert_false(car.is_wrecked)
	car.hurt(80.0)
	assert_true(car.is_wrecked)
	assert_eq(car.health, 0.0)
	assert_eq(car.driver(), 0)
	car._on_interacted(player)
	assert_eq(car.driver(), 0, "a wreck takes nobody")


func test_a_fast_vehicle_stuns_a_monster_it_hits() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE)
	var cow: Zorka = autofree(Zorka.new())
	add_child(cow)
	cow.global_position = Vector3(0.0, 0.0, 1.5)
	bike.speed = 10.0
	bike._ram_monsters(0.1)
	assert_eq(cow.state, Zorka.State.STUNNED)
	assert_lt(bike.health, bike.max_health)
	var health: float = bike.health
	bike._ram_monsters(0.1)
	assert_eq(bike.health, health, "one hit per cooldown")


func test_a_slow_vehicle_does_not_ram() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE)
	var cow: Zorka = autofree(Zorka.new())
	add_child(cow)
	cow.global_position = Vector3(0.0, 0.0, 1.0)
	bike.speed = 3.0
	bike._ram_monsters(0.1)
	assert_ne(cow.state, Zorka.State.STUNNED)


func test_the_cow_matches_a_vehicle_up_to_a_cap() -> void:
	assert_eq(Zorka.chase_speed_for(4.8, 0.0), 4.8)
	assert_almost_eq(Zorka.chase_speed_for(4.8, 10.0), 9.0, 0.01)
	assert_eq(Zorka.chase_speed_for(4.8, 30.0), Zorka.VEHICLE_MATCH_CAP)


func test_rubber_band_speeds_up_when_far_and_eases_when_close() -> void:
	var band: ChaseRubber = ChaseRubber.new()
	assert_eq(band.speed_for(10.0, band.desired_gap), 10.0)
	assert_gt(band.speed_for(10.0, 30.0), 10.0)
	assert_lt(band.speed_for(10.0, 2.0), 10.0)
	assert_lte(band.speed_for(10.0, 500.0), 10.0 + band.max_boost)
	assert_gte(band.speed_for(1.0, 0.0), band.min_speed)


func test_the_generator_needs_fuel_then_choke_then_cord() -> void:
	var generator: Generator = Generator.new()
	generator.fuel = load("res://game/items/data/canister.tres") as ItemData
	add_child_autofree(generator)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
	player.name = "1"
	add_child_autofree(player)
	watch_signals(generator)
	generator._on_cord(player)
	assert_eq(generator.stage, Generator.Stage.EMPTY, "nothing works without fuel")
	generator._apply_stage(Generator.Stage.FUELED)
	generator._on_cord(player)
	assert_eq(generator.stage, Generator.Stage.FUELED, "the cord without the choke only coughs")
	generator._on_choke(player)
	assert_eq(generator.stage, Generator.Stage.CHOKED)
	generator._on_cord(player)
	assert_true(generator.is_running())
	assert_signal_emitted(generator, "running_changed")


func test_a_generator_without_fuel_need_starts_fueled() -> void:
	var generator: Generator = add_child_autofree(Generator.new())
	assert_eq(generator.stage, Generator.Stage.FUELED)


func test_herd_coats_differ_and_wrap() -> void:
	assert_ne(HerdCow.coat_colour(0), HerdCow.coat_colour(3))
	assert_eq(HerdCow.coat_colour(0), HerdCow.coat_colour(HerdCow.COATS.size()))


func test_the_farmer_shrugs_a_flare_off_sooner() -> void:
	var cow: Zorka = autofree(Zorka.new())
	add_child(cow)
	var farmer: Farmer = autofree(Farmer.new())
	add_child(farmer)
	cow.on_stunned(5.0)
	farmer.on_stunned(5.0)
	assert_lt(farmer._timer, cow._timer)
