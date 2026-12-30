extends GutTest
## Lost things of the farm as a guest has them: two whole farms in one process, each in its own world, over ENet. What the
## host tidies away hangs on the same nail for the guest, also for one who comes later; the notebook tells both the same;
## and the guest takes it off the nail like any other thing.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LOST_AT: Vector3 = Vector3(46.0, 0.1, -20.0)

var _sides: Array[SubViewport] = []
var _apis: Array[SceneMultiplayer] = []
var _farms: Array[Node3D] = []
var _books: Array[Notebook] = []
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	var paths: Array[NodePath] = []
	_sides.reverse()
	for side: SubViewport in _sides:
		paths.append(side.get_path())
		side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	for list: Array in [_sides, _apis, _farms, _books]:
		list.clear()
	await wait_process_frames(2)


func _side(called: String, peer: MultiplayerPeer) -> void:
	var side: SubViewport = SubViewport.new()
	side.name = called
	side.own_world_3d = true
	side.size = Vector2i(64, 64)
	add_child(side)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	var book: Notebook = Notebook.new()
	book.name = "Notebook"
	side.add_child(book)
	var farm: Node3D = LEVEL.instantiate() as Node3D
	side.add_child(farm)
	_sides.append(side)
	_apis.append(api)
	_books.append(book)
	_farms.append(farm)
	# The clocks are the test's; the notebook of the process is the host's.
	farm.story.set_physics_process(false)
	farm.lost.set_physics_process(false)
	Notebook.current = _books[0]


func _open(port: int) -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_side("Host", server)


func _join(port: int) -> void:
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_side("Guest", joiner)
	await wait_until(func() -> bool: return _apis[1].get_peers().has(1) and not _apis[0].get_peers().is_empty(), 8.0)
	await wait_seconds(0.5)


func _keys(side: int) -> WorldItem:
	return _farms[side].parts["pickup_keys"] as WorldItem


func _tidy_up() -> void:
	_farms[0].pickup._apply_uncovered()
	_farms[0].story._write_checklist()
	_keys(0).release(LOST_AT + Vector3.UP * 0.4, Vector3.ZERO)
	await wait_seconds(0.8)
	_farms[0].lost.lost_by["pickup_keys"] = 2
	_farms[0].lost.tick(0.0)


func test_a_guest_reads_the_same_sees_it_on_the_nail_and_takes_it() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _join(port)
	await _tidy_up()
	await wait_until(func() -> bool: return not _books[1].page("f2_truck").get("lines", []).is_empty(), 3.0)
	var line: Dictionary = {"text": LostThings.LINE, "codes": {"thing": "ITEM_CAR_KEYS", "place": "FST_BY_COWSHED"}}
	assert_eq(_books[1].page("f2_truck").get("lines"), [line])
	assert_true(_farms[1].lost.is_astray("pickup_keys"), "so it glints for the guest too")
	watch_signals(_books[1])
	_farms[0].lost._tidy("pickup_keys")
	await wait_until(func() -> bool: return _keys(1).is_hung, 3.0)
	assert_true(_keys(1).is_hung)
	assert_almost_eq(_keys(1).global_position, _keys(0).global_position, Vector3.ONE * 0.002)
	await wait_seconds(0.4)
	assert_almost_eq(_keys(1).global_position, _keys(0).global_position, Vector3.ONE * 0.002, "it stays there")
	assert_signal_emitted_with_parameters(_books[1], "hint_given", [LostThings.TIDIED, {}])
	var guest: int = _apis[1].get_unique_id()
	for side: int in 2:
		var body: Player = PLAYER.instantiate() as Player
		body.name = str(guest)
		body.character = 2
		_sides[side].add_child(body)
		body.global_position = _farms[side].board.global_position + Vector3(0.0, -1.6, -1.2)
	await wait_seconds(0.5)
	# As the key E of the guest does it; the host finds the thing by its own path (in the game both are the same).
	var hand: Interactor = (_sides[1].get_node(str(guest)) as Player).get_node(^"%Interactor") as Interactor
	hand._request_interact.rpc_id(1, _keys(0).get_node(^"Interactable").get_path())
	await wait_until(func() -> bool: return _keys(1).state == WorldItem.State.HELD, 3.0)
	for side: int in 2:
		assert_eq(_keys(side).state, WorldItem.State.HELD, "side %d" % side)
		assert_eq(_keys(side).holder_id, guest)
		assert_false(_keys(side).is_hung)


func test_who_comes_later_finds_it_on_the_nail() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _tidy_up()
	_farms[0].lost._tidy("pickup_keys")
	await _join(port)
	await wait_until(func() -> bool: return _keys(1).is_hung, 3.0)
	assert_true(_keys(1).is_hung)
	assert_almost_eq(_keys(1).global_position, _keys(0).global_position, Vector3.ONE * 0.002)
	assert_almost_eq(_keys(1).global_basis.z, _keys(0).global_basis.z, Vector3.ONE * 0.002)
	assert_eq(_books[1].page("f2_truck").get("lines", []).size(), 1)
