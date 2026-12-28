class_name FarmSupplies
extends Node3D
## Torches, food and drink about the farm (the owner, 2026-12-23): twelve where the team goes anyway, half of them in
## furniture that opens (`Openables`), and one more of each kind where it is hard or dangerous to get. Fixed places; every peer builds the same nodes, so taking
## them and the checkpoints work as for any item (WorldItem). What lay on the farm before stays.

const NODE_NAME: String = "Supplies"
## They fall this far onto what they lie on.
const LIFT: float = 0.1
## Node name -> [item id, the point it lies on]. Places in words: docs/chapters/ch2_farmstead.md.
const IN_SIGHT: Dictionary[String, Array] = {
	"TorchBarnTable": [ItemCatalog.FLASHLIGHT, Vector3(18.7, 0.95, -64.3)],
	"TorchHallSofa": [ItemCatalog.FLASHLIGHT_YELLOW, Vector3(58.8, 1.12, -35.2)],
	"BarKitchenTable": [ItemCatalog.BAR, Vector3(60.7, 1.36, -43.0)],
	"EnergyHayShed": [ItemCatalog.ENERGY, Vector3(15.85, 0.72, -29.7)],
	"EnergyWestSideboard": [ItemCatalog.ENERGY, Vector3(48.0, 1.5, -34.8)],
	"EnergySlaughterTable": [ItemCatalog.ENERGY, Vector3(83.4, 0.92, -96.2)],
}
## Node name -> [item id, the artist's mark inside a piece of furniture]. Most of these stand ajar in the map.
const IN_FURNITURE: Dictionary[String, Array] = {
	"BarGarageLocker": [ItemCatalog.BAR, "loot_garage_lockers_02"],
	"BarNightstand": [ItemCatalog.BAR, "loot_house_nightstand_a2_01"],
	"SodaFridge": [&"soda", "loot_house_fridge_02"],
	"SodaHangarLocker": [&"soda", "loot_hangar_lockers_01"],
	"SodaCowshedDrawer": [&"soda", "loot_cowshed_bench_a3_01"],
	"EnergyBuffet": [ItemCatalog.ENERGY, "loot_house_buffet_03"],
}
const HARD_TO_GET: Dictionary[String, Array] = {
	"TorchSilo": [ItemCatalog.FLASHLIGHT_ARMY, Vector3(112.4, 0.25, -90.0)],
	"BarBehindCombine": [ItemCatalog.BAR, Vector3(44.6, -0.02, -89.8)],
	"SodaSlaughterCorner": [&"soda", Vector3(80.5, 0.08, -90.7)],
	"EnergyCatwalkEnd": [ItemCatalog.ENERGY, Vector3(129.4, 4.0, -27.2)],
}
## Empty bottles: thrown far off they draw him away, at his feet they make him let go of a friend (`FarmCarry.startle`).
const BOTTLES: Dictionary[String, Array] = {
	"BottleBarnTable": [&"bottle", Vector3(18.2, 0.95, -64.3)],
	"BottleKitchenTable": [&"bottle", Vector3(60.2, 1.36, -42.8)],
	"BottleGarageBench": [&"bottle", Vector3(92.6, 0.95, -67.1)],
	"BottleSlaughterTable": [&"bottle", Vector3(84.0, 0.92, -96.2)],
	"BottleWoodpile": [&"bottle", Vector3(77.3, 0.02, -64.4)],
	"BottleHayShed": [&"bottle", Vector3(15.3, 0.72, -29.9)],
}

var items: Dictionary[String, WorldItem] = {}


## On every peer, in the level's _ready().
static func create(level: Node, furniture: Openables) -> FarmSupplies:
	var supplies: FarmSupplies = FarmSupplies.new()
	supplies.name = NODE_NAME
	for table: Dictionary[String, Array] in [IN_SIGHT, HARD_TO_GET, BOTTLES]:
		for place: String in table:
			supplies._lay(place, table[place][0], table[place][1])
	for place: String in IN_FURNITURE:
		supplies._lay(place, IN_FURNITURE[place][0], furniture.mark(IN_FURNITURE[place][1] as String).global_position)
	level.add_child(supplies)
	for place: String in IN_FURNITURE:
		furniture.stow(supplies.items[place], IN_FURNITURE[place][1] as String)
	return supplies


func _lay(place: String, id: StringName, at: Vector3) -> void:
	var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	item.name = place
	item.data = ItemCatalog.data(id)
	item.position = at + Vector3.UP * LIFT
	items[place] = item
	add_child(item)
