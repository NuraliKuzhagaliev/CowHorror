class_name HandHold
extends RefCounted
## One hand of a body on something out there, for as long as a scene wants it (a wrist, somebody's jacket, the edge of the
## concrete): where the palm's skin is, which way it faces, where its thumb side points and how the fingers are closed, all in
## the world. The same for a player and for somebody nobody plays.

var side: int = RigMeasure.RIGHT
var at: Vector3 = Vector3.ZERO
var normal: Vector3 = Vector3.DOWN
var thumb: Vector3 = Vector3.LEFT
var shape: PackedFloat32Array = PackedFloat32Array()
## How far the hand is there (0 to 1).
var share: float = 1.0
## Where the elbow points (the body's own canonical space).
var elbow: Vector3 = Vector3(0.6, -1.0, 0.4)
## How far the shoulder may come out for it (metres).
var shoulder_out: float = 0.08


static func make(of_side: int, place: Vector3, faces: Vector3, thumb_way: Vector3, closed: PackedFloat32Array, how_far: float = 1.0) -> HandHold:
	var hold: HandHold = HandHold.new()
	hold.side = of_side
	hold.at = place
	hold.normal = faces
	hold.thumb = thumb_way
	hold.shape = closed
	hold.share = how_far
	hold.elbow = HeldPose.side_point(hold.elbow, of_side)
	return hold


## The palm laid on something flat, the fingers along `ahead`.
static func flat_on(of_side: int, place: Vector3, ahead: Vector3, how_far: float = 1.0) -> HandHold:
	var inwards: Vector3 = ahead.cross(Vector3.UP).normalized() * (-1.0 if of_side == RigMeasure.RIGHT else 1.0)
	return make(of_side, place, Vector3.DOWN, inwards, HandRig.open_palm(), how_far)


## Asks a body for it (`to_canon`: the world to its canonical space), over whatever that arm was doing.
func put(out: PoseTargets, to_canon: Transform3D) -> void:
	if share <= 0.0:
		return
	var was: float = out.arm_weight[side] if not out.arm_in_spine[side] else 0.0
	var goal: Vector3 = to_canon * at
	# From another place that arm was at, the hand goes over; from the clip it comes in by its weight.
	out.arm_target[side] = goal if was <= 0.0 else out.arm_target[side].lerp(goal, share)
	out.arm_weight[side] = maxf(share, was)
	out.arm_in_spine[side] = false
	out.arm_pole[side] = elbow
	out.hand_weight[side] = 1.0
	out.hand_normal[side] = (to_canon.basis * normal).normalized()
	out.hand_thumb[side] = (to_canon.basis * thumb).normalized()
	out.hand_shape[side] = shape
	out.keeps_hold[side] = false
	out.shoulder_shift[side] = maxf(out.shoulder_shift[side], shoulder_out * share)
