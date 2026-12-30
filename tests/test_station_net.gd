extends GutTest
## Chapter 1 over the network: a host and a client in one process, each its own branch with its own SceneMultiplayer (as in
## test_kill_net.gd). Whoever joins later sees Arman and the fence of the bridge as they are; a rider far ahead is slowed
## on their own machine.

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


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if side != null and is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	# At once, before the next poll: a packet still on its way would otherwise land on a freed world.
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


func _join_client() -> void:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	# The level is there before the host hears of the newcomer.
	_place(_client)
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1, 2.0)


## The same nodes on a side, as the level makes them on every peer: he on foot beside his bike, the fence shut.
func _place(side: SubViewport) -> void:
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	side.add_child(friend)
	friend.stand_beside(Transform3D.IDENTITY, 0.95, Vector3(0.0, 0.0, 9.0))
	BridgeGate.create(side)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	side.add_child(bike)
	bike.set_physics_process(false)


func test_whoever_joins_later_sees_him_riding_and_the_fence_open() -> void:
	_place(_host)
	var friend: RoadFriend = _host.get_node(^"Friend") as RoadFriend
	friend.mount()
	(_host.get_node(^"BridgeGate") as BridgeGate).open_at_once()
	await _join_client()
	var theirs: RoadFriend = _client.get_node(^"Friend") as RoadFriend
	assert_false(theirs.is_riding, "as their level was made")
	friend.send_state(_host_api.get_peers()[0])
	await wait_seconds(0.4)
	assert_true(theirs.is_riding)
	assert_null(_client.get_node_or_null(NodePath(RoadFriend.PARKED_NODE)), "no second bike of his is left standing")
	assert_true((_client.get_node(^"BridgeGate") as BridgeGate).is_open)


func test_the_limit_reaches_the_rider_and_lapses() -> void:
	_place(_host)
	await _join_client()
	var peer: int = _host_api.get_peers()[0]
	var ours: Vehicle = _host.get_node(^"Bike") as Vehicle
	var theirs: Vehicle = _client.get_node(^"Bike") as Vehicle
	ours.occupants[0] = peer
	ours.hold_back(1.5, Vector3.FORWARD)
	await wait_seconds(0.3)
	assert_almost_eq(theirs._held_top(0.0, 1.0, null, 0.01), 1.5, 0.001)
	assert_eq(ours._held_top(0.0, 1.0, null, 0.01), INF, "only on the rider's machine")
	assert_eq(theirs._held_top(0.0, 1.0, null, Vehicle.HELD_SECONDS), INF, "not said again, it is over")


## A guest lays hands on the fence: the host lets it be moved, counts their work, and it stands open on both machines.
func test_a_guest_moves_the_fence_and_both_see_it_open() -> void:
	_place(_host)
	await _join_client()
	var peer: int = _client_api.get_unique_id()
	var theirs: BridgeGate = _client.get_node(^"BridgeGate") as BridgeGate
	var ours: BridgeGate = _host.get_node(^"BridgeGate") as BridgeGate
	var hands: Array[Player] = []
	for side: SubViewport in [_host, _client]:
		var guest: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		guest.name = str(peer)
		guest.position = ours.point.global_position + ours.point.global_basis.z * 0.9 + Vector3.DOWN * 0.8
		side.add_child(guest)
		guest.set_physics_process(false)
		hands.append(guest)
	var interactor: Interactor = hands[1].get_node(^"%Interactor") as Interactor
	interactor.set_physics_process(false)
	# Two machines have the same path for it, these two branches of one tree do not: the host's is asked for.
	var wanted: NodePath = ours.point.interactable().get_path()
	interactor._request_hold.rpc_id(1, wanted, true)
	await wait_seconds(0.5)
	assert_true(ours.point.interactable().holders().is_empty(), "not before he lets them")
	ours.let_them(true)
	await wait_seconds(0.3)
	assert_true(theirs.may_be_moved(), "the guest is told")
	interactor._request_hold.rpc_id(1, wanted, true)
	await wait_seconds(1.0)
	assert_false(ours.is_left_alone(0.1), "somebody has a hand on it: he does not do it for them")
	assert_gt(theirs.point.interactable().progress, 0.1, "and sees it go")
	await wait_seconds(BridgeGate.HEAVE_SECONDS)
	assert_true(ours.is_open)
	assert_true(theirs.is_open)
