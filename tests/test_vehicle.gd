extends GutTest
## Arcade vehicles: the speed and steering rules, seats and the crash rule.

const DT: float = 0.1


func _speed(current: float, throttle: float, brake: float = 0.0) -> float:
	return Vehicle.next_speed(current, throttle, brake, DT, 8.0, 14.0, 4.0, 16.0, 3.0)


func test_throttle_speeds_up_to_a_top_speed() -> void:
	var value: float = 0.0
	for tick: int in 100:
		value = _speed(value, 1.0)
	assert_eq(value, 14.0)
	assert_gt(_speed(0.0, 1.0), 0.0)


func test_reversing_is_slower_and_braking_comes_first() -> void:
	var value: float = 0.0
	for tick: int in 100:
		value = _speed(value, -1.0)
	assert_eq(value, -4.0)
	assert_lt(_speed(10.0, -1.0), 10.0, "reverse pedal brakes while moving forward")
	assert_gte(_speed(10.0, -1.0), 0.0 - 4.0)


func test_letting_go_slows_down_and_the_handbrake_stops() -> void:
	assert_lt(_speed(10.0, 0.0), 10.0)
	assert_eq(_speed(1.0, 0.0, 1.0), 0.0)


func test_steering_needs_speed_and_flips_in_reverse() -> void:
	assert_eq(Vehicle.yaw_change(1.0, 0.0, 14.0, 2.0, DT), 0.0 * -1.0)
	var forward: float = Vehicle.yaw_change(1.0, 10.0, 14.0, 2.0, DT)
	var backward: float = Vehicle.yaw_change(1.0, -3.0, 14.0, 2.0, DT)
	assert_lt(forward, 0.0, "right steer turns clockwise seen from above")
	assert_gt(backward, 0.0)


func test_the_car_has_four_seats_and_the_bike_one() -> void:
	assert_eq(Vehicle.create(Vehicle.Kind.BIKE).seat_offsets.size(), 1)
	assert_eq(Vehicle.create(Vehicle.Kind.CAR).seat_offsets.size(), 4)


func test_riding_fills_seats_in_order_and_a_full_car_refuses() -> void:
	var car: Vehicle = add_child_autofree(Vehicle.create(Vehicle.Kind.CAR))
	assert_eq(car.occupants.size(), 4)
	var players: Array[Player] = []
	for peer: int in [11, 12, 13, 14, 15]:
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
		player.name = str(peer)
		add_child_autofree(player)
		players.append(player)
	for index: int in 5:
		car._on_interacted(players[index])
	assert_eq(car.occupants, [11, 12, 13, 14] as Array[int])
	assert_eq(car.driver(), 11)
	assert_eq(car.seat_of(13), 2)
	car._on_interacted(players[1])
	assert_eq(car.occupants[1], 12, "a repeated E (sent before the answer came) keeps the seat")
	car._try_exit(12)
	assert_eq(car.occupants[1], 0, "the exit request gets you off")


func test_a_rider_follows_the_seat_and_gets_off_beside_it() -> void:
	var bike: Vehicle = add_child_autofree(Vehicle.create(Vehicle.Kind.BIKE))
	bike.global_position = Vector3(5.0, 0.0, 5.0)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
	player.name = "1"
	add_child_autofree(player)
	player.board(bike, 0)
	assert_true(player.input_locked)
	bike.global_position = Vector3(8.0, 0.0, 5.0)
	player._ride(0.1)
	assert_almost_eq(player.global_position.x, 8.0, 0.01)
	player.leave_vehicle(bike.exit_point(0))
	assert_false(player.input_locked)
	assert_null(player.vehicle)
	assert_gt(player.global_position.distance_to(bike.global_position), 1.0)


func test_a_bike_takes_several_seconds_to_reach_top_speed_and_a_car_is_quicker() -> void:
	var bike: Vehicle = autofree(Vehicle.create(Vehicle.Kind.BIKE))
	var speed: float = 0.0
	var seconds: float = 0.0
	while speed < bike.max_speed - 0.01 and seconds < 20.0:
		speed = Vehicle.next_speed(speed, 1.0, 0.0, 1.0 / 60.0, bike.acceleration, bike.max_speed, bike.reverse_speed, bike.braking, bike.drag)
		seconds += 1.0 / 60.0
	assert_between(seconds, 3.5, 6.0, "about 4.4 s from standing to 14 m/s")
	assert_gt(autofree(Vehicle.create(Vehicle.Kind.CAR)).acceleration, bike.acceleration)
