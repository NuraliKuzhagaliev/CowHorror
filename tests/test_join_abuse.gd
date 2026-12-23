extends GutTest
## Strangers who do not follow the rules of coming in (JoinHandshake): they must not take anybody's place. The host is a
## real Net; the strangers are bare connections that say what the test tells them to.

const NET: GDScript = preload("res://autoload/net.gd")
const PORT: int = 24797
## SceneMultiplayer's mark of a packet of its own; 0 after it means authentication.
const ENGINE_SYSTEM_COMMAND: int = 7
const TIMEOUT_SECONDS: float = 3.0

var _ends: Array[Node] = []


func after_each() -> void:
	for end: Node in _ends:
		end.multiplayer.multiplayer_peer.close()
		get_tree().set_multiplayer(null, end.get_path())
		end.free()
	_ends.clear()


func _place(end: Node) -> Node:
	end.name = "End%d" % _ends.size()
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath(str(get_path()) + "/" + end.name))
	add_child(end)
	_ends.append(end)
	return end


func _running_host() -> Node:
	var host: Node = _place(NET.new() as Node)
	assert_eq(host.call("host", PORT), OK)
	assert_true(host.call("start_game"))
	_shake(host).describe_game = func() -> Dictionary: return {"serial": 4, "level": 12, "story": []}
	return host


func _shake(end: Node) -> JoinHandshake:
	return end.get("handshake") as JoinHandshake


## A connection that is still a stranger to the host.
func _stranger() -> SceneMultiplayer:
	var end: Node = _place(Node.new())
	var api: SceneMultiplayer = end.multiplayer as SceneMultiplayer
	api.auth_callback = func(_peer: int, _data: PackedByteArray) -> void: pass
	api.auth_timeout = 0.0
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", PORT)
	api.multiplayer_peer = peer
	await wait_until(func() -> bool: return not api.get_authenticating_peers().is_empty(), TIMEOUT_SECONDS)
	return api


func _say(api: SceneMultiplayer, message: Variant) -> void:
	if api.get_authenticating_peers().has(1):
		api.send_auth(1, var_to_bytes(message))


## The same as bare bytes: an altered copy does not ask its engine whether it is still the time for it.
func _shout(api: SceneMultiplayer, message: Variant) -> void:
	api.multiplayer_peer.set_target_peer(1)
	api.multiplayer_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	api.multiplayer_peer.put_packet(PackedByteArray([ENGINE_SYSTEM_COMMAND, 0]) + var_to_bytes(message))


func _is_gone(api: SceneMultiplayer) -> bool:
	return api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED


func test_saying_hello_again_after_the_welcome_takes_no_place() -> void:
	var host: Node = _running_host()
	for round_index: int in 3:
		var api: SceneMultiplayer = await _stranger()
		_shout(api, ["hello", BuildVersion.stamp(), ""])
		await wait_process_frames(2)
		assert_eq(_shake(host).pending(), 1, "heard")
		_shout(api, ["built", 4])
		for turn: int in 10:
			_shout(api, ["hello", BuildVersion.stamp(), ""])
			await wait_process_frames(1)
		# From here on its engine is left out: it would complain about everything the host now says to a player.
		var line: MultiplayerPeer = api.multiplayer_peer
		api.multiplayer_peer = OfflineMultiplayerPeer.new()
		# Nothing after the mark: "I agree too".
		line.put_packet(PackedByteArray([ENGINE_SYSTEM_COMMAND, 0]))
		await wait_until(
			func() -> bool:
				line.poll()
				return host.multiplayer.get_peers().size() == 1,
			1.0
		)
		assert_eq(host.multiplayer.get_peers().size(), 1, "let in")
		line.close()
		await wait_until(func() -> bool: return host.multiplayer.get_peers().is_empty(), TIMEOUT_SECONDS)
		assert_eq(_shake(host).pending(), 0)


func test_whoever_says_nothing_is_cut_off_and_whoever_builds_is_not() -> void:
	var host: Node = _running_host()
	var silent: SceneMultiplayer = await _stranger()
	var babbling: SceneMultiplayer = await _stranger()
	var building: SceneMultiplayer = await _stranger()
	_say(babbling, ["hello"])
	_say(building, ["hello", BuildVersion.stamp(), ""])
	await wait_seconds(JoinHandshake.HELLO_SECONDS - 1.0)
	assert_false(_is_gone(silent), "a moment to say hello")
	await wait_until(func() -> bool: return _is_gone(silent) and _is_gone(babbling), TIMEOUT_SECONDS)
	assert_true(_is_gone(silent))
	assert_true(_is_gone(babbling))
	assert_false(_is_gone(building))
	assert_eq(_shake(host).pending(), 1)


func test_a_long_message_ends_it() -> void:
	var host: Node = _running_host()
	var api: SceneMultiplayer = await _stranger()
	_say(api, ["hello", "x".repeat(JoinHandshake.MAX_MESSAGE_BYTES), ""])
	await wait_until(func() -> bool: return _is_gone(api), 2.0)
	assert_true(_is_gone(api))
	assert_eq(_shake(host).pending(), 0)


func test_a_flood_of_messages_ends_it() -> void:
	var host: Node = _running_host()
	var api: SceneMultiplayer = await _stranger()
	_say(api, ["hello", BuildVersion.stamp(), ""])
	for count: int in JoinHandshake.MAX_MESSAGES + 1:
		_say(api, ["built", 1])
	await wait_until(func() -> bool: return _is_gone(api), 2.0)
	assert_true(_is_gone(api))
	assert_eq(_shake(host).pending(), 0)


func test_our_own_hello_fits() -> void:
	var hello: Array = ["hello", "2026-12-23 abc1234 a longer stamp than any we make", "f".repeat(JoinHandshake.MAX_TICKET)]
	assert_lt(var_to_bytes(hello).size(), JoinHandshake.MAX_MESSAGE_BYTES)


func test_a_refused_stranger_is_cut_off_soon() -> void:
	var host: Node = _running_host()
	_shake(host).version = "one"
	var api: SceneMultiplayer = await _stranger()
	_say(api, ["hello", "two", ""])
	await wait_until(func() -> bool: return _is_gone(api), 1.0)
	assert_true(_is_gone(api), "it does not hang up by itself")


## Comes in and builds the level at once.
func _friend() -> Node:
	var end: Node = _place(NET.new() as Node)
	_shake(end).game_offered.connect(func(game: Dictionary) -> void: _shake(end).report_loaded(int(game["serial"])))
	return end


func _come_in(end: Node, host: Node) -> void:
	end.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return _is_in(end, host), TIMEOUT_SECONDS)
	# And the ticket arrives.
	await wait_seconds(0.2)


func _is_in(end: Node, host: Node) -> bool:
	return (host.get("registry") as PlayerRegistry).entries.has(end.multiplayer.get_unique_id())


func _go(end: Node, host: Node) -> void:
	var id: int = end.multiplayer.get_unique_id()
	end.call("leave")
	await wait_until(func() -> bool: return not (host.get("registry") as PlayerRegistry).entries.has(id), TIMEOUT_SECONDS)


func _character_of(end: Node, host: Node) -> int:
	var entries: Dictionary = (host.get("registry") as PlayerRegistry).entries
	return int(entries.get(end.multiplayer.get_unique_id(), {}).get("character", -1))


func test_a_stranger_does_not_get_the_character_of_a_friend_who_dropped_out() -> void:
	var host: Node = _running_host()
	var friend: Node = _friend()
	await _come_in(friend, host)
	assert_eq(_character_of(friend, host), 1)
	await _go(friend, host)
	var stranger: Node = _friend()
	await _come_in(stranger, host)
	assert_eq(_character_of(stranger, host), 2, "a free one")
	await _come_in(friend, host)
	assert_eq(_character_of(friend, host), 1, "their own")


func test_a_stranger_takes_it_when_no_other_is_free() -> void:
	var host: Node = _running_host()
	var friends: Array[Node] = [_friend(), _friend(), _friend()]
	for friend: Node in friends:
		await _come_in(friend, host)
	await _go(friends[1], host)
	var stranger: Node = _friend()
	await _come_in(stranger, host)
	assert_eq(_character_of(stranger, host), 2)


func test_strangers_on_their_way_in_do_not_keep_a_friend_out() -> void:
	var host: Node = _running_host()
	var friends: Array[Node] = [_friend(), _friend(), _friend()]
	for friend: Node in friends:
		await _come_in(friend, host)
	await _go(friends[2], host)
	var stranger: SceneMultiplayer = await _stranger()
	_say(stranger, ["hello", BuildVersion.stamp(), "not a ticket"])
	await wait_seconds(0.2)
	assert_eq(_shake(host).pending(), 1)
	await _come_in(friends[2], host)
	assert_eq(_character_of(friends[2], host), 3)
	# The place is taken now: the stranger, done with building, is told so.
	_say(stranger, ["built", 4])
	await wait_until(func() -> bool: return _is_gone(stranger), 2.0)
	assert_eq((host.get("registry") as PlayerRegistry).entries.size(), 4)


func test_a_removed_player_is_told_so_and_cannot_come_back() -> void:
	var host: Node = _running_host()
	var guest: Node = _friend()
	await _come_in(guest, host)
	watch_signals(guest)
	guest.call("remove_player", 1)
	host.call("remove_player", 1)
	assert_true(_is_in(guest, host), "only the host removes, and not itself")
	host.call("remove_player", guest.multiplayer.get_unique_id())
	await wait_for_signal(guest.get("rejected") as Signal, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(guest, "rejected", ["MSG_REMOVED"])
	await wait_until(func() -> bool: return (host.get("registry") as PlayerRegistry).entries.size() == 1, TIMEOUT_SECONDS)
	guest.set("_tickets", {} as Dictionary[String, String])
	guest.call("join", "127.0.0.1", PORT)
	await wait_for_signal(guest.get("rejected") as Signal, TIMEOUT_SECONDS)
	assert_signal_emit_count(guest, "rejected", 2)
	assert_eq((host.get("registry") as PlayerRegistry).entries.size(), 1)


func test_the_level_loader_waits_for_players_only() -> void:
	var host: Node = _running_host()
	var guest: Node = _friend()
	await _come_in(guest, host)
	var loader: LevelLoader = LevelLoader.new()
	host.add_child(loader)
	var id: int = guest.multiplayer.get_unique_id()
	loader.is_player = func(_peer: int) -> bool: return false
	loader._wait_for_everyone()
	assert_eq(loader._waiting, [1] as Array[int])
	loader.is_player = func(peer: int) -> bool: return peer == id
	loader._wait_for_everyone()
	assert_eq(loader._waiting, [1, id] as Array[int])
	assert_almost_eq(loader._time_left, LevelLoader.TIMEOUT_SECONDS, 0.01)
	loader._stop_waiting_for(1)
	assert_almost_eq(loader._time_left, LevelLoader.LAST_ONE_SECONDS, 0.01)
	assert_true(LevelLoader.LAST_ONE_SECONDS >= 30.0, "a slow laptop needs its time")


func test_a_place_that_is_none_is_not_believed() -> void:
	var body: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	body.name = "7"
	add_child_autofree(body)
	var sync: PlayerSync = body.get_node(^"Sync") as PlayerSync
	sync.net_position = Vector3(NAN, 0.0, INF)
	sync.net_pitch = NAN
	sync._on_synchronized()
	assert_eq(sync.net_pitch, 0.0)
	assert_false(sync._interpolator.sample(sync._now()), "not shown")
	sync.net_position = Vector3(1.0, 0.0, 0.0)
	sync._on_synchronized()
	assert_true(sync._interpolator.sample(sync._now()))
