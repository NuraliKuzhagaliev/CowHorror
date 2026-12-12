extends GutTest
## The farmer: same brain, different body and habits; one hunter at a time.


func _farmer() -> Farmer:
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	return farmer


func test_the_farmer_is_slower_and_lunges_short() -> void:
	var farmer: Farmer = _farmer()
	assert_lt(farmer.speed_scale, 1.0)
	assert_lt(farmer.charge_max_range, Zorka.CHARGE_MAX_RANGE)
	assert_lt(farmer.charge_speed, Zorka.CHARGE_SPEED)


func test_only_one_monster_may_hunt() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var cow: Zorka = autofree(Zorka.new())
	add_child(cow)
	var farmer: Farmer = _farmer()
	assert_true(director.may_hunt(farmer))
	cow.state = Zorka.State.CHASE
	assert_false(director.may_hunt(farmer), "the cow holds the hunt")
	assert_true(director.may_hunt(cow), "and may keep it")
	cow.state = Zorka.State.PATROL
	assert_true(director.may_hunt(farmer))


func test_a_second_hunter_has_to_yield() -> void:
	var cow: Zorka = autofree(Zorka.new())
	add_child(cow)
	var farmer: Farmer = _farmer()
	cow.state = Zorka.State.CHASE
	farmer.state = Zorka.State.CHASE
	farmer.yield_hunt()
	assert_false(farmer.is_hunting())
	assert_eq(farmer.state, Zorka.State.SEARCH)


func test_a_monster_opens_doors_but_only_the_farmer_breaks_locked_ones() -> void:
	var door: Door = (load("res://game/interaction/door.tscn") as PackedScene).instantiate()
	var level: Node3D = add_child_autofree(Node3D.new())
	level.add_child(door)
	door.is_locked = true
	assert_false(door.monster_open(Vector3(0, 0, 2), false), "a locked door holds a cow")
	assert_false(door.is_open)
	assert_true(door.monster_open(Vector3(0, 0, 2), true))
	assert_false(door.is_locked)
