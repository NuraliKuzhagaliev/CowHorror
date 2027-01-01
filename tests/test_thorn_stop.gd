extends GutTest
## Chapter 1, the thorns on the steppe road (`ThornStop`): every bike that rolls over them has flat tyres, the repair
## needs tape in the team, nobody is ever stuck without it, and the tape is used up at the end.

var _level: Node3D
var _story: SteppeStory
var _thorns: ThornStop


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_thorns = _story.thorns
	await wait_physics_frames(4)


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)


func _player_at(at: Vector3, peer: int = 1) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = str(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


## Two of them, and a bike for each (TeamBikes).
func _two_come() -> void:
	for peer: int in [1, 2]:
		_player_at(_mark("marker_group_wait") + Vector3(peer, 0.3, 0.0), peer).set_physics_process(false)
	TeamBikes.of(_level).settle()


func test_a_bike_over_the_thorns_is_flat_and_one_before_them_is_whole() -> void:
	_two_come()
	var bikes: Array[Vehicle] = _thorns.bikes()
	assert_eq(bikes.size(), 2)
	bikes[0].global_position = _mark("trigger_thorns") + Vector3(4.0, 0.3, 0.0)
	bikes[1].global_position = _mark("trigger_thorns") + Vector3(-4.0, 0.3, 0.0)
	_thorns.watch()
	assert_true(bikes[0].tyres.is_flat())
	assert_false(bikes[1].tyres.is_flat())


func test_a_team_that_left_its_bikes_behind_finds_them_here() -> void:
	_two_come()
	_thorns.begin(2)
	await wait_physics_frames(2)
	assert_eq(_thorns.bikes_here().size(), 2, "one for each of them")
	assert_true(_thorns.bikes_here().all(func(bike: Vehicle) -> bool: return bike.tyres.is_flat()))
	var pair: Array[Vehicle] = _thorns.bikes_here()
	assert_gt(pair[0].global_position.distance_to(pair[1].global_position), 0.9, "not one on top of the other")
	assert_false(_thorns.is_mended(2))
	for bike: Vehicle in pair:
		bike.tyres.set_to(BikeTyres.State.MENDED)
	assert_true(_thorns.is_mended(2))


func test_without_tape_a_spare_roll_lies_there_and_again_when_it_is_lost() -> void:
	var player: Player = _player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	var team: Array[Player] = [player]
	watch_signals(_thorns)
	_thorns.begin(1)
	assert_false(_thorns.may_mend(player), "nobody has tape")
	_thorns.tick(0.1, team)
	assert_signal_emit_count(_thorns, "spare_given", 1)
	assert_false(_thorns.spare.dormant)
	assert_lt(_thorns.spare.global_position.distance_to(_mark("marker_bikes_parked")), 5.0)
	_thorns.tick(ThornStop.LOOK_EVERY + 0.1, team)
	assert_signal_emit_count(_thorns, "spare_given", 1, "it lies there: no second one")
	_thorns.spare.global_position += Vector3(0.0, 0.0, -60.0)
	_thorns.tick(ThornStop.LOOK_EVERY + 0.1, team)
	assert_signal_emit_count(_thorns, "spare_given", 2, "lost in the river: another")


func test_the_tape_is_used_up_when_the_bikes_ride_again() -> void:
	var player: Player = _player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	var team: Array[Player] = [player]
	_thorns.begin(1)
	var roll: WorldItem = Graybox.item(_level, "TeamTape", ThornStop.TAPE, player.global_position)
	await wait_physics_frames(1)
	roll.take(player)
	await wait_physics_frames(1)
	assert_true(_thorns.may_mend(player), "with tape in the team")
	_thorns.tick(0.1, team)
	assert_true(_thorns.spare.dormant, "and then no spare")
	_thorns.finish(team)
	await wait_physics_frames(1)
	assert_false(ThornStop.has_tape(team), "used up")
	assert_true(_thorns.bikes_here().all(func(bike: Vehicle) -> bool: return not bike.tyres.is_flat()))
	_thorns.watch()
	assert_true(_thorns.bikes().all(func(bike: Vehicle) -> bool: return not bike.tyres.is_flat()), "the branches do nothing any more")


func test_arman_leaves_his_own_as_it_is() -> void:
	_thorns.begin(1)
	_thorns.tick(30.0, [] as Array[Player])
	assert_eq(_thorns.friend.tyres, HeroBike.Tyres.FLAT)


## Rolling out over the thorns nobody can begin yet: he must be on his way first.
func test_nobody_mends_before_everybody_has_stopped() -> void:
	var player: Player = _player_at(_mark("marker_group_wait") + Vector3.UP * 0.3)
	var bike: Vehicle = _thorns.bikes()[0]
	bike.global_position = _mark("trigger_thorns") + Vector3(4.0, 0.3, 0.0)
	_thorns.watch()
	var roll: WorldItem = Graybox.item(_level, "TeamTape", ThornStop.TAPE, player.global_position)
	await wait_physics_frames(1)
	roll.take(player)
	await wait_physics_frames(1)
	assert_true(bike.tyres.is_flat())
	assert_false(bike.tyres.check(player), "not yet")
	_thorns.begin(1)
	assert_true(bike.tyres.check(player))
