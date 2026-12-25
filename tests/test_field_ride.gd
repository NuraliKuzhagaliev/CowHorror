extends GutTest
## The ride through the field in the real levels (`FieldRide`, `FieldRoute`): the same track on both maps, she stays out of
## the way of who rides on and takes who stands, the bike is led back to the track, and the hunt goes over the cut.

const STEP: float = 0.05
const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"
const FARM: String = "res://levels/farmstead/farmstead.tscn"


func _level(path: String) -> Node3D:
	var level: Node3D = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	(level.get(&"story") as Node).set_physics_process(false)
	await wait_physics_frames(4)
	return level


func _ride_of(level: Node3D) -> FieldRide:
	return level.get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide


func _player() -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	return player


## Rides from metre to metre at `pace`, the host's tick and her body in step with it. True: she has the rider.
func _go(ride: FieldRide, player: Player, from: float, seconds: float, pace: float) -> bool:
	var taken: Array[Player] = []
	ride.caught.connect(func(who: Player) -> void: taken.append(who), CONNECT_ONE_SHOT)
	ride.cow.set_physics_process(false)
	var metre: float = from
	for step: int in int(seconds / STEP):
		metre += pace * STEP
		player.global_position = ride.ground(Vector2(metre, 0.0)) + Vector3.UP * 0.2
		ride.tick(STEP, [player])
		ride.cow.advance(STEP)
		if not taken.is_empty():
			return true
	return false


func test_both_levels_have_the_same_track() -> void:
	var steppe: Node3D = await _level(STEPPE)
	var farm: Node3D = await _level(FARM)
	var here: FieldRoute = _ride_of(steppe).route
	var there: FieldRoute = _ride_of(farm).route
	assert_between(here.length(), 480.0, 600.0)
	assert_almost_eq(there.length(), here.length(), 0.5)
	for metre: float in [0.0, 120.0, 245.0, 380.0, 500.0]:
		var moved: Vector3 = FieldJoin.TO_FARM * here.at(Vector2(metre, 5.0))
		var other: Vector3 = there.at(Vector2(metre, 5.0))
		assert_lt(Vector2(moved.x - other.x, moved.z - other.z).length(), 0.5, "at %.0f m" % metre)
		assert_almost_eq(here.project(here.at(Vector2(metre, 5.0))), Vector2(metre, 5.0), Vector2.ONE * 0.6)


func test_who_rides_on_gets_through_and_who_stands_is_hers() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var player: Player = _player()
	for seed_of_ride: int in [3, 11, 27]:
		ride.seed_of_ride = seed_of_ride
		player.global_position = ride.ground(Vector2(30.0, 0.0))
		ride.begin([player])
		assert_false(_go(ride, player, 30.0, 30.0, FieldHunt.FULL), "seed %d: %s" % [seed_of_ride, ride.hunt.past])
		assert_gt(ride.hunt.past.size(), 1, "seed %d" % seed_of_ride)
		ride.stop()
	ride.begin([player])
	assert_true(_go(ride, player, 120.0, 40.0, 0.0), "standing")
	assert_true(ride.is_held)
	ride.resume()
	assert_false(ride.is_held)
	assert_true(ride.hunt.is_quiet(), "the others get their silence")


## In the corn she is on her own legs, for a wave she rises on the long ones; the stalks give way where she runs.
func test_she_rises_for_a_wave() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var player: Player = _player()
	ride.seed_of_ride = 5
	player.global_position = ride.ground(Vector2(30.0, 0.0))
	ride.begin([player])
	assert_eq(ride.cow.leg_length, 0.0)
	var was_up: bool = false
	for turn: int in 40:
		_go(ride, player, 30.0 + turn * FieldHunt.FULL * 0.5, 0.5, FieldHunt.FULL)
		if ride.hunt.is_up:
			was_up = true
			assert_eq(ride.cow.leg_length, Zorka.GIANT_LEGS)
			assert_true(ride.cow.is_in_tentacle_form())
	assert_true(was_up)
	assert_true(ride.cow.visible, "all the time: she never vanishes")


func test_the_handlebar_pulls_from_twelve_metres_and_firmly_from_twenty() -> void:
	assert_eq(FieldRide.pull_at(Vector2(100.0, 11.9), 100.0), 0.0)
	assert_between(FieldRide.pull_at(Vector2(100.0, -15.0), 100.0), 0.1, 0.6)
	assert_eq(FieldRide.pull_at(Vector2(100.0, 20.0), 100.0), 1.0)
	assert_eq(FieldRide.pull_at(Vector2(100.0, 0.0), 109.0), 0.0, "a little way back is no matter")
	assert_eq(FieldRide.pull_at(Vector2(100.0, 0.0), 120.0), 1.0, "riding back")


## Whatever the rider does with the handlebar, the bike comes round to the track.
func test_the_bike_is_led_back_to_the_track() -> void:
	var level: Node3D = await _level(STEPPE)
	var ride: FieldRide = _ride_of(level)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "TestBike"
	level.add_child(bike)
	bike.set_physics_process(false)
	for side: float in [-1.0, 1.0]:
		var place: Vector2 = Vector2(120.0, side * 8.0)
		var away: Vector3 = ride.route.way_at(120.0).rotated(Vector3.UP, -side * PI / 2.0)
		bike.rotation.y = atan2(-away.x, -away.z)
		var farthest: float = 0.0
		ride.set(&"_farthest", 0.0)
		for step: int in 400:
			bike.global_position = ride.ground(place)
			ride._lead_home(bike)
			bike.speed = 4.0
			# Steers away from the track all the time.
			var off: float = angle_difference(bike.rotation.y, atan2(-away.x, -away.z))
			bike.rotation.y += bike._turn_step(-clampf(off * 4.0, -1.0, 1.0), STEP)
			var moved: Vector3 = bike.global_position - bike.global_basis.z * bike.speed * STEP
			place = ride.route.project(moved)
			farthest = maxf(farthest, absf(place.y))
		assert_between(farthest, FieldRide.PULLS_FROM, 26.0, "side %.0f" % side)
	bike.queue_free()


func test_the_hunt_goes_over_the_cut() -> void:
	var steppe: Node3D = await _level(STEPPE)
	var old: FieldRide = _ride_of(steppe)
	var player: Player = _player()
	old.seed_of_ride = 9
	player.global_position = old.ground(Vector2(200.0, 0.0))
	old.begin([player])
	old.hunt.holds_back = true
	_go(old, player, 200.0, 4.0, FieldHunt.FULL)
	var was: Vector2 = old.route.project(old.cow.global_position)
	# Her feet follow the ground only in her own physics.
	old.cow.global_position.y = old.ground(was).y
	var hunt: FieldHunt = old.hunt
	old.hand_over()
	steppe.free()
	SeamlessCut.is_crossing = true
	var farm: Node3D = await _level(FARM)
	SeamlessCut.is_crossing = false
	var ride: FieldRide = _ride_of(farm)
	assert_true(ride.is_on)
	assert_eq(ride.hunt, hunt, "the same ride goes on")
	assert_true(ride.cow.visible)
	assert_lt(ride.route.project(ride.cow.global_position).distance_to(was), 1.5, "she runs on where she ran")
	assert_almost_eq(ride.cow.global_position.y, ride.ground(was).y, 0.6, "on the ground")


## Just after the cut the host may still see another player where they were in the steppe, which is deep in the corn on the
## farm's map: she must not come for them there and leave the ride.
func test_the_guard_of_the_farm_leaves_the_ride_alone() -> void:
	var player: Player = _player()
	FieldRide._on_the_way = FieldHunt.new(FieldWaveDraw.new(4))
	FieldRide._was_at = Vector2(220.0, 17.0)
	SeamlessCut.is_crossing = true
	var farm: Node3D = await _level(FARM)
	SeamlessCut.is_crossing = false
	var story: FarmsteadStory = farm.get(&"story") as FarmsteadStory
	player.global_position = Vector3(308.0, 1.6, 253.0)
	story.tick(STEP)
	assert_false((farm.get(&"hunters") as FarmHunters).is_hunting())
	assert_true(_ride_of(farm).is_on)
	# Without the ride she would.
	story._field.stop()
	story.tick(STEP)
	assert_true((farm.get(&"hunters") as FarmHunters).is_hunting())


## Without a ride from the steppe (Continue, a retry on the farm) the field's part does not start.
func test_the_farm_alone_has_no_waves() -> void:
	var farm: Node3D = await _level(FARM)
	assert_false(_ride_of(farm).is_on)
