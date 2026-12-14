class_name N3Items
extends RefCounted
## Item data of chapter 3 by file name, from the shared folder (hose, empty canister, shell and the rest belong to
## the vehicle package). Litres of a canister live in its `FuelCan` node.

const DIR: String = "res://game/items/data/"


## The ItemData called `item_name` ("canister", "hose", ...), or null (with a warning) when the folder has none.
static func data(item_name: String) -> ItemData:
	var path: String = "%s%s.tres" % [DIR, item_name]
	if ResourceLoader.exists(path):
		return load(path) as ItemData
	push_warning("N3Items: no item data called %s" % item_name)
	return null
