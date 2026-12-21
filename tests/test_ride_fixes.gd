extends GutTest
## The owner's riverside fixes of 2026-12-21: a bike on a slope slows as a rider does (no wall), bikes bump people on foot
## and each other by the share of momentum, a broken bike tells the player to walk, and Arman waits only for those behind.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DT: float = 1.0 / 60.0


# ---- the slope ------------------------------------------------------------------------------------------------------

func test_a_climb_costs_pace_but_never_stops_the_bike() -> void:
	var top: float = 6.5
	assert_eq(VehicleRules.bike_slope_top(top, 0.0), top, "flat: the usual top speed")
	var ten: float = VehicleRules.bike_slope_top(top, 0.1)
	var twenty: float = VehicleRules.bike_slope_top(top, 0.2)
	assert_between(ten, 3.3, 4.6, "10 %% keeps about 60 %% of the pace (%.2f)" % ten)
	assert_between(twenty, 1.8, 2.6, "20 %% keeps about a third (%.2f)" % twenty)
	assert_eq(VehicleRules.bike_slope_top(top, 0.9), VehicleRules.CLIMB_FLOOR, "the steepest is still ridden")
	assert_gt(VehicleRules.bike_slope_top(top, -0.2), top, "downhill it rolls faster")
	assert_almost_eq(VehicleRules.bike_slope_top(top, -0.5), top * VehicleRules.DOWNHILL_TOP, 0.001)


func test_speed_carries_up_a_ramp_and_fades_without_a_wall() -> void:
	var speed: float = 6.5
	var seconds: float = 0.0
	# Coming at a 15 % ramp at full speed: it fades over seconds, not in a tick.
	while speed > VehicleRules.bike_slope_top(6.5, 0.15) + 0.01 and seconds < 10.0:
		speed = VehicleRules.bike_on_slope(speed, 0.15, 6.5, DT)
		seconds += DT
	assert_between(seconds, 0.6, 3.0, "about a second and a half to settle (%.2f s)" % seconds)
	assert_almost_eq(VehicleRules.bike_on_slope(-4.0, 0.0, 6.5, DT), -4.0, 0.0001, "reverse on the flat is untouched")
	assert_gt(VehicleRules.bike_on_slope(5.0, -0.1, 6.5, DT), 5.0, "gravity adds speed going down")
	assert_eq(VehicleRules.bike_on_slope(0.1, 0.3, 6.5, DT), 0.1, "standing still nothing rolls")


## The real bike on a real 10 % ramp, pedalling: it climbs at a moderate pace instead of stalling.
func test_a_ridden_bike_climbs_a_ramp() -> void:
	var world: Node3D = add_child_autofree(Node3D.new())
	var ramp: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(8.0, 0.4, 80.0)
	shape.shape = box
	ramp.add_child(shape)
	# Rises towards -Z by atan(0.1).
	ramp.rotation.x = atan(0.1)
	world.add_child(ramp)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.max_speed = 6.5
	bike.name = "Bike"
	world.add_child(bike)
	bike.global_position = Vector3(0.0, 1.0, 25.0)
	var rider: Player = PLAYER.instantiate() as Player
	rider.name = "1"
	world.add_child(rider)
	await wait_physics_frames(2)
	bike.seat(rider)
	await wait_physics_frames(20)
	assert_eq(rider.vehicle, bike, "seated")
	Input.action_press(&"move_forward")
	var start: Vector3 = bike.global_position
	await wait_seconds(5.0)
	Input.action_release(&"move_forward")
	var climbed: float = start.z - bike.global_position.z
	assert_gt(bike.slope_rise(), 0.08, "it is on the slope (%.3f)" % bike.slope_rise())
	assert_between(bike.speed, 3.0, 5.2, "moderately slower than the flat 6.5 (%.2f)" % bike.speed)
	assert_gt(climbed, 12.0, "it got well up the hill in 5 s (%.1f m)" % climbed)


# ---- bumps ----------------------------------------------------------------------------------------------------------

func test_the_shares_of_a_hit_follow_the_momentum() -> void:
	var walker: float = RideBump.change(6.0, RideBump.WALKER_MASS, RideBump.RIDER_MASS)
	var rider: float = RideBump.change(6.0, RideBump.RIDER_MASS, RideBump.WALKER_MASS)
	assert_gt(walker, rider, "the lighter body gets the bigger push")
	assert_almost_eq(walker * RideBump.WALKER_MASS, rider * RideBump.RIDER_MASS, 0.01, "momentum is shared evenly")
	assert_gt(RideBump.down_for(walker), 0.0, "a bike at 6 m/s knocks a walker down")
	assert_eq(RideBump.down_for(RideBump.change(2.0, RideBump.WALKER_MASS, RideBump.RIDER_MASS)), 0.0, "a slow bump only pushes")
	assert_almost_eq(RideBump.change(4.0, RideBump.RIDER_MASS, RideBump.RIDER_MASS), 2.6, 0.001, "two bikes share it evenly")
	assert_eq(RideBump.change(-3.0, 70.0, 85.0), 0.0, "moving apart is no hit")
	assert_lte(RideBump.change(500.0, 1.0, 1000.0), RideBump.MAX_CHANGE, "never a crazy push")
	assert_lte(RideBump.down_for(100.0), RideBump.DOWN_MAX)
	var way: Vector3 = RideBump.push_way(Vector3.ZERO, Vector3(0.2, 0.0, -1.0), Vector3.FORWARD)
	assert_almost_eq(way.length(), 1.0, 0.001)
	assert_lt(way.z, -0.9, "pushed on the way the bike went")


## A bike rolls into somebody standing in its way: they are shoved on and fall, the bike slows and rolls past.
func test_a_bike_knocks_a_walker_down_and_slows() -> void:
	var world: Node3D = _flat_world()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	world.add_child(bike)
	bike.global_position = Vector3(0.0, 0.3, 0.0)
	var walkers: Node3D = Node3D.new()
	walkers.name = "Walkers"
	world.add_child(walkers)
	var walker: Player = PLAYER.instantiate() as Player
	walker.name = "1"
	walkers.add_child(walker)
	walker.global_position = Vector3(-0.5, 0.1, -3.2)
	await wait_physics_frames(3)
	# Peer 7 drives, simulated here (no body of its own: in one process this peer's players are all peer 1).
	bike.occupants = [7] as Array[int]
	bike.speed = 6.0
	var before: Vector3 = walker.global_position
	var knocked: bool = false
	for tick: int in 90:
		await wait_physics_frames(1)
		if walker.down_left > 0.0:
			knocked = true
			break
	assert_true(knocked, "the walker is on the ground")
	assert_lt(bike.speed, 6.0, "the bike lost speed in the hit")
	assert_gt(bike.speed, 0.5, "and rolls on, no wall")
	await wait_seconds(0.4)
	assert_gt(before.distance_to(walker.global_position), 0.8, "the walker was pushed away (%.2f m)" % before.distance_to(walker.global_position))
	assert_true((walker.get_node(^"%Stance") as Stance).is_crouched, "lying low, so the others see the fall")
	await wait_seconds(RideBump.DOWN_MAX + 0.5)
	assert_eq(walker.down_left, 0.0, "and gets up again")


## Bike into bike, hard: the one hit is shoved along, its rider thrown off; the one riding in comes off too.
func test_a_hard_hit_between_bikes_throws_both_riders() -> void:
	var world: Node3D = _flat_world()
	var bikes: Array[Vehicle] = []
	var riders: Array[Player] = []
	for index: int in 2:
		var holder: Node3D = Node3D.new()
		holder.name = "Holder%d" % index
		world.add_child(holder)
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike"
		holder.add_child(bike)
		bike.global_position = Vector3(2.5 * index, 0.3, 0.0)
		var rider: Player = PLAYER.instantiate() as Player
		rider.name = "1"
		holder.add_child(rider)
		bikes.append(bike)
		riders.append(rider)
	await wait_physics_frames(3)
	bikes[0].seat(riders[0])
	await wait_physics_frames(3)
	# Only one rider may be the host's own seated player at a time here: the other bike's rider is put on by the list.
	bikes[1].occupants = [1] as Array[int]
	bikes[0].speed = 6.5
	bikes[0]._on_bump(1, bikes[1], 9.0)
	assert_eq(bikes[0].driver(), 0, "the one who rode in went over the bars")
	assert_eq(bikes[1].driver(), 0, "the one hit came off")
	assert_gt(riders[0].down_left, 0.0, "and lies on the ground")
	bikes[0].speed = 6.5
	bikes[0]._on_bump(1, bikes[1], 9.0)
	assert_eq(bikes[1].driver(), 0, "a second report of the same hit changes nothing")


func test_only_the_driver_may_report_a_bump_and_only_near() -> void:
	var world: Node3D = _flat_world()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	world.add_child(bike)
	var walker: Player = PLAYER.instantiate() as Player
	walker.name = "1"
	world.add_child(walker)
	walker.global_position = Vector3(0.0, 0.1, -1.0)
	await wait_physics_frames(3)
	bike._on_bump(7, walker, 8.0)
	assert_eq(walker.down_left, 0.0, "nobody drives it: nothing happens")
	walker.global_position = Vector3(0.0, 0.1, -20.0)
	bike.occupants = [7] as Array[int]
	bike._on_bump(7, walker, 8.0)
	assert_eq(walker.down_left, 0.0, "too far away on the host's screen")


func _flat_world() -> Node3D:
	var world: Node3D = add_child_autofree(Node3D.new())
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 0.4, 60.0)
	shape.shape = box
	shape.position.y = -0.2
	ground.add_child(shape)
	world.add_child(ground)
	return world


# ---- broken bikes ---------------------------------------------------------------------------------------------------

func test_a_broken_bike_says_the_way_on_is_on_foot() -> void:
	var world: Node3D = _flat_world()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	world.add_child(bike)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	world.add_child(player)
	player.global_position = Vector3(0.0, 0.1, 8.0)
	await wait_physics_frames(3)
	var said: Array[String] = []
	player.message_requested.connect(func(key: String) -> void: said.append(key))
	bike.hurt(1000.0)
	assert_true(bike.is_wrecked)
	Vehicle._broken_told_ms = 0
	await wait_physics_frames(30)
	assert_eq(said.size(), 0, "far away: nothing said")
	player.global_position = Vector3(0.5, 0.1, 1.0)
	await wait_physics_frames(30)
	assert_eq(said, ["MSG_BIKES_BROKEN"] as Array[String], "walking up to it")
	bike._on_interacted(player)
	assert_eq(said.size(), 2, "and again on E, which does not lift it")
	assert_null(BikePush.nearest_free(player), "it cannot be walked")
	assert_eq(BikePush.nearest_broken(player), bike)
	assert_eq(bike.driver(), 0)
	TranslationServer.set_locale("ru")
	assert_eq(tr("MSG_BIKES_BROKEN"), "Велосипеды сломаны, идите пешком")
	TranslationServer.set_locale("en")
	assert_ne(tr("MSG_BIKES_BROKEN"), "MSG_BIKES_BROKEN")


# ---- Arman waits only for those behind ------------------------------------------------------------------------------

func test_somebody_ahead_is_never_waited_for() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var route: PackedVector3Array = [Vector3(0, 0, 0), Vector3(0, 0, -100)]
	var team: Array[Player] = []
	for index: int in 3:
		var player: Player = PLAYER.instantiate() as Player
		# The late one is this peer's own player, so being brought (a respawn RPC) reaches it here.
		player.name = "1" if index == 2 else str(index + 10)
		holder.add_child(player)
		team.append(player)
	await wait_physics_frames(1)
	var at: Vector3 = Vector3(0, 0, -50)
	team[0].global_position = Vector3(0, 0, -95)
	team[1].global_position = Vector3(1, 0, -48)
	team[2].global_position = Vector3(0, 0, -10)
	var late: Array[Player] = TeamPatience.behind_on(team, route, 50.0, at, 18.0)
	assert_eq(late, [team[2]] as Array[Player], "only the one behind is late; far ahead is not")
	team[2].global_position = Vector3(0, 0, -40)
	assert_eq(TeamPatience.behind_on(team, route, 50.0, at, 18.0).size(), 0, "everybody behind is near")
	var patience: TeamPatience = TeamPatience.new()
	team[2].global_position = Vector3(0, 0, -10)
	assert_false(patience.is_ready_on(team, route, 50.0, at, 18.0, 1.0))
	patience.waited = TeamPatience.SECONDS
	assert_true(patience.is_ready_on(team, route, 50.0, at, 18.0, 1.0), "after the wait the late one is brought")
	assert_lt(team[2].global_position.distance_to(team[1].global_position), 3.0, "to the one beside him, not the one far ahead")


## (Found by the QA review.) Knocked down, then straight onto a bike: the "down" time freezes while riding, the view stays rolled on the bike.
func test_a_knocked_player_who_mounts_rides_upright() -> void:
	var world: Node3D = _flat_world()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	world.add_child(bike)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	world.add_child(player)
	player.global_position = Vector3(1.0, 0.1, 0.0)
	await wait_physics_frames(3)
	player.knock.rpc_id(1, Vector3.ZERO, 3.0)
	assert_gt(player.down_left, 2.9, "knocked")
	bike._on_interacted(player)
	await wait_physics_frames(10)
	assert_eq(player.vehicle, bike, "mounted while lying on the ground")
	await wait_seconds(4.0)
	var head: Node3D = player.get(&"_head") as Node3D
	gut.p("down_left after 4 s riding: %.2f, head roll: %.3f" % [player.down_left, head.global_rotation.z])
	assert_eq(player.down_left, 0.0, "down time should have run out (it froze while riding)")
	assert_almost_eq(head.global_rotation.z, 0.0, 0.05, "the rider's view should not be rolled")


## (Found by the QA review.) A driver's word on `closing` is not checked against the bike's real speed: a parked bike knocks a friend down hard.
func test_a_standing_bike_cannot_claim_a_hard_hit() -> void:
	var world: Node3D = _flat_world()
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	world.add_child(bike)
	var walker: Player = PLAYER.instantiate() as Player
	walker.name = "1"
	world.add_child(walker)
	walker.global_position = Vector3(0.0, 0.1, -2.0)
	await wait_physics_frames(3)
	bike.occupants = [7] as Array[int]
	bike.speed = 0.0
	bike._on_bump(7, walker, 1000.0)
	gut.p("down %.2f velocity %s" % [walker.down_left, walker.velocity])
	assert_eq(walker.down_left, 0.0, "a standing bike should not knock anyone down")
