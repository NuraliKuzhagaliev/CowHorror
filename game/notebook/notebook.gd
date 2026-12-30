class_name Notebook
extends Node
## The team's notebook: the current objective and every note found so far
## (docs/GDD.md section 12). The host fills it, everybody reads the same pages.

signal changed
## Someone read a note: only on the peer of the player who did.
signal reader_requested(entry: Dictionary)
## The host gives the team a hint (a translation key): every peer shows it on the HUD.
signal hint_given(key: String, codes: Dictionary)

static var current: Notebook

var objective_key: String = ""
## Each entry: {"title": key, "text": key, "codes": {name: value}}, and perhaps "lines": [{"text": key, "codes": {}}] under it.
var entries: Array[Dictionary] = []


## The words of an entry in the player's language, with the codes filled in.
static func render(entry: Dictionary) -> String:
	var words: String = fill(str(entry["text"]), entry.get("codes", {}) as Dictionary)
	var lines: Variant = entry.get("lines", [])
	if lines is Array:
		for line: Variant in lines as Array:
			if line is Dictionary and (line as Dictionary).get("text") is String and (line as Dictionary).get("codes", {}) is Dictionary:
				words += "\n" + fill(line["text"], (line as Dictionary).get("codes", {}) as Dictionary)
	return words


## A text with its codes; a code that is itself a key (the name of a thing, of a place) is said in the player's language.
static func fill(key: String, codes: Dictionary) -> String:
	var said: Dictionary = {}
	for code: Variant in codes:
		said[code] = TranslationServer.translate(codes[code]) if codes[code] is String else codes[code]
	return TranslationServer.translate(key).format(said)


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


## This peer only: an empty notebook, when a session is over.
func clear() -> void:
	_apply_all("", [])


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


## Host only: a page that is kept up to date under an `id` (the repair checklist): the first call adds it, every later
## call replaces its text in place (same position in the notebook). `codes` fill {placeholders} of the text; `lines` come
## under it.
func set_page(id: String, title_key: String, text_key: String, codes: Dictionary = {}, lines: Array[Dictionary] = []) -> void:
	if id == "":
		push_error("Notebook.set_page: an id is needed")
		return
	var entry: Dictionary = {"id": id, "title": title_key, "text": text_key, "codes": codes}
	if not lines.is_empty():
		entry["lines"] = lines
	_apply_page.rpc(entry)


## The page set with `set_page`, or {}.
func page(id: String) -> Dictionary:
	for entry: Dictionary in entries:
		if entry.get("id", "") == id:
			return entry
	return {}


## Host only: a hint page, written without anybody reading it.
func add_hint(title_key: String, text_key: String) -> void:
	if not has_note(text_key):
		_apply_note.rpc({"title": title_key, "text": text_key, "codes": {}})


func has_note(text_key: String) -> bool:
	for entry: Dictionary in entries:
		if entry["text"] == text_key:
			return true
	return false


## Host only: a hint for everybody, shown for a while on the HUD (the team is stuck on a step, see `StepHints`).
func give_hint(key: String, codes: Dictionary = {}) -> void:
	_apply_hint.rpc(key, codes)


@rpc("authority", "call_local", "reliable")
func _apply_hint(key: String, codes: Dictionary = {}) -> void:
	if key.length() <= 64:
		hint_given.emit(key, codes)


@rpc("authority", "call_local", "reliable")
func _apply_page(entry: Dictionary) -> void:
	for index: int in entries.size():
		if entries[index].get("id", "") == entry["id"]:
			entries[index] = entry
			changed.emit()
			return
	entries.append(entry)
	changed.emit()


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
	# All of it at once: whatever the joiner had written down in a game of their own goes away.
	_apply_all.rpc_id(peer_id, objective_key, entries)
