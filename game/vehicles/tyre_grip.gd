class_name TyreGrip
extends DoorHandle
## How a hand is at a bicycle's tyre: the open palm laid on its side to feel for a thorn, the thorn held up between the
## fingers and looked at, or closed round the wheel with the tape or the lighter in it. +Z out of the wheel towards
## whoever kneels there.

enum Holds { ROUND, PALM, PINCH }

## Laid on, the fingers go up and a little inwards; held up, the palm looks inwards and the thumb is on the near side.
const PALM_THUMB: Vector3 = Vector3(-0.87, -0.5, 0.0)
const PINCH_PALM: Vector3 = Vector3(-0.93, -0.1, 0.35)
const PINCH_THUMB: Vector3 = Vector3(0.12, 0.8, 0.59)
## Where the tips of the thumb and the finger meet (metres from the palm), seen from the hand of the right side.
const TIPS: Vector3 = Vector3(-0.047, 0.012, 0.012)

var holds: Holds = Holds.ROUND

var _palms: Array[HandGrip] = []
var _pinches: Array[HandGrip] = []


static func on_tyre(thing: Node3D) -> TyreGrip:
	var made: TyreGrip = TyreGrip.new()
	made.name = "Handle"
	made.kind = Kind.RAIL
	made.from_behind = true
	made.add_to_group(GROUP)
	made.face(1.0)
	for side: int in 2:
		var mirrored: Vector3 = Vector3(1.0 if side == RigMeasure.RIGHT else -1.0, 1.0, 1.0)
		made._palms.append(_grip_of(Vector3.FORWARD, PALM_THUMB * mirrored, HandRig.shape(Vector3(8.0, 12.0, 8.0), Vector3(2.0, 10.0, 8.0), -12.0)))
		var closed: PackedFloat32Array = HandRig.shape(Vector3(64.0, 72.0, 34.0), Vector3(22.0, 26.0, 22.0), 18.0)
		for joint: int in 3:
			closed[3 + joint] = deg_to_rad([44.0, 52.0, 24.0][joint])
		made._pinches.append(_grip_of(PINCH_PALM.normalized() * mirrored, PINCH_THUMB.normalized() * mirrored, closed))
	thing.add_child(made)
	return made


## +1: whoever works at it kneels to the right of the bike, -1 to the left.
func face(side: float) -> void:
	basis = Basis(Vector3.UP, PI / 2.0 * side)


func grip(side: int) -> HandGrip:
	match holds:
		Holds.PALM:
			return _palms[side]
		Holds.PINCH:
			return _pinches[side]
	return super(side)


static func _grip_of(palm: Vector3, thumb_side: Vector3, fingers: PackedFloat32Array) -> HandGrip:
	var made: HandGrip = HandGrip.new()
	made.normal = palm
	made.thumb = thumb_side
	made.shape = fingers
	return made
