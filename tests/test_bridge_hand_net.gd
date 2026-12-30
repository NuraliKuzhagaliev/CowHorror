extends GutTest
## Arman's hand at the edge over the network: a host and a guest in one process (as in test_station_net.gd). The guest asks, the
## host says who has him, and both draw one and the same grip; whoever joins in the middle sees it too.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


## The bridge that has just gone, without the level it stands in: its clock runs on each machine, as in the game.
class GoneBridge:
	extends BridgeCollapse

	func _ready() -> void:
		_whole = Transform3D(Basis(Vector3.UP, 0.4), -BridgeHand.EDGE_AT)
		state = State.GONE

	func _physics_process(delta: float) -> void:
		clock += delta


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


## The far part of the bridge with its edge, Arman on foot, and the scene; `clock`: how long it is gone already.
func _place(side: SubViewport, clock: float) -> void:
	var bridge: GoneBridge = GoneBridge.new()
	bridge.name = "Collapse"
	side.add_child(bridge)
	bridge.clock = clock
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	floor_body.add_child(shape)
	side.add_child(floor_body)
	var edge: Transform3D = bridge.edge_at(BridgeHand.EDGE_AT)
	floor_body.global_transform = edge * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, 10.0))
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	side.add_child(friend)
	friend.stand_beside(edge * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.5)), 0.95, edge * Vector3(0.0, 0.0, 9.0))
	var look: LookLock = LookLock.create(side)
	BridgeHand.create(side, bridge, friend, look)


func _seat(side: SubViewport, peer: int, aside: float) -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.position = _hand(side).edge() * Vector3(aside, 0.1, 2.0)
	side.add_child(player)


func _join(clock: float, has_host_body: bool = false) -> int:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	_place(_client, clock)
	if has_host_body:
		_seat(_client, 1, -0.2)
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1 and _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	return _client_api.get_unique_id()


func _hand(side: SubViewport) -> BridgeHand:
	return side.get_node(NodePath(BridgeHand.NODE_NAME)) as BridgeHand


func _bridge(side: SubViewport) -> GoneBridge:
	return side.get_node(^"Collapse") as GoneBridge


func _seat_both(peer: int) -> void:
	for side: SubViewport in [_host, _client]:
		_seat(side, 1, -1.4)
		_seat(side, peer, -0.2)


## Both clocks at the same second of the fall.
func _at(second: float) -> void:
	for side: SubViewport in [_host, _client]:
		_bridge(side).clock = BridgeCollapse.strip_falls_at(0) + second


## The guest holds the key: the host's own thing is asked for, as two branches of one tree have two paths.
func _guest_holds(peer: int, holds: bool, what: Interactable) -> void:
	((_client.get_node(NodePath(str(peer))) as Player).get_node(^"%Interactor") as Interactor)._request_hold.rpc_id(1, what.get_path(), holds)


func test_a_guest_has_him_and_both_see_the_same_grip() -> void:
	_place(_host, 0.0)
	var peer: int = await _join(0.0)
	_seat_both(peer)
	await wait_physics_frames(3)
	_at(0.4)
	await wait_seconds(0.3)
	var theirs: Player = _client.get_node(NodePath(str(peer))) as Player
	assert_eq((theirs.get_node(^"%Interactor") as Interactor).called_to, _hand(_client)._hand, "offered on their machine")
	_guest_holds(peer, true, _hand(_host)._hand)
	await wait_seconds(0.9)
	assert_eq(_hand(_host).main, peer)
	assert_eq(_hand(_client).main, peer)
	assert_true(theirs.feet_locked, "their own machine holds them there")
	assert_false((_client.get_node(^"1") as Player).feet_locked)
	assert_almost_eq(_hand(_host)._closed[0], 1.0, 0.01, "the host sees the hand closed")
	assert_almost_eq(_hand(_client)._closed[0], 1.0, 0.01)
	_at(2.0)
	assert_almost_eq(_hand(_host).clasp(2.0).origin, _hand(_client).clasp(2.0).origin, Vector3.ONE * 0.001)
	await wait_process_frames(2)
	assert_almost_eq((_host.get_node(^"Friend") as Node3D).global_position, (_client.get_node(^"Friend") as Node3D).global_position, Vector3.ONE * 0.05, "he hangs in one place")
	# The host's own player takes hold of the jacket.
	_hand(_host)._jacket.set_holding(_host.get_node(^"1") as Player, true)
	await wait_seconds(0.5)
	assert_eq([_hand(_client).main, _hand(_client).second], [peer, 1])


func test_a_guest_far_from_him_is_refused() -> void:
	_place(_host, 0.0)
	var peer: int = await _join(0.0)
	for side: SubViewport in [_host, _client]:
		_seat(side, 1, -1.4)
		_seat(side, peer, -0.2)
		(side.get_node(NodePath(str(peer))) as Player).global_position = _hand(side).edge() * Vector3(-5.0, 0.1, 15.0)
	await wait_seconds(0.3)
	_at(0.4)
	_guest_holds(peer, true, _hand(_host)._hand)
	await wait_seconds(0.4)
	assert_eq(_hand(_host).main, 0)
	assert_eq(_hand(_client).main, 0)


func test_the_guest_leaves_and_the_one_behind_them_has_him() -> void:
	_place(_host, 0.0)
	var peer: int = await _join(0.0)
	_seat_both(peer)
	await wait_physics_frames(3)
	_at(0.4)
	_guest_holds(peer, true, _hand(_host)._hand)
	await wait_seconds(0.4)
	_hand(_host)._jacket.set_holding(_host.get_node(^"1") as Player, true)
	await wait_seconds(0.3)
	assert_eq([_hand(_host).main, _hand(_host).second], [peer, 1])
	# As the session does it: whoever has gone has no body any more.
	(_client.get_node(NodePath(str(peer))) as Player).free()
	await wait_seconds(0.2)
	(_host.get_node(NodePath(str(peer))) as Player).free()
	await wait_seconds(0.3)
	assert_eq([_hand(_host).main, _hand(_host).second], [1, 0])


func test_whoever_joins_in_the_middle_sees_who_has_him() -> void:
	_place(_host, BridgeCollapse.strip_falls_at(0) + 0.4)
	_seat(_host, 1, -0.2)
	await wait_physics_frames(3)
	_hand(_host)._hand.set_holding(_host.get_node(^"1") as Player, true)
	await wait_seconds(0.5)
	assert_eq(_hand(_host).main, 1)
	await _join(_bridge(_host).clock, true)
	await wait_until(func() -> bool: return _hand(_client).main == 1, 3.0)
	assert_eq(_hand(_client).main, 1)
	assert_eq(_hand(_client).step, BridgeHand.Step.HANGING)
