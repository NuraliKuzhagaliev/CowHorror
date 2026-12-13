class_name StartKit
extends RefCounted
## What the team has when a chapter starts (docs/GDD.md section 13.5). The old level is freed when
## the next one loads, so carried things come back as items lying at the spawn point.
## Every peer builds the same nodes in the level's _ready(), so names and positions agree.

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DATA_DIR: String = "res://game/items/data/"
const SPACING: float = 0.35


## Puts the kit of `chapter` in a row starting at `at`. Returns the items for the caller's own use.
static func place(level: Node3D, at: Vector3, chapter: int) -> Array[WorldItem]:
	var placed: Array[WorldItem] = []
	var kit: Array = Chapters.info(chapter)["kit"]
	var index: int = 0
	for entry: Array in kit:
		var data: ItemData = load(DATA_DIR + str(entry[0]) + ".tres") as ItemData
		for n: int in int(entry[1]):
			var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
			item.name = "Kit_%s_%d" % [entry[0], n]
			item.data = data
			item.position = at + Vector3(index * SPACING, 0.3, 0.0)
			level.add_child(item)
			placed.append(item)
			index += 1
	return placed
