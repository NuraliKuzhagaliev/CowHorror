extends GutTest
## The cow in the field (`FieldHunt`, `FieldWaveDraw`), thought through without a world: whole rides are played in metres
## along the track. The draw never repeats a kind and keeps the silence within 5-8 s; whoever rides on is never touched,
## whoever stops, dawdles or turns back is hers.

const STEP: float = 1.0 / 30.0
## From where the waves begin to where the last of them may (SteppeStory.WAVES_FROM, FieldEnd.WAVES_TO).
const RIDE: float = 344.0
const SEEDS: int = 60


## What became of one ride.
class Ride:
	extends RefCounted
	var kinds: Array[FieldWave.Kind] = []
	var pauses: Array[float] = []
	var taken_at: float = -1.0
	## Between the last roar and that.
	var warned: float = INF
	var nearest: float = INF
	var turns: int = 0
	var longest_pause: float = 0.0
	var line: PackedVector2Array = []


## Plays a ride: `pace` says how fast a rider goes (its number, the time), `gaps` how far each is behind the first.
func _play(seed_of_ride: int, pace: Callable, gaps: Array[float] = [0.0], limit: float = 120.0) -> Ride:
	var ride: Ride = Ride.new()
	var hunt: FieldHunt = FieldHunt.new(FieldWaveDraw.new(seed_of_ride))
	var cow: Vector2 = Vector2(-22.0, 1.0)
	var heading: float = 0.0
	var places: Array[Vector2] = []
	for gap: float in gaps:
		places.append(Vector2(-gap, 0.0))
	var time: float = 0.0
	var roared: float = -INF
	var last_turn: float = 0.0
	while time < limit and places[0].x < RIDE:
		time += STEP
		var riders: Array[FieldHunt.Rider] = []
		for index: int in places.size():
			var speed: float = pace.call(index, time)
			places[index] += Vector2(speed * STEP, 0.0)
			places[index].y = 1.3 * sin(time * 0.5 + index * 1.7)
			riders.append(FieldHunt.Rider.new(index + 1, places[index], speed))
		hunt.is_open = places[0].x > FieldRide.LOW_FROM
		hunt.step(STEP, cow, riders)
		if hunt.roars:
			roared = time
		# As her body does it (N1Zorka): she turns towards the goal and runs where she looks.
		var way: Vector2 = hunt.goal - cow
		if way.length() > 0.05:
			var turn: float = clampf(angle_difference(heading, way.angle()), -N1Zorka.DRIVE_TURN * STEP, N1Zorka.DRIVE_TURN * STEP)
			if hunt.state == FieldHunt.State.STRIKE and absf(turn) > 0.01 and signf(turn) != signf(last_turn):
				ride.turns += 1
				last_turn = turn
			heading += turn
			cow += Vector2.from_angle(heading) * hunt.speed * maxf(cos(angle_difference(heading, way.angle())), 0.0) * STEP
		ride.line.append(cow)
		if hunt.is_up:
			for place: Vector2 in places:
				ride.nearest = minf(ride.nearest, place.distance_to(cow))
		if hunt.taken(cow, riders) != 0:
			ride.taken_at = time
			ride.warned = time - roared
			break
	ride.kinds = hunt.past
	ride.pauses = hunt.pauses
	return ride


func _full(_index: int, _time: float) -> float:
	return FieldHunt.FULL


func test_never_the_same_kind_twice_running_and_every_kind_in_any_ride() -> void:
	var orders: Dictionary[String, bool] = {}
	for seed_of_ride: int in 300:
		var draw: FieldWaveDraw = FieldWaveDraw.new(seed_of_ride)
		var kinds: Array[FieldWave.Kind] = []
		for index: int in 12:
			var wave: FieldWave = draw.next()
			kinds.append(wave.kind)
			var between: Vector2 = FieldWaveDraw.FIRST_PAUSE if index == 0 else FieldWaveDraw.PAUSE
			assert_between(wave.pause, between.x, between.y)
		for index: int in range(1, kinds.size()):
			assert_ne(kinds[index], kinds[index - 1], "seed %d, wave %d" % [seed_of_ride, index])
		for kind: FieldWave.Kind in FieldWaveDraw.KINDS:
			assert_has(kinds.slice(0, 4), kind)
		orders[str(kinds.slice(0, 4))] = true
	assert_eq(orders.size(), 18, "every order there is comes up, but she never begins head-on")


func test_the_same_seed_is_the_same_ride_and_another_is_another() -> void:
	var one: Ride = _play(7, _full)
	assert_eq(one.line, _play(7, _full).line)
	assert_ne(one.line, _play(8, _full).line)


func test_whoever_rides_on_at_full_speed_is_never_touched() -> void:
	var nearest: float = INF
	var waves: int = 0
	var longest: float = 0.0
	for seed_of_ride: int in SEEDS:
		for gaps: Array in [[0.0], [0.0, 3.0], [0.0, 2.0, 5.0, 11.0]]:
			var of_team: Array[float] = []
			of_team.assign(gaps)
			var ride: Ride = _play(seed_of_ride, _full, of_team)
			assert_eq(ride.taken_at, -1.0, "seed %d, %d riders, %s" % [seed_of_ride, gaps.size(), ride.kinds])
			nearest = minf(nearest, ride.nearest)
			waves = maxi(waves, ride.kinds.size())
			assert_gt(ride.kinds.size(), 3, "seed %d: she comes again and again" % seed_of_ride)
			assert_false(ride.kinds.has(FieldWave.Kind.STRAGGLER))
			assert_lt(ride.nearest, 9.0, "seed %d: and near" % seed_of_ride)
			for index: int in range(1, ride.pauses.size()):
				longest = maxf(longest, ride.pauses[index])
				assert_between(ride.pauses[index], 5.0, 8.1, "seed %d: the silence before wave %d" % [seed_of_ride, index])
	gut.p("nearest %.1f m, at most %d waves, longest silence %.1f s" % [nearest, waves, longest])


func test_all_four_kinds_come_in_a_ride_of_the_usual_length() -> void:
	var whole: int = 0
	for seed_of_ride: int in SEEDS:
		var ride: Ride = _play(seed_of_ride, _full)
		for index: int in range(1, ride.kinds.size()):
			assert_ne(ride.kinds[index], ride.kinds[index - 1], "seed %d" % seed_of_ride)
		if FieldWaveDraw.KINDS.all(func(kind: FieldWave.Kind) -> bool: return ride.kinds.has(kind)):
			whole += 1
	assert_eq(whole, SEEDS)


func test_whoever_stops_dawdles_or_turns_back_is_hers_after_a_warning() -> void:
	var ways: Dictionary[String, Callable] = {
		"stands": func(_index: int, time: float) -> float: return FieldHunt.FULL if time < 12.0 else 0.0,
		"dawdles": func(_index: int, time: float) -> float: return FieldHunt.FULL if time < 12.0 else 2.6,
		"walks": func(_index: int, _time: float) -> float: return 3.7,
		"turns back": func(_index: int, time: float) -> float: return FieldHunt.FULL if time < 12.0 else -4.0,
	}
	for way: String in ways:
		var longest: float = 0.0
		for seed_of_ride: int in 20:
			for gaps: Array in [[0.0], [0.0, 3.0]]:
				var of_team: Array[float] = []
				of_team.assign(gaps)
				var ride: Ride = _play(seed_of_ride, ways[way], of_team)
				assert_gt(ride.taken_at, 0.0, "%s, seed %d, %d riders" % [way, seed_of_ride, gaps.size()])
				assert_gte(ride.warned, FieldHunt.FAIR_WARNING - 0.05, "%s, seed %d: %s" % [way, seed_of_ride, ride.kinds])
				longest = maxf(longest, ride.taken_at)
		gut.p("%s: hers after %.0f s at the latest" % [way, longest])


## A little slower than a bike can go is still fair, as in the chase on the road; how many of the rides the slower ones survive is printed.
func test_nine_tenths_of_full_speed_gets_away_and_six_tenths_does_not() -> void:
	for share: float in [0.9, 0.8, 0.7, 0.6]:
		var hers: int = 0
		for seed_of_ride: int in 30:
			hers += 1 if _play(seed_of_ride, func(_index: int, _time: float) -> float: return FieldHunt.FULL * share).taken_at > 0.0 else 0
		gut.p("at %.0f %%: hers in %d of 30 rides" % [share * 100.0, hers])
		if share >= 0.9:
			assert_eq(hers, 0)
		if share <= 0.6:
			assert_gt(hers, 20)


## A slip and on again is forgiven.
func test_a_short_stop_is_forgiven() -> void:
	for seed_of_ride: int in 20:
		var ride: Ride = _play(seed_of_ride, func(_index: int, time: float) -> float:
			return 0.5 if time > 0.4 and time < 1.6 else FieldHunt.FULL)
		assert_eq(ride.taken_at, -1.0, "seed %d" % seed_of_ride)


## Within a rush she changes direction, she does not slide along a line.
func test_she_weaves() -> void:
	var turns: int = 0
	for seed_of_ride: int in SEEDS:
		turns += _play(seed_of_ride, _full).turns
	assert_gt(float(turns) / SEEDS, 6.0)


## Left behind (a retry, a body she stood over): she comes up with them before a wave begins.
func test_she_begins_no_wave_from_far_behind() -> void:
	var hunt: FieldHunt = FieldHunt.new(FieldWaveDraw.new(3))
	var riders: Array[FieldHunt.Rider] = [FieldHunt.Rider.new(1, Vector2(200.0, 0.0), FieldHunt.FULL)]
	for step: int in 600:
		hunt.step(STEP, Vector2(90.0, 16.0), riders)
	assert_true(hunt.is_quiet())
	hunt.step(STEP, Vector2(180.0, 16.0), riders)
	assert_false(hunt.is_quiet())


func test_nothing_begins_while_it_is_held_back() -> void:
	var hunt: FieldHunt = FieldHunt.new(FieldWaveDraw.new(3))
	hunt.holds_back = true
	var riders: Array[FieldHunt.Rider] = [FieldHunt.Rider.new(1, Vector2(50.0, 0.0), FieldHunt.FULL)]
	for step: int in 600:
		hunt.step(STEP, Vector2(45.0, 16.0), riders)
	assert_true(hunt.is_quiet())
	assert_false(hunt.is_up)
