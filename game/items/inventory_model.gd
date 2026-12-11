class_name InventoryModel
extends RefCounted
## Four slots plus the hands (docs/MOVEMENT_CONTROLS.md section 8). Only rules: no nodes.

const SLOTS: int = 4

## Item ids, empty text for an empty slot.
var slots: PackedStringArray = ["", "", "", ""]
## A heavy item carried in both hands, or empty.
var heavy: String = ""
var selected: int = 0


## The item in the hands now, or empty.
func held() -> String:
	return heavy if heavy != "" else slots[selected]


func has(item: String) -> bool:
	return item != "" and (heavy == item or slots.has(item))


## False if there is no room, or the hands are already full with something heavy.
func add(item: String, is_heavy: bool) -> bool:
	if item == "" or heavy != "" or has(item):
		return false
	if is_heavy:
		heavy = item
		return true
	# The selected slot first, so what you pick up is what you hold.
	var slot: int = selected if slots[selected] == "" else slots.find("")
	if slot < 0:
		return false
	slots[slot] = item
	return true


func remove(item: String) -> void:
	if item == "":
		return
	if heavy == item:
		heavy = ""
	var slot: int = slots.find(item)
	if slot >= 0:
		slots[slot] = ""


## Nothing else can be taken out while carrying something heavy.
func select(slot: int) -> void:
	if heavy == "":
		selected = posmod(slot, SLOTS)
