class_name StartKit
extends RefCounted
## What the team has when a chapter starts (docs/GDD.md section 13.5). The old level is freed when
## the next one loads, so carried things come back as items lying at the spawn point.
## Every peer builds the same nodes in the level's _ready(), so names and positions agree.

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DATA_DIR: String = "res://game/items/data/"
const SPACING: float = 0.35


## Puts the kit of `chapter` in a row starting at `at`. Counts follow the story flags (Chapters.kit_for). An item
## whose data file does not exist yet (the package that owns it has not landed) is skipped with a warning.
## Returns the items for the caller's own use.
static func place(level: Node3D, at: Vector3, chapter: int) -> Array[WorldItem]:
	var placed: Array[WorldItem] = []
	var flags: Dictionary = ChapterDirector.current.flags if ChapterDirector.current != null else {}
	var index: int = 0
	for entry: Array in Chapters.kit_for(chapter, flags):
		var path: String = DATA_DIR + str(entry[0]) + ".tres"
		if not ResourceLoader.exists(path):
			push_warning("StartKit: no item data %s yet" % path)
			continue
		var data: ItemData = load(path) as ItemData
		for n: int in int(entry[1]):
			var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
			item.name = "Kit_%s_%d" % [entry[0], n]
			item.data = data
			item.position = at + Vector3(index * SPACING, 0.3, 0.0)
			level.add_child(item)
			placed.append(item)
			index += 1
	return placed
