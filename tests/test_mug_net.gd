extends GutTest
## Arman's mug over the network: a host and a guest in one process, each its own branch with its own SceneMultiplayer (as in
## test_station_net.gd). The host decides, both see it on the same handlebar, and whoever joins later sees it there too.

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
	_place(_host)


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


func _join() -> int:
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
	for side: SubViewport in [_host, _client]:
		_seat(side, 1, 0)
		_seat(side, peer, 1)
	return peer


## The same nodes on a side, as the level makes them: he in the saddle at the middle, two bikes beside him.
func _place(side: SubViewport) -> void:
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	side.add_child(friend)
	friend.set_physics_process(false)
	friend._apply_mount()
	for index: int in 2:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.position = Vector3(-1.2 if index == 0 else 1.2, 0.0, 0.0)
		side.add_child(bike)
		bike.set_physics_process(false)
	MugGame.create(side, friend)


func _seat(side: SubViewport, peer: int, index: int) -> void:
	var bike: Vehicle = side.get_node("Bike%d" % index) as Vehicle
	bike.occupants[0] = peer
	var rider: Player = PLAYER.instantiate() as Player
	rider.name = str(peer)
	rider.position = bike.position
	side.add_child(rider)
	rider.set_physics_process(false)


func _mug(side: SubViewport) -> MugGame:
	return side.get_node(^"MugGame") as MugGame


## How many handlebars it hangs from on this side: the one that it is drawn on.
func _shown_on(side: SubViewport) -> Node:
	_mug(side)._place_it()
	return _mug(side).look.anchor


func test_a_guest_hangs_it_and_both_see_it() -> void:
	var peer: int = await _join()
	_mug(_host)._apply.rpc(peer, MugGame.Stage.TAG, true)
	await wait_seconds(0.3)
	assert_eq(_mug(_client).holder, peer)
	assert_true(_client.get_node(^"Bike1").is_ancestor_of(_shown_on(_client)))
	assert_true(_host.get_node(^"Bike1").is_ancestor_of(_shown_on(_host)))
	assert_true((_client.get_node(^"Bike1") as Vehicle).is_playing, "no harm on their machine")
	_mug(_client).press()
	await wait_seconds(0.3)
	assert_eq(_mug(_host).holder, MugGame.ARMAN, "the nearest one in reach is Arman")
	assert_eq(_mug(_client).holder, MugGame.ARMAN)


func test_who_does_not_have_it_or_is_far_is_refused() -> void:
	var peer: int = await _join()
	_mug(_host)._apply.rpc(1, MugGame.Stage.TAG, false)
	await wait_seconds(0.2)
	_mug(_client)._request_hang.rpc_id(1, MugGame.ARMAN)
	await wait_seconds(0.2)
	assert_eq(_mug(_host).holder, 1, "a guest cannot take it from somebody else's handlebar")
	_mug(_host)._apply.rpc(peer, MugGame.Stage.TAG, false)
	# Their own machine says where they are.
	for side: SubViewport in [_host, _client]:
		(side.get_node(NodePath(str(peer))) as Player).position.x = 30.0
	await wait_seconds(0.3)
	_mug(_client)._request_hang.rpc_id(1, MugGame.ARMAN)
	await wait_seconds(0.2)
	assert_eq(_mug(_host).holder, peer, "the host sees them far away")


func test_whoever_joins_later_sees_it_where_it_is() -> void:
	_seat(_host, 1, 0)
	_mug(_host)._apply.rpc(1, MugGame.Stage.TAG, false)
	_mug(_host)._hush(true)
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	_place(_client)
	_seat(_client, 1, 0)
	await wait_until(func() -> bool: return _mug(_client).holder == 1, 5.0)
	assert_eq(_mug(_client).holder, 1)
	assert_eq(_mug(_client).stage, MugGame.Stage.TAG)
	assert_true(_mug(_client).look.is_hushed)
	assert_true((_client.get_node(^"Bike0") as Vehicle).is_playing)


func test_a_guest_who_leaves_gives_it_to_him() -> void:
	var peer: int = await _join()
	_mug(_host)._apply.rpc(peer, MugGame.Stage.TAG, false)
	await wait_seconds(0.2)
	(_client.get_node(NodePath(str(peer))) as Player).free()
	# What their body has sent is still on its way.
	await wait_physics_frames(6)
	(_host.get_node(NodePath(str(peer))) as Player).free()
	_mug(_host).tick(0.1)
	await wait_seconds(0.2)
	assert_eq(_mug(_host).holder, MugGame.ARMAN)
	assert_eq(_mug(_client).holder, MugGame.ARMAN)


func test_a_guest_is_told_on_their_own_screen() -> void:
	var peer: int = await _join()
	var book: Notebook = Notebook.new()
	add_child_autofree(book)
	# Both machines of this test share one notebook: what each was shown comes to it.
	var shown: Array[String] = []
	book.hint_given.connect(func(key: String, _codes: Dictionary) -> void: shown.append(key))
	_mug(_host)._apply.rpc(MugGame.ARMAN, MugGame.Stage.TAG, false)
	_mug(_host)._give(peer)
	await wait_seconds(0.3)
	shown.sort()
	assert_eq(shown, [MugGame.CARD_MINE, MugGame.CARD_THEIRS] as Array[String])
	assert_eq(_mug(_client).name_key(1), _mug(_host).name_key(1))
