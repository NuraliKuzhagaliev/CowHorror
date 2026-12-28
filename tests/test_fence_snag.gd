extends GutTest
## The bars over the gap catch a jacket once: pulled it tears, loud, eased back it lets go in silence; nobody is ever left
## held; the host believes a tear only of somebody who is there, once; whoever joins late sees the strips.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const PORT: int = 24861

var _noise: NoiseSystem
var _snag: FenceSnag
var _player: Player
var _loud: Array[float] = []
var _ends: Array[Node] = []


func before_each() -> void:
	Settings.crouch_toggle = false
	_loud.clear()
	_noise = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void:
		if radius >= 10.0:
			_loud.append(radius))
	_slab(Vector3(76.0, -0.5, 0.0), Vector3(20.0, 1.0, 20.0))
	# The bars: a thin low edge, as the artist's.
	_slab(Vector3(76.0, 1.68, 0.0), Vector3(6.0, 1.0, 0.1))
	_snag = FenceSnag.create(add_child_autofree(Node3D.new()) as Node3D)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(76.0, 0.0, 1.6)
	add_child_autofree(_player)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"crouch"]:
		Input.action_release(action)
	for end: Node in _ends:
		var path: NodePath = end.get_path()
		end.multiplayer.multiplayer_peer.close()
		end.free()
		get_tree().set_multiplayer(null, path)
	_ends.clear()
	await wait_physics_frames(2)


func _slab(center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = center


func _crawl_in() -> void:
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return _snag.is_held, 6.0)
	assert_true(_snag.is_held, "caught at %s, crawl %.1f" % [_player.global_position, _player.gait.crawl])


func test_pulling_on_tears_it_once_and_loud() -> void:
	await _crawl_in()
	var from: int = Time.get_ticks_msec()
	await wait_until(func() -> bool: return not _snag.is_held, 3.0)
	assert_almost_eq((Time.get_ticks_msec() - from) / 1000.0, FenceSnag.TEARS_AFTER, 0.12, "seconds of pulling")
	await wait_physics_frames(3)
	assert_eq(_loud, [FenceSnag.HEARD] as Array[float], "heard once")
	assert_eq(_snag.torn, {1: 0} as Dictionary[int, int])
	assert_not_null(_snag.get_node_or_null(^"Strip0"), "a strip stays on the bar")
	await wait_until(func() -> bool: return _player.global_position.z < -1.2, 4.0)
	assert_lt(_player.global_position.z, -1.2, "through")
	# Out again and in again: nothing holds.
	_player.respawn.rpc_id(1, Vector3(76.0, 0.0, 1.4))
	await wait_until(func() -> bool: return _player.global_position.z < -0.6 or _snag.is_held, 5.0)
	assert_false(_snag.is_held, "once for each")


func test_easing_back_lets_go_in_silence() -> void:
	await _crawl_in()
	await wait_seconds(0.3)
	assert_between(_snag.strain, 0.1, 0.9)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_back")
	await wait_until(func() -> bool: return not _snag.is_held, 3.0)
	assert_false(_snag.is_held, "off the hook")
	assert_eq(_loud.size(), 0, "nobody heard it")
	assert_eq(_snag.torn.size(), 0)
	assert_eq(_player.pace_cap, INF)
	Input.action_release(&"move_back")
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return _player.global_position.z < -1.0, 5.0)
	assert_lt(_player.global_position.z, -1.0, "and through, silently")
	assert_eq(_loud.size(), 0)


func test_nobody_is_left_held() -> void:
	await _crawl_in()
	_player.knock.rpc_id(1, Vector3(0.0, 0.0, 1.0), 0.5)
	await wait_physics_frames(3)
	assert_false(_snag.is_held, "knocked")
	assert_eq(_player.pace_cap, INF)
	assert_eq(_loud.size(), 0)


func test_the_dead_are_let_go() -> void:
	await _crawl_in()
	_player.set_dead(true)
	await wait_physics_frames(3)
	assert_false(_snag.is_held)
	assert_eq(_player.pace_cap, INF)


func test_the_host_believes_a_tear_once_and_only_at_the_gap() -> void:
	_player.set_physics_process(false)
	_player.global_position = Vector3(76.0, 0.0, 8.0)
	_snag._request_tear.rpc_id(1)
	assert_eq(_snag.torn.size(), 0, "from eight metres away")
	_player.global_position = Vector3(76.0, 0.0, 0.5)
	for again: int in 3:
		_snag._request_tear.rpc_id(1)
	assert_eq(_snag.torn.size(), 1)
	assert_eq(_loud.size(), 1, "one tear, one noise")


func _end(peer: ENetMultiplayerPeer) -> FenceSnag:
	var end: Node3D = Node3D.new()
	end.name = "End%d" % _ends.size()
	var api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, NodePath(str(get_path()) + "/" + end.name))
	add_child(end)
	_ends.append(end)
	return FenceSnag.create(end)


func test_whoever_joins_late_sees_the_strips() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 2), OK)
	var host: FenceSnag = _end(server)
	host._hang_strip(1, 2)
	host._hang_strip(77, 3)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", PORT)
	var client: FenceSnag = _end(joiner)
	await wait_until(func() -> bool: return client.torn.size() == 2, 3.0)
	assert_eq(client.torn, {1: 2, 77: 3} as Dictionary[int, int])
	assert_not_null(client.get_node_or_null(^"Strip1"))
