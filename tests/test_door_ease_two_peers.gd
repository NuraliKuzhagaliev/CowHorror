extends GutTest
## A guest eases a door open (DoorEase): two peers over ENet in one process, each its own branch and physics world. The
## host moves the leaf for the guest's hand, and both see the same crack.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")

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
	var view: SubViewport = SubViewport.new()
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
	var stage: Node3D = Node3D.new()
	stage.name = "Stage"
	side.add_child(stage)
	var door: Door = DOOR.instantiate() as Door
	door.name = "Door"
	door.position = Vector3(-0.49, 0.0, -0.85)
	stage.add_child(door)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = str(_client_id)
	player.position = Vector3(0.12, 0.05, 0.0)
	side.add_child(player)


## They come while a hand is at the door: they see the leaf go on, and stop where it stops for the others.
func test_whoever_joins_while_a_hand_is_at_it_sees_the_same_crack() -> void:
	var there: Door = _host.get_node(^"Stage/Door") as Door
	var here: Door = _client.get_node(^"Stage/Door") as Door
	var hand: Player = _host.get_node(NodePath(str(_client_id))) as Player
	await wait_seconds(0.4)
	there.easing._on_eased(hand, DoorEase.Way.ON)
	await wait_seconds(0.4)
	# As with a level that was just built: nothing has been heard of the door yet.
	here.easing.drop()
	here.hold_leaf(0.0)
	await wait_physics_frames(4)
	assert_almost_eq(here.lean(), 0.0, 0.001)
	there._send_state(_client_id)
	await wait_seconds(0.4)
	assert_true(here.easing.is_held())
	assert_almost_eq(here.lean(), there.lean(), deg_to_rad(6.0), "it goes on for them too")
	here.easing.drop()
	there.easing.let_go()
	await wait_seconds(0.8)
	assert_almost_eq(here.lean(), there.lean(), 0.001, "whatever they have missed of it, they see the same crack")


## Less than what counts as open is still a crack: a late guest and a save have it too.
func test_a_leaf_left_just_off_its_frame_is_told_as_it_stands() -> void:
	var there: Door = _host.get_node(^"Stage/Door") as Door
	var here: Door = _client.get_node(^"Stage/Door") as Door
	await wait_seconds(0.4)
	there.hold_leaf(Door.AJAR_FROM * 0.6)
	assert_false(there.is_open)
	there._send_state(_client_id)
	await wait_seconds(0.3)
	assert_almost_eq(here.lean(), Door.AJAR_FROM * 0.6, 0.001)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(there.get_state())) as Dictionary
	there.hold_leaf(0.0)
	there.set_state(saved)
	assert_almost_eq(there.lean(), Door.AJAR_FROM * 0.6, 0.001)


func test_the_host_moves_the_leaf_for_a_guest_and_both_see_the_same_crack() -> void:
	var there: Door = _host.get_node(^"Stage/Door") as Door
	var here: Door = _client.get_node(^"Stage/Door") as Door
	var hand: Interactor = (_client.get_node(NodePath(str(_client_id))) as Player).get_node(^"%Interactor") as Interactor
	# Both peers live in one tree here: the path a guest names has to be that of the host's copy (it is the same one in
	# the game).
	var use: NodePath = there.get_node(^"%Interactable").get_path()
	await wait_seconds(0.5)
	hand._request_ease.rpc_id(1, use, DoorEase.Way.ON)
	await wait_seconds(0.8)
	assert_true(there.easing.is_held(), "the host moves it for the guest's hand")
	assert_gt(absf(there.lean()), deg_to_rad(10.0))
	assert_almost_eq(here.lean(), there.lean(), deg_to_rad(6.0), "the guest sees it come")
	hand._request_ease.rpc_id(1, use, DoorEase.Way.LET_GO)
	await wait_seconds(0.5)
	assert_false(there.easing.is_held())
	assert_false(here.easing.is_held())
	assert_almost_eq(here.lean(), there.lean(), 0.001, "both see the same crack")
	assert_true(here.is_ajar)
	assert_true(there.is_ajar)
	hand._request_interact.rpc_id(1, use, 0.1)
	await wait_seconds(1.3)
	assert_almost_eq(absf(there.lean()), Door.OPEN_ANGLE, 0.01, "a tap swings it the rest of the way")
	assert_almost_eq(here.lean(), there.lean(), 0.001)
	assert_true(here.is_wide())
	hand._request_ease.rpc_id(1, use, 77)
	await wait_seconds(0.2)
	assert_false(there.easing.is_held(), "nonsense is not answered")
