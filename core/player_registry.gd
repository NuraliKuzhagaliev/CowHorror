class_name PlayerRegistry
extends RefCounted
## Who is in the session: peer id -> chosen character and ready flag. The host owns the truth.

const MAX_PLAYERS: int = 4
## Translation keys of the playable characters, in slot order.
const CHARACTERS: Array[String] = ["CHAR_TIMUR", "CHAR_ALINA", "CHAR_DANIL", "CHAR_KIRA"]

## Longer than any name on a screen here.
const MAX_ACCOUNT: int = 32

## peer id -> {"character": int, "ready": bool}, in a Steam game also "account": String
var entries: Dictionary[int, Dictionary] = {}


## Adds a peer with the first free character, `wanted` ones first. Returns false when the session is full.
func add(peer_id: int, wanted: Array[int] = []) -> bool:
	if entries.has(peer_id) or entries.size() >= MAX_PLAYERS:
		return false
	var order: Array[int] = wanted.duplicate()
	for character: int in CHARACTERS.size():
		order.append(character)
	for character: int in order:
		if owner_of(character) == 0:
			entries[peer_id] = {"character": character, "ready": false}
			return true
	return false


func remove(peer_id: int) -> void:
	entries.erase(peer_id)


## Returns false if the character does not exist or someone else has it.
func choose(peer_id: int, character: int) -> bool:
	if not entries.has(peer_id) or character < 0 or character >= CHARACTERS.size():
		return false
	var holder: int = owner_of(character)
	if holder != 0 and holder != peer_id:
		return false
	entries[peer_id]["character"] = character
	return true


func set_ready(peer_id: int, is_ready: bool) -> void:
	if entries.has(peer_id):
		entries[peer_id]["ready"] = is_ready


## What this player's Steam account is called, as the host knows it; "" over a direct connection.
static func account_of(entry: Dictionary) -> String:
	return str(entry.get("account", "")).strip_escapes().left(MAX_ACCOUNT)


## The peer holding a character, or 0 if it is free.
func owner_of(character: int) -> int:
	for peer_id: int in entries:
		if entries[peer_id]["character"] == character:
			return peer_id
	return 0


## The host's own Start button stands for its Ready.
func can_start(host_id: int = 1) -> bool:
	for peer_id: int in entries:
		if peer_id != host_id and not entries[peer_id]["ready"]:
			return false
	return entries.has(host_id)
