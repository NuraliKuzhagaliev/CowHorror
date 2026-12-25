extends GutTest
## Three in one session. Over Steam the guests used to be connected with each other as well (a mesh); nobody answered their
## greetings, and when the time for that was up both guests left the game ("Could not connect", 90 s after the second came).

const NET: GDScript = preload("res://autoload/net.gd")
const PORT: int = 24861
const GUESTS: Array[int] = [7001, 7002]
const AUTH_SECONDS: float = 1.5

var _ends: Array[Node] = []
var _reasons: Array[String] = []


func after_each() -> void:
	for end: Node in _ends:
		end.multiplayer.multiplayer_peer.close()
		get_tree().set_multiplayer(null, end.get_path())
		end.free()
	_ends.clear()
	_reasons.clear()


func _end() -> Node:
	var end: Node = NET.new() as Node
	end.name = "Net%d" % _ends.size()
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath(str(get_path()) + "/" + end.name))
	add_child(end)
	(end.multiplayer as SceneMultiplayer).auth_timeout = AUTH_SECONDS
	end.connect(&"rejected", func(reason: String) -> void: _reasons.append(reason))
	_ends.append(end)
	return end


func _listed(host: Node) -> int:
	return (host.get("registry") as PlayerRegistry).entries.size()


## One wire between two peers of a mesh.
func _wire(one: ENetMultiplayerPeer, one_id: int, other: ENetMultiplayerPeer, other_id: int, port: int) -> void:
	var here: ENetConnection = ENetConnection.new()
	var there: ENetConnection = ENetConnection.new()
	here.create_host_bound("127.0.0.1", port, 1)
	there.create_host(1)
	there.connect_to_host("127.0.0.1", port, 8)
	var up: Array[bool] = [false, false]
	for turn: int in 200:
		# Both are served every time: the side that is up first still owes the other its answer.
		up[0] = here.service()[0] == ENetConnection.EVENT_CONNECT or up[0]
		up[1] = there.service()[0] == ENetConnection.EVENT_CONNECT or up[1]
		if up[0] and up[1]:
			break
		await wait_physics_frames(1)
	assert_true(up[0] and up[1], "wired")
	assert_eq(one.add_mesh_peer(other_id, here), OK)
	assert_eq(other.add_mesh_peer(one_id, there), OK)


func test_guests_connected_with_each_other_do_not_lose_the_host() -> void:
	var ids: Array[int] = [1, GUESTS[0], GUESTS[1]]
	var peers: Array[ENetMultiplayerPeer] = []
	for id: int in ids:
		var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
		assert_eq(peer.create_mesh(id), OK)
		peers.append(peer)
		if id == 1:
			_end().call("_start_hosting", peer)
		else:
			_end().multiplayer.multiplayer_peer = peer
	await _wire(peers[0], 1, peers[1], ids[1], PORT)
	await _wire(peers[0], 1, peers[2], ids[2], PORT + 1)
	await _wire(peers[1], ids[1], peers[2], ids[2], PORT + 2)
	await wait_until(func() -> bool: return _listed(_ends[0]) == 3, 3.0)
	assert_eq(_listed(_ends[0]), 3, "both came in")
	await wait_seconds(AUTH_SECONDS * 2.0)
	assert_eq(_listed(_ends[0]), 3, "and both are still there")
	assert_eq(_reasons, [] as Array[String])


func test_three_over_the_host_hear_of_each_other_and_stay() -> void:
	assert_eq(_end().call("host", PORT + 5), OK)
	for guest: int in 2:
		assert_eq(_end().call("join", "127.0.0.1", PORT + 5), OK)
	await wait_until(func() -> bool: return _listed(_ends[1]) == 3 and _listed(_ends[2]) == 3, 3.0)
	await wait_seconds(AUTH_SECONDS * 2.0)
	for end: Node in _ends:
		assert_eq(_listed(end), 3)
		assert_eq(end.multiplayer.get_peers().size(), 2, "the other guest is known through the host")


## The guests' wires go to the host only, who passes things on: the same shape as a direct game.
func test_a_steam_session_goes_over_the_host() -> void:
	assert_true((NET.call("_steam_peer") as SteamMultiplayerPeer).server_relay)
