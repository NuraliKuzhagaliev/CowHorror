class_name N2Items
extends RefCounted
## The items of chapter 2: the shared data files of `game/items/data/` (WP-C), cached.

const SHARED_DIR: String = "res://game/items/data/"
const BATTERY: String = "res://game/items/data/car_battery.tres"

static var _cache: Dictionary[String, ItemData] = {}


## The data of an item by file name (without .tres).
static func data(item_name: String) -> ItemData:
	if _cache.has(item_name):
		return _cache[item_name]
	var found: ItemData = load(SHARED_DIR + item_name + ".tres") as ItemData
	if found == null:
		push_error("N2Items: no item data for %s" % item_name)
	else:
		_cache[item_name] = found
	return found


static func car_battery() -> ItemData:
	return load(BATTERY) as ItemData
