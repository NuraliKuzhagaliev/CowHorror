class_name HeldHands
extends RefCounted
## What a body holds this frame: an item from the inventory, the torch of the innate flashlight, or both (the torch
## goes to the left hand when the right one is busy). Asked by InteractionPose while it solves, so the hands follow
## the newest view, and again after the solve, so the item and the torch sit exactly in the palms that were posed.
## Same inputs on every peer (the replicated view, the item, the light), so everybody sees the same hold.

const RIGHT: int = RigMeasure.RIGHT
const LEFT: int = RigMeasure.LEFT
## Elbows bend down, out and a little back.
const ARM_POLE: Vector3 = Vector3(0.55, -1.0, 0.35)
## A full canister hangs from the hand, the arm straight down, a hand's width out from the thigh (canonical, scale 1).
const HANG_OFFSET: Vector3 = Vector3(0.07, 0.0, 0.03)
const HANG_REACH: float = 0.95
## A hugged thing sits in front of the belly (canonical, scale 1).
const HUG_CENTRE: Vector3 = Vector3(0.0, 0.12, -0.30)

## Returns the world transform of the eyes (the camera for the carrier, the replicated head for others).
var view: Callable
var item: WorldItem
var grip: ItemGrip
## 0 in the pocket, 1 in the hand (the item's own draw).
var draw: float = 0.0
var torch: Node3D
var torch_grip: ItemGrip
## 0 torch away, 1 torch held up.
var torch_amount: float = 0.0
## 0 hands up, 1 lowered (a wall ahead or a steep look down).
var tuck_amount: float = 0.0
## Where each hand goes (world) and how much (0 leaves the arm to the animation), after `plan`.
var target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var weight: Array[float] = [0.0, 0.0]


## The hand the torch is in: the right one when it is free, else the left one, none when both are busy (-1).
func torch_side() -> int:
	if item == null or grip == null or draw <= 0.0:
		return RIGHT
	if grip.two_handed():
		return -1
	return LEFT


func any() -> bool:
	return weight[RIGHT] > 0.001 or weight[LEFT] > 0.001


## Fills `target` and `weight` for this frame.
func plan(rig: RigMeasure, skeleton: Skeleton3D) -> void:
	weight = [0.0, 0.0]
	if not view.is_valid():
		return
	var eyes: Transform3D = view.call() as Transform3D
	if _has_item():
		match grip.style:
			ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
				var frame: Transform3D = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount)
				_aim_hand(RIGHT, frame.origin, draw)
				if grip.style == ItemGrip.Style.TWO_HANDS:
					_aim_hand(LEFT, HeldPose.item_from_palm(frame, grip) * grip.palm_left, draw)
			ItemGrip.Style.HANG:
				_aim_hand(RIGHT, _body_point(rig, skeleton, _hang_point(rig)), draw)
			ItemGrip.Style.HUG:
				var origin: Vector3 = _hug_origin(rig)
				_aim_hand(RIGHT, _body_point(rig, skeleton, origin + grip.turn * grip.palm), draw)
				_aim_hand(LEFT, _body_point(rig, skeleton, origin + grip.turn * grip.palm_left), draw)
	var side: int = torch_side()
	if torch != null and torch_grip != null and side >= 0 and torch_amount > 0.0:
		_aim_hand(side, HeldPose.palm_frame(eyes, torch_grip, side, tuck_amount).origin, torch_amount)


## Puts the item and the torch in the palms where the solve left them (`palms` canonical).
func place(rig: RigMeasure, skeleton: Skeleton3D, palms: Array[Vector3]) -> void:
	if not view.is_valid():
		return
	var eyes: Transform3D = view.call() as Transform3D
	var world_palm: Array[Vector3] = [
		skeleton.global_transform * rig.to_skeleton(palms[LEFT]), skeleton.global_transform * rig.to_skeleton(palms[RIGHT]),
	]
	var body: Basis = _body_basis(rig, skeleton)
	if _has_item():
		var in_hand: Transform3D
		match grip.style:
			ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
				var turned: Basis = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount).basis
				in_hand = HeldPose.item_from_palm(Transform3D(turned, world_palm[RIGHT]), grip)
			ItemGrip.Style.HANG:
				in_hand = HeldPose.item_from_palm(Transform3D(body * grip.turn, world_palm[RIGHT]), grip)
			ItemGrip.Style.HUG:
				var middle: Vector3 = (world_palm[RIGHT] + world_palm[LEFT]) / 2.0
				in_hand = HeldPose.item_from_palm(Transform3D(body * grip.turn, middle), grip, (grip.palm + grip.palm_left) / 2.0)
		var pocket: Transform3D = HeldPose.pocket_transform(eyes)
		item.global_transform = pocket.interpolate_with(in_hand, ease(clampf(draw, 0.0, 1.0), 0.6))
	var side: int = torch_side()
	if torch != null and torch_grip != null:
		torch.visible = side >= 0 and torch_amount > 0.02
		if torch.visible:
			var frame: Transform3D = HeldPose.palm_frame(eyes, torch_grip, side, tuck_amount)
			var held: Transform3D = HeldPose.item_from_palm(Transform3D(frame.basis, world_palm[side]), torch_grip)
			torch.global_transform = HeldPose.pocket_transform(eyes).interpolate_with(held, ease(torch_amount, 0.6))


## Only an item still held: one thrown or dropped this frame flies on its own and is never pulled back to the palm.
func _has_item() -> bool:
	return is_instance_valid(item) and item.state == WorldItem.State.HELD and grip != null and draw > 0.0


func _aim_hand(side: int, point: Vector3, amount: float) -> void:
	target[side] = point
	weight[side] = clampf(amount, 0.0, 1.0)


## The canonical rest-body point the right palm hangs at.
func _hang_point(rig: RigMeasure) -> Vector3:
	var shoulder: Vector3 = rig.shoulder_rest[RIGHT]
	return shoulder + HANG_OFFSET * rig.scale + Vector3.DOWN * rig.arm_length() * HANG_REACH


## Where a hugged item's origin is in the canonical rest body, so that its palm points sit either side of the belly.
func _hug_origin(rig: RigMeasure) -> Vector3:
	var centre: Vector3 = Vector3(0.0, rig.hips_rest.y, 0.0) + HUG_CENTRE * rig.scale
	return centre - grip.turn * ((grip.palm + grip.palm_left) / 2.0)


## A canonical rest-body point, carried along by the torso as the animation moves it, in the world.
static func _body_point(rig: RigMeasure, skeleton: Skeleton3D, canonical: Vector3) -> Vector3:
	var moved: Transform3D = skeleton.get_bone_global_pose(rig.torso) * rig.torso_rest.affine_inverse()
	return skeleton.global_transform * (moved * rig.to_skeleton(canonical))


## Which way the body faces in the world (canonical axes), level.
static func _body_basis(rig: RigMeasure, skeleton: Skeleton3D) -> Basis:
	var facing: Basis = (skeleton.global_basis * rig.canon.inverse()).orthonormalized()
	var forward: Vector3 = -facing.z
	return Basis(Vector3.UP, atan2(-forward.x, -forward.z))
