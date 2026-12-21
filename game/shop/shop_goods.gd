class_name ShopGoods
extends RefCounted
## What the petrol-station shop sells, prices in tenge (August 2006). The owner's list of 2026-12-21 (soda, chocolate,
## energy drink, batteries), grown on 2026-12-22: firecrackers (a bang and a flash that pulls the monsters away),
## dog food (for the station's dog), a road flare, and a packet of sunflower seeds. Every character has money of their own.
## Food and drink (ItemData.Tool.EAT, eaten with the left button) take fear off at once (`calm`), shield the player
## from fear for a while (`shield`, `shield_seconds`) and give breath back (`energy`): see docs/STRESS_AND_SHOP.md.

## Appended only: the order is the menu's and the network arrays' (and a saved book's).
enum Good { SODA, CHOCOLATE, ENERGY, BATTERY, FIRECRACKER, DOG_FOOD, FLARE, SEEDS }

## The order of the menu and of the network arrays.
const ALL: Array[Good] = [
	Good.SODA, Good.CHOCOLATE, Good.ENERGY, Good.BATTERY, Good.FIRECRACKER, Good.DOG_FOOD, Good.FLARE, Good.SEEDS,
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
}
const PRICES: Dictionary[Good, int] = {
	Good.SODA: 120, Good.CHOCOLATE: 90, Good.ENERGY: 250, Good.BATTERY: 150,
	Good.FIRECRACKER: 100, Good.DOG_FOOD: 200, Good.FLARE: 350, Good.SEEDS: 50,
}
## How many of each the shop has (all of it lies on its shelf).
const STOCK: Dictionary[Good, int] = {
	Good.SODA: 8, Good.CHOCOLATE: 8, Good.ENERGY: 4, Good.BATTERY: 6,
	Good.FIRECRACKER: 6, Good.DOG_FOOD: 2, Good.FLARE: 3, Good.SEEDS: 8,
}
## Money at the start, by character (PlayerRegistry.CHARACTERS: Timur, Alina, Danil, Kira): everybody has a different sum.
const START_MONEY: Array[int] = [450, 700, 250, 1000]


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


static func money_at_start(character: int) -> int:
	return START_MONEY[character] if character >= 0 and character < START_MONEY.size() else START_MONEY[0]


## What a basket costs; `counts` follows ALL.
static func cost(counts: PackedInt32Array) -> int:
	var total: int = 0
	for index: int in mini(counts.size(), ALL.size()):
		total += maxi(counts[index], 0) * PRICES[ALL[index]]
	return total
