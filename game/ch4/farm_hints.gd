class_name FarmHints
extends RefCounted
## The hint ladder entries (3 / 6 / 10 minutes, docs/GDD.md section 12) of the puzzles that are not
## nodes with hints of their own. A puzzle that is not open yet counts as solved, so its time starts
## when the story reaches it. P7 (the tank lock) and P10 (the generator) carry their own hints.


static func build(parent: Node, progress: Ch4Progress, barn: FarmBarn, house: FarmHouse, cellar: FarmCellar) -> Array[HintPuzzle]:
	var made: Array[HintPuzzle] = []
	made.append(_add(parent, &"farm_loft", "LOFT", func() -> bool: return progress.has(&"fuse_b"), func() -> bool: return true))
	made.append(_add(parent, &"farm_window", "WINDOW", func() -> bool: return progress.has(&"inside"), func() -> bool: return progress.has(&"hatch")))
	made.append(_add(parent, &"farm_desk_hint", "DESK", func() -> bool: return house.desk_lock.is_solved, func() -> bool: return progress.has(&"inside")))
	made.append(_add(parent, &"farm_box", "BOX", func() -> bool: return progress.has(&"power"), func() -> bool: return progress.has(&"gen")))
	made.append(_add(parent, &"farm_hoist", "HOIST", func() -> bool: return cellar.hoist.is_done, func() -> bool: return progress.has(&"power")))
	return made


static func _add(parent: Node, id: StringName, tag: String, is_done: Callable, is_open: Callable) -> HintPuzzle:
	var puzzle: HintPuzzle = HintPuzzle.new().setup(id, PackedStringArray(["C4_HINT_%s_1" % tag, "C4_HINT_%s_2" % tag, "C4_HINT_%s_3" % tag]), is_done, is_open)
	parent.add_child(puzzle)
	return puzzle
