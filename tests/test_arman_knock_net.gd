extends GutTest
## Arman knocked down over the network (ArmanKnock): a guest's own machine feels the hit, the host checks and counts it, both see the same;
## the tenth has the guest who did it by the neck on both machines; and whoever joins in the middle, or leaves, leaves nothing hanging.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _port: int = 0


func before_each() -> void:
	_host = _session("Host")
	_port = 21000 + randi() % 8000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(_port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())
	ArmanKnock.forget()
	ScareDirector.forget_the_evening()
	_place(_host)


func after_each() -> void:
	ArmanKnock.forget()
	ScareDirector.forget_the_evening()
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if side != null and is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		if api != null and api.multiplayer_peer != null:
			api.multiplayer_peer.close()
	_client = null
	_client_api = null
	await wait_process_frames(2)


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _join(has_riders: bool = true) -> int:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	_place(_client)
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1, 2.0)
	var peer: int = _client_api.get_unique_id()
	if has_riders:
		for side: SubViewport in [_host, _client]:
			_seat(side, peer)
		await wait_physics_frames(2)
	return peer


func _place(side: SubViewport) -> void:
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	side.add_child(friend)
	friend.set_physics_process(false)
	friend._apply_mount()
	var narrator: StoryNarrator = StoryNarrator.new()
	narrator.name = "Narrator"
	side.add_child(narrator)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike0"
	bike.position = Vector3(0.1, 0.0, 1.4)
	side.add_child(bike)
	bike.set_physics_process(false)
	var knock: ArmanKnock = ArmanKnock.create(side, friend, narrator)
	# The hits are this test's own.
	knock._ask_in = INF
	knock._rested = 100.0


func _seat(side: SubViewport, peer: int) -> void:
	var bike: Vehicle = side.get_node(^"Bike0") as Vehicle
	bike.occupants[0] = peer
	bike.speed = 6.0
	var rider: Player = PLAYER.instantiate() as Player
	rider.name = str(peer)
	rider.position = bike.position
	side.add_child(rider)
	rider.set_physics_process(false)


func _knock(side: SubViewport) -> ArmanKnock:
	return side.get_node(^"ArmanKnock") as ArmanKnock


func test_a_guest_rides_into_him_and_the_host_counts() -> void:
	await _join()
	# Both branches are in one tree, so what the guest's wheels feel is told for them.
	_knock(_client)._request_hit.rpc_id(1, 6.0)
	await wait_until(func() -> bool: return _knock(_client).is_on(), 2.0)
	assert_true(_knock(_host).is_on() and _knock(_client).is_on())
	assert_false(_knock(_host).is_tenth)
	await wait_until(func() -> bool: return not _knock(_host).is_on(), 6.0)
	await wait_seconds(0.3)
	assert_false(_knock(_client).is_on())
	assert_true((_client.get_node(^"Friend") as RoadFriend).is_riding)


func test_a_guest_far_away_or_lying_about_the_speed_is_refused() -> void:
	await _join()
	(_host.get_node(^"Bike0") as Vehicle).position.z = 12.0
	_knock(_client)._request_hit.rpc_id(1, 9.0)
	await wait_seconds(0.3)
	assert_false(_knock(_host).is_on(), "the host sees them far away")
	for closing: float in [NAN, INF, 0.5]:
		(_host.get_node(^"Bike0") as Vehicle).position.z = 1.4
		_knock(_host)._asked_at.clear()
		if closing == INF or is_nan(closing):
			_knock(_client)._request_hit.rpc_id(1, closing)
		else:
			_knock(_host)._ask(_client_api.get_unique_id(), closing)
		await wait_seconds(0.2)
		assert_false(_knock(_host).is_on(), str(closing))
	assert_eq(ArmanKnock.falls, 0)


func test_the_tenth_holds_the_guest_on_both_machines() -> void:
	var peer: int = await _join()
	ArmanKnock.falls = 9
	_knock(_host)._knock(peer)
	await wait_until(func() -> bool: return _knock(_client).step == ArmanKnock.Step.HOLDS, 12.0)
	await wait_seconds(0.3)
	assert_true(_knock(_client).is_mine())
	assert_false(_knock(_host).is_mine())
	for side: SubViewport in [_host, _client]:
		var him: RoadFriend = side.get_node(^"Friend") as RoadFriend
		assert_lt(him.global_position.distance_to((side.get_node(NodePath(str(peer))) as Player).global_position), 1.8, side.name)
		assert_eq(him.scene_face, ArmanNpc.Face.RAGE, side.name)
	await wait_until(func() -> bool: return not _knock(_host).is_on(), 8.0)
	await wait_seconds(0.3)
	assert_false(_knock(_client).is_on())
	assert_false((_client.get_node(NodePath(str(peer))) as Player).feet_locked)


func test_the_one_who_did_it_leaves() -> void:
	var peer: int = await _join()
	ArmanKnock.falls = 9
	_knock(_host)._knock(peer)
	await wait_until(func() -> bool: return _knock(_host).step == ArmanKnock.Step.WARNS, 9.0)
	(_client.get_node(NodePath(str(peer))) as Player).free()
	await wait_physics_frames(6)
	(_host.get_node(NodePath(str(peer))) as Player).free()
	await wait_until(func() -> bool: return not _knock(_host).is_on(), 6.0)
	assert_true((_host.get_node(^"Friend") as RoadFriend).is_riding)


func test_whoever_joins_in_the_middle_finds_him_as_he_is_told() -> void:
	_knock(_host)._knock(1)
	await _join(false)
	assert_false(_knock(_client).is_on())
	await wait_until(func() -> bool: return not _knock(_host).is_on(), 6.0)
	await wait_seconds(0.3)
	assert_false(_knock(_client).is_on())
	assert_true((_client.get_node(^"Friend") as RoadFriend).is_riding)
