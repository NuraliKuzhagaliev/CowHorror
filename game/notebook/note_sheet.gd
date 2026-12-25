class_name NoteSheet
extends StaticBody3D
## A note lying in the world. E opens the reader and keeps it in the notebook.
## Its text can name a code of a lock as {code}; the code comes from the seed.

## Host: somebody has read it.
signal was_read(player: Player)

@export var title_key: String = ""
@export var text_key: String = ""
## The puzzle id of the lock whose code the note shows, if any.
@export var lock_puzzle: StringName = &""
## Set as the team's objective when the note is read.
@export var objective_key: String = ""
## A line a character says after reading (DialogueDirector), if any.
@export var bark: String = ""
## More words to fill into the text, by name (a level sets them from the seed).
var extra_codes: Dictionary = {}


func _ready() -> void:
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	var book: Node = get_tree().get_first_node_in_group(&"notebook")
	if book == null:
		return
	var codes: Dictionary = extra_codes.duplicate()
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		if node.get(&"puzzle_id") == lock_puzzle:
			codes["code"] = node.call(&"expected_code")
	book.call(&"read_note", player, title_key, text_key, codes)
	was_read.emit(player)
	if objective_key != "":
		book.call(&"set_objective", objective_key)
	var director: Node = get_tree().get_first_node_in_group(&"dialogue")
	if bark != "" and director != null:
		director.call(&"bark", bark, player)
