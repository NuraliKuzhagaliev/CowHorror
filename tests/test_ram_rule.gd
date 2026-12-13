extends GutTest
## One ram rule (GDD 9.2/14, MA-10 hook): Ch5Chase and CarPursuit both go through CarPursuit.ram, which
## asks the Director (chapter 5 only), costs a quarter of the car via Vehicle.take_ram, and slows it.

var _noise: NoiseSystem


func before_each() -> void:
	_noise = add_child_autofree(NoiseSystem.new())


func _car() -> Vehicle:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "RamCar"
	return add_child_autofree(car)


func test_the_numbers_of_every_source_agree() -> void:
	for players: int in [1, 2, 3, 4]:
		assert_eq(DifficultyTable.for_players(players).rams_to_crash, Vehicle.RAMS_TO_CRASH, "table, %d players" % players)
		assert_almost_eq(Ch5Rules.ram_damage(100.0, players), Vehicle.RAM_DAMAGE, 0.001, "damage, %d players" % players)
	assert_eq(float(Ch5Rules.CHASE["flare_fall_back"]), 40.0, "a flare makes her fall back 40 m")
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(100.0)
	assert_true(model.flare_hit())
	assert_eq(model.retreat_left, 40.0)


func test_without_a_director_a_ram_counts() -> void:
	var car: Vehicle = _car()
	assert_true(CarPursuit.ram(car, null))
	assert_eq(car.health, 100.0 - Vehicle.RAM_DAMAGE)
	assert_eq(car.rams, 1)


func test_four_rams_wreck_the_car() -> void:
	var car: Vehicle = _car()
	for _ram: int in 4:
		CarPursuit.ram(car, null)
	assert_true(car.is_wrecked)
	assert_false(CarPursuit.ram(car, null), "a wreck is not rammed again")


func test_the_director_allows_rams_in_chapter_five_only() -> void:
	var chapters: ChapterDirector = add_child_autofree(ChapterDirector.new())
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var car: Vehicle = _car()
	chapters.chapter = 4
	director.escalation.chapter = 4
	assert_false(MonsterDirector.rams_allowed())
	assert_false(CarPursuit.ram(car, null), "chapter 4: the cow does not ram")
	assert_eq(car.rams, 0)
	chapters.chapter = 5
	director._on_chapter_changed(5)
	assert_true(MonsterDirector.rams_allowed())
	assert_true(CarPursuit.ram(car, null))
	assert_eq(car.rams, 1)


func test_a_director_without_a_story_does_not_veto_rams() -> void:
	add_child_autofree(MonsterDirector.new())
	assert_true(CarPursuit.ram_allowed(), "no chapter known: a dev scene still rams")
