extends GutTest
## The things of the pocket between a host and a client in one process (as test_hands_two_peers.gd): a light, a flame, a
## phone at the face and a raised camcorder are seen by the other one, whoever comes later is told, and an SMS goes through
## the host.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")


## A branch whose level has a network and is calm.
class Branch:
	extends SubViewport
	var has_network: bool = true

	func has_phone_signal() -> bool:
		return has_network

	func is_calm() -> bool:
		return true


var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _client_id: int = 0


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
	_client_id = _client_api.get_unique_id()
	for side: SubViewport in [_host, _client]:
		_build_world(side)
	await wait_until(func() -> bool: return _host_api.get_peers().has(_client_id), 5.0)
	await wait_seconds(0.2)


func after_each() -> void:
	# The bodies leave while their sessions still run, so each synchronizer is let go by its own session.
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	await wait_process_frames(1)
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		if api != null and api.multiplayer_peer != null:
			api.multiplayer_peer.close()
	await wait_process_frames(2)


## A branch with its own physics world.
func _session(session_name: String) -> SubViewport:
	var view: Branch = Branch.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _build_world(side: SubViewport) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	side.add_child(ground)
	for peer: int in [1, _client_id]:
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = str(peer)
		player.character = 0 if peer == 1 else 2
		side.add_child(player)
		player.global_position = Vector3(0.0 if peer == 1 else 2.0, 0.0, 0.0)
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.name = "Camera"
	item.data = ItemCatalog.data(ItemCatalog.CAMERA)
	side.add_child(item)
	item.global_position = Vector3(5.0, 0.2, 5.0)


func _player(side: SubViewport, peer: int) -> Player:
	return side.get_node(str(peer)) as Player


func _camera(side: SubViewport) -> WorldItem:
	return side.get_node(^"Camera") as WorldItem


func test_the_phone_is_seen_by_the_other_and_told_to_a_newcomer() -> void:
	var own: Player = _player(_host, 1)
	var seen: Player = _player(_client, 1)
	own.pocket_light.read(true)
	await wait_seconds(0.6)
	assert_eq(seen.pocket_light.kind, PocketLight.Kind.PHONE)
	assert_true(seen.pocket_light.is_reading)
	assert_eq(seen.pocket_light.lift, 1.0, "at the face there too")
	assert_not_null(seen.pocket_light.look(), "in the hand")
	assert_eq(seen.pocket_light.look()._case, PhoneBook.CASES[0], "their own case")
	own.pocket_light.set_lamp(false)
	await wait_seconds(0.2)
	assert_false(seen.pocket_light.visible, "the lamp is out")
	# As if the client had come only now.
	seen.pocket_light._apply_kind(PocketLight.Kind.NONE, false, true)
	own.pocket_light._tell_newcomer(_client_id)
	await wait_seconds(Flashlight.NEWCOMER_SECONDS + 0.4)
	assert_eq(seen.pocket_light.kind, PocketLight.Kind.PHONE)
	assert_true(seen.pocket_light.is_reading)
	assert_false(seen.pocket_light.is_lamp_on)


func test_a_message_goes_from_the_client_through_the_host_and_back() -> void:
	var client: Player = _player(_client, _client_id)
	var host: Player = _player(_host, 1)
	var at_host: Array[String] = []
	var at_client: Array[String] = []
	host.pocket_light.post.came.connect(func(from: int, words: String) -> void: at_host.append("%d %s" % [from, words]))
	client.pocket_light.post.came.connect(func(from: int, words: String) -> void: at_client.append("%d %s" % [from, words]))
	client.pocket_light.post.send(0, "where are you")
	await wait_seconds(0.4)
	assert_eq(at_host, ["2 where are you"] as Array[String])
	host.pocket_light.post.send(2, "behind you")
	await wait_seconds(0.4)
	assert_eq(at_client, ["0 behind you"] as Array[String])
	# What the host decides, whatever a client's own phone believes: no masts, no message.
	(_host as Branch).has_network = false
	host.pocket_light.post._last_msec = -10000
	_player(_host, _client_id).pocket_light.post._last_msec = -10000
	client.pocket_light.post.send(0, "too late")
	await wait_seconds(0.4)
	assert_eq(at_host.size(), 1)


func test_a_forged_message_is_not_taken() -> void:
	var at_host: Array[String] = []
	_player(_host, 1).pocket_light.post.came.connect(func(_from: int, words: String) -> void: at_host.append(words))
	# A client that hands a message out itself, past the host's rules.
	_player(_client, 1).pocket_light.post._deliver.rpc_id(1, 2, "forged")
	await wait_seconds(0.4)
	assert_eq(at_host.size(), 0)


func test_the_flame_is_seen_by_the_other() -> void:
	var own: Player = _player(_client, _client_id)
	var seen: Player = _player(_host, _client_id)
	own.pocket_light.shine(PocketLight.Kind.LIGHTER)
	await wait_until(func() -> bool: return own.lighter.is_burning, 6.0)
	await wait_seconds(0.4)
	assert_true(seen.lighter.is_burning)
	own.pocket_light.shine(PocketLight.Kind.NONE)
	await wait_seconds(0.4)
	assert_false(seen.lighter.is_burning)


func test_the_raised_camcorder_is_seen_and_told_to_a_newcomer() -> void:
	_camera(_host).take(_player(_host, _client_id))
	await wait_seconds(0.4)
	var own: Player = _player(_client, _client_id)
	var seen: Player = _player(_host, _client_id)
	assert_not_null(own.camera_strap.camera(), "on the client's strap")
	own.camera_strap.raise()
	await wait_until(func() -> bool: return seen.camera_strap.lift >= CamcorderPose.AT_EYE, 4.0)
	assert_eq(seen.camera_strap.lift, CamcorderPose.AT_EYE, "the host sees it at the eye")
	# The phone waits until the camera is down; then the others see that too.
	own.pocket_light.read(true)
	await wait_until(func() -> bool: return seen.pocket_light.is_reading, 4.0)
	assert_true(seen.pocket_light.is_reading)
	assert_false(seen.camera_strap.is_out(), "never both")


func test_whoever_leaves_does_not_take_the_camcorder_along() -> void:
	_camera(_host).take(_player(_host, _client_id))
	await wait_seconds(0.4)
	_player(_host, _client_id).camera_strap.pass_on()
	await wait_seconds(0.4)
	assert_eq(_camera(_host).holder_id, 1)
	assert_eq(_camera(_client).holder_id, 1, "the same on both screens")
