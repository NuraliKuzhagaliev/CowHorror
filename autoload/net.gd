extends Node
## The connection and the lobby (docs/TECH_ARCHITECTURE.md sections 5.2 and 5.4).
## Direct IP (ENet) for development, Steam lobbies for real play. Solo uses Godot's offline peer.

signal registry_changed
## The host pressed Start; emitted on every peer.
signal started
## Someone else left; emitted on everyone who stays.
signal player_left(character: int)
## The host refused or removed us; the argument is a translation key.
signal rejected(reason_key: String)
## Somebody came into the running game; emitted on everyone.
signal player_joined(character: int)
## Host: somebody came into the running game; the level already stands on their side.
signal joined_late(peer_id: int)

const DEFAULT_PORT: int = 24680
## The host plus three clients: four players.
const MAX_CLIENTS: int = 3
## Extra connections, so that a refused joiner can be told why.
const SPARE_SLOTS: int = 4
## A refused peer that has not hung up by itself after this long is cut off.
const REJECT_GRACE_SECONDS: float = 0.3
## A silent connection counts as lost after this long, instead of ENet's default 30 s.
const TIMEOUT_MIN_MSEC: int = 5000
const TIMEOUT_MAX_MSEC: int = 10000
## The host hears no more wishes of one player in the lobby (another hero, ready or not) than this within a second.
const MOST_WISHES: int = 5

var registry: PlayerRegistry = PlayerRegistry.new()
var is_started: bool = false
## Host: the puzzle seed of a saved game that is waiting for Start; -1 means a fresh random seed.
var next_seed: int = -1
var steam: SteamService = SteamService.new()
## Host: who dropped out of the running game, character -> who played it: whoever comes back gets theirs.
var _left: Dictionary[int, String] = {}
## Host: who the peers are: their Steam account, or over a direct connection the ticket they were given (see `_who_is`).
var _identities: Dictionary[int, String] = {}
## Host: when the last wishes of each peer were heard (msec), the oldest first.
var _wishes: Dictionary[int, PackedInt64Array] = {}
## Host: who was removed from this session.
var _removed: Dictionary[String, bool] = {}
## The tickets hosts gave us, by address: shown when we come back.
var _tickets: Dictionary[String, String] = {}
var _address: String = ""
## How a newcomer gets in, also into a running game (Main tells it about the game).
var handshake: JoinHandshake = JoinHandshake.new()


func _ready() -> void:
	# Whoever plays alone and has stopped the game can still be invited and called.
	process_mode = Node.PROCESS_MODE_ALWAYS
	steam.name = "Steam"
	add_child(steam)
	handshake.name = "Handshake"
	handshake.may_join = _why_not
	handshake.is_known = func(peer_id: int, newcomer: JoinHandshake.Newcomer) -> bool:
		var who: String = _who_is(peer_id, newcomer.ticket)
		return who != "" and _left.values().has(who)
	handshake.is_game_running = func() -> bool: return is_started
	handshake.refused.connect(_on_refused)
	handshake.game_offered.connect(func(_game: Dictionary) -> void: is_started = true)
	add_child(handshake)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, MAX_CLIENTS + SPARE_SLOTS)
	if error == OK:
		_start_hosting(peer)
	return error


## A Steam session has the shape of a direct one: every guest is connected to the host alone, who passes on what the guests
## say to each other. (`host_with_lobby` and `connect_to_lobby` also connect the guests with each other; nobody lets such a
## peer in (JoinHandshake), so two guests lost the game together when the time for that was up.)
static func _steam_peer() -> SteamMultiplayerPeer:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	return peer


## Hosts for the Steam lobby we have just created: its members find us as its owner.
func host_steam() -> Error:
	var peer: SteamMultiplayerPeer = _steam_peer()
	var error: Error = peer.create_host(0) as Error
	if error == OK:
		_start_hosting(peer)
	return error


## Connects to the owner of a Steam lobby we have just joined.
func join_steam(lobby_id: int) -> Error:
	var owner_id: int = Steam.getLobbyOwner(lobby_id)
	if owner_id == 0:
		return ERR_CANT_CONNECT
	var peer: SteamMultiplayerPeer = _steam_peer()
	var error: Error = peer.create_client(owner_id, 0) as Error
	if error == OK:
		_reset()
		multiplayer.multiplayer_peer = peer
	return error


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error == OK:
		_reset()
		_address = "%s:%d" % [address, port]
		handshake.ticket = _tickets.get(_address, "")
		multiplayer.multiplayer_peer = peer
	return error


## Closes any connection and goes back to solo.
func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	steam.leave_lobby()
	_reset()


## Round trip to a connected peer in milliseconds, or -1 if unknown.
## Clients only have a direct connection to the host (peer 1).
func ping_ms(peer_id: int) -> int:
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection == null:
		return -1
	return roundi(connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


## Asks the host for a character.
func choose_character(character: int) -> void:
	if not _is_listed():
		return
	_request_character.rpc_id(1, character)


func set_ready(is_ready: bool) -> void:
	if not _is_listed():
		return
	_request_ready.rpc_id(1, is_ready)


## Host only. Tells a peer why; the peer then hangs up, or is cut off after a grace period.
## Cutting it off at once would make every packet already on its way to it an error.
func reject(peer_id: int, reason_key: String) -> void:
	if not multiplayer.get_peers().has(peer_id):
		return
	SteamService.note("player %d sent out: %s" % [peer_id, reason_key])
	_apply_rejected.rpc_id(peer_id, reason_key)
	await get_tree().create_timer(REJECT_GRACE_SECONDS).timeout
	if not multiplayer.get_peers().has(peer_id):
		return
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection != null:
		connection.peer_disconnect_later()
	else:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)


## Host only. This player is sent out and cannot come back while this session lasts.
func remove_player(peer_id: int) -> void:
	if not multiplayer.is_server() or peer_id == 1 or not registry.entries.has(peer_id):
		return
	var mark: String = _mark_of(peer_id)
	if mark != "":
		_removed[mark] = true
	reject(peer_id, "MSG_REMOVED")


## The Steam account behind a peer, 0 when it is not a Steam game.
func steam_id_of(peer_id: int) -> int:
	var peer: SteamMultiplayerPeer = multiplayer.multiplayer_peer as SteamMultiplayerPeer
	return peer.get_steam_id_for_peer_id(peer_id) if peer != null else 0


## Host only. Starts the game if everyone is ready. The Steam lobby stays open: whoever drops out can come back.
func start_game() -> bool:
	if not multiplayer.is_server() or is_started or not registry.can_start():
		return false
	_apply_start.rpc(next_seed if next_seed >= 0 else randi())
	next_seed = -1
	return true


@rpc("any_peer", "call_local", "reliable")
func _request_character(character: int) -> void:
	var peer_id: int = _sender()
	if _is_news(peer_id, "character", character) and _may_wish(peer_id) and registry.choose(peer_id, character):
		_publish()


@rpc("any_peer", "call_local", "reliable")
func _request_ready(is_ready: bool) -> void:
	var peer_id: int = _sender()
	if _is_news(peer_id, "ready", is_ready) and _may_wish(peer_id):
		registry.set_ready(peer_id, is_ready)
		_publish()


## Host: in the lobby, from somebody who is in it, and something would be different afterwards.
func _is_news(peer_id: int, what: String, wanted: Variant) -> bool:
	return multiplayer.is_server() and not is_started and registry.entries.has(peer_id) and registry.entries[peer_id][what] != wanted


## Host: each wish is told to everybody, so nobody gets to flood the lobby with them.
func _may_wish(peer_id: int) -> bool:
	var now: int = GameClock.msec()
	var heard: PackedInt64Array = _wishes.get(peer_id, PackedInt64Array())
	while not heard.is_empty() and now - heard[0] >= 1000:
		heard.remove_at(0)
	var may: bool = heard.size() < MOST_WISHES
	if may:
		heard.append(now)
	_wishes[peer_id] = heard
	return may


@rpc("authority", "call_remote", "reliable")
func _apply_registry(entries: Dictionary) -> void:
	registry.entries.assign(entries)
	registry_changed.emit()


@rpc("authority", "call_local", "reliable")
func _apply_start(seed_value: int) -> void:
	SeedService.seed_value = seed_value
	is_started = true
	started.emit()


@rpc("authority", "call_local", "reliable")
func _apply_player_left(character: int) -> void:
	player_left.emit(character)


@rpc("authority", "call_local", "reliable")
func _apply_player_joined(character: int) -> void:
	player_joined.emit(character)


## Over a direct connection there are no accounts: this shows the host later that it is us again.
@rpc("authority", "call_remote", "reliable")
func _apply_ticket(ticket: String) -> void:
	if ticket.length() <= JoinHandshake.MAX_TICKET:
		_tickets[_address] = ticket


func _connection_to(peer_id: int) -> ENetPacketPeer:
	var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null or not multiplayer.get_peers().has(peer_id):
		return null
	if not multiplayer.is_server() and peer_id != 1:
		return null
	return peer.get_peer(peer_id)


@rpc("authority", "call_remote", "reliable")
func _apply_rejected(reason_key: String) -> void:
	rejected.emit(reason_key)
	# Not now: this packet is still being read.
	leave.call_deferred()


## True once the host has put us in the registry.
func _is_listed() -> bool:
	return registry.entries.has(multiplayer.get_unique_id())


## The caller of the current RPC; the host's own calls count as peer 1.
func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return 1 if sender == 0 else sender


func _publish() -> void:
	_apply_registry.rpc(registry.entries)
	registry_changed.emit()


## Host: the lobby shows everybody whose hero that is.
func _name_account(peer_id: int) -> void:
	if not multiplayer.multiplayer_peer is SteamMultiplayerPeer:
		return
	var account: String = Steam.getPersonaName() if peer_id == 1 else Steam.getFriendPersonaName(steam_id_of(peer_id))
	if account != "":
		registry.entries[peer_id]["account"] = account


func _start_hosting(peer: MultiplayerPeer) -> void:
	_reset()
	multiplayer.multiplayer_peer = peer
	registry.add(1)
	_name_account(1)
	registry_changed.emit()


func _reset() -> void:
	registry = PlayerRegistry.new()
	is_started = false
	next_seed = -1
	handshake.reset()
	handshake.ticket = ""
	_address = ""
	_left.clear()
	_identities.clear()
	_wishes.clear()
	_removed.clear()


## Host: why this newcomer cannot come in now, or "". Strangers on their way in do not keep out whoever comes back.
func _why_not(peer_id: int, newcomer: JoinHandshake.Newcomer) -> String:
	if _removed.has(_mark_of(peer_id)):
		return "MSG_REMOVED"
	if is_started and not handshake.describe_game.is_valid():
		return "MSG_ALREADY_STARTED"
	var taken: int = registry.entries.size() + handshake.pending(peer_id, newcomer.is_known)
	return "MSG_FULL" if taken >= PlayerRegistry.MAX_PLAYERS else ""


## Host: who somebody is, "" when that cannot be told. Steam vouches for the account; a ticket is a secret only its owner
## has heard.
func _who_is(peer_id: int, ticket: String) -> String:
	if multiplayer.multiplayer_peer is SteamMultiplayerPeer:
		var steam_id: int = steam_id_of(peer_id)
		return "steam:%d" % steam_id if steam_id != 0 else ""
	return "ticket:" + ticket if ticket != "" else ""


## Host: what a removed player is known by. Not the ticket, which they could throw away: the Steam account or the address.
func _mark_of(peer_id: int) -> String:
	var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null:
		return _who_is(peer_id, "")
	var connection: ENetPacketPeer = peer.get_peer(peer_id)
	return "address:" + connection.get_remote_address() if connection != null else ""


## Host: the characters for a newcomer, best first: the one they had, then those nobody had. One whose player dropped out
## goes to a stranger only when there is no other (PlayerRegistry.add).
func _characters_for(who: String) -> Array[int]:
	var wanted: Array[int] = []
	for character: int in PlayerRegistry.CHARACTERS.size():
		if not _left.has(character):
			wanted.append(character)
		elif who != "" and _left[character] == who:
			wanted.push_front(character)
	return wanted


## Host: remembers who this peer is, for when they drop out and come back.
func _remember(peer_id: int, who: String) -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var ticket: String = Crypto.new().generate_random_bytes(16).hex_encode()
		_apply_ticket.rpc_id(peer_id, ticket)
		who = _who_is(peer_id, ticket)
	_identities[peer_id] = who


func _on_refused(reason_key: String) -> void:
	rejected.emit(reason_key)
	leave.call_deferred()


func _on_peer_connected(peer_id: int) -> void:
	SteamService.note("peer %d is in" % peer_id)
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection != null:
		connection.set_timeout(0, TIMEOUT_MIN_MSEC, TIMEOUT_MAX_MSEC)
	if not multiplayer.is_server():
		return
	var newcomer: JoinHandshake.Newcomer = handshake.arrived(peer_id)
	if newcomer == null or (is_started and not handshake.is_up_to_date(newcomer)):
		# The game started, or went on to another level, in the very moment of coming in.
		reject(peer_id, "MSG_JOIN_AGAIN")
		return
	var who: String = _who_is(peer_id, newcomer.ticket)
	if not registry.add(peer_id, _characters_for(who)):
		reject(peer_id, "MSG_FULL")
		return
	_left.erase(int(registry.entries[peer_id]["character"]))
	_remember(peer_id, who)
	_name_account(peer_id)
	_publish()
	if is_started:
		joined_late.emit(peer_id)
		_apply_player_joined.rpc(int(registry.entries[peer_id]["character"]))


func _on_peer_disconnected(peer_id: int) -> void:
	SteamService.note("peer %d is gone" % peer_id)
	if not multiplayer.is_server() or not registry.entries.has(peer_id):
		return
	var character: int = registry.entries[peer_id]["character"]
	registry.remove(peer_id)
	if is_started:
		_left[character] = _identities.get(peer_id, "")
	_identities.erase(peer_id)
	_wishes.erase(peer_id)
	# Later in the frame: others may have left at the same moment and not be gone yet.
	_announce_left.call_deferred(character)


func _announce_left(character: int) -> void:
	if multiplayer.is_server():
		_publish()
		_apply_player_left.rpc(character)
