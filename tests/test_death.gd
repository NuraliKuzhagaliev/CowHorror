extends GutTest
## Dying (the dead wait for the next checkpoint; only a team with nobody left goes back, 2026-12-22) and their hearing.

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


func test_only_the_death_of_everybody_is_too_many() -> void:
	for size: int in [1, 2, 3, 4]:
		assert_eq(DeathDirector.doom_threshold(size), size)


func test_the_team_plays_on_while_one_is_alive() -> void:
	await _team(4)
	watch_signals(_director)
	for peer: int in [1, 2, 3]:
		_director.kill(peer)
		assert_false(_director.is_going_back(), "%d dead of four" % peer)
	await wait_seconds(DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS + 0.3)
	assert_signal_not_emitted(_director, "restart_requested")
	assert_eq(_director.dead_count(), 3)


func test_the_next_checkpoint_raises_the_dead_and_the_save_counts() -> void:
	await _team(3)
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	watch_signals(service)
	_director.kill(1)
	service.reach(self, "cp1_3", Vector3.ZERO, 0)
	assert_signal_emitted(service, "reached")
	_director.on_checkpoint(Vector3(5.0, 0.0, 0.0))
	assert_eq(_director.dead_count(), 0)
	assert_eq(_players[0].collision_layer, Player.PLAYER_LAYER | Player.BODY_LAYER)


func test_whoever_gets_up_has_their_flashlight_back_and_the_friends_heard_of_it() -> void:
	await _team(2)
	watch_signals(_director)
	var torch: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	torch.data = load("res://game/items/data/flashlight.tres") as ItemData
	add_child_autofree(torch)
	_players[0].inventory.pick_up(torch)
	await wait_physics_frames(2)
	_director.kill(1)
	assert_signal_emitted_with_parameters(_director, "friend_died", [_players[0].character])
	assert_eq(torch.state, WorldItem.State.IN_WORLD, "it lies by the body")
	_director.on_checkpoint(Vector3(20.0, 0.1, 0.0))
	assert_true(_players[0].inventory.carries(torch))


func test_a_flashlight_a_friend_has_taken_stays_theirs() -> void:
	await _team(2)
	var torch: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	torch.data = load("res://game/items/data/flashlight.tres") as ItemData
	add_child_autofree(torch)
	_players[0].inventory.pick_up(torch)
	await wait_physics_frames(2)
	_director.kill(1)
	_players[1].inventory.pick_up(torch)
	await wait_physics_frames(2)
	_director.on_checkpoint(Vector3(20.0, 0.1, 0.0))
	assert_false(_players[0].inventory.carries(torch))
	assert_true(_players[1].inventory.carries(torch))


func test_when_the_last_living_one_leaves_the_dead_go_back() -> void:
	await _team(2)
	watch_signals(_director)
	_director.kill(1)
	_players[1].queue_free()
	_director._on_peer_left(2)
	await wait_seconds(0.5 + DeathDirector.FADE_SECONDS + 0.5)
	assert_signal_emit_count(_director, "restart_requested", 1)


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


func test_the_last_death_takes_everybody_back() -> void:
	await _team(2)
	watch_signals(_director)
	_director.kill(2)
	_director.kill(1)
	assert_true(_director.is_going_back())
	assert_signal_emitted_with_parameters(_director, "doom_changed", [true])
	assert_signal_not_emitted(_director, "restart_requested", "they see it first")
	_director.start_again()
	await wait_seconds(DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS + 0.3)
	assert_signal_emit_count(_director, "restart_requested", 1)
	await wait_seconds(DeathDirector.FADE_SECONDS * 2.0 + 0.3)
	assert_false(_director.is_going_back(), "the next life counts again")


func test_a_lone_player_goes_back_at_once() -> void:
	await _team(1)
	watch_signals(_director)
	_director.kill(1)
	await wait_seconds(DeathDirector.FADE_SECONDS + 0.2)
	assert_signal_emit_count(_director, "restart_requested", 1)


func test_a_checkpoint_reached_too_late_saves_nobody() -> void:
	await _team(2)
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	watch_signals(service)
	_director.kill(1)
	_director.kill(2)
	_director.on_checkpoint(Vector3(5.0, 0.0, 0.0))
	service.reach(self, "cp1_3", Vector3.ZERO, 0)
	assert_true(_director.is_going_back())
	assert_eq(_director.dead_count(), 2)
	assert_signal_not_emitted(service, "reached")
	assert_true(service.last.is_empty(), "no save with somebody dead in it")


func test_a_checkpoint_raises_whom_a_story_laid_down() -> void:
	await _team(2)
	_director.fall(1)
	assert_false(_director.is_going_back())
	_director.on_checkpoint(Vector3(5.0, 0.0, 0.0))
	assert_eq(_director.dead_count(), 0)


func test_a_partner_leaving_does_not_stop_the_way_back() -> void:
	await _team(3)
	watch_signals(_director)
	for peer: int in [1, 2, 3]:
		_director.kill(peer)
	_players[2].queue_free()
	_director._on_peer_left(3)
	await wait_seconds(DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS + 0.3)
	assert_signal_emit_count(_director, "restart_requested", 1)


func test_the_scene_looks_at_the_body_and_ends_black() -> void:
	await _team(2)
	var args: Dictionary = DeathScene.shot(_players[1])
	assert_almost_eq((args["at"] as Vector3).y, 0.0, 0.05, "on the ground")
	assert_gt((args["eye"] as Vector3).y, 1.5)
	var script: CutsceneScript = DeathScene.build(args)
	assert_false(script.skippable)
	assert_gt(script.duration(), DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS, "it covers the reload")
	var body: Node3D = autofree(DeathScene.fallen({"character": 1}))
	assert_gt(body.find_children("*", "MeshInstance3D", true, false).size(), 0)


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
	_director.fall(1)
	_director.fall(2)
	assert_null(_players[0].spectator.target())


func test_who_hears_whom() -> void:
	assert_true(VoiceChat.can_hear(false, false))
	assert_false(VoiceChat.can_hear(true, false), "the living never hear the dead")
	assert_true(VoiceChat.can_hear(false, true), "the dead hear everybody")
	assert_true(VoiceChat.can_hear(true, true))


func test_a_reload_revives_the_dead_and_stops_the_way_back() -> void:
	await _team(2)
	_director.kill(2)
	_director.kill(1)
	assert_true(_director.is_going_back())
	_director.reset()
	assert_false(_director.is_going_back())
	assert_eq(_director.dead_count(), 0)
	await wait_seconds(DeathDirector.SCENE_SECONDS + 1.0)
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
