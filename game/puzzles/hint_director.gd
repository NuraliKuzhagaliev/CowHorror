class_name HintDirector
extends Node
## The hint ladder (docs/GDD.md section 12). One clock runs for the team's current objective while
## the team makes no progress:
##   1. after 3 min a character says a vague line (the puzzle's first hint key, a spoken subtitle);
##   2. after 6 min the notebook gets the specific line (second key);
##   3. after 10 min a nudge in the world (a sound and a light flicker at the puzzle, or the
##      puzzle's own hint_nudge()) and the plain answer in the notebook (third key).
## Any progress starts the clock again: a new objective, a new item in anybody's hands, a puzzle
## solved, a checkpoint reached. Host only. A puzzle is in the group "puzzles" with puzzle_id,
## is_solved and hint_keys; it may also have objective_key (the objective it belongs to, "" for any)
## and hint_nudge() (what the world does at rung 3).

signal rung_reached(rung: int, puzzle_id: StringName)

const DELAYS: Array[float] = [180.0, 360.0, 600.0]
const TITLE_KEY: String = "NOTE_HINT_TITLE"

## Seconds the team has been without progress on the current objective.
var waited: float = 0.0
## The puzzle the ladder is climbing for; chosen at the first rung.
var _focus: StringName = &""
var _rung: int = 0
var _objective: String = ""
var _solved_count: int = -1
var _seen_items: Dictionary[String, bool] = {}
var _primed: bool = false
var _hooked_service: CheckpointService


func _process(delta: float) -> void:
	if not multiplayer.is_server() or not Settings.hints or Notebook.current == null:
		return
	if get_tree().get_nodes_in_group(&"players").is_empty() or _everyone_is_dead():
		return
	advance(delta)


## Counts the time without progress and climbs the ladder when a rung's time has come.
func advance(delta: float) -> void:
	if Notebook.current == null:
		return
	_hook_checkpoints()
	if _watch_progress():
		return
	var before: float = waited
	waited += delta
	for step: int in DELAYS.size():
		if before < DELAYS[step] and waited >= DELAYS[step]:
			_climb(step)


## Progress of any kind: the waiting starts again.
func note_progress() -> void:
	waited = 0.0
	_rung = 0
	_focus = &""


## A fresh start: a reload of a checkpoint or a new run begins the waiting again.
func reset() -> void:
	note_progress()
	_primed = false
	_objective = ""
	_solved_count = -1
	_seen_items.clear()


## The rung reached so far (0 = none yet, 3 = everything given).
func rung() -> int:
	return _rung


## True when something changed that counts as progress since the last look.
func _watch_progress() -> bool:
	var progressed: bool = false
	var objective: String = Notebook.current.objective_key
	if objective != _objective:
		progressed = _primed
		_objective = objective
	var solved: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		if bool(node.get(&"is_solved")):
			solved += 1
	if solved > _solved_count:
		progressed = progressed or _solved_count >= 0
	_solved_count = solved
	if _scan_items():
		progressed = true
	_primed = true
	if progressed:
		note_progress()
	return progressed


## Somebody holds an item nobody has held since the last reset (a dropped item picked up again is
## not progress).
func _scan_items() -> bool:
	var found_new: bool = false
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.inventory == null:
			continue
		var held: PackedStringArray = player.inventory.model.slots.duplicate()
		held.append(player.inventory.model.heavy)
		for path: String in held:
			if path != "" and not _seen_items.has(path):
				_seen_items[path] = true
				found_new = found_new or _primed
	return found_new


func _hook_checkpoints() -> void:
	if CheckpointService.current != null and CheckpointService.current != _hooked_service:
		_hooked_service = CheckpointService.current
		_hooked_service.reached.connect(_on_checkpoint)


func _on_checkpoint(_checkpoint_id: String) -> void:
	note_progress()


## The puzzle the objective is stuck on: unsolved, with hints, and belonging to this objective
## (a puzzle that names one) or to none. A puzzle that names the objective comes first.
func _pick_puzzle() -> Node:
	var objective: String = Notebook.current.objective_key
	var general: Node = null
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		var keys: PackedStringArray = node.get(&"hint_keys")
		if keys.is_empty() or bool(node.get(&"is_solved")):
			continue
		var own: Variant = node.get(&"objective_key")
		if own != null and String(own) != "":
			if String(own) == objective:
				return node
		elif general == null:
			general = node
	return general


func _climb(step: int) -> void:
	var puzzle: Node = _focus_puzzle() if step > 0 else _pick_puzzle()
	if puzzle == null:
		return
	_focus = puzzle.get(&"puzzle_id")
	var keys: PackedStringArray = puzzle.get(&"hint_keys")
	_rung = step + 1
	match step:
		0:
			_say(keys[0])
		1:
			if keys.size() > 1:
				_give(keys[1])
		2:
			if keys.size() > 2:
				_give(keys[2])
			_nudge(puzzle)
	rung_reached.emit(_rung, _focus)


## The puzzle chosen at the first rung while it is still open; otherwise a fresh choice.
func _focus_puzzle() -> Node:
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		if node.get(&"puzzle_id") == _focus and not bool(node.get(&"is_solved")):
			return node
	return _pick_puzzle()


## Rung 1: a living character says it aloud (the line appears as a subtitle for everyone).
func _say(key: String) -> void:
	var director: DialogueDirector = DialogueDirector.current
	if director != null:
		director.say(key)


## Rungs 2 and 3: a page in the notebook.
func _give(key: String) -> void:
	if Notebook.current.has_note(key):
		return
	Notebook.current.add_hint(TITLE_KEY, key)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message("MSG_HINT_NEW")


## Rung 3: every peer plays the nudge at the puzzle.
func _nudge(puzzle: Node) -> void:
	if puzzle.is_inside_tree():
		_play_nudge.rpc(puzzle.get_path())


@rpc("authority", "call_local", "reliable")
func _play_nudge(puzzle_path: NodePath) -> void:
	var puzzle: Node = get_node_or_null(puzzle_path)
	if puzzle == null:
		return
	if puzzle.has_method(&"hint_nudge"):
		puzzle.call(&"hint_nudge")
	else:
		HintNudge.play_default(puzzle)


func _everyone_is_dead() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not (node as Player).is_dead:
			return false
	return true
