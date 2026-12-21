extends GutTest
## A host and a client in one process (as in test_cow_voice_net.gd): Arman's frames reach the client on their own
## channel when a part is closed, every frame once. (A client's own sends are refused by the engine: mode "authority".)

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
		ArmanFootage.create(side)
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


func _footage(side: SubViewport) -> ArmanFootage:
	return ArmanFootage.of(side)


func _png(colour: Color) -> PackedByteArray:
	var image: Image = Image.create(ArmanFootage.SIZE.x, ArmanFootage.SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(colour)
	return TapeStills.encode(image, ArmanFootage.SIZE)


func test_a_closed_part_reaches_the_client_frame_by_frame() -> void:
	var host: ArmanFootage = _footage(_host)
	for index: int in 5:
		host.put(ArmanFootage.Part.TREE, _png(Color(0.1 * index, 0.2, 0.3)))
	await wait_seconds(0.2)
	assert_eq(_footage(_client).counts(), [0, 0, 0] as Array[int], "nothing before the part is closed")
	host.close(ArmanFootage.Part.TREE)
	await wait_until(func() -> bool: return _footage(_client).counts()[1] == 5, 3.0)
	assert_eq(_footage(_client).counts(), [0, 5, 0] as Array[int])
	assert_true(_footage(_client).is_closed(ArmanFootage.Part.TREE))
	assert_not_null(_footage(_client).texture(ArmanFootage.Part.TREE, 4))

