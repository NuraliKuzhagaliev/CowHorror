extends GutTest
## As many bikes as there are players (TeamBikes): one alone finds one, four find four; who comes later gets one, who leaves takes
## theirs away when nobody looks, and nobody is ever without.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _bikes: TeamBikes


func before_each() -> void:
	_level = Node3D.new()
	add_child_autofree(_level)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(600.0, 1.0, 600.0)
	floor_body.position.y = -0.5
	floor_body.add_child(shape)
	_level.add_child(floor_body)
	for index: int in 4:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = TeamBikes.NAME % index
		bike.position = Vector3(1.5 * index, 0.1, 0.0)
		_level.add_child(bike)
	_bikes = TeamBikes.create(_level)
	_bikes.set_physics_process(false)
	await wait_physics_frames(3)


func _add(peer: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.position = at
	_level.add_child(player)
	return player


func _bike(index: int) -> Vehicle:
	return _level.get_node(TeamBikes.NAME % index) as Vehicle


func _free_near(at: Vector3, within: float) -> int:
	return _bikes.used().filter(func(bike: Vehicle) -> bool: return bike.driver() == 0 and bike.global_position.distance_to(at) < within).size()


func test_one_alone_finds_one() -> void:
	_add(1, Vector3(0.0, 0.1, 2.0))
	_bikes.settle()
	assert_eq(_bikes.used().size(), 1)
	assert_eq(get_tree().get_nodes_in_group(&"vehicles").size(), 1, "nothing else of the game knows of the others")
	assert_false(_bike(2).visible)
	assert_false(_bike(2).can_process())


func test_what_is_put_away_is_not_solid() -> void:
	await wait_physics_frames(2)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_bike(2).global_position + Vector3(0.0, 0.5, 4.0), _bike(2).global_position + Vector3(0.0, 0.5, -4.0))
	assert_true(_level.get_world_3d().direct_space_state.intersect_ray(query).is_empty())


func test_two_and_four_and_one_more_beside_the_others() -> void:
	_add(1, Vector3(0.0, 0.1, 2.0))
	_add(2, Vector3(1.0, 0.1, 2.0))
	_bikes.settle()
	assert_eq(_bikes.used().size(), 2)
	_add(3, Vector3(2.0, 0.1, 3.0))
	_add(4, Vector3(3.0, 0.1, 3.0))
	_bikes.settle()
	await wait_physics_frames(2)
	assert_eq(_bikes.used().size(), 4)
	for bike: Vehicle in _bikes.used():
		assert_lt(bike.global_position.length(), 9.0, "%s stands beside the others" % bike.name)
		for other: Vehicle in _bikes.used():
			assert_true(other == bike or other.global_position.distance_to(bike.global_position) > 0.8, "not one inside another")


## The bikes are far behind: the one for somebody who gets up far on stands beside them.
func test_far_from_the_others_it_stands_beside_whoever_needs_it() -> void:
	var one: Player = _add(1, Vector3(0.0, 0.1, 2.0))
	_bikes.settle()
	_bike(0).seat(one)
	var late: Player = _add(2, Vector3(200.0, 0.1, 0.0))
	_bikes.settle()
	await wait_physics_frames(2)
	assert_eq(_free_near(late.global_position, 4.0), 1)
	assert_eq(_bike(0).driver(), 1, "nobody is thrown off theirs")


func test_the_dead_need_none_and_who_gets_up_has_one() -> void:
	_add(1, Vector3(0.0, 0.1, 2.0))
	var two: Player = _add(2, Vector3(1.0, 0.1, 2.0))
	_bikes.settle()
	two.is_dead = true
	_bikes.settle(true)
	assert_eq(_bikes.used().size(), 1)
	two.is_dead = false
	two.global_position = Vector3(150.0, 0.1, 0.0)
	_bikes.settle()
	assert_eq(_bikes.used().size(), 2)
	assert_eq(_free_near(two.global_position, 4.0), 1)


## Somebody left: the bike goes when nobody looks at it, never before their eyes, and never the one somebody rides.
func test_one_too_many_goes_unseen() -> void:
	var one: Player = _add(1, Vector3(0.0, 0.1, 6.0))
	var two: Player = _add(2, Vector3(1.0, 0.1, 6.0))
	_bikes.settle()
	await wait_physics_frames(3)
	two.free()
	# He looks along -Z, where both bikes are.
	_bikes.settle()
	assert_eq(_bikes.used().size(), 2, "before his eyes")
	one.rotation.y = PI
	await wait_physics_frames(3)
	_bikes.settle()
	assert_eq(_bikes.used().size(), 1)


func test_nobody_s_own_is_taken_from_under_them() -> void:
	var one: Player = _add(1, Vector3(0.0, 0.1, 6.0))
	_add(2, Vector3(1.0, 0.1, 6.0)).is_dead = true
	_bikes.set_state({"used": 3})
	_bike(1).seat(one)
	_bikes.settle(true)
	assert_eq(_bikes.used(), [_bike(1)] as Array[Vehicle])


func test_a_bike_brought_out_is_whole_unless_all_are_flat() -> void:
	_bike(1).tyres.puncture()
	_add(1, Vector3(0.0, 0.1, 2.0))
	_add(2, Vector3(1.0, 0.1, 2.0))
	_bikes.settle()
	assert_false(_bike(1).tyres.is_flat())


## A save from a party of three, opened by one alone, and by four.
func test_a_save_is_opened_by_fewer_or_more() -> void:
	_add(1, Vector3(0.0, 0.1, 2.0))
	_bikes.set_state({"used": 7})
	assert_eq(_bikes.used().size(), 3)
	_bikes._fetch_after_a_save()
	assert_eq(_bikes.used().size(), 1)
	for peer: int in [2, 3, 4]:
		_add(peer, Vector3(peer, 0.1, 3.0))
	_bikes.set_state({"used": 1})
	_bikes._fetch_after_a_save()
	assert_eq(_bikes.used().size(), 4)
	for broken: Variant in [{}, {"used": "x"}, {"used": -1}, {"used": 9999}, {"used": 0}]:
		_bikes.set_state(broken)
		_bikes._fetch_after_a_save()
		assert_eq(_bikes.used().size(), 4, str(broken))


## Back at a checkpoint far from where the bike was left when it was saved.
func test_after_a_save_one_is_at_hand() -> void:
	var one: Player = _add(1, Vector3(200.0, 0.1, 0.0))
	_bikes.set_state({"used": 1})
	_bikes._fetch_after_a_save()
	await wait_physics_frames(2)
	assert_eq(_free_near(one.global_position, 4.0), 1)
	assert_eq(_bikes.used().size(), 1)


## On foot, and the only bike is a long way back: it is behind them, and they have not seen it come.
func test_whoever_left_theirs_behind_finds_it_at_their_back() -> void:
	var one: Player = _add(1, Vector3(0.0, 0.1, 2.0))
	_bikes.settle()
	one.global_position = Vector3(100.0, 0.1, 0.0)
	await wait_physics_frames(3)
	_bikes.settle()
	assert_eq(_free_near(one.global_position, 20.0), 0, "near enough to walk back to")
	one.global_position = Vector3(200.0, 0.1, 0.0)
	await wait_physics_frames(15)
	assert_true(one.is_on_floor())
	_bikes.settle()
	assert_eq(_bikes.used().size(), 1)
	assert_eq(_free_near(one.global_position, 9.0), 1)
	assert_gt(one.to_local(_bikes.used()[0].global_position).z, 1.0, "behind them")


## On the farm nobody finds a bike in the room they are in: it barred the farmer's way to a wardrobe.
func test_where_bikes_do_not_follow_one_more_stands_at_its_own_place() -> void:
	_bikes.follows_the_team = false
	_add(1, Vector3(200.0, 0.1, 0.0))
	_bikes.settle()
	_add(2, Vector3(200.0, 0.1, 3.0))
	_bikes.settle()
	assert_eq(_bikes.used().size(), 2)
	assert_eq(_free_near(Vector3.ZERO, 8.0), 2)


## Somebody far away pressed E a moment before it went: in the saddle of a bike that is not there they could never get off.
func test_nobody_gets_onto_a_bike_that_is_put_away() -> void:
	var player: Player = _add(1, Vector3(4.5, 0.1, 1.0))
	_bikes.settle()
	var gone: Vehicle = _bike(3)
	assert_true(gone.is_put_away)
	gone._on_interacted(player)
	assert_eq(gone.driver(), 0)
	assert_false((gone.get_node(BikePush.NODE_NAME) as BikePush).take(player))
