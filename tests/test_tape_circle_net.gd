extends GutTest
## A host and a client in one process (as in test_tree_loss_net.gd): both see the same files, the host refuses keys of
## whoever only looks on, a peer that joins later gets the whole state, and nobody is left standing in it.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _here: Dictionary[int, Player] = {}
var _there: Dictionary[int, Player] = {}
var _guest: int = 0


func before_each() -> void:
	add_child_autofree(ChapterDirector.new())
	ItemTools.register_defaults()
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
	_guest = _client_api.get_unique_id()
	_here = _build(_host)
	_there = _build(_client)
	await wait_seconds(0.4)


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


func _build(side: SubViewport) -> Dictionary[int, Player]:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	level.add_child(ground)
	var camera: WorldItem = ITEM.instantiate() as WorldItem
	camera.name = "Camcorder"
	camera.data = ItemCatalog.data(ItemCatalog.CAMERA)
	level.add_child(camera)
	TapeCircle.create(level)
	var made: Dictionary[int, Player] = {}
	for peer: int in [1, _guest]:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(peer)
		player.position = Vector3(0.0 if peer == 1 else 1.2, 0.1, 0.0)
		level.add_child(player)
		made[peer] = player
	return made


func _circle(side: SubViewport) -> TapeCircle:
	return side.get_node(^"Level/TapeCircle") as TapeCircle


func _team() -> Array[Player]:
	return [_here[1], _here[_guest]] as Array[Player]


func _begin(holder: int) -> void:
	var camera: WorldItem = _host.get_node(^"Level/Camcorder") as WorldItem
	_here[holder].inventory.pick_up(camera)
	await wait_seconds(0.2)
	_circle(_host).begin(camera, _here[holder], _team())
	await wait_seconds(0.2)


func test_both_see_the_same_files_and_only_the_holder_leafs() -> void:
	await _begin(1)
	assert_eq(_circle(_client).holder, 1)
	assert_true(_circle(_host).host_look(_here[_guest]))
	await wait_seconds(0.3)
	assert_true(_circle(_client).has_in(_guest))
	assert_true(_there[_guest].keys_go_elsewhere(), "the guest stands in it")
	assert_not_null(_circle(_client)._copy, "with the screen before the face")
	for tag: Player in [_here[_guest], _there[1]] as Array[Player]:
		assert_false((tag.get_node(^"%NameTag") as Label3D).visible, "no names over the heads")
	assert_true(_there[1].camera_strap.is_shared, "the guest sees it held low")
	assert_eq(_here[1].camera_strap.shown_shared(), 0.0, "its holder has it before the eyes")
	_circle(_host).press(CameraBrowser.Press.OK)
	await wait_seconds(0.2)
	assert_eq(_circle(_client).browser.state(), _circle(_host).browser.state())
	assert_true(_circle(_client).browser.in_folder)
	_circle(_client).press(CameraBrowser.Press.DOWN)
	await wait_seconds(0.2)
	assert_eq(_circle(_host).browser.index, 0, "refused: looks on only")


func test_a_guest_with_the_camera_leafs_for_both() -> void:
	await _begin(_guest)
	assert_eq(_circle(_client).holder, _guest)
	assert_true(_there[_guest].keys_go_elsewhere())
	_circle(_client).press(CameraBrowser.Press.DOWN)
	await wait_seconds(0.2)
	assert_eq(_circle(_host).browser.folder_index, 1)
	assert_eq(_circle(_client).browser.folder_index, 1)


func test_the_guest_steps_away_and_the_host_ends_it() -> void:
	await _begin(1)
	_circle(_host).host_look(_here[_guest])
	await wait_seconds(0.4)
	_circle(_client).step_away()
	await wait_seconds(0.2)
	assert_false(_circle(_host).has_in(_guest))
	assert_false(_there[_guest].keys_go_elsewhere())
	_circle(_host).host_look(_here[_guest])
	_circle(_host).play()
	await wait_seconds(0.3)
	_circle(_client).step_away()
	await wait_seconds(0.2)
	assert_true(_circle(_host).has_in(_guest), "nobody goes while it plays")
	_circle(_client).finish()
	assert_true(_circle(_client).is_on(), "not for a guest to end")
	_circle(_host).finish()
	await wait_seconds(0.2)
	assert_false(_circle(_client).is_on())
	assert_false(_there[_guest].keys_go_elsewhere())
	for tag: Player in [_here[_guest], _there[1]] as Array[Player]:
		assert_true((tag.get_node(^"%NameTag") as Label3D).visible, "the names are back")


func test_after_the_recording_both_see_one_more_and_so_does_whoever_joins_now() -> void:
	await _begin(1)
	assert_false(_circle(_client).show_one_more(), "not for a guest to do")
	_circle(_host).host_look(_here[_guest])
	_circle(_host).play()
	assert_true(_circle(_host).show_one_more())
	await wait_seconds(0.2)
	assert_eq(_circle(_client).browser.current().id, CameraFiles.TEAM_PHOTO)
	assert_true(_circle(_client).browser.has_one_more)
	_circle(_client).browser = TapeCircle._new_browser(1)
	_circle(_host).send_state(_guest)
	await wait_seconds(0.2)
	assert_true(_circle(_client).browser.is_viewing and _circle(_client).browser.has_one_more)
	_circle(_host).finish()
	await wait_seconds(0.2)
	assert_false(_circle(_client).browser.has_one_more)
	assert_false(_there[_guest].keys_go_elsewhere(), "and nobody is left standing in it")


func test_a_peer_that_joins_later_gets_the_whole_state() -> void:
	await _begin(1)
	_circle(_host).press(CameraBrowser.Press.OK)
	await wait_seconds(0.2)
	var late: TapeCircle = _circle(_client)
	late.holder = TapeCircle.NOBODY
	late.browser = TapeCircle._new_browser(1)
	late._files_for = 1
	_circle(_host).send_state(_guest)
	await wait_seconds(0.2)
	assert_eq(late.holder, 1)
	assert_eq(late.browser.state(), _circle(_host).browser.state())
	assert_eq(late.needed, 2)
	assert_false(_there[_guest].keys_go_elsewhere(), "not in it yet: walks up and looks")


func test_a_guest_who_is_gone_leaves_the_camera_to_the_others() -> void:
	await _begin(_guest)
	_circle(_client).press(CameraBrowser.Press.DOWN)
	await wait_seconds(0.2)
	_client_api.multiplayer_peer.close()
	_client_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	await wait_until(func() -> bool: return _host_api.get_peers().is_empty(), 3.0)
	_here[_guest].camera_strap.pass_on()
	_here[_guest].queue_free()
	await wait_seconds(0.2)
	var left: Array[Player] = [_here[1]]
	_circle(_host).tick(0.1, left, true)
	assert_eq(_circle(_host).holder, 1)
	assert_eq(_circle(_host).browser.folder_index, 1)
	assert_true(_circle(_host).is_complete())
	assert_true(_here[1].keys_go_elsewhere())
