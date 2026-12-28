class_name InventoryModel
extends RefCounted
## One hand and a backpack (docs/MOVEMENT_CONTROLS.md section 8). Only rules: no nodes.
## A picked-up thing goes into the free hand, else into the backpack. The backpack swaps things with the hand.
## A heavy item takes both hands over whatever is in the hand; the hand gets it back when the heavy one is gone.
## The camcorder hangs on its own strap: it takes no room, and comes out over the thing in the hand.
## A flashlight is held in the other hand (Flashlight): it goes into the backpack and leaves this hand free.

## Things the backpack holds.
const CAPACITY: int = 6

## Item ids, empty text for an empty hand.
var hand: String = ""
## In the order they went in, no blanks.
var backpack: PackedStringArray = []
## A heavy item carried in both hands, or empty.
var heavy: String = ""
## The thing on the strap, or empty, and whether it is up in the hands.
var strap: String = ""
var strap_out: bool = false
## Every carried item but the heavy one: the hand first, then the backpack, the strap last.
var slots: PackedStringArray:
	get:
		var all: PackedStringArray = [] if hand == "" else [hand]
		all.append_array(backpack)
		if strap != "":
			all.append(strap)
		return all


## The item in the hands now, or empty.
func held() -> String:
	if heavy != "":
		return heavy
	return strap if strap_out else hand


func has(item: String) -> bool:
	return item != "" and (heavy == item or hand == item or strap == item or backpack.has(item))


## How many places of the backpack are taken.
func room_used() -> int:
	return backpack.size()


## False if there is no room, or the hands are already full with something heavy. `on_strap` (the camcorder): round
## the neck, whatever the hands hold; only one fits there. `is_light` (a flashlight): into the backpack while there is room.
func add(item: String, is_heavy: bool, on_strap: bool = false, is_light: bool = false) -> bool:
	if item == "" or has(item):
		return false
	if on_strap:
		if strap != "":
			return false
		strap = item
		return true
	if heavy != "":
		return false
	if is_heavy:
		heavy = item
		strap_out = false
		return true
	if hand == "" and not (is_light and room_used() < CAPACITY):
		hand = item
		strap_out = false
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
	if strap == item:
		strap = ""
		strap_out = false


## Takes a thing out of the backpack into the hand; what the hand held goes into its place. False if it cannot be
## (both hands busy, or the hand's thing would not fit).
func take_out(item: String) -> bool:
	var at: int = backpack.find(item)
	if heavy != "" or at < 0:
		return false
	strap_out = false
	if hand == "":
		backpack.remove_at(at)
	else:
		backpack[at] = hand
	hand = item
	return true


## Puts what is in the hand into the backpack. False when the hand is empty or the backpack is full.
func put_away() -> bool:
	if hand == "" or heavy != "" or room_used() >= CAPACITY:
		return false
	backpack.append(hand)
	hand = ""
	return true


## The thing on the strap up into the hands, or back. False when there is none, or the hands are full with a heavy one.
func raise_strap(up: bool) -> bool:
	if strap == "" or (up and heavy != ""):
		return false
	strap_out = up
	return true


## A copy to try a change on.
func copy() -> InventoryModel:
	var trial: InventoryModel = InventoryModel.new()
	trial.hand = hand
	trial.backpack = backpack.duplicate()
	trial.heavy = heavy
	trial.strap = strap
	trial.strap_out = strap_out
	return trial
