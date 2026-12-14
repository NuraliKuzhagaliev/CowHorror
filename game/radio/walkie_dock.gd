class_name WalkieDock
extends Node3D
## The charging dock in the tower cabin that holds the walkie-talkies (docs/story/NEW_MECHANICS.md M14). It builds a
## shelf and `handsets` handsets in a row, tuned to channel 1, and one more tuned to channel 2 that stays for the
## scripted radio call (docs/story/NEW_STORY_SPEC.md 4.2 WAIT). A handset standing on the shelf charges 1 % per second
## while the dock has power (a `TowerPower`, or always when none is set). Built the same on every peer.

const HANDSET: ItemData = preload("res://game/items/data/walkie_talkie.tres")
const SHELF_COLOUR: Color = Color(0.2, 0.22, 0.25)
const SPACING: float = 0.11
const SHELF_HEIGHT: float = 0.06
## A handset this close to a slot (flat distance) and this near the shelf counts as docked.
const DOCK_REACH: float = 0.45
const DOCK_HEIGHT: float = 0.4

## How many handsets stand in the dock at the start (channel 1).
@export var handsets: int = 4
## The one left over for the scripted call: channel 2.
@export var spare_on_channel_2: bool = true
## While set and cut, the dock does not charge.
var power: TowerPower

var _items: Array[WorldItem] = []


func _ready() -> void:
	var count: int = handsets + (1 if spare_on_channel_2 else 0)
	Graybox.box(self, Vector3(SPACING * count + 0.2, SHELF_HEIGHT, 0.34), Vector3(0.0, SHELF_HEIGHT / 2.0, 0.0), SHELF_COLOUR)
	for index: int in count:
		var is_spare: bool = index >= handsets
		var offset: float = (index - (count - 1) / 2.0) * SPACING
		var walkie: WorldItem = Graybox.item(
			self, "HandsetSpare" if is_spare else "Handset%d" % index, HANDSET, Vector3(offset, SHELF_HEIGHT + 0.06, 0.0)
		)
		WalkieNet.tune(walkie, 2 if is_spare else 1)
		_items.append(walkie)


## True while the dock has power to charge with.
func is_powered() -> bool:
	return power == null or power.is_powered()


## The handsets this dock built.
func items() -> Array[WorldItem]:
	return _items


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	var charging: bool = is_powered()
	for walkie: WorldItem in _items:
		if not is_instance_valid(walkie):
			continue
		var unit: WalkieUnit = WalkieUnit.of(walkie)
		unit.docked = walkie.state == WorldItem.State.IN_WORLD and _stands_on_shelf(walkie)
		if unit.docked and charging and unit.battery < 1.0:
			unit.battery = WalkieNet.charged(unit.battery, delta)
			WalkieHub.ensure(get_tree()).mark_dirty(unit)


func _stands_on_shelf(walkie: WorldItem) -> bool:
	var local: Vector3 = to_local(walkie.global_position)
	var half: float = (SPACING * (handsets + (1 if spare_on_channel_2 else 0)) + 0.2) / 2.0
	return absf(local.x) <= half + DOCK_REACH and absf(local.z) <= DOCK_REACH and local.y >= -0.1 and local.y <= DOCK_HEIGHT
