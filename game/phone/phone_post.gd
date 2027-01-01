class_name PhonePost
extends Node
## The SMS of one player's phone to the other phones of the team: the owner asks, the host lets it through (there is a
## network, not too often, only plain words of a phone's length) and hands it to the one it is for.

const NODE_NAME: String = "PhonePost"
## Two messages of one phone are at least this far apart (ms).
const EVERY_MSEC: int = 1500
## The pictures of the pixel font people may put in.
const FIRST_PICTURE: int = 0xE000
const LAST_PICTURE: int = 0xE019

## The owner of the phone it is for: a message of this hero has come.
signal came(character: int, words: String)
## The owner of the phone it is for: a hero who stayed at home has written this text key (AbsentFriends).
signal came_from_home(character: int, key: String)

var _player: Player
var _last_msec: int = -EVERY_MSEC


static func create(of: Player, parent: Node) -> PhonePost:
	var made: PhonePost = PhonePost.new()
	made.name = NODE_NAME
	made._player = of
	made.set_multiplayer_authority(of.get_multiplayer_authority())
	parent.add_child(made)
	return made


## Owner: these words to that hero.
func send(character: int, words: String) -> void:
	_ask.rpc_id(1, character, clean(words))


## Only what a phone of 2006 can show, on one line: no control signs, nothing longer than a message.
static func clean(words: String) -> String:
	var plain: String = ""
	for sign: String in words.left(PhoneMail.LONGEST):
		var code: int = sign.unicode_at(0)
		var is_picture: bool = code >= FIRST_PICTURE and code <= LAST_PICTURE
		if is_picture or (code >= 0x20 and code < 0x7F) or (code >= 0x400 and code <= 0x451):
			plain += sign
	return plain.strip_edges()


@rpc("authority", "call_local", "reliable")
func _ask(character: int, words: String) -> void:
	if not multiplayer.is_server() or _player.is_dead or not PocketLight.finds_network(_player):
		return
	var now: int = GameClock.msec()
	var plain: String = clean(words)
	if plain == "" or now - _last_msec < EVERY_MSEC:
		return
	_last_msec = now
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: Player = node as Player
		if other != null and other != _player and other.character == character and _is_there(other):
			other.pocket_light.post._deliver.rpc_id(other.get_multiplayer_authority(), _player.character, plain)
			return
	get_tree().call_group(AbsentFriends.GROUP, &"host_written", _player, character)


## Host: a hero at home writes to the owner of this phone, while there is a network.
func bring_from_home(character: int, key: String) -> void:
	if multiplayer.is_server() and _is_there(_player) and not _player.is_dead and PocketLight.finds_network(_player):
		_deliver_from_home.rpc_id(_player.get_multiplayer_authority(), character, key)


@rpc("any_peer", "call_local", "reliable")
func _deliver_from_home(from_character: int, key: String) -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_multiplayer_authority() and PhoneBook.is_friend_sms(key) \
			and PhoneBook.number_of(from_character) != "":
		came_from_home.emit(from_character, key)


func _is_there(other: Player) -> bool:
	var peer: int = other.get_multiplayer_authority()
	return peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer)


@rpc("any_peer", "call_local", "reliable")
func _deliver(from_character: int, words: String) -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_multiplayer_authority() and PhoneBook.number_of(from_character) != "":
		came.emit(from_character, clean(words))
