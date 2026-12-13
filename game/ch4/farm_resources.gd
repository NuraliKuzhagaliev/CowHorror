class_name FarmResources
extends Node
## The found flares, spare batteries and firecrackers of chapter 4 (docs/GDD.md section 10.1,
## docs/chapters/ch4_mechanics.md section 6): as many flares as there are players, two batteries and two
## firecrackers per player, at fixed spots (the first N of each list).

const FLARE_SPOTS: Array[Vector3] = [
	Vector3(13.0, 1.1, -6.5), Vector3(26.0, 0.95, -33.0), Vector3(-50.4, 1.05, -33.0), Vector3(26.0, -3.7, -33.0),
]
const BATTERY_SPOTS: Array[Vector3] = [
	Vector3(-6.0, 0.3, -3.0), Vector3(9.0, 0.3, -18.0), Vector3(8.0, 0.3, -14.0), Vector3(17.0, 0.3, -9.0),
	Vector3(30.0, 0.3, -31.5), Vector3(26.0, 0.3, -44.0), Vector3(-44.0, 0.3, -5.0), Vector3(-44.0, 0.3, -31.0),
]
const FIRECRACKER_SPOTS: Array[Vector3] = [
	Vector3(-3.0, 0.3, -20.0), Vector3(12.0, 0.3, -6.0), Vector3(40.0, 0.3, -33.0), Vector3(32.0, 0.3, -45.0),
	Vector3(-48.0, 0.3, -26.0), Vector3(30.0, -3.7, -52.0), Vector3(10.0, 0.3, 16.0), Vector3(-30.0, 0.3, -12.0),
]
const BOTTLE_SPOTS: Array[Vector3] = [
	Vector3(20.0, 0.3, -12.0), Vector3(-20.0, 0.3, 14.0), Vector3(30.0, 0.3, 10.0), Vector3(36.0, 0.3, -33.0),
	Vector3(34.0, -3.7, -38.0), Vector3(-40.0, 0.3, -20.0),
]

var flares: Array[WorldItem] = []
var batteries: Array[WorldItem] = []
var firecrackers: Array[WorldItem] = []


## The team size: players in the lobby, or 1 when offline.
static func team_size() -> int:
	return maxi(Net.registry.entries.size(), 1)


func build(builder: GrayBuilder, team: int) -> void:
	var counts: Dictionary = Ch4Rules.resources(team)
	flares = _place(builder, "Flare", "flare_round", FLARE_SPOTS, int(counts["flares"]))
	batteries = _place(builder, "Battery", "battery", BATTERY_SPOTS, int(counts["batteries"]))
	firecrackers = _place(builder, "Firecracker", "firecrackers", FIRECRACKER_SPOTS, int(counts["firecrackers"]))
	_place(builder, "FarmBottle", "bottle", BOTTLE_SPOTS, BOTTLE_SPOTS.size())
	# A shelf and a table for the flares that lie on furniture.
	builder.decor(builder.root, Vector3(1.4, 0.9, 0.8), Vector3(26.0, 0.45, -33.0), Color(0.4, 0.3, 0.2), "KitchenTable")


func _place(builder: GrayBuilder, prefix: String, item_file: String, spots: Array[Vector3], count: int) -> Array[WorldItem]:
	var data: ItemData = load("res://game/items/data/%s.tres" % item_file) as ItemData
	var placed: Array[WorldItem] = []
	for i: int in mini(count, spots.size()):
		placed.append(builder.item("%s%d" % [prefix, i + 1], data, spots[i]))
	return placed
