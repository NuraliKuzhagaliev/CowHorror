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
## A refused newcomer hangs up itself; it is cut off after this.
const REFUSE_GRACE_SECONDS: float = 1.0
## Nobody has built any level yet.
const NOTHING: int = -1

## Host: "" when this newcomer may come, else the reason why not.
var may_join: Callable
## Host: {"serial": int, "level": int, "story": Array}: the running game, {} while the host is between two levels or places.
## Not set, or no running game: the newcomer joins the lobby.
var describe_game: Callable
var is_game_running: Callable
var version: String = BuildVersion.stamp()

## Host: the newcomers who are building the level: what they were told to build, and what they have built (serials).
var _told: Dictionary[int, int] = {}
var _built: Dictionary[int, int] = {}
## Host: let in with this level in place.
var _let_in: Dictionary[int, int] = {}


func _ready() -> void:
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	api.auth_timeout = TIMEOUT_SECONDS
	api.auth_callback = _on_message
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_failed)


## How many are on their way into the running game.
func pending() -> int:
	return _told.size()


func reset() -> void:
	_told.clear()
	_built.clear()
	_let_in.clear()


## Host: true when the peer that has just come in stands in the level the host is in.
func is_up_to_date(peer_id: int) -> bool:
	var game: Dictionary = describe_game.call() if describe_game.is_valid() else {}
	var serial: int = _let_in.get(peer_id, NOTHING)
	_let_in.erase(peer_id)
	return not game.is_empty() and int(game["serial"]) == serial


## The newcomer has built the level.
func report_loaded(serial: int) -> void:
	_send(1, ["built", serial])


func _process(_delta: float) -> void:
	if _told.is_empty() or not describe_game.is_valid():
		return
	var game: Dictionary = describe_game.call()
	if game.is_empty():
		return
	for peer: int in _told.keys():
		if _built.get(peer, NOTHING) == int(game["serial"]):
			_let_in[peer] = int(game["serial"])
			_admit(peer)
		elif _told[peer] != int(game["serial"]):
			_told[peer] = int(game["serial"])
			_send(peer, ["game", game])


func _on_peer_authenticating(peer_id: int) -> void:
	# The newcomer speaks first.
	if not multiplayer.is_server():
		_send(peer_id, ["hello", version])


func _on_failed(peer_id: int) -> void:
	_told.erase(peer_id)
	_built.erase(peer_id)
	if not multiplayer.is_server():
		refused.emit(FAILED)


func _on_message(peer_id: int, data: PackedByteArray) -> void:
	# Objects are never decoded, whatever the sender put in.
	var message: Variant = bytes_to_var(data)
	if not message is Array or (message as Array).is_empty():
		return
	if multiplayer.is_server():
		_host_hears(peer_id, message as Array)
	elif peer_id == 1:
		_newcomer_hears(message as Array)


func _host_hears(peer_id: int, message: Array) -> void:
	if message.size() != 2:
		return
	if message[0] is String and message[0] == "hello" and message[1] is String and not _told.has(peer_id):
		var reason: String = may_join.call() if may_join.is_valid() else ""
		if reason == "" and not same_version(version, message[1] as String):
			reason = OTHER_VERSION
		if reason != "":
			_refuse(peer_id, reason)
		elif is_game_running.is_valid() and bool(is_game_running.call()):
			_told[peer_id] = NOTHING
		else:
			_admit(peer_id)
	elif message[0] is String and message[0] == "built" and message[1] is int and _told.has(peer_id):
		_built[peer_id] = message[1]


func _newcomer_hears(message: Array) -> void:
	match message[0]:
		"game":
			game_offered.emit(message[1] as Dictionary)
		"welcome":
			(multiplayer as SceneMultiplayer).complete_auth(1)
		"no":
			refused.emit(str(message[1]))


## Two different builds do not understand each other; a copy without a stamp is trusted to know what it does.
static func same_version(one: String, other: String) -> bool:
	return one == other or one == BuildVersion.DEV or other == BuildVersion.DEV


func _admit(peer_id: int) -> void:
	_told.erase(peer_id)
	_built.erase(peer_id)
	_send(peer_id, ["welcome"])
	(multiplayer as SceneMultiplayer).complete_auth(peer_id)


func _refuse(peer_id: int, reason: String) -> void:
	_send(peer_id, ["no", reason])
	var session: MultiplayerPeer = multiplayer.multiplayer_peer
	await get_tree().create_timer(REFUSE_GRACE_SECONDS).timeout
	if multiplayer.multiplayer_peer == session and (multiplayer as SceneMultiplayer).get_authenticating_peers().has(peer_id):
		session.disconnect_peer(peer_id)


func _send(peer_id: int, message: Array) -> void:
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	if api.get_authenticating_peers().has(peer_id):
		api.send_auth(peer_id, var_to_bytes(message))
