extends GutTest
## Chapter 1, the chase from the bikes (owner, 2026-12-22): she comes when the last of them is on a bike, the lamps burst
## over her, full speed stays just ahead of her and whoever dawdles, walks or stops is hers after a warning; near the herd she is gone, climbs out behind it
## with her claws grown, throws the cows aside with physics, "turn right" shows; a retry puts everything back.

## What a player does on foot (m/s): player.gd.
const WALK_SPEED: float = 3.74
const RUN_SPEED: float = 5.2

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	await wait_seconds(0.4)


func _story() -> SteppeStory:
	return _level.get(&"story") as SteppeStory


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)


func _player_at(at: Vector3, peer: int = 1) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = str(peer)
	player.set_multiplayer_authority(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


func _tick(story: SteppeStory, seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		story.tick(0.05)


func _bike_near(at: Vector3) -> Vehicle:
	var best: Vehicle = null
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if best == null or bike.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = bike
	return best


## On the road after the tape, on a bike.
func _riding(story: SteppeStory, at: Vector3) -> Player:
	var player: Player = _player_at(at + Vector3(0.0, 0.4, 0.0))
	await wait_physics_frames(4)
	story.set_physics_process(false)
	story.enter_walk_for_test()
	var bike: Vehicle = _bike_near(at)
	bike.global_position = at + Vector3(0.0, 0.3, 0.0)
	bike.seat(player)
	await wait_physics_frames(2)
	return player


func test_she_comes_only_when_the_last_of_them_is_on_a_bike() -> void:
	var story: SteppeStory = _story()
	var player: Player = _player_at(_mark("marker_bikes_parked") + Vector3(0.0, 0.4, 3.0))
	await wait_physics_frames(4)
	story.set_physics_process(false)
	story.enter_walk_for_test()
	_tick(story, 0.2)
	assert_false(story.chase.is_on(), "on foot she stays where she stands")
	_bike_near(player.global_position).seat(player)
	await wait_physics_frames(2)
	_tick(story, 0.1)
	assert_true(story.chase.is_on(), "the last one is on a bike: she comes")
	assert_eq(story.chase.phase, SteppeChase.Phase.ROAD)
	assert_true(story.cow.visible)
	assert_eq(story.cow.mode, N1Zorka.Mode.DRIVE, "she runs")
	assert_almost_eq(story.get(&"_retry_at") as Vector3, _mark("marker_group_wait"), Vector3.ONE * 0.01, "a catch starts again at the bikes")


func test_full_speed_gets_away_and_a_slow_one_is_hers() -> void:
	var chase: SteppeChase = _story().chase
	var full: float = SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	assert_almost_eq(chase.pace_for(full, SteppeChase.GAP, 0.0), full, 0.01, "at her gap she runs as fast as they ride")
	for gap: float in [3.0, 6.0, 8.0]:
		assert_lt(chase.pace_for(full, gap, 0.0), full - 0.3, "%.0f m: full speed gets away" % gap)
		assert_gt(chase.pace_for(full * 0.8, gap, 0.0), full * 0.8 + 0.5, "%.0f m: 80 %% does not" % gap)
		assert_gt(chase.pace_for(RUN_SPEED, gap, 0.0), RUN_SPEED + 0.5, "%.0f m: nor on foot" % gap)
	assert_lt(chase.pace_for(3.5, 5.0, 0.0, true), SteppeChase.PACE, "off the track in the corn she is slowed as well")
	assert_gt(chase.pace_for(full, 30.0, 0.0), full + 5.0, "far behind she closes up fast")
	assert_lte(chase.pace_for(20.0, 40.0, 0.0), SteppeChase.TOP_SPEED)
	assert_eq(chase.pace_for(0.0, 4.0, SteppeChase.STOP_GRACE), SteppeChase.LUNGE_SPEED, "whoever stops is run down")


## How long somebody lasts who goes at a steady speed from the moment she is at her gap (inf: for good).
func _lasts(speed: float) -> float:
	var chase: SteppeChase = _story().chase
	var gap: float = SteppeChase.GAP
	var warned: float = -1.0
	for step: int in 1200:
		gap -= (chase.pace_for(speed, gap, 0.0) - speed) * 0.05
		if gap < SteppeChase.WARN_AT and warned < 0.0:
			warned = step * 0.05
		if gap < SteppeChase.CATCH_REACH:
			assert_gte(step * 0.05 - warned, SteppeChase.WARN_SECONDS, "%.1f m/s: warned in time" % speed)
			return step * 0.05
	return INF


func test_how_long_the_slow_ones_last() -> void:
	var full: float = SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	gut.p("caught after: 100 %% %.1f s, 90 %% %.1f s, 80 %% %.1f s, 60 %% %.1f s, walking %.1f s" % [
		_lasts(full), _lasts(full * 0.9), _lasts(full * 0.8), _lasts(full * 0.6), _lasts(WALK_SPEED)])
	assert_eq(_lasts(full), INF)
	assert_between(_lasts(full * 0.8), 6.0, 20.0)
	assert_between(_lasts(full * 0.6), 2.0, 8.0)


func test_one_who_stops_is_warned_and_then_hers() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, _mark("marker_bikes_parked") + Vector3(30.0, 0.0, 0.0))
	_tick(story, 0.1)
	story.cow.global_position = player.global_position + Vector3(-6.0, 0.0, 0.0)
	var caught: Array[Player] = []
	story.chase.caught.connect(func(who: Player) -> void: caught.append(who))
	for step: int in 80:
		story.tick(0.05)
		if step * 0.05 < SteppeChase.WARN_SECONDS - 0.1:
			assert_true(caught.is_empty(), "not before the warning has been out for a moment")
		story.cow.advance(0.05)
		if not caught.is_empty():
			break
	assert_eq(caught.size(), 1, "the bike stood still: she has him")
	assert_null(Vehicle.of_peer(1, get_tree()), "and off the bike")


func test_the_lamps_burst_as_she_runs_under_them() -> void:
	var story: SteppeStory = _story()
	assert_gt(story.chase.lamp_count(), 5, "the road has its lamps")
	var player: Player = await _riding(story, Vector3(196.0, 7.0, -3.3))
	_tick(story, 0.1)
	assert_eq(story.chase.lamps_burst, 0, "the one she stands under has burst before, as she showed herself")
	assert_true(story.lamps.out.has(story.lamps.nearest_to(_mark("marker_cow_stage4").x)))
	story.cow.global_position = Vector3(214.0, story.cow.global_position.y, -3.4)
	story.chase.tick(0.05, [player])
	assert_eq(story.chase.lamps_burst, 1, "the lamp over her")
	await wait_seconds(0.4)
	var dark: int = 0
	for node: Node in (_level.get(&"steppe") as Node3D).find_children("light_s_l3_*", "Node3D", true, false):
		if absf((node as Node3D).global_position.x - 214.0) < 5.0:
			for light: Node in node.find_children("*", "Light3D", true, false):
				dark += 0 if (light as Light3D).visible else 1
			for shine: String in ["Halo", "Cone"]:
				assert_false((node.find_child(shine, true, false) as Node3D).is_visible_in_tree(), "its %s is gone too" % shine)
	assert_eq(dark, 1, "is dark")
	story.chase.reset()
	for node: Node in (_level.get(&"steppe") as Node3D).find_children("Halo", "Node3D", true, false):
		# Some of them flicker by themselves.
		if not String(node.get_path()).contains("flicker"):
			assert_true((node as Node3D).is_visible_in_tree(), "a retry lights them all again, %s" % node.get_path())


## At the herd she leaps over their heads, high enough for anybody on the road, comes down among the cows, tears at them for
## a moment and then runs at the team.
func test_at_the_herd_she_leaps_over_them_and_comes_back_at_them() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, Vector3(250.0, 7.2, -5.0))
	_tick(story, 0.1)
	watch_signals(story.chase)
	player.global_position = Vector3(story.chase.burst_from + 1.0, 7.2, -5.0)
	story.cow.global_position = player.global_position + Vector3(-SteppeChase.GAP, 0.0, 0.0)
	story.chase.tick(0.05, [player])
	assert_eq(story.chase.phase, SteppeChase.Phase.JUMP)
	assert_signal_emitted(story.chase, "jumped")
	var from: Vector3 = story.chase._jump_from
	for ahead: float in [0.0, 10.0, 25.0]:
		var over: float = (player.global_position.x + ahead - from.x) / (story.chase.lands_at.x - from.x)
		assert_gt(SteppeChase.arc(from, story.chase.lands_at, over).y - 6.6, 3.5, "over a rider %.0f m further on" % ahead)
	for step: int in 60:
		if story.chase.phase != SteppeChase.Phase.JUMP:
			break
		story.chase.tick(0.05, [player])
	assert_signal_emitted(story.chase, "landed")
	assert_lt(story.cow.global_position.distance_to(story.chase.lands_at), 2.5, "among the herd")
	assert_gt(story.chase.lands_at.x - story.chase.turn.x, 25.0, "there is room to turn off before her")
	assert_eq(story.cow.leg_length, Zorka.GIANT_LEGS)
	assert_gt(story.chase.lamps_burst, 2, "nearly every lamp there bursts")
	assert_lt(story.chase.lamps_burst, story.chase.lamp_count())
	assert_gt((-story.cow.global_basis.z).dot((player.global_position - story.cow.global_position).normalized()), 0.7, "turned to them")
	story.chase.tick(SteppeChase.LAND_SECONDS + 0.05, [player])
	assert_true(story.cow.is_in_tentacle_form())
	assert_eq(story.chase.phase, SteppeChase.Phase.RUN, "and she comes for them")


func test_the_cows_in_her_way_fly_aside_and_get_up_where_they_fell() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, Vector3(300.0, 6.9, -3.0))
	_tick(story, 0.1)
	var one: HerdCow = story.herd[0]
	var home: Vector3 = one.global_position
	story.cow.global_position = home + Vector3(3.0, 0.0, 0.0)
	story.cow.rotation.y = PI / 2.0
	var flung: HerdCow = story.scatter.scatter_around()
	assert_eq(flung, one, "the cow at her legs")
	assert_true(one.get_parent() is RigidBody3D, "flies as a body")
	assert_gt(story.scatter.shied, 0, "the others shy")
	await wait_seconds(0.5)
	assert_gt(one.global_position.distance_to(home), 1.5, "it is thrown")
	await wait_seconds(HerdScatter.FLIGHT_SECONDS)
	assert_false(one.get_parent() is RigidBody3D, "down: the host's pose for every peer")
	assert_gt(one.global_position.distance_to(home), 2.0, "away from where it stood")
	await wait_seconds(HerdScatter.LIE_SECONDS + HerdScatter.GET_UP_SECONDS + 0.3)
	assert_gt(one.global_basis.y.dot(Vector3.UP), 0.95, "on its legs again")
	assert_not_null(player)


func test_a_retry_puts_back_the_bikes_the_herd_the_lamps_and_her_own_legs() -> void:
	var story: SteppeStory = _story()
	var homes: Dictionary[HerdCow, Vector3] = {}
	for one: HerdCow in story.herd:
		homes[one] = one.global_position
	var player: Player = await _riding(story, Vector3(196.0, 7.0, -3.3))
	_tick(story, 0.1)
	story.cow.global_position = Vector3(180.0, story.cow.global_position.y, -3.4)
	story.chase.tick(0.05, [player])
	story.scatter._toss(0, Vector3(6.0, 4.0, 0.0), Vector3(0.0, 0.0, 3.0))
	story.clues.show_clues()
	story.clues.free_camera()
	story.clues.item.take(player)
	story.cow.set_leg_length(Zorka.GIANT_LEGS)
	story.cow.global_position = player.global_position + Vector3(-1.0, 0.0, 0.0)
	story.chase.tick(SteppeChase.WARN_SECONDS, [player])
	assert_true(story.get(&"_restarting"), "solo, a catch starts again")
	await wait_seconds(SteppeStory.RETRY_AFTER + 0.4)
	assert_eq(story.chase.phase, SteppeChase.Phase.READY)
	assert_eq(story.phase, SteppeStory.Phase.WALK)
	assert_eq(story.cow.leg_length, Zorka.GIANT_LEGS, "she stands under her lamp again, grown")
	assert_eq(story.clues.item.holder_id, 1, "Arman's camera is not lost by it")
	assert_eq(story.chase.lamps_burst, 0)
	for one: HerdCow in story.herd:
		assert_almost_eq(one.global_position, homes[one], Vector3.ONE * 0.01, str(one.name))
	var parked: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		parked += 1 if bike.global_position.distance_to(_mark("marker_bikes_parked")) < 18.0 else 0
		assert_gt(bike.global_position.distance_to(player.global_position), 2.0, "%s not on top of the player" % bike.name)
	assert_eq(parked, 1, "the bike is back at the parking place, one for the one who plays")


## Every second cow she throws is dead: it stays down, for a peer who joins as well, until a retry.
func test_some_of_the_cows_she_throws_stay_dead() -> void:
	var story: SteppeStory = _story()
	story.scatter.remember()
	var one: HerdCow = story.herd[2]
	var lying: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), one.global_position + Vector3(0.0, 0.4, 3.0))
	story.scatter._land(2, lying, true)
	await wait_seconds(0.3)
	assert_true(story.scatter.dead.has(2))
	assert_lt(one.global_basis.y.dot(Vector3.UP), 0.5, "on its side")
	assert_eq(one.process_mode, Node.PROCESS_MODE_DISABLED, "nothing of it moves")
	story.scatter.reset()
	assert_true(story.scatter.dead.is_empty())
	assert_gt(one.global_basis.y.dot(Vector3.UP), 0.95, "a retry: it stands again")
	assert_eq(one.process_mode, Node.PROCESS_MODE_INHERIT)


## Three or four of them, one is caught and dies: the others ride on, and so does she.
func test_after_a_kill_the_team_survives_the_chase_goes_on() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, Vector3(196.0, 7.0, -3.3))
	_tick(story, 0.1)
	story.chase._catch(player)
	assert_eq(story.chase.phase, SteppeChase.Phase.HELD)
	assert_true(story.chase.is_on(), "held over the body: the old road logic stays out of it")
	story.chase.resume()
	assert_eq(story.chase.phase, SteppeChase.Phase.ROAD, "and on as she was")


## One of them is caught while others live: that one dies, Arman's camera passes on, and nobody waits for the dead; they
## ride again from the first of the corn.
func test_the_dead_one_stays_behind_and_the_living_ride_on_with_the_camera() -> void:
	var deaths: DeathDirector = DeathDirector.new()
	add_child_autofree(deaths)
	var story: SteppeStory = _story()
	var rider: Player = await _riding(story, Vector3(210.0, 7.0, -3.3))
	var victim: Player = _player_at(Vector3(196.0, 7.0, -3.3), 2)
	_player_at(Vector3(212.0, 7.0, -1.0), 3)
	await wait_physics_frames(3)
	story.clues.show_clues()
	story.clues.free_camera()
	story.clues.item.take(victim)
	assert_eq(story.clues.item.holder_id, 2)
	story.phase_time = SteppeStory.HEAD_START
	_tick(story, 0.1)
	assert_true(story.chase.is_on())
	story.chase._catch(victim)
	assert_true(victim.is_dead)
	assert_false(story.get(&"_restarting"), "nobody starts again")
	assert_ne(story.clues.item.holder_id, 2, "the camera is not left with the dead one")
	assert_ne(story.clues.item.holder_id, 0)
	story.chase.resume()
	_tick(story, 0.1)
	assert_ne(story.chase.prey, victim, "she goes on after the living")
	story.phase = SteppeStory.Phase.FIELD
	var mark: Vector3 = _mark("path_field_guide_20")
	for other: Player in SteppeStory.living(Graybox.players(get_tree())):
		other.global_position = mark + Vector3.UP * 0.5
		var bike: Vehicle = Vehicle.of_peer(other.get_multiplayer_authority(), get_tree())
		if bike != null:
			bike.global_position = mark + Vector3.UP * 0.2
	story.chase.end()
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.FIELD, "not while she hunts them")
	await wait_physics_frames(4)
	assert_false(victim.is_dead, "the first of the corn is a checkpoint: the dead one gets up there")
	var saddle: Vehicle = Vehicle.of_peer(2, get_tree())
	assert_not_null(saddle, "in a saddle, not on foot on the road")
	if saddle != null:
		assert_gt(story.field.route.project(saddle.global_position).x, SteppeStory.CUT_LAST, "behind the last of the others")
		# Nobody is at the other end of this peer, who would go there themselves.
		victim.global_position = saddle.global_position
	_she_has_gone(story, SteppeStory.living(Graybox.players(get_tree())))
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.DONE, "and nobody waits for them before the farm")
	assert_not_null(rider)


## A bike was wrecked: the last whole bike taken is enough.
func test_with_a_wrecked_bike_the_riders_there_are_count() -> void:
	var story: SteppeStory = _story()
	var rider: Player = _player_at(_mark("marker_bikes_parked") + Vector3(0.0, 0.4, 3.0))
	var walker: Player = _player_at(_mark("marker_bikes_parked") + Vector3(0.0, 0.4, 6.0), 2)
	await wait_physics_frames(4)
	TeamBikes.of(story.get_parent()).settle(true)
	_bike_near(rider.global_position).seat(rider)
	await wait_physics_frames(2)
	assert_false(SteppeChase.all_riding([rider, walker] as Array[Player], get_tree()), "a whole bike stands free")
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if not bike.carries(1):
			bike.hurt(1000.0)
	await wait_physics_frames(2)
	assert_true(SteppeChase.all_riding([rider, walker] as Array[Player], get_tree()), "no whole bike is left for the other")


## A cow ahead of her on her line is not shied off from 12 m: it waits for her legs and flies.
func test_a_cow_in_her_way_is_thrown_not_shied() -> void:
	var story: SteppeStory = _story()
	await _riding(story, Vector3(300.0, 6.9, -3.0))
	_tick(story, 0.1)
	var one: HerdCow = story.herd[0]
	story.cow.rotation.y = PI / 2.0
	story.cow.global_position = one.global_position + Vector3(10.0, 0.0, 0.0)
	story.scatter.scatter_around()
	assert_true(one.visible and not one.get_parent() is RigidBody3D, "ahead on her line at 10 m: left standing")
	story.cow.global_position = one.global_position + Vector3(4.0, 0.0, 0.0)
	assert_eq(story.scatter.scatter_around(), one, "thrown when her legs reach it")


func test_a_bike_left_on_the_road_and_the_rails_do_not_hold_her_up() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, Vector3(210.0, 7.0, -3.3))
	# The bike of somebody who has just left the game: nobody has seen to it yet.
	var bikes: TeamBikes = TeamBikes.of(story.get_parent())
	bikes.set_physics_process(false)
	bikes._apply_used(3)
	var left: Vehicle = story.get_parent().get_node(^"Bike1") as Vehicle
	assert_not_null(left)
	left.global_position = Vector3(186.0, 6.9, -3.4)
	_tick(story, 0.1)
	story.cow.global_position = Vector3(180.0, story.cow.global_position.y, -3.4)
	assert_has(story.cow.get_collision_exceptions(), left)
	assert_has(Vehicle.of_peer(1, get_tree()).get_collision_exceptions(), left, "nor does it hold up a rider")
	for step: int in 90:
		await wait_physics_frames(1)
	assert_gt(story.cow.global_position.x, 189.0, "through the bike")
	assert_not_null(player)


## The bot, 2026-12-23: a rider who got up speed with her beside him rammed her, and she stood stunned while he rode off.
func test_a_bike_that_brushes_her_does_not_stun_her() -> void:
	var story: SteppeStory = _story()
	await _riding(story, Vector3(196.0, 7.0, -3.3))
	_tick(story, 0.2)
	assert_true(story.chase.is_on())
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	bike.speed = Vehicle.RAM_SPEED + 0.5
	story.cow.global_position = bike.global_position + Vector3(-1.5, 0.0, 0.0)
	bike._ram_monsters(0.1)
	assert_ne(story.cow.state, Zorka.State.STUNNED, "she comes on")
	story.chase.end()
	bike._ram_monsters(0.1)
	assert_eq(story.cow.state, Zorka.State.STUNNED, "outside the chase a bike still counts")


## At the turn a slip of a second does not bring the lunge on, standing there does.
func test_a_slip_at_the_turn_is_forgiven_a_stop_is_not() -> void:
	var story: SteppeStory = _story()
	await _riding(story, Vector3(196.0, 7.0, -3.3))
	_tick(story, 0.2)
	var chase: SteppeChase = story.chase
	Vehicle.of_peer(1, get_tree()).speed = 0.0
	chase.phase = SteppeChase.Phase.RUN
	chase.run_time = 0.0
	var fastest: float = 0.0
	for step: int in 22:
		story.cow.global_position = chase.prey.global_position + Vector3(-15.0, 0.0, 0.0)
		_tick(story, 0.05)
		fastest = maxf(fastest, story.cow.drive_speed)
	assert_lt(fastest, SteppeChase.LUNGE_SPEED, "a slip")
	for step: int in 22:
		_tick(story, 0.05)
		fastest = maxf(fastest, story.cow.drive_speed)
	assert_eq(fastest, SteppeChase.LUNGE_SPEED, "standing")


func test_past_the_edge_of_the_corn_beside_the_marker_counts_as_in_it() -> void:
	var story: SteppeStory = _story()
	var player: Player = await _riding(story, Vector3(196.0, 7.0, -3.3))
	player.global_position = _mark("trigger_field_enter") + Vector3(9.0, 0.5, 1.0)
	_tick(story, 0.1)
	assert_eq(story.phase, SteppeStory.Phase.FIELD)


## The farm's level waits for the one still at the beginning of the corn.
func test_the_farm_begins_when_the_last_of_the_living_is_far_enough() -> void:
	var story: SteppeStory = _story()
	await _riding(story, _mark("path_field_guide_04"))
	var first: Player = _player_at(_mark("path_field_guide_20") + Vector3.UP * 0.4, 2)
	await wait_physics_frames(2)
	story.phase = SteppeStory.Phase.FIELD
	_she_has_gone(story, Graybox.players(get_tree()))
	_tick(story, 1.0)
	assert_eq(story.phase, SteppeStory.Phase.FIELD, "one is missing")
	var rider: Player = Graybox.players(get_tree()).filter(func(player: Player) -> bool: return player != first)[0]
	rider.global_position = _mark("path_field_guide_20") + Vector3(2.0, 0.4, 0.0)
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.DONE)

## They are through the hunt in the corn: she has gone after the whistle (`FieldHunt`).
static func _she_has_gone(story: SteppeStory, team: Array[Player]) -> void:
	story.field.begin(team)
	story.field.hunt._enter(FieldHunt.Act.LULL)
	story.field.hunt.is_away = true
