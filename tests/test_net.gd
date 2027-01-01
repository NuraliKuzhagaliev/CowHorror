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


func test_a_joiner_gets_a_character_and_the_host_cannot_start_until_ready() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	assert_eq(client.get("registry").entries.size(), 2)
	assert_false(host.call("start_game"))
	client.call("choose_character", 3)
	client.call("set_ready", true)
	await wait_until(func() -> bool: return host.get("registry").can_start(), TIMEOUT_SECONDS)
	assert_eq(host.get("registry").owner_of(3), client.multiplayer.get_unique_id())
	assert_true(host.call("start_game"))
	await wait_until(func() -> bool: return client.get("is_started"), TIMEOUT_SECONDS)
	assert_true(client.get("is_started"))


func test_the_start_uses_the_seed_of_a_waiting_saved_game_once() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	client.call("choose_character", 3)
	client.call("set_ready", true)
	await wait_until(func() -> bool: return host.get("registry").can_start(), TIMEOUT_SECONDS)
	host.set("next_seed", 31)
	assert_true(host.call("start_game"))
	assert_eq(SeedService.seed_value, 31, "the host's start took the saved seed")
	assert_eq(host.get("next_seed"), -1, "used once")
	SeedService.seed_value = 1


func test_nobody_can_join_after_start() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	assert_true(host.call("start_game"))
	_new_end().call("join", "127.0.0.1", PORT)
	await wait_seconds(1.0)
	assert_true(host.multiplayer.get_peers().is_empty())
	assert_eq(host.get("registry").entries.size(), 1)


func test_a_late_joiner_is_told_why() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	assert_true(host.call("start_game"))
	var client: Node = _new_end()
	watch_signals(client)
	client.call("join", "127.0.0.1", PORT)
	await wait_for_signal(client.rejected, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(client, "rejected", ["MSG_ALREADY_STARTED"])


## A host whose game runs: `describe` says what a newcomer has to build.
func _running_host(describe: Callable) -> Node:
	var host: Node = _new_end()
	host.call("host", PORT)
	assert_true(host.call("start_game"))
	(host.get("handshake") as JoinHandshake).describe_game = describe
	return host


func test_a_newcomer_is_let_in_once_the_level_stands() -> void:
	var host: Node = _running_host(func() -> Dictionary: return {"serial": 4, "level": 12, "story": []})
	watch_signals(host)
	var client: Node = _new_end()
	var shake: JoinHandshake = client.get("handshake") as JoinHandshake
	watch_signals(shake)
	client.call("join", "127.0.0.1", PORT)
	await wait_for_signal(shake.game_offered, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(shake, "game_offered", [{"serial": 4, "level": 12, "story": []}])
	await wait_seconds(0.3)
	assert_true(host.multiplayer.get_peers().is_empty(), "still building")
	shake.report_loaded(4)
	await wait_until(func() -> bool: return host.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(host, "joined_late", [client.multiplayer.get_unique_id()])
	assert_true(client.get("is_started"))


func test_a_newcomer_gets_the_next_level_when_the_host_went_on() -> void:
	var game: Dictionary = {"serial": 4, "level": 12, "story": []}
	var host: Node = _running_host(func() -> Dictionary: return game)
	var client: Node = _new_end()
	var shake: JoinHandshake = client.get("handshake") as JoinHandshake
	client.call("join", "127.0.0.1", PORT)
	await wait_for_signal(shake.game_offered, TIMEOUT_SECONDS)
	game["serial"] = 5
	game["level"] = 13
	shake.report_loaded(4)
	watch_signals(shake)
	await wait_for_signal(shake.game_offered, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(shake, "game_offered", [{"serial": 5, "level": 13, "story": []}])
	assert_true(host.multiplayer.get_peers().is_empty())
	shake.report_loaded(5)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1, TIMEOUT_SECONDS)
	assert_eq(host.multiplayer.get_peers().size(), 1)


func test_whoever_comes_back_gets_their_character() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	client.call("choose_character", 3)
	client.call("set_ready", true)
	await wait_until(func() -> bool: return host.get("registry").can_start(), TIMEOUT_SECONDS)
	host.call("start_game")
	(host.get("handshake") as JoinHandshake).describe_game = func() -> Dictionary: return {"serial": 1, "level": 12, "story": []}
	await wait_seconds(0.2)
	client.call("leave")
	await wait_until(func() -> bool: return host.get("registry").entries.size() == 1, TIMEOUT_SECONDS)
	var shake: JoinHandshake = client.get("handshake") as JoinHandshake
	client.call("join", "127.0.0.1", PORT)
	await wait_for_signal(shake.game_offered, TIMEOUT_SECONDS)
	shake.report_loaded(1)
	await wait_until(func() -> bool: return host.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	assert_eq(host.get("registry").owner_of(3), client.multiplayer.get_unique_id())


func test_another_version_is_told_so() -> void:
	var host: Node = _new_end()
	(host.get("handshake") as JoinHandshake).version = "2026-12-23 abc1234"
	host.call("host", PORT)
	var client: Node = _new_end()
	(client.get("handshake") as JoinHandshake).version = "2026-12-01 fff0000"
	watch_signals(client)
	client.call("join", "127.0.0.1", PORT)
	await wait_for_signal(client.rejected, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(client, "rejected", ["MSG_OTHER_VERSION"])


func test_a_fifth_player_is_told_the_game_is_full() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	for i: int in 3:
		_new_end().call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return host.get("registry").entries.size() == 4, TIMEOUT_SECONDS)
	var fifth: Node = _new_end()
	watch_signals(fifth)
	fifth.call("join", "127.0.0.1", PORT)
	await wait_for_signal(fifth.rejected, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(fifth, "rejected", ["MSG_FULL"])


func test_each_side_knows_its_ping() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.call("ping_ms", 1) >= 0, TIMEOUT_SECONDS)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1, TIMEOUT_SECONDS)
	assert_between(client.call("ping_ms", 1) as int, 0, 1000)
	assert_between(host.call("ping_ms", client.multiplayer.get_unique_id()) as int, 0, 1000)
	assert_eq(host.call("ping_ms", 999), -1)


func _new_end() -> Node:
	var end: Node = NET.new()
	end.name = "End%d" % _ends.size()
	# The branch must exist before _ready() connects to its signals.
	var path: NodePath = NodePath(str(get_path()) + "/" + end.name)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), path)
	add_child(end)
	_ends.append(end)
	return end


## Every wish is told to everybody: one that changes nothing is not, and nobody floods the lobby with them.
func test_wishes_in_the_lobby_that_change_nothing_or_come_too_often_are_not_told() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	var me: int = client.multiplayer.get_unique_id()
	await wait_seconds(0.2)
	watch_signals(host)
	for again: int in 4:
		client.call("set_ready", false)
		client.call("choose_character", int(client.get("registry").entries[me]["character"]))
	await wait_seconds(0.3)
	assert_signal_emit_count(host, "registry_changed", 0, "nothing new")
	for again: int in 20:
		client.call("set_ready", again % 2 == 0)
	await wait_seconds(0.3)
	assert_signal_emit_count(host, "registry_changed", int(host.get("MOST_WISHES")), "no more than these in a second")
	await wait_seconds(1.0)
	client.call("set_ready", not bool(host.get("registry").entries[me]["ready"]))
	client.call("choose_character", 3)
	await wait_until(func() -> bool: return host.get("registry").owner_of(3) == me, TIMEOUT_SECONDS)
	assert_eq(host.get("registry").owner_of(3), me, "heard again a second later")


func test_whoever_is_removed_in_the_lobby_reads_why_and_the_others_can_start() -> void:
	var host: Node = _new_end()
	host.call("host", PORT)
	var client: Node = _new_end()
	client.call("join", "127.0.0.1", PORT)
	await wait_until(func() -> bool: return client.get("registry").entries.size() == 2, TIMEOUT_SECONDS)
	assert_false(host.get("registry").can_start(), "never ready")
	watch_signals(client)
	host.call("remove_player", client.multiplayer.get_unique_id())
	await wait_for_signal(client.rejected, TIMEOUT_SECONDS)
	assert_signal_emitted_with_parameters(client, "rejected", ["MSG_REMOVED"])
	await wait_until(func() -> bool: return host.get("registry").entries.size() == 1, TIMEOUT_SECONDS)
	assert_true(host.get("registry").can_start())
