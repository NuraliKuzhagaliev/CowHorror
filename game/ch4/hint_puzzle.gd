class_name HintPuzzle
extends Node
## A puzzle for the hint ladder (HintDirector) that has no node of its own to carry the hints.
## While the puzzle is not open yet it counts as solved, so its waiting time starts when it opens.

var puzzle_id: StringName = &""
var hint_keys: PackedStringArray = PackedStringArray()
var is_solved: bool:
	get:
		return _done.call() or not _open.call()

var _done: Callable = func() -> bool: return false
var _open: Callable = func() -> bool: return true


func setup(id: StringName, keys: PackedStringArray, is_done: Callable, is_open: Callable) -> HintPuzzle:
	puzzle_id = id
	hint_keys = keys
	_done = is_done
	_open = is_open
	name = "Hint_%s" % id
	add_to_group(&"puzzles")
	return self
