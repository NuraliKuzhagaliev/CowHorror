class_name ShopGoods
extends RefCounted
## What the petrol-station shop sells (the owner's list of 2026-12-21): a soda, a chocolate bar, an energy drink and a
## pack of flashlight batteries; prices in tenge (August 2006). Every character comes with money of their own.
## Sweet things bring the stress down and give some breath back (ItemData.calm / energy; eaten with the left button).

enum Good { SODA, CHOCOLATE, ENERGY, BATTERY }

## The order of the menu and of the network arrays.
const ALL: Array[Good] = [Good.SODA, Good.CHOCOLATE, Good.ENERGY, Good.BATTERY]
const DATA: Dictionary[Good, String] = {
	Good.SODA: "res://game/items/data/soda.tres",
	Good.CHOCOLATE: "res://game/items/data/chocolate.tres",
	Good.ENERGY: "res://game/items/data/energy_drink.tres",
	Good.BATTERY: "res://game/items/data/battery.tres",
}
const PRICES: Dictionary[Good, int] = {Good.SODA: 120, Good.CHOCOLATE: 90, Good.ENERGY: 250, Good.BATTERY: 150}
## How many of each the shop has (all of it lies on its shelf).
const STOCK: Dictionary[Good, int] = {Good.SODA: 8, Good.CHOCOLATE: 8, Good.ENERGY: 4, Good.BATTERY: 6}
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
