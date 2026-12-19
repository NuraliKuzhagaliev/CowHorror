class_name HandGrip
extends RefCounted
## How one hand sits on one thing, in the thing's own space: the point its palm's skin lies on, which way the palm faces,
## where its thumb side points, and how far each finger joint is bent (HandRig). The numbers are worked out once, by
## closing every finger on the real model until it touches (tools/hands/bake_grips.tscn), and kept in GripBook; nothing
## is searched for while the game runs.

const BOOK: GripBook = preload("res://game/items/grip_book.tres")
const SIDE_TAGS: Array[String] = ["l", "r"]
const NUMBERS: int = 9 + HandRig.COUNT

var contact: Vector3 = Vector3.ZERO
var normal: Vector3 = Vector3.LEFT
var thumb: Vector3 = Vector3.UP
var shape: PackedFloat32Array = PackedFloat32Array()


static func key(thing: StringName, side: int) -> StringName:
	return StringName("%s/%s" % [thing, SIDE_TAGS[side]])


## The baked grip of a thing, or null when it was never baked.
static func of(thing: StringName, side: int) -> HandGrip:
	var numbers: PackedFloat32Array = BOOK.grips.get(key(thing, side), PackedFloat32Array())
	return from_numbers(numbers) if numbers.size() == NUMBERS else null


static func from_numbers(numbers: PackedFloat32Array) -> HandGrip:
	var grip: HandGrip = HandGrip.new()
	grip.contact = Vector3(numbers[0], numbers[1], numbers[2])
	grip.normal = Vector3(numbers[3], numbers[4], numbers[5])
	grip.thumb = Vector3(numbers[6], numbers[7], numbers[8])
	grip.shape = numbers.slice(9)
	return grip


func to_numbers() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array([
		contact.x, contact.y, contact.z, normal.x, normal.y, normal.z, thumb.x, thumb.y, thumb.z,
	])
	out.append_array(shape)
	return out
