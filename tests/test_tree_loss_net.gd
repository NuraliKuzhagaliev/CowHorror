extends GutTest
## A host and a client in one process (as in test_arman_tape_net.gd): the scream and what is left by the tree are the same
## on both, a peer that joins later finds them, and the fog leads back only the one who walked off.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPOT: Vector3 = Vector3(0.0, 0.0, 16.0)

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer


func before_each() -> void:
	_host = _session("Host")
	_client = _session("Client")
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	for side: SubViewport in [_host, _client]:
		_build(side)
	await wait_seconds(0.2)


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		paths.append(side.get_path())
		side.get_parent().remove_child(side)
		side.free()
	await wait_process_frames(1)
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		api.multiplayer_peer.close()
	await wait_process_frames(2)


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _build(side: SubViewport) -> void:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	level.add_child(floor_body)
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	friend.position = SPOT
	level.add_child(friend)
	var cracked: Node3D = Node3D.new()
	level.add_child(cracked)
	TreeLoss.create(level, friend, SPOT, Vector3(0.0, 0.0, 1.0), cracked)
	FogLeash.create(level, Vector3.ZERO, SPOT, Vector3(0.0, 0.0, -1.5))


func _loss(side: SubViewport) -> TreeLoss:
	return side.get_node(^"Level/TreeLoss") as TreeLoss


func _players(side: SubViewport) -> Dictionary[int, Player]:
	var made: Dictionary[int, Player] = {}
	for peer: int in [1, _client_api.get_unique_id()]:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(peer)
		player.position = Vector3(-1.0 if peer == 1 else 1.0, 0.1, -1.0)
		side.add_child(player)
		made[peer] = player
	return made


func test_both_hear_the_scream_and_find_the_same() -> void:
	_loss(_host).set_lamp(true)
	_loss(_client).scream()
	await wait_seconds(0.2)
	assert_false(_loss(_host).is_running, "a client cannot begin it")
	assert_true(_loss(_client).lamp_on)
	_loss(_host).scream()
	await wait_until(func() -> bool: return _loss(_host).is_over and _loss(_client).is_over, TreeLoss.TOTAL + 2.0)
	for side: SubViewport in [_host, _client]:
		assert_true(_loss(side).is_over, side.name)
		assert_true((_loss(side).get_node(^"JacketPiece") as Node3D).visible, side.name)
		assert_false((side.get_node(^"Level/Friend") as RoadFriend).visible, side.name)
	assert_almost_eq(_loss(_client).camcorder.global_position, _loss(_host).camcorder.global_position, Vector3.ONE * 0.02)


func test_a_peer_that_joins_later_finds_what_is_left() -> void:
	_loss(_client)._fallen = false
	_loss(_host).is_over = true
	_loss(_host).send_state(_client_api.get_unique_id())
	await wait_until(func() -> bool: return _loss(_client).is_over, 2.0)
	assert_true(_loss(_client).is_over)
	assert_true((_loss(_client).get_node(^"JacketPiece") as Node3D).visible)


func test_the_fog_brings_back_only_the_one_who_walked_off() -> void:
	var here: Dictionary[int, Player] = _players(_host)
	var there: Dictionary[int, Player] = _players(_client)
	var id: int = _client_api.get_unique_id()
	await wait_seconds(0.3)
	there[id].global_position = Vector3(2.0, 0.1, 9.0)
	await wait_until(func() -> bool: return here[id].global_position.z > 7.0, 3.0)
	var stood: Vector3 = here[1].global_position
	var leash: FogLeash = _host.get_node(^"Level/FogLeash") as FogLeash
	leash.tick([here[1], here[id]] as Array[Player])
	await wait_seconds(FogLeash.FADE_OUT + 0.25)
	var black: ColorRect = (_client.get_node(^"Level/FogLeash") as FogLeash)._black
	assert_gt(black.color.a, 0.9, "black for the one who is led back")
	assert_lt(leash._black.color.a, 0.01, "the other sees on")
	await wait_seconds(0.4)
	assert_lt(there[id].global_position.distance_to(leash.out_at), 1.5, "by the bikes again")
	assert_lt(here[1].global_position.distance_to(stood), 0.3)
