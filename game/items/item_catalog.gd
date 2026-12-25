class_name ItemCatalog
extends RefCounted
## Items by id: the file name in game/items/data ("tape" is tape.tres), plus the ids of the artist's list
## (assets/items/items.json) for things the game already had. Ids go into saves and over the network, never paths.

const DIR: String = "res://game/items/data/"
const TAPE: StringName = &"tape"
const LIGHTER: StringName = &"lighter"
const PHONE: StringName = &"phone"
const BIKE_PUMP: StringName = &"bike_pump"
const FLASHLIGHT: StringName = &"flashlight"
## The other two makes (Flashlight.MAKES).
const FLASHLIGHT_YELLOW: StringName = &"flashlight_yellow"
const FLASHLIGHT_ARMY: StringName = &"flashlight_army"
const FLASHLIGHTS: Array[StringName] = [FLASHLIGHT, FLASHLIGHT_YELLOW, FLASHLIGHT_ARMY]
const WATER: StringName = &"water"
const BAR: StringName = &"chocolate"
const KURT: StringName = &"kurt"
const ENERGY: StringName = &"energy_drink"
const DOG_FOOD: StringName = &"dog_food"
const CAMERA: StringName = &"camcorder"
## The artist's ids -> ours.
const ALIASES: Dictionary[StringName, StringName] = {
	&"bar": BAR, &"energy": ENERGY, &"dogfood": DOG_FOOD, &"camera": CAMERA,
}
## Everybody has these from the first minute, outside the backpack: they are never picked up or lost. Only the lighter can
## be gone: when it is empty (PocketLighter).
const ALWAYS_CARRIED: Array[StringName] = [PHONE, LIGHTER]
## What a player still carries when a level ends goes on into the next one with them (ShopService). The camcorder and
## the flare pistol are in the chapters' own kits.
const CARRIED_ON: Array[StringName] = [
	&"soda", BAR, ENERGY, &"battery", &"firecrackers", DOG_FOOD, &"hand_flare", &"seeds", TAPE, WATER, FLASHLIGHT, FLASHLIGHT_YELLOW,
	FLASHLIGHT_ARMY, KURT,
]


## The data of an id, or null when there is no such item (an id from a save or the network is never trusted).
static func data(id: StringName) -> ItemData:
	var real: StringName = ALIASES.get(id, id)
	if not String(real).is_valid_ascii_identifier():
		return null
	var path: String = DIR + String(real) + ".tres"
	return load(path) as ItemData if ResourceLoader.exists(path) else null


## The id of an item's data (&"" for data that is no file of ours).
static func id_of(item_data: ItemData) -> StringName:
	return ItemGrip.kind_of(item_data)


static func is_item(item: WorldItem, id: StringName) -> bool:
	return item != null and item.data != null and id_of(item.data) == ALIASES.get(id, id)


## Does this player have the thing on them (hand, backpack, or always carried)?
static func has(player: Player, id: StringName) -> bool:
	if id == LIGHTER:
		return player != null and player.lighter.has_gas()
	return ALWAYS_CARRIED.has(ALIASES.get(id, id)) or carried(player, id) != null


## The carried item of this id, or null.
static func carried(player: Player, id: StringName) -> WorldItem:
	var wanted: ItemData = data(id)
	return player.inventory.find_item(wanted) if player != null and wanted != null else null


## Host only: one carried item of this id is used up (the tape after the repair). False when the player has none.
static func use_up(player: Player, id: StringName) -> bool:
	var item: WorldItem = carried(player, id)
	if item == null:
		return false
	item.use_up()
	return true
