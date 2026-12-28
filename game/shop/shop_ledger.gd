class_name ShopLedger
extends RefCounted
## The till's book, kept by the host: the team's one purse and what has become of every single thing in the shop. Things
## are chosen from the shelves first and paid for afterwards, all at once: whatever was taken is on the team's bill until
## it is paid or put back. Pure data, no nodes; `AzsShop` sends it to every peer and saves it.
## Nobody can take more than the purse pays for, and the price of the tape is kept back until one is taken: so the bill
## can always be paid.

## What has become of one thing.
enum Where { SHELF, UNPAID, PAID }

const ERR_EMPTY: String = "SHOP_ERR_EMPTY"
const ERR_MONEY: String = "SHOP_ERR_MONEY"
const ERR_STOCK: String = "SHOP_ERR_STOCK"
## Taking something else would leave nothing for the tape; paying (or putting it back) without the tape.
const ERR_TAPE: String = "SHOP_ERR_TAPE"
const ERR_NO_TAPE: String = "SHOP_ERR_NO_TAPE"
## The keys of a saved book.
const PURSE_KEY: String = "purse"
const THINGS_KEY: String = "things"
const OLD_ROWS: int = 11

## What the whole team has left.
var purse: int = ShopGoods.purse_for(1)

## For each good (in ShopGoods.ALL order) what has become of each one of it.
var _things: Array[PackedInt32Array] = []


func _init() -> void:
	_fill()


func _fill() -> void:
	_things.clear()
	for good: ShopGoods.Good in ShopGoods.ALL:
		var row: PackedInt32Array = PackedInt32Array()
		row.resize(ShopGoods.STOCK[good])
		row.fill(Where.SHELF)
		_things.append(row)


## The purse of a team of so many, as long as nothing has been paid for; never less than what is on the bill and the
## price of the tape. True when it has changed.
func fit_purse(players: int) -> bool:
	if has_paid():
		return false
	var least: int = bill() + (0 if has_tape() else ShopGoods.PRICES[ShopGoods.REQUIRED])
	var fits: int = maxi(ShopGoods.purse_for(players), least)
	var is_new: bool = fits != purse
	purse = fits
	return is_new


## Has anything been paid for yet?
func has_paid() -> bool:
	return _things.any(func(row: PackedInt32Array) -> bool: return row.has(Where.PAID))


func where(slot: int, index: int) -> Where:
	return _things[slot][index] as Where


## How many of a good are on the shelf, on the bill, or paid.
func count(slot: int, what: Where) -> int:
	return _things[slot].count(what)


func on_shelf(slot: int) -> int:
	return count(slot, Where.SHELF)


## What is on the bill (in ShopGoods.ALL order), and what it comes to.
func unpaid() -> PackedInt32Array:
	var counts: PackedInt32Array = PackedInt32Array()
	for slot: int in ShopGoods.ALL.size():
		counts.append(count(slot, Where.UNPAID))
	return counts


func bill() -> int:
	return ShopGoods.cost(unpaid())


## Has the team got a tape off the shelf, paid or not?
func has_tape() -> bool:
	var slot: int = ShopGoods.ALL.find(ShopGoods.REQUIRED)
	return on_shelf(slot) < _things[slot].size()


## Why one of this good cannot be taken now ("" when it can).
func refusal(slot: int) -> String:
	if slot < 0 or slot >= ShopGoods.ALL.size() or on_shelf(slot) <= 0:
		return ERR_STOCK
	var good: ShopGoods.Good = ShopGoods.ALL[slot]
	var left: int = purse - bill() - ShopGoods.PRICES[good]
	if left < 0:
		return ERR_MONEY
	if good != ShopGoods.REQUIRED and not has_tape() and left < ShopGoods.PRICES[ShopGoods.REQUIRED]:
		return ERR_TAPE
	return ""


## Takes one off the shelf, onto the bill: `wanted` when it is there, else the first. Which one, or -1 when it cannot be
## taken.
func take(slot: int, wanted: int = -1) -> int:
	if refusal(slot) != "":
		return -1
	var is_there: bool = wanted >= 0 and wanted < _things[slot].size() and _things[slot][wanted] == Where.SHELF
	var index: int = wanted if is_there else _things[slot].find(Where.SHELF)
	_things[slot][index] = Where.UNPAID
	return index


## An unpaid thing goes back onto its shelf.
func put_back(slot: int, index: int) -> bool:
	if slot < 0 or slot >= _things.size() or index < 0 or index >= _things[slot].size() or _things[slot][index] != Where.UNPAID:
		return false
	_things[slot][index] = Where.SHELF
	return true


## Pays the whole bill. "" when paid, else the translation key of the reason (nothing changes then).
func pay() -> String:
	var total: int = bill()
	if total <= 0:
		return ERR_EMPTY
	if not has_tape():
		return ERR_NO_TAPE
	if total > purse:
		return ERR_MONEY
	purse -= total
	for slot: int in _things.size():
		for index: int in _things[slot].size():
			if _things[slot][index] == Where.UNPAID:
				_things[slot][index] = Where.PAID
	return ""


## One thing that can no longer be put back is paid for alone.
func charge(slot: int, index: int) -> void:
	if _things[slot][index] == Where.UNPAID:
		_things[slot][index] = Where.PAID
		purse = maxi(purse - ShopGoods.PRICES[ShopGoods.ALL[slot]], 0)


## For a save and for the network (plain arrays and string keys: it goes through JSON).
func get_state() -> Dictionary:
	var rows: Array = []
	for row: PackedInt32Array in _things:
		rows.append(Array(row))
	return {PURSE_KEY: purse, THINGS_KEY: rows}


func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get(PURSE_KEY)
	var is_number: bool = saved is int or (saved is float and is_finite(saved))
	purse = clampi(int(saved), 0, ShopGoods.purse_for(PlayerRegistry.MAX_PLAYERS)) if is_number else ShopGoods.purse_for(1)
	_fill()
	var rows: Variant = state.get(THINGS_KEY)
	if not rows is Array:
		return
	# A book of before 2026-12-25 has a row for every good there was then.
	var is_old: bool = (rows as Array).size() == OLD_ROWS
	for slot: int in _things.size():
		var at: int = ShopGoods.ALL[slot] if is_old else slot
		if is_old and at >= OLD_ROWS:
			continue
		var row: Variant = (rows as Array)[at] if at < (rows as Array).size() else null
		if not row is Array:
			continue
		for index: int in mini((row as Array).size(), _things[slot].size()):
			var value: Variant = (row as Array)[index]
			if value is int or (value is float and is_finite(value)):
				_things[slot][index] = clampi(int(value), Where.SHELF, Where.PAID)
