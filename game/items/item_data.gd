class_name ItemData
extends Resource
## What an item is (docs/GDD.md section 12). One .tres file per item in game/items/data.

## Translation key of the name.
@export var name_key: String = ""
## Translation key of the words written on it, read when its label is turned to the eyes (ItemInspector); empty: none.
@export var text_key: String = ""
## Only looked at and put back: E never takes it.
@export var is_lore: bool = false
## Heavy items take both hands, no slot, and slow the carrier down.
@export var is_heavy: bool = false
## A second player can take the other end; both then walk at full speed.
@export var two_person: bool = false
## Picked up straight into the backpack, never the hand, and takes no room there (the camcorder). Taken out with I.
@export var backpack_free: bool = false
@export var is_throwable: bool = true
## What the item does when used (the left mouse button). CAMCORDER and WALKIE are served by an `ItemTools`
## handler. The numbers are in the item files: 6 and 7 were the shotgun and its shells (gone since 2026-12-23).
## EAT: eaten or drunk with the left button (EatTool): `calm` off the stress, `energy` onto the stamina.
## TORCH: a flashlight with one charge of its own (WorldItem.charge); it shines while carried (Flashlight).
enum Tool { NONE, FLARE_PISTOL, FLARE_AMMO, FIRECRACKER, BATTERY, CAMCORDER, WALKIE = 8, PHONE, EAT, TORCH }
@export var tool: Tool = Tool.NONE
## Food and drink (Tool.EAT): how much stress it takes away (points of 100) and how much stamina it gives.
@export var calm: float = 0.0
@export var energy: float = 0.0
## Food and drink: for `shield_seconds` after it, every fright adds this share (0 to 1) less (StressMeter.shield).
@export var shield: float = 0.0
@export var shield_seconds: float = 0.0
## Food and drink: this share (0 to 1) faster on foot for `haste_seconds`; stamina spent this share slower for
## `thrift_seconds` (Stamina.feed).
@export var haste: float = 0.0
@export var haste_seconds: float = 0.0
@export var thrift: float = 0.0
@export var thrift_seconds: float = 0.0
## Food and drink: heavy breathing and gasps are this share (0 to 1) quieter for `hush_seconds` (Stamina.quieten).
@export var hush: float = 0.0
@export var hush_seconds: float = 0.0
## A firecracker goes off this many seconds after it leaves the hands (0 = never).
@export var fuse_seconds: float = 0.0
## How far the bang of a firecracker is heard, in metres.
@export var burst_radius: float = 0.0
## A thrown hand flare burns this long (GDD 12: 60 s) and keeps the cow 3 m away while it draws the farmer (0 = not a flare).
@export var burn_seconds: float = 0.0
## A placed alarm clock: rings after `ring_delay` s for `ring_seconds` s, heard `ring_radius` m (a lure, GDD 10).
@export var ring_delay: float = 0.0
@export var ring_seconds: float = 0.0
@export var ring_radius: float = 0.0
## A breakable item is gone after a hard hit.
@export var breaks: bool = false
## What it sounds like when it lands (a name from game/audio/sfx.gd).
@export var impact_sound: String = "hit_wood"
## How far monsters hear it land or smash, in metres.
@export var noise_radius: float = 6.0
## Collision box, in metres.
@export var size: Vector3 = Vector3(0.2, 0.2, 0.2)
@export var model: PackedScene
## Height of the model itself; the box of a flat item is taller, so that it can be aimed at.
@export var model_height: float = 0.2
## Story items (keys, fuses, the ladder...) can never be lost: out of the world they go back home.
@export var is_key: bool = false
## "E1".."E7" when picking the item up counts as evidence for the team (docs/GDD.md section 15).
@export var evidence_id: StringName = &""


## How far the model is moved up from the item's middle: it rests on the bottom of the item's box.
func model_lift() -> float:
	return (model_height - size.y) / 2.0
