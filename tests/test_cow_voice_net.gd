extends GutTest
## A host and a client in one process (as in test_hands_two_peers.gd): what the cow says is decided by the host and the
## client plays the same take at the same pitch; hidden and shown she is the same on both.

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
		var cow: N1Zorka = N1Zorka.new()
		cow.name = "Cow"
		side.add_child(cow)
		cow.voice.set_physics_process(false)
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


func _voice(side: SubViewport) -> CowVoice:
	return (side.get_node(^"Cow") as N1Zorka).voice


func test_the_client_hears_what_the_host_hears() -> void:
	(_host.get_node(^"Cow") as N1Zorka).place(Vector3(0.0, 0.1, -20.0), 0.0)
	for set_name: StringName in [&"cow_roar", &"cow_breath", &"cow_moo"]:
		_voice(_host).speak(set_name)
		await wait_seconds(0.25)
		var own: AudioStreamPlayer3D = _voice(_host)._mouth
		var far: AudioStreamPlayer3D = _voice(_client)._mouth
		assert_eq(_voice(_client).said.back(), set_name)
		assert_true(far.playing, "%s plays on the client" % set_name)
		assert_eq(far.stream.resource_path, own.stream.resource_path, "the same take")
		assert_almost_eq(far.pitch_scale, own.pitch_scale, 0.0001)
		assert_eq(far.volume_db, own.volume_db)


func test_the_client_hears_the_bell_of_the_unseen_cow_where_the_host_does() -> void:
	(_host.get_node(^"Cow") as N1Zorka).go_away()
	_voice(_host).ghost = Vector3(12.0, 0.0, -40.0)
	_voice(_host).speak(&"cow_bell")
	await wait_seconds(0.2)
	assert_eq(_voice(_client).said, [&"cow_bell"] as Array[StringName])
	var rings: Array[Node] = _voice(_client).get_children().filter(func(one: Node) -> bool: return (one as Node3D).top_level)
	assert_eq(rings.size(), 1)
	assert_almost_eq((rings[0] as Node3D).global_position, Vector3(12.0, 1.5, -40.0), Vector3.ONE * 0.01)


func test_a_client_never_speaks_for_her() -> void:
	(_client.get_node(^"Cow") as N1Zorka).visible = true
	_voice(_client).speak(&"cow_roar")
	await wait_seconds(0.2)
	assert_eq(_voice(_host).said.size(), 0)
	assert_eq(_voice(_client).said.size(), 0)


## Put somewhere else she is there on the client at once, whatever older poses still arrive.
func test_the_client_does_not_see_her_glide_to_a_new_place() -> void:
	var own: N1Zorka = _host.get_node(^"Cow") as N1Zorka
	var far: N1Zorka = _client.get_node(^"Cow") as N1Zorka
	own.set_physics_process(false)
	far._target_pose = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -80.0))
	far.snap_to(Vector3(30.0, 0.1, -20.0), 0.5)
	far._apply_pose(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -80.0)), Zorka.State.PATROL, false)
	for _i: int in 5:
		await wait_process_frames(1)
		assert_almost_eq(far.global_position, Vector3(30.0, 0.1, -20.0), Vector3.ONE * 0.05)
	await wait_seconds(0.25)
	far._apply_pose(Transform3D(Basis.IDENTITY, Vector3(31.0, 0.1, -20.0)), Zorka.State.PATROL, false)
	await wait_seconds(0.5)
	assert_almost_eq(far.global_position.x, 31.0, 0.2, "and goes on from there")


## Chapter 4 parks her with the physics off on every peer and wakes her only on the host: a client must still follow.
func test_a_client_follows_her_with_its_physics_off() -> void:
	(_host.get_node(^"Cow") as N1Zorka).set_physics_process(false)
	var far: N1Zorka = _client.get_node(^"Cow") as N1Zorka
	far.set_physics_process(false)
	await wait_seconds(0.25)
	far._apply_pose(Transform3D(Basis.IDENTITY, Vector3(12.0, 0.1, -12.0)), Zorka.State.PATROL, false)
	await wait_seconds(0.3)
	assert_almost_eq(far.global_position, Vector3(12.0, 0.1, -12.0), Vector3.ONE * 0.1)


## Chapter 4 parks her out of the world on every peer: a client keeps her there, not back where the last pose was.
func test_a_parked_cow_stays_parked_on_a_client() -> void:
	(_host.get_node(^"Cow") as N1Zorka).set_physics_process(false)
	var far: N1Zorka = _client.get_node(^"Cow") as N1Zorka
	await wait_seconds(0.25)
	N4Story.park(far)
	await wait_process_frames(5)
	assert_almost_eq(far.global_position, Vector3(0.0, -60.0, -700.0), Vector3.ONE * 0.1)
