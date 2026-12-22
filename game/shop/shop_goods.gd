class_name ShopGoods
extends RefCounted
## What the petrol-station shop sells, prices in tenge (August 2006). The owner's list of 2026-12-21 (soda, chocolate,
## energy drink, batteries), grown on 2026-12-22: firecrackers (a bang and a flash that pulls the monsters away),
## dog food (for the station's dog), a road flare, and a packet of sunflower seeds; and by the script of 2026-12-22 the tape
## (required), water and a flashlight. The team has one shared purse (START_PURSE).
## Food and drink (ItemData.Tool.EAT, eaten with the left button) take fear off at once (`calm`), shield the player
## from fear for a while (`shield`, `shield_seconds`) and give breath back (`energy`): see docs/STRESS_AND_SHOP.md.

## Appended only: the order is the menu's and the network arrays' (and a saved book's).
enum Good { SODA, CHOCOLATE, ENERGY, BATTERY, FIRECRACKER, DOG_FOOD, FLARE, SEEDS, TAPE, WATER, FLASHLIGHT }

## The order of the menu and of the network arrays.
const ALL: Array[Good] = [
	Good.SODA, Good.CHOCOLATE, Good.ENERGY, Good.BATTERY, Good.FIRECRACKER, Good.DOG_FOOD, Good.FLARE, Good.SEEDS,
	Good.TAPE, Good.WATER, Good.FLASHLIGHT,
]
const DATA: Dictionary[Good, String] = {
	Good.SODA: "res://game/items/data/soda.tres",
	Good.CHOCOLATE: "res://game/items/data/chocolate.tres",
	Good.ENERGY: "res://game/items/data/energy_drink.tres",
	Good.BATTERY: "res://game/items/data/battery.tres",
	Good.FIRECRACKER: "res://game/items/data/firecrackers.tres",
	Good.DOG_FOOD: "res://game/items/data/dog_food.tres",
	Good.FLARE: "res://game/items/data/hand_flare.tres",
	Good.SEEDS: "res://game/items/data/seeds.tres",
	Good.TAPE: "res://game/items/data/tape.tres",
	Good.WATER: "res://game/items/data/water.tres",
	Good.FLASHLIGHT: "res://game/items/data/flashlight.tres",
}
const PRICES: Dictionary[Good, int] = {
	Good.SODA: 70, Good.CHOCOLATE: 100, Good.ENERGY: 100, Good.BATTERY: 150,
	Good.FIRECRACKER: 100, Good.DOG_FOOD: 200, Good.FLARE: 250, Good.SEEDS: 50,
	Good.TAPE: 100, Good.WATER: 100, Good.FLASHLIGHT: 200,
}
## How many of each the shop has (all of it lies on its shelf).
const STOCK: Dictionary[Good, int] = {
	Good.SODA: 8, Good.CHOCOLATE: 8, Good.ENERGY: 4, Good.BATTERY: 6,
	Good.FIRECRACKER: 6, Good.DOG_FOOD: 2, Good.FLARE: 3, Good.SEEDS: 8,
	Good.TAPE: 2, Good.WATER: 6, Good.FLASHLIGHT: 4,
}
## The one purse of the whole team at the start (the owner, 2026-12-22).
const START_PURSE: int = 1200
## The story cannot go on without it: the till never lets the purse fall below its price until one is bought.
const REQUIRED: Good = Good.TAPE


static func data(good: int) -> ItemData:
	return load(DATA[good as Good]) as ItemData


## The good an item is, or -1 when the shop does not sell it.
static func good_of(item_data: ItemData) -> int:
	if item_data == null:
		return -1
	for good: Good in ALL:
		if DATA[good] == item_data.resource_path:
			return good
	return -1


## What a basket costs; `counts` follows ALL.
static func cost(counts: PackedInt32Array) -> int:
	var total: int = 0
	for index: int in mini(counts.size(), ALL.size()):
		total += maxi(counts[index], 0) * PRICES[ALL[index]]
	return total
