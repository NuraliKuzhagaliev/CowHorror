class_name FarmerStand
extends RefCounted
## A scare has the farmer for a while: he stands or sits where it wants him, sees and hears nobody, and holds himself as it wishes. The scare takes and
## gives him back on every peer; the host moves him.

## Where he is to be (the world), and which way he faces there.
var seat: Vector3 = Vector3.ZERO
var faces: Vector3 = Vector3.FORWARD

## Host: he is on his way to where a scare wants him.
var is_awaited: bool = false

var _holder: Object
## `func(pose: FarmerPose) -> void`, from `FarmsteadFarmer._pose_body`.
var _wish: Callable


func take(holder: Object, wish: Callable) -> void:
	_holder = holder
	_wish = wish


## Only whoever has him can give him back.
func give_back(holder: Object) -> void:
	if _holder == holder:
		_holder = null
		_wish = Callable()


func is_on() -> bool:
	return is_instance_valid(_holder)


func wish(pose: RefCounted) -> void:
	if _wish.is_valid():
		_wish.call(pose)
