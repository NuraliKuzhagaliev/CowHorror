class_name SteamService
extends Node
## Everything that talks to Steam: start-up, the lobby, invitations and the voice codec.
## Without a running Steam it stays unavailable and the game works as before.
## A child of Net (`Net.steam`).

## A lobby we asked for now exists and is ours.
signal lobby_created(lobby_id: int)
## We are now a member of someone else's lobby.
signal lobby_joined(lobby_id: int)
## Creating or joining failed; the argument is a translation key.
signal failed(reason_key: String)
## The player accepted an invitation, in game or from the Steam friends list.
signal invite_accepted(lobby_id: int)

## Spacewar, Valve's free test app, until the game has its own id.
const APP_ID: int = 480
## Marks our lobbies among all the others made with the test app id.
const LOBBY_KEY: String = "game"
const LOBBY_VALUE: String = "cowhorror"
const RESPONSE_SUCCESS: int = 1
const VOICE_OK: int = 0
## Steam gives up on a new connection after this long (its own 10 s are short for a first way through its relays), and on
## one that stood and went silent after that long.
const CONNECT_MSEC: int = 30000
const SILENCE_MSEC: int = 20000
## Enough for a quarter of a second of 16-bit mono at the highest Steam rate.
const VOICE_BUFFER: int = 24000

var is_available: bool = false
var lobby_id: int = 0
var voice_rate: int = 24000
## Why Steam ended the last connection (its number, 0: it did not); shown beside "Could not connect".
var end_reason: int = 0

var _is_creating: bool = false
## The lobby we are waiting to get into, or 0. Answers about any other are stale.
var _joining_id: int = 0


func _ready() -> void:
	_add_talk_key()
	# Tests and command line tools run without a window: they never touch Steam.
	if DisplayServer.get_name() == "headless":
		return
	var result: Dictionary = Steam.steamInitEx(APP_ID, false)
	is_available = result.get("status", -1) == 0
	if not is_available:
		push_warning("Steam is not available: %s" % result.get("verbal", ""))
		return
	voice_rate = Steam.getVoiceOptimalSampleRate()
	# The way through Steam's relays takes seconds to find: begun now, it is there when somebody joins.
	Steam.initRelayNetworkAccess()
	Steam.setGlobalConfigValueInt32(Steam.NETWORKING_CONFIG_TIMEOUT_INITIAL, CONNECT_MSEC)
	Steam.setGlobalConfigValueInt32(Steam.NETWORKING_CONFIG_TIMEOUT_CONNECTED, SILENCE_MSEC)
	Steam.network_connection_status_changed.connect(_on_connection_changed)
	Steam.relay_network_status.connect(_on_relay_changed)
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.join_requested.connect(_on_join_requested)


func _process(_delta: float) -> void:
	if is_available:
		Steam.run_callbacks()


## One line in the player's log with the time; accounts and lobbies (long numbers) are left out, logs are sent around.
static func note(what: String) -> void:
	var long_number: RegEx = RegEx.create_from_string("\\d{12,}")
	print("[net %s] %s" % [Time.get_time_string_from_system(), long_number.sub(what, "<id>", true)])


func _on_connection_changed(_handle: int, connection: Dictionary, old_state: int) -> void:
	var reason: int = int(connection.get("end_reason", 0))
	if reason != 0:
		end_reason = reason
	note("steam connection %d -> %s, reason %d %s" % [old_state, connection.get("connection_state", "?"), reason, connection.get("end_debug", "")])


func _on_relay_changed(available: int, _measuring: int, _config: int, _relay: int, message: String) -> void:
	note("steam relays %d %s" % [available, message])


## The lobby id in "+connect_lobby <id>", which Steam passes when it starts the game, or 0.
static func lobby_from_arguments(arguments: PackedStringArray) -> int:
	var at: int = arguments.find("+connect_lobby")
	if at < 0 or at + 1 >= arguments.size() or not arguments[at + 1].is_valid_int():
		return 0
	return maxi(arguments[at + 1].to_int(), 0)


func create_lobby() -> void:
	if not is_available:
		failed.emit("MSG_STEAM_OFF")
		return
	leave_lobby()
	_is_creating = true
	Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, PlayerRegistry.MAX_PLAYERS)


func join_lobby(id: int) -> void:
	if not is_available:
		failed.emit("MSG_STEAM_OFF")
		return
	leave_lobby()
	_joining_id = id
	end_reason = 0
	Steam.joinLobby(id)


func leave_lobby() -> void:
	_is_creating = false
	_joining_id = 0
	if is_available and lobby_id != 0:
		Steam.leaveLobby(lobby_id)
	lobby_id = 0
	if is_available:
		Steam.clearRichPresence()


## Tells the friends' lists where we are: a friend running the game can right-click and choose "Join Game"
## (Steam turns "+connect_lobby <id>" into the same request as an accepted invitation).
func _announce(id: int) -> void:
	Steam.setRichPresence("connect", "+connect_lobby %d" % id)
	Steam.setRichPresence("status", "CowHorror: in a lobby")


## The overlay is not always there (for example when started from the editor).
## Unlocks a Steam achievement for this player and stores it. False without Steam.
func unlock_achievement(achievement: String) -> bool:
	if not is_available:
		return false
	var done: bool = Steam.setAchievement(achievement)
	if done:
		Steam.storeStats()
	return done


func has_overlay() -> bool:
	return is_available and Steam.isOverlayEnabled()


func open_invite_overlay() -> void:
	if lobby_id != 0:
		Steam.activateGameOverlayInviteDialog(lobby_id)


## Friends who are not offline, as {steam id: name}.
func online_friends() -> Dictionary[int, String]:
	var friends: Dictionary[int, String] = {}
	if not is_available:
		return friends
	for index: int in Steam.getFriendCount(Steam.FRIEND_FLAG_IMMEDIATE):
		var id: int = Steam.getFriendByIndex(index, Steam.FRIEND_FLAG_IMMEDIATE)
		if Steam.getFriendPersonaState(id) != Steam.PERSONA_STATE_OFFLINE:
			friends[id] = Steam.getFriendPersonaName(id)
	return friends


func invite(friend_id: int) -> bool:
	return lobby_id != 0 and Steam.inviteUserToLobby(lobby_id, friend_id)


func set_recording(is_recording: bool) -> void:
	if not is_available:
		return
	if is_recording:
		Steam.startVoiceRecording()
	else:
		Steam.stopVoiceRecording()


## Compressed voice captured since the last call; empty when there is none.
func read_voice() -> PackedByteArray:
	if not is_available:
		return PackedByteArray()
	var voice: Dictionary = Steam.getVoice(VOICE_BUFFER)
	if voice.get("result", -1) != VOICE_OK or voice.get("size", 0) <= 0:
		return PackedByteArray()
	var buffer: PackedByteArray = voice["buffer"]
	return buffer.slice(0, voice["size"] as int)


## 16-bit mono sound at voice_rate; empty if the data is not voice.
func decode_voice(data: PackedByteArray) -> PackedByteArray:
	if not is_available or data.is_empty():
		return PackedByteArray()
	var voice: Dictionary = Steam.decompressVoice(data, voice_rate, VOICE_BUFFER * 4)
	if voice.get("result", -1) != VOICE_OK or voice.get("size", 0) <= 0:
		return PackedByteArray()
	var sound: PackedByteArray = voice["uncompressed"]
	return sound.slice(0, voice["size"] as int)


## Added here until the settings menu owns the controls (Stage 4).
func _add_talk_key() -> void:
	if InputMap.has_action(VoiceChat.ACTION):
		return
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_V
	InputMap.add_action(VoiceChat.ACTION)
	InputMap.action_add_event(VoiceChat.ACTION, key)


func _on_lobby_created(result: int, id: int) -> void:
	if not _is_creating:
		# Given up on, or a second click: do not stay in it.
		if result == RESPONSE_SUCCESS:
			Steam.leaveLobby(id)
		return
	_is_creating = false
	if result != RESPONSE_SUCCESS:
		failed.emit("MSG_HOST_FAILED")
		return
	lobby_id = id
	Steam.setLobbyData(id, LOBBY_KEY, LOBBY_VALUE)
	_announce(id)
	lobby_created.emit(id)


func _on_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	# Steam also reports this for the lobby we created ourselves.
	if id == lobby_id or (response == RESPONSE_SUCCESS and Steam.getLobbyOwner(id) == Steam.getSteamID()):
		return
	if id != _joining_id:
		if response == RESPONSE_SUCCESS:
			Steam.leaveLobby(id)
		return
	_joining_id = 0
	note("lobby joined, answer %d" % response)
	if response != RESPONSE_SUCCESS or Steam.getLobbyData(id, LOBBY_KEY) != LOBBY_VALUE:
		if response == RESPONSE_SUCCESS:
			Steam.leaveLobby(id)
		failed.emit("MSG_CONNECT_FAILED")
		return
	lobby_id = id
	_announce(id)
	lobby_joined.emit(id)


func _on_join_requested(id: int, _friend_id: int) -> void:
	invite_accepted.emit(id)
