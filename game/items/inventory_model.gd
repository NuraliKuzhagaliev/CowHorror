class_name InventoryModel
extends RefCounted
## One hand and a backpack (docs/MOVEMENT_CONTROLS.md section 8). Only rules: no nodes.
## A picked-up thing goes into the free hand, else into the backpack. The backpack swaps things with the hand.
## A heavy item takes both hands over whatever is in the hand; the hand gets it back when the heavy one is gone.

## Things the backpack holds; an item marked free when it was added (the camcorder) takes no room.
const CAPACITY: int = 6

## Item ids, empty text for an empty hand.
var hand: String = ""
## In the order they went in, no blanks.
var backpack: PackedStringArray = []
## A heavy item carried in both hands, or empty.
var heavy: String = ""
## Items that take no room in the backpack.
var free_items: Dictionary[String, bool] = {}
## Every carried item but the heavy one: the hand first, then the backpack.
var slots: PackedStringArray:
	get:
		var all: PackedStringArray = [] if hand == "" else [hand]
		all.append_array(backpack)
		return all


## The item in the hands now, or empty.
func held() -> String:
	return heavy if heavy != "" else hand


func has(item: String) -> bool:
	return item != "" and (heavy == item or hand == item or backpack.has(item))


## How many places of the backpack are taken.
func room_used() -> int:
	var used: int = 0
	for item: String in backpack:
		if not free_items.has(item):
			used += 1
	return used


## False if there is no room, or the hands are already full with something heavy. `takes_room` false (the camcorder):
## straight into the backpack whatever is in it, never into the hand.
func add(item: String, is_heavy: bool, takes_room: bool = true) -> bool:
	if item == "" or heavy != "" or has(item):
		return false
	if is_heavy:
		heavy = item
		return true
	if not takes_room:
		free_items[item] = true
		backpack.append(item)
		return true
	if hand == "":
		hand = item
		return true
	if room_used() >= CAPACITY:
		return false
	backpack.append(item)
	return true


func remove(item: String) -> void:
	if item == "":
		return
	if heavy == item:
		heavy = ""
	if hand == item:
		hand = ""
	var at: int = backpack.find(item)
	if at >= 0:
		backpack.remove_at(at)
	free_items.erase(item)


## Takes a thing out of the backpack into the hand; what the hand held goes into its place. False if it cannot be
## (both hands busy, or the hand's thing would not fit).
func take_out(item: String) -> bool:
	var at: int = backpack.find(item)
	if heavy != "" or at < 0:
		return false
	# The camcorder out, a thing that takes room in: only if there is room for it.
	if hand != "" and free_items.has(item) and not free_items.has(hand) and room_used() >= CAPACITY:
		return false
	if hand == "":
		backpack.remove_at(at)
	else:
		backpack[at] = hand
	hand = item
	return true


## Puts what is in the hand into the backpack. False when the hand is empty or the backpack is full.
func put_away() -> bool:
	if hand == "" or heavy != "" or (not free_items.has(hand) and room_used() >= CAPACITY):
		return false
	backpack.append(hand)
	hand = ""
	return true


## A copy to try a change on.
func copy() -> InventoryModel:
	var trial: InventoryModel = InventoryModel.new()
	trial.hand = hand
	trial.backpack = backpack.duplicate()
	trial.heavy = heavy
	trial.free_items = free_items.duplicate()
	return trial
