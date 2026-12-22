extends GutTest
## Dying, doom and the dead's hearing.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _director: DeathDirector
var _players: Array[Player] = []


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_director = add_child_autofree(DeathDirector.new())
	_players.clear()


func _team(size: int) -> void:
	for i: int in size:
		var player: Player = PLAYER.instantiate()
		player.name = str(i + 1)
		player.position = Vector3(i * 1.0, 0.05, 0.0)
		add_child_autofree(player)
		_players.append(player)
	await wait_physics_frames(2)


func test_the_doom_threshold_is_half_the_team() -> void:
	assert_eq(DeathDirector.doom_threshold(1), 1)
	assert_eq(DeathDirector.doom_threshold(2), 1)
	assert_eq(DeathDirector.doom_threshold(3), 2)
	assert_eq(DeathDirector.doom_threshold(4), 2)


func test_the_last_living_player_goes_on_when_a_partner_leaves() -> void:
	await _team(1)
	watch_signals(_director)
	_director._on_peer_left(2)
	await wait_seconds(0.7)
	assert_signal_not_emitted(_director, "restart_requested", "nobody died: no way back to the checkpoint")


func test_a_dead_player_is_out_of_the_way() -> void:
	await _team(2)
	_director.kill(1)
	assert_true(_players[0].is_dead)
	assert_eq(_players[0].collision_layer, 0)
	assert_false((_players[0].get_node(^"%Body") as Node3D).visible)
	assert_false(_players[1].is_dead)


func test_two_players_one_death_is_doom() -> void:
	await _team(2)
	watch_signals(_director)
	_director.kill(2)
	assert_true(_director.is_doomed)
	assert_signal_emitted_with_parameters(_director, "doom_changed", [true])


func test_four_players_need_two_deaths() -> void:
	await _team(4)
	_director.kill(1)
	assert_false(_director.is_doomed)
	_director.kill(2)
	assert_true(_director.is_doomed)


func test_doom_ends_with_everyone_dead_and_a_restart() -> void:
	await _team(2)
	watch_signals(_director)
	_director.kill(1)
	await wait_seconds(DeathDirector.DOOM_SECONDS + DeathDirector.FADE_SECONDS + 0.5)
	assert_eq(_director.dead_count(), 2)
	assert_signal_emitted(_director, "restart_requested")


func test_reaching_a_checkpoint_in_time_saves_everyone() -> void:
	await _team(2)
	_director.kill(1)
	assert_true(_director.is_doomed)
	_director.on_checkpoint(Vector3(5.0, 0.0, 0.0))
	assert_false(_director.is_doomed)
	assert_eq(_director.dead_count(), 0)
	await wait_seconds(DeathDirector.DOOM_SECONDS + 1.0)
	assert_eq(_director.dead_count(), 0, "the cancelled doom does not strike later")


func test_a_dead_player_drops_what_they_carried() -> void:
	await _team(2)
	var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	item.data = load("res://game/items/data/stone.tres") as ItemData
	item.position = Vector3(0.0, 0.2, -1.0)
	add_child_autofree(item)
	await wait_physics_frames(2)
	_players[0].inventory.pick_up(item)
	_director.kill(1)
	assert_eq(item.state, WorldItem.State.IN_WORLD)


func test_the_dead_watch_the_living_and_can_switch() -> void:
	await _team(3)
	_director.kill(1)
	var first: Player = _players[0].spectator.target()
	assert_not_null(first)
	assert_ne(first, _players[0])
	_players[0].spectator._index += 1
	assert_ne(_players[0].spectator.target(), first)


func test_nobody_to_watch_when_all_are_dead() -> void:
	await _team(2)
	_director.kill(1)
	_director.kill(2)
	assert_null(_players[0].spectator.target())


func test_who_hears_whom() -> void:
	assert_true(VoiceChat.can_hear(false, false))
	assert_false(VoiceChat.can_hear(true, false), "the living never hear the dead")
	assert_true(VoiceChat.can_hear(false, true), "the dead hear everybody")
	assert_true(VoiceChat.can_hear(true, true))


func test_a_reload_revives_the_dead_and_stops_the_doom() -> void:
	await _team(2)
	_director.kill(2)
	assert_true(_director.is_doomed)
	_director.reset()
	assert_false(_director.is_doomed)
	assert_eq(_director.dead_count(), 0)
	await wait_seconds(DeathDirector.DOOM_SECONDS + 1.0)
	assert_eq(_director.dead_count(), 0)


func test_the_dead_cannot_fire_or_throw() -> void:
	await _team(2)
	_director.kill(1)
	var gun: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	gun.data = load("res://game/items/data/flare_pistol.tres") as ItemData
	gun.position = Vector3(0.0, 0.2, -1.0)
	add_child_autofree(gun)
	await wait_physics_frames(2)
	_players[0].inventory._request_take_out.rpc_id(1, String(gun.get_path()))
	assert_false(_players[0].inventory._is_from_owner(), "a dead player is not served")


func test_only_a_thrown_firecracker_is_lit() -> void:
	await _team(1)
	var cracker: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	cracker.data = load("res://game/items/data/firecrackers.tres") as ItemData
	cracker.position = Vector3(3.0, 0.3, 3.0)
	add_child_autofree(cracker)
	await wait_physics_frames(2)
	cracker.release(Vector3(3.0, 0.3, 3.0), Vector3.ZERO)
	await wait_seconds(2.5)
	assert_eq(cracker.state, WorldItem.State.IN_WORLD, "dropping does not light the fuse")
