extends GutTest
## RideLead: how the friend leads a team along a way, played through with made-up riders.

const DELTA: float = 1.0 / 60.0
const BIKE: float = 6.48
const END: float = 1000.0


## A ride of `seconds`: each rider goes at the speed `rider_speed.call(index, time, along)` gives, held back by `share`.
## Returns his progress, the riders', the biggest change of his speed in one tick and his smallest lead at the end.
class Ride:
	extends RefCounted
	var lead: RideLead = RideLead.new()
	var his: float = 0.0
	var riders: Array[float] = []
	var time: float = 0.0
	var worst_jerk: float = 0.0
	var starts_and_stops: int = 0

	func _init(at: Array[float]) -> void:
		riders = at

	func go(seconds: float, rider_speed: Callable, is_held: bool = true) -> void:
		var until: float = time + seconds
		while time < until:
			time += DELTA
			for index: int in riders.size():
				var last: float = his
				for other: int in riders.size():
					if other != index:
						last = minf(last, riders[other])
				var share: float = RideLead.share(riders[index], last) if is_held else 1.0
				riders[index] += float(rider_speed.call(index, time, riders[index])) * share * DELTA
			var before: float = lead.speed
			his += lead.pace(his, riders, END, DELTA) * DELTA
			worst_jerk = maxf(worst_jerk, absf(lead.speed - before))
			if (before > 0.0) != (lead.speed > 0.0):
				starts_and_stops += 1


func _all_at(speed: float) -> Callable:
	return func(_index: int, _time: float, _along: float) -> float: return speed


func test_he_pulls_ahead_of_a_team_that_rides_and_leads_by_a_little() -> void:
	for count: int in [1, 4]:
		var at: Array[float] = []
		for index: int in count:
			at.append(-1.5 * index)
		var ride: Ride = Ride.new(at)
		ride.go(20.0, _all_at(BIKE))
		var front: float = ride.riders.max()
		assert_between(ride.his - front, 4.0, 8.0, "%d riders: he leads by" % count)
		assert_lt(ride.worst_jerk, RideLead.BRAKING * DELTA + 0.0001, "no jump in his speed")
		assert_eq(ride.starts_and_stops, 1, "he sets off once and never stops")


func test_he_moves_off_first_and_waits_a_little_way_on() -> void:
	var ride: Ride = Ride.new([-7.0])
	ride.go(15.0, _all_at(0.0))
	assert_gt(ride.his, 3.0)
	assert_eq(ride.lead.speed, 0.0)
	assert_true(ride.lead.is_waiting)


func test_he_overtakes_a_team_that_is_ahead_of_him() -> void:
	var ride: Ride = Ride.new([15.0, 12.0])
	ride.go(25.0, _all_at(BIKE))
	assert_gt(ride.his, ride.riders.max() + 3.0)


func test_he_waits_for_one_who_stops_and_goes_on_when_they_come() -> void:
	var ride: Ride = Ride.new([0.0, 0.0])
	ride.go(10.0, _all_at(BIKE))
	# The second one stops to look at the river.
	ride.go(25.0, func(index: int, _time: float, _along: float) -> float: return BIKE if index == 0 else 0.0)
	assert_true(ride.lead.is_waiting)
	assert_eq(ride.lead.speed, 0.0, "he stands")
	assert_lt(ride.his - ride.riders[1], RideLead.LOST_FROM + 4.0)
	assert_lt(ride.riders[0] - ride.riders[1], RideLead.STOP_AHEAD + 0.1, "the foremost does not get away either")
	# The foremost has a good lead on him by now: overtaking takes him a while.
	ride.go(45.0, _all_at(BIKE))
	assert_false(ride.lead.is_waiting)
	assert_gt(ride.his, ride.riders.max() + 3.0, "he leads again")
	assert_lt(ride.worst_jerk, RideLead.BRAKING * DELTA + 0.0001)
	assert_lt(ride.starts_and_stops, 6, "no stop and go")


func test_a_slow_rider_is_not_left_and_not_stopped_for_every_few_metres() -> void:
	var ride: Ride = Ride.new([0.0, 0.0])
	ride.go(60.0, func(index: int, _time: float, _along: float) -> float: return BIKE if index == 0 else 3.0)
	assert_lt(ride.his - ride.riders[1], RideLead.LOST_FROM)
	assert_lt(ride.starts_and_stops, 4)
	assert_gt(ride.riders[1], 150.0)


func test_the_foremost_is_eased_down_and_the_rest_are_free() -> void:
	assert_eq(RideLead.share(RideLead.FREE_AHEAD, 0.0), 1.0)
	assert_eq(RideLead.share(RideLead.STOP_AHEAD, 0.0), 0.0)
	assert_eq(RideLead.share(-30.0, 0.0), 1.0, "behind nobody is slowed")
	var before: float = 1.0
	for metre: int in range(12, 31):
		var share: float = RideLead.share(metre, 0.0)
		assert_lte(share, before)
		assert_lt(before - share, 0.1, "gradually")
		before = share


func test_he_arrives_at_the_end_and_stands_there() -> void:
	var lead: RideLead = RideLead.new()
	var his: float = 0.0
	var rider: float = 0.0
	for tick: int in 60 * 40:
		rider = minf(rider + BIKE * DELTA, 100.0)
		his = minf(his + lead.pace(his, [rider], 100.0, DELTA) * DELTA, 100.0)
	assert_almost_eq(his, 100.0, 0.05)


func test_only_the_ride_forward_along_the_way_is_held() -> void:
	var way: Vector3 = Vector3.FORWARD
	assert_eq(VehicleRules.held_top(2.0, Vector3.FORWARD, way, 0.0), 2.0)
	assert_eq(VehicleRules.held_top(0.0, Vector3.BACK, way, 0.0), INF, "back is free")
	assert_eq(VehicleRules.held_top(0.0, Vector3.RIGHT, way, 0.0), INF, "sideways is free")
	assert_almost_eq(VehicleRules.held_top(2.0, Vector3(1.0, 0.0, -1.0).normalized(), way, 0.0), 2.0 * sqrt(2.0), 0.001)
	assert_gt(VehicleRules.held_top(0.0, Vector3.FORWARD, way, 1.0), 1.0, "one can always turn round")
