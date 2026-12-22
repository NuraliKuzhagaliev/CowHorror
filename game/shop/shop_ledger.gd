class_name ShopLedger
extends RefCounted
## The till's book, kept by the host: the team's one purse, what each character paid for and took from the shelves.
## A player may take up to what they paid for (less is fine, more is not). Keyed by character index, so it survives
## a peer coming back with a new id. Pure data, no nodes; `AzsShop` sends it to every peer and saves it.

const ERR_EMPTY: String = "SHOP_ERR_EMPTY"
const ERR_MONEY: String = "SHOP_ERR_MONEY"
const ERR_STOCK: String = "SHOP_ERR_STOCK"
const ERR_TAPE: String = "SHOP_ERR_TAPE"
## The key of the purse in a saved book (the other keys are character indices).
const PURSE_KEY: String = "purse"

## What the whole team has left.
var purse: int = ShopGoods.START_PURSE
var paid: Dictionary[int, PackedInt32Array] = {}
var taken: Dictionary[int, PackedInt32Array] = {}


## A basket made safe: one count per good, none below 0 or above the stock.
static func clean(counts: PackedInt32Array) -> PackedInt32Array:
	var safe: PackedInt32Array = PackedInt32Array()
	safe.resize(ShopGoods.ALL.size())
	for index: int in ShopGoods.ALL.size():
		var wanted: int = counts[index] if index < counts.size() else 0
		safe[index] = clampi(wanted, 0, ShopGoods.STOCK[ShopGoods.ALL[index]])
	return safe


func paid_of(character: int) -> PackedInt32Array:
	if not paid.has(character):
		paid[character] = _zeros()
	return paid[character]


func taken_of(character: int) -> PackedInt32Array:
	if not taken.has(character):
		taken[character] = _zeros()
	return taken[character]


## How many of a good everybody together has paid for.
func sold(index: int) -> int:
	var total: int = 0
	for character: int in paid:
		total += paid[character][index]
	return total


## How many of a good are still for sale.
func for_sale(index: int) -> int:
	return ShopGoods.STOCK[ShopGoods.ALL[index]] - sold(index)


## How many of a good lie on its shelf now.
func on_shelf(index: int) -> int:
	var total: int = 0
	for character: int in taken:
		total += taken[character][index]
	return ShopGoods.STOCK[ShopGoods.ALL[index]] - total


## Paid for and not yet taken.
func owed(character: int, index: int) -> int:
	return paid_of(character)[index] - taken_of(character)[index]


## Pays for a basket. "" when paid, else the translation key of the reason (nothing changes then).
func buy(character: int, counts: PackedInt32Array) -> String:
	var basket: PackedInt32Array = clean(counts)
	var total: int = ShopGoods.cost(basket)
	if total <= 0:
		return ERR_EMPTY
	for index: int in basket.size():
		if basket[index] > for_sale(index):
			return ERR_STOCK
	if total > purse:
		return ERR_MONEY
	if purse - total < _kept_for_the_required(basket):
		return ERR_TAPE
	purse -= total
	var row: PackedInt32Array = paid_of(character)
	for index: int in basket.size():
		row[index] += basket[index]
	paid[character] = row
	return ""


## What must stay in the purse: the price of the tape, until somebody has bought (or is buying) one.
func _kept_for_the_required(basket: PackedInt32Array) -> int:
	var index: int = ShopGoods.ALL.find(ShopGoods.REQUIRED)
	return 0 if sold(index) + basket[index] > 0 else ShopGoods.PRICES[ShopGoods.REQUIRED]


## Takes one paid-for thing off the shelf. False when nothing is owed (or the shelf is empty).
func take(character: int, index: int) -> bool:
	if index < 0 or index >= ShopGoods.ALL.size() or owed(character, index) <= 0 or on_shelf(index) <= 0:
		return false
	var row: PackedInt32Array = taken_of(character)
	row[index] += 1
	taken[character] = row
	return true


## For a save and for the network (plain arrays and string keys: it goes through JSON).
func get_state() -> Dictionary:
	var state: Dictionary = {PURSE_KEY: purse}
	for character: int in _characters():
		state[str(character)] = {"paid": Array(paid_of(character)), "taken": Array(taken_of(character))}
	return state


func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get(PURSE_KEY, ShopGoods.START_PURSE)
	purse = clampi(int(saved), 0, ShopGoods.START_PURSE) if (saved is int or (saved is float and is_finite(saved))) else ShopGoods.START_PURSE
	paid.clear()
	taken.clear()
	for key: Variant in state:
		if not str(key).is_valid_int():
			continue
		var character: int = int(str(key))
		var row: Variant = state[key]
		if character < 0 or not row is Dictionary:
			continue
		var entry: Dictionary = row
		paid[character] = _counts(entry.get("paid"))
		taken[character] = _counts(entry.get("taken"))


func _characters() -> Array[int]:
	var found: Array[int] = []
	for source: Dictionary in [paid, taken]:
		for character: int in source:
			if not found.has(character):
				found.append(character)
	found.sort()
	return found


static func _counts(raw: Variant) -> PackedInt32Array:
	var row: PackedInt32Array = PackedInt32Array()
	row.resize(ShopGoods.ALL.size())
	if raw is Array:
		var list: Array = raw
		for index: int in mini(list.size(), row.size()):
			row[index] = maxi(int(list[index]), 0)
	return row


static func _zeros() -> PackedInt32Array:
	var row: PackedInt32Array = PackedInt32Array()
	row.resize(ShopGoods.ALL.size())
	return row
