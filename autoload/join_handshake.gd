class_name JoinHandshake
extends Node
## What happens between "connected" and "playing along" (a child of Net). Godot keeps a new peer apart (SceneMultiplayer's
## authentication) until both sides agree. In the lobby they agree at once. In a running game the newcomer first builds
## the level the host is in, so that everything the host tells a new peer (every `peer_connected` in the levels) finds
## its node; only then is it let in. A newcomer that finishes a level the host has left meanwhile gets the next one.

## The newcomer: build this level and call `report_loaded` (see `describe_game`).
signal game_offered(game: Dictionary)
## The newcomer: the host says no (a translation key).
signal refused(reason_key: String)

const OTHER_VERSION: String = "MSG_OTHER_VERSION"
const FAILED: String = "MSG_CONNECT_FAILED"
## Long enough to read the largest level on a slow disk.
const TIMEOUT_SECONDS: float = 90.0
## Whoever has connected and says nothing sensible for this long is cut off.
const HELLO_SECONDS: float = 10.0
## A refused newcomer hangs up itself; it is cut off after this (the reason has been sent by then).
const REFUSE_GRACE_SECONDS: float = 0.3
## A newcomer has little to say: anything longer, or more of it, is not from this game.
const MAX_MESSAGE_BYTES: int = 256
const MAX_MESSAGES: int = 32
const MAX_TICKET: int = 64
## Nobody has built any level yet.
const NOTHING: int = -1

## Where the host stands with a newcomer. WELCOME: agreed, the engine has not made it a peer yet. GONE: refused.
enum Stage { SILENT, BUILDING, WELCOME, GONE }


## Host: somebody who has connected and is not a peer yet.
class Newcomer:
	extends RefCounted
	var stage: Stage = Stage.SILENT
	var age: float = 0.0
	var messages: int = 0
	## What it says it was given when it was here before (Net checks it).
	var ticket: String = ""
	## A player of this session who dropped out.
	var is_known: bool = false
	## The level loads (serials) it was told to build, has built, and was let in with.
	var told: int = NOTHING
	var built: int = NOTHING
	var let_in: int = NOTHING


## Host: (peer id, newcomer) -> "" when this newcomer may come, else the reason why not.
var may_join: Callable
## Host: (peer id, newcomer) -> whether it is a player of this session who dropped out.
var is_known: Callable
## Host: {"serial": int, "level": int, "story": Array}: the running game, {} while the host is between two levels or places.
## Not set, or no running game: the newcomer joins the lobby.
var describe_game: Callable
var is_game_running: Callable
var version: String = BuildVersion.stamp()
## The newcomer: the ticket this host gave us earlier in the session, "" if none.
var ticket: String = ""

var _newcomers: Dictionary[int, Newcomer] = {}


func _ready() -> void:
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	api.auth_timeout = TIMEOUT_SECONDS
	api.auth_callback = _on_message
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_failed)
	api.peer_disconnected.connect(func(peer_id: int) -> void: _newcomers.erase(peer_id))


## How many others than this one are on their way in; `known_only`: only those who come back.
func pending(but: int = 0, known_only: bool = false) -> int:
	var count: int = 0
	for peer: int in _newcomers:
		var newcomer: Newcomer = _newcomers[peer]
		if peer != but and newcomer.stage in [Stage.BUILDING, Stage.WELCOME] and (newcomer.is_known or not known_only):
			count += 1
	return count


func reset() -> void:
	_newcomers.clear()


## Host: this newcomer is a peer now; what we knew about it (null: nothing).
func arrived(peer_id: int) -> Newcomer:
	var newcomer: Newcomer = _newcomers.get(peer_id)
	_newcomers.erase(peer_id)
	return newcomer


## Host: true when this newcomer stands in the level the host is in.
func is_up_to_date(newcomer: Newcomer) -> bool:
	var game: Dictionary = describe_game.call() if describe_game.is_valid() else {}
	return newcomer != null and not game.is_empty() and int(game["serial"]) == newcomer.let_in


## The newcomer has built the level.
func report_loaded(serial: int) -> void:
	_send(1, ["built", serial])


func _process(delta: float) -> void:
	if _newcomers.is_empty():
		return
	var game: Dictionary = describe_game.call() if describe_game.is_valid() else {}
	for peer: int in _newcomers.keys():
		var newcomer: Newcomer = _newcomers[peer]
		newcomer.age += delta
		if newcomer.stage == Stage.SILENT and newcomer.age > HELLO_SECONDS:
			SteamService.note("newcomer %d said nothing, cut off" % peer)
			_cut_off(peer)
		elif newcomer.stage == Stage.BUILDING and not game.is_empty():
			_guide(peer, newcomer, game)


## Host: a newcomer that has built the host's level comes in; one that has not is told what to build.
func _guide(peer_id: int, newcomer: Newcomer, game: Dictionary) -> void:
	var serial: int = int(game["serial"])
	if newcomer.built == serial:
		newcomer.let_in = serial
		_admit(peer_id, newcomer)
	elif newcomer.told != serial:
		newcomer.told = serial
		_send(peer_id, ["game", game])


func _on_peer_authenticating(peer_id: int) -> void:
	if multiplayer.is_server():
		_newcomers[peer_id] = Newcomer.new()
	else:
		# The newcomer speaks first.
		_send(peer_id, ["hello", version, ticket])


func _on_failed(peer_id: int) -> void:
	var newcomer: Newcomer = _newcomers.get(peer_id)
	SteamService.note("handshake with %d failed%s" % [peer_id, " at stage %s after %.1f s" % [Stage.find_key(newcomer.stage), newcomer.age] if newcomer != null else ""])
	_newcomers.erase(peer_id)
	# Only the host can turn us away; whatever becomes of another guest is not our end.
	if peer_id == 1 and not multiplayer.is_server():
		refused.emit(FAILED)


func _on_message(peer_id: int, data: PackedByteArray) -> void:
	if multiplayer.is_server():
		_host_hears(peer_id, data)
		return
	# Objects are never decoded, whatever the sender put in.
	var message: Variant = bytes_to_var(data)
	if peer_id == 1 and message is Array and not (message as Array).is_empty():
		_newcomer_hears(message as Array)


## Nothing a stranger sends is even decoded before it is known to be short and expected.
func _host_hears(peer_id: int, data: PackedByteArray) -> void:
	var newcomer: Newcomer = _newcomers.get(peer_id)
	if newcomer == null or newcomer.stage in [Stage.WELCOME, Stage.GONE]:
		return
	newcomer.messages += 1
	if data.size() > MAX_MESSAGE_BYTES or newcomer.messages > MAX_MESSAGES:
		_cut_off(peer_id)
		return
	var decoded: Variant = bytes_to_var(data)
	if not decoded is Array:
		return
	var message: Array = decoded
	if message.size() == 3 and message[0] is String and message[0] == "hello" and message[1] is String and message[2] is String:
		if newcomer.stage == Stage.SILENT and (message[2] as String).length() <= MAX_TICKET:
			newcomer.ticket = message[2]
			_greet(peer_id, newcomer, message[1] as String)
	elif message.size() == 2 and message[0] is String and message[0] == "built" and message[1] is int:
		newcomer.built = message[1]


func _greet(peer_id: int, newcomer: Newcomer, their_version: String) -> void:
	newcomer.is_known = is_known.is_valid() and bool(is_known.call(peer_id, newcomer))
	var reason: String = _why_not(peer_id, newcomer)
	if reason == "" and not same_version(version, their_version):
		reason = OTHER_VERSION
	if reason != "":
		_refuse(peer_id, newcomer, reason)
	elif is_game_running.is_valid() and bool(is_game_running.call()):
		newcomer.stage = Stage.BUILDING
	else:
		_admit(peer_id, newcomer)


func _why_not(peer_id: int, newcomer: Newcomer) -> String:
	return may_join.call(peer_id, newcomer) if may_join.is_valid() else ""


func _newcomer_hears(message: Array) -> void:
	match message[0]:
		"game":
			game_offered.emit(message[1] as Dictionary)
		"welcome":
			(multiplayer as SceneMultiplayer).complete_auth(1)
		"no":
			SteamService.note("the host said no: %s" % str(message[1]).left(60))
			refused.emit(str(message[1]))


## Two different builds do not understand each other; a copy without a stamp is trusted to know what it does.
static func same_version(one: String, other: String) -> bool:
	return one == other or one == BuildVersion.DEV or other == BuildVersion.DEV


func _admit(peer_id: int, newcomer: Newcomer) -> void:
	# Asked again: while this one was building, a player who had dropped out may have come back for the last place.
	var reason: String = _why_not(peer_id, newcomer)
	if reason != "":
		_refuse(peer_id, newcomer, reason)
		return
	newcomer.stage = Stage.WELCOME
	_send(peer_id, ["welcome"])
	(multiplayer as SceneMultiplayer).complete_auth(peer_id)


func _refuse(peer_id: int, newcomer: Newcomer, reason: String) -> void:
	newcomer.stage = Stage.GONE
	SteamService.note("newcomer %d refused: %s" % [peer_id, reason])
	_send(peer_id, ["no", reason])
	await get_tree().create_timer(REFUSE_GRACE_SECONDS).timeout
	if _newcomers.get(peer_id) == newcomer:
		_cut_off(peer_id)


## Host: nothing more is heard from this newcomer.
func _cut_off(peer_id: int) -> void:
	_newcomers[peer_id].stage = Stage.GONE
	# Not now: its packets may be being read.
	_hang_up.call_deferred(peer_id, multiplayer.multiplayer_peer)


func _hang_up(peer_id: int, session: MultiplayerPeer) -> void:
	if multiplayer.multiplayer_peer == session and (multiplayer as SceneMultiplayer).get_authenticating_peers().has(peer_id):
		session.disconnect_peer(peer_id)


func _send(peer_id: int, message: Array) -> void:
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	if api.get_authenticating_peers().has(peer_id):
		api.send_auth(peer_id, var_to_bytes(message))
