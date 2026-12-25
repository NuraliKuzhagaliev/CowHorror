class_name ShopGoods
extends RefCounted
## What the petrol-station shop sells, prices in coins: the seven goods of the owner's scripts of 2026-12-25 (kurt came
## with map set v23). The tape is required. The team has one shared purse (purse_for).
## Food and drink (ItemData.Tool.EAT, eaten with the left button) take fear off at once (`calm`), shield the player
## from fear for a while (`shield`, `shield_seconds`) and give breath back (`energy`): see docs/STRESS_AND_SHOP.md.

## Appended only: old saves name goods by these numbers. SODA, BATTERY, FIRECRACKER, FLARE and SEEDS are not sold any more.
enum Good { SODA, CHOCOLATE, ENERGY, BATTERY, FIRECRACKER, DOG_FOOD, FLARE, SEEDS, TAPE, WATER, FLASHLIGHT, KURT }

## The order of the menu, of the saved book and of the network arrays: appended only.
const ALL: Array[Good] = [
	Good.CHOCOLATE, Good.ENERGY, Good.DOG_FOOD, Good.TAPE, Good.WATER, Good.FLASHLIGHT, Good.KURT,
]
## Every good there ever was: a save of before 2026-12-25 may hold one that is not sold now.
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
	Good.KURT: "res://game/items/data/kurt.tres",
}
const PRICES: Dictionary[Good, int] = {
	Good.CHOCOLATE: 100, Good.ENERGY: 100, Good.DOG_FOOD: 200, Good.TAPE: 100, Good.WATER: 100, Good.FLASHLIGHT: 200,
	Good.KURT: 100,
}
## How many of each the shop has: as many as the artist put into its box (ShopShelf).
const STOCK: Dictionary[Good, int] = {
	Good.CHOCOLATE: 17, Good.ENERGY: 11, Good.DOG_FOOD: 6, Good.TAPE: 7, Good.WATER: 12, Good.FLASHLIGHT: 3, Good.KURT: 5,
}
## The one purse of the whole team (the owner, 2026-12-25): so much for one player, and more for every further one.
const PURSE_OF_ONE: int = 500
const PURSE_OF_ANOTHER: int = 200
## The story cannot go on without it: the till never lets the purse fall below its price until one is bought.
const REQUIRED: Good = Good.TAPE


static func purse_for(players: int) -> int:
	return PURSE_OF_ONE + PURSE_OF_ANOTHER * (clampi(players, 1, PlayerRegistry.MAX_PLAYERS) - 1)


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
