class_name Notebook
extends Node
## The team's notebook: the current objective and every note found so far
## (docs/GDD.md section 12). The host fills it, everybody reads the same pages.

signal changed
## Someone read a note: only on the peer of the player who did.
signal reader_requested(entry: Dictionary)

static var current: Notebook

var objective_key: String = ""
## Each entry: {"title": key, "text": key, "codes": {name: value}}.
var entries: Array[Dictionary] = []


## The words of an entry in the player's language, with the codes filled in.
static func render(entry: Dictionary) -> String:
	return TranslationServer.translate(entry["text"]).format(entry.get("codes", {}))


func _enter_tree() -> void:
	current = self
	add_to_group(&"notebook")


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


## Everything a save needs.
func snapshot() -> Dictionary:
	return {"objective": objective_key, "entries": entries.duplicate(true)}


## Host only: every peer gets the saved pages.
func restore(saved: Dictionary) -> void:
	_apply_all.rpc(str(saved.get("objective", "")), saved.get("entries", []) as Array)


@rpc("authority", "call_local", "reliable")
func _apply_all(objective: String, pages: Array) -> void:
	objective_key = objective
	entries.clear()
	for page: Variant in pages:
		if page is Dictionary:
			entries.append(page as Dictionary)
	changed.emit()


## Host only.
func set_objective(key: String) -> void:
	_apply_objective.rpc(key)


## Host only: the player reads a note; it is kept in the notebook for everyone.
func read_note(player: Player, title_key: String, text_key: String, codes: Dictionary) -> void:
	var entry: Dictionary = {"title": title_key, "text": text_key, "codes": codes}
	if not has_note(text_key):
		_apply_note.rpc(entry)
	var peer_id: int = player.get_multiplayer_authority()
	if peer_id == multiplayer.get_unique_id():
		reader_requested.emit(entry)
	elif multiplayer.get_peers().has(peer_id):
		_open_reader.rpc_id(peer_id, entry)


## Host only: a hint page, written without anybody reading it.
func add_hint(title_key: String, text_key: String) -> void:
	if not has_note(text_key):
		_apply_note.rpc({"title": title_key, "text": text_key, "codes": {}})


func has_note(text_key: String) -> bool:
	for entry: Dictionary in entries:
		if entry["text"] == text_key:
			return true
	return false


@rpc("authority", "call_local", "reliable")
func _apply_objective(key: String) -> void:
	objective_key = key
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _apply_note(entry: Dictionary) -> void:
	entries.append(entry)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _open_reader(entry: Dictionary) -> void:
	reader_requested.emit(entry)


func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_apply_objective.rpc_id(peer_id, objective_key)
	for entry: Dictionary in entries:
		_apply_note.rpc_id(peer_id, entry)
