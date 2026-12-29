extends GutTest
## That Arman has been seen is known to every peer (`ArmanRemains.was_seen`: the board strikes his name out by it): to a
## guest who joins later, and after a checkpoint, without the still night a second time. A host and a guest in one process.

var _sides: Array[Node] = []
var _apis: Array[SceneMultiplayer] = []


func after_each() -> void:
	for side: Node in _sides:
		var path: NodePath = side.get_path()
		side.free()
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	_sides.clear()
	_apis.clear()


func _side(called: String, peer: MultiplayerPeer) -> ArmanRemains:
	var side: Node3D = Node3D.new()
	side.name = called
	add_child(side)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	_sides.append(side)
	_apis.append(api)
	return ArmanRemains.create(side, Vector3(0.0, 2.0, 0.0), 0.0, 0.0)


func test_a_guest_knows_it_on_a_late_join_and_after_a_checkpoint() -> void:
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var there: ArmanRemains = _side("Host", server)
	there.was_seen = true
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var here: ArmanRemains = _side("Client", joiner)
	assert_false(here.was_seen)
	await wait_until(func() -> bool: return here.was_seen, 5.0)
	assert_true(here.was_seen, "told on joining")
	there.restore(false, null)
	await wait_until(func() -> bool: return not here.was_seen, 2.0)
	assert_false(here.was_seen, "a checkpoint of before it")
	there.restore(true, null)
	await wait_until(func() -> bool: return here.was_seen, 2.0)
	assert_true(here.was_seen, "and one of after it")
	assert_null(here._still, "nothing stands still for it")
