extends GutTest
## Hosts and joins over the loopback address, each end with its own multiplayer branch.

const NET: GDScript = preload("res://autoload/net.gd")
const PORT: int = 24771
const TIMEOUT_SECONDS: float = 3.0

var _ends: Array[Node] = []


func after_each() -> void:
	for end: Node in _ends:
		end.call("leave")
		get_tree().set_multiplayer(null, end.get_path())
		end.free()
	_ends.clear()


func test_a_client_joins_the_host() -> void:
	var host: Node = _new_end()
	assert_eq(host.call("host", PORT), OK)
	var client: Node = _new_end()
	assert_eq(client.call("join", "127.0.0.1", PORT), OK)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1, TIMEOUT_SECONDS)
	assert_eq(host.multiplayer.get_peers().size(), 1)
	assert_true(host.multiplayer.is_server())
	assert_false(client.multiplayer.is_server())


func test_a_fifth_player_is_not_let_in() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	for i: int in 4:
		_new_end().call("join", "127.0.0.1", PORT)
	await wait_seconds(1.0)
	assert_eq(host.multiplayer.get_peers().size(), 3)


func test_leaving_returns_to_solo_and_the_host_notices() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1, TIMEOUT_SECONDS)
	client.call("leave")
	await wait_until(func() -> bool: return host.multiplayer.get_peers().is_empty(), TIMEOUT_SECONDS)
	assert_true(host.multiplayer.get_peers().is_empty())
	assert_true(client.multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	assert_true(client.multiplayer.is_server())


func _new_end() -> Node:
	var end: Node = NET.new()
	end.name = "End%d" % _ends.size()
	add_child(end)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), end.get_path())
	_ends.append(end)
	return end
