class_name ItemData
extends Resource
## What an item is (docs/GDD.md section 12). One .tres file per item in game/items/data.

## Translation key of the name.
@export var name_key: String = ""
## Heavy items take both hands, no slot, and slow the carrier down.
@export var is_heavy: bool = false
## A second player can take the other end; both then walk at full speed.
@export var two_person: bool = false
@export var is_throwable: bool = true
## A breakable item is gone after a hard hit.
@export var breaks: bool = false
## How far monsters hear it land or smash, in metres.
@export var noise_radius: float = 6.0
## Collision box, in metres.
@export var size: Vector3 = Vector3(0.2, 0.2, 0.2)
@export var model: PackedScene
## Height of the model itself; the box of a flat item is taller, so that it can be aimed at.
@export var model_height: float = 0.2
## How the item is turned while carried.
@export var held_yaw_degrees: float = 0.0
