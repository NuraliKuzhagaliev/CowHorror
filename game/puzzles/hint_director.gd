class_name HintDirector
extends Node
## The hint ladder (docs/GDD.md section 12): a puzzle that stays unsolved writes a nudge in
## the team notebook after 3 minutes, a clearer one after 6, and the plain answer after 10.
## Host only. A puzzle is in the group "puzzles" with puzzle_id, is_solved and hint_keys.

const DELAYS: Array[float] = [180.0, 360.0, 600.0]
const TITLE_KEY: String = "NOTE_HINT_TITLE"

## Seconds each puzzle has been open with somebody alive to solve it.
var _waited: Dictionary[StringName, float] = {}


func _process(delta: float) -> void:
	if not multiplayer.is_server() or not Settings.hints or Notebook.current == null:
		return
	if get_tree().get_nodes_in_group(&"players").is_empty() or _everyone_is_dead():
		return
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		advance(node, delta)


## Counts time for one puzzle and writes the hint whose time has come.
func advance(puzzle: Node, delta: float) -> void:
	var keys: PackedStringArray = puzzle.get(&"hint_keys")
	if keys.is_empty() or bool(puzzle.get(&"is_solved")):
		return
	var id: StringName = puzzle.get(&"puzzle_id")
	var before: float = _waited.get(id, 0.0)
	var after: float = before + delta
	_waited[id] = after
	for step: int in mini(keys.size(), DELAYS.size()):
		if before < DELAYS[step] and after >= DELAYS[step]:
			_give(keys[step])


## A fresh start: a reload of a checkpoint begins the waiting again.
func reset() -> void:
	_waited.clear()


func _give(key: String) -> void:
	if Notebook.current.has_note(key):
		return
	Notebook.current.add_hint(TITLE_KEY, key)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message("MSG_HINT_NEW")


func _everyone_is_dead() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not (node as Player).is_dead:
			return false
	return true
