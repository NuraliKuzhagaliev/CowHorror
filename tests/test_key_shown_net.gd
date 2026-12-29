extends GutTest
## Whoever joins while the farmer shows the key (`KeyShown`) is told how far he is with it. A host and a guest in one process.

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


## One peer with nothing but the scene of the key and the ring that glints in it.
func _side(called: String, peer: MultiplayerPeer) -> KeyShown:
	var side: Node = Node.new()
	side.name = called
	add_child(side)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	_sides.append(side)
	_apis.append(api)
	var belt: BeltKey = autofree(BeltKey.new()) as BeltKey
	belt._ring = autofree(Node3D.new()) as Node3D
	var shown: KeyShown = KeyShown.new()
	shown.name = "KeyShown"
	shown._belt = belt
	side.add_child(shown)
	shown.set_physics_process(false)
	return shown


func test_a_late_guest_is_told_how_far_he_is_with_the_key() -> void:
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var there: KeyShown = _side("Host", server)
	there._apply_step(KeyShown.Step.LEAVES, true)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var here: KeyShown = _side("Client", joiner)
	await wait_until(func() -> bool: return here.step == KeyShown.Step.LEAVES, 5.0)
	assert_eq(here.step, KeyShown.Step.LEAVES)
	assert_true(here._hung, "the ring hangs at his belt by now")
