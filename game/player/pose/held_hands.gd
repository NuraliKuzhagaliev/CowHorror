class_name HeldHands
extends RefCounted
## What a body holds this frame: an item from the inventory, the torch of the innate flashlight, or both (the torch
## goes to the left hand when the right one is busy). Asked by InteractionPose while it solves, so the hands follow
## the newest view, and again after the solve, so the item and the torch sit exactly in the palms that were posed.
## Same inputs on every peer (the replicated view, the item, the light), so everybody sees the same hold.
## Each hand is also turned so its palm lies on the thing and its fingers close round it as that thing's grip says
## (ItemGrip.hand_grip, worked out on its real model); the thing then sits fast in the posed hand.

const RIGHT: int = RigMeasure.RIGHT
const LEFT: int = RigMeasure.LEFT
## Elbows bend down, out and a little back.
const ARM_POLE: Vector3 = Vector3(0.55, -1.0, 0.35)
## A full canister hangs from the hand, the arm straight down, a hand's width out from the thigh (canonical, scale 1).
const HANG_OFFSET: Vector3 = Vector3(0.07, 0.0, 0.03)
const HANG_REACH: float = 0.95
## A hugged thing sits in front of the belly (canonical, scale 1).
const HUG_CENTRE: Vector3 = Vector3(0.0, 0.12, -0.30)
## The camcorder on its strap hangs here from the hips (canonical, scale 1), turned a little outwards.
const HIP: Vector3 = Vector3(0.17, 0.02, -0.15)
const STRAP_NECK: Vector3 = Vector3(-0.08, 0.48, -0.06)
const STRAP_CHEST: Vector3 = Vector3(0.0, 0.30, -0.19)
const HIP_TURN: Vector3 = Vector3(-0.35, -0.5, 0.0)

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
## How far the camcorder is on its way from the hand to the eyes (CamcorderPose).
var lift: float = 0.0
## How far the phone in the place of the torch is on its way to the face (PhonePose), its owner's own view or not.
var phone_lift: float = 0.0
var is_own: bool = false
## 0 the torch is still, 1 the hand shakes it.
var shake: float = 0.0
## 0 hands up, 1 lowered (a wall ahead or a steep look down).
var tuck_amount: float = 0.0
## Where each hand goes (world) and how much (0 leaves the arm to the animation), after `plan`.
var target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var weight: Array[float] = [0.0, 0.0]
## How each hand is turned (world unit vectors: where the palm faces, where the thumb points), how much (0 leaves the
## hand to the animation) and how its fingers close (HandRig). Only on models with hands.
var normal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var thumb: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var oriented: Array[float] = [0.0, 0.0]
var shape: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
## The point of the item (item space) in each palm, and of the torch.
var _contact: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _torch_contact: Vector3 = Vector3.ZERO


## The hand the torch is in: the right one when it is free, else the left one, none when both are busy (-1).
func torch_side() -> int:
	if item == null or grip == null or draw <= 0.0:
		return RIGHT
	if grip.two_handed():
		return -1
	return LEFT


## True while this hand holds an item or the torch.
func is_busy(side: int) -> bool:
	if item != null and grip != null and draw > 0.0 and (side == RIGHT or grip.two_handed()):
		return true
	return torch_amount > 0.0 and torch_side() == side


## True while both arms are round one big thing.
func is_hugging() -> bool:
	return _has_item() and grip.style == ItemGrip.Style.HUG


func any() -> bool:
	return weight[RIGHT] > 0.001 or weight[LEFT] > 0.001


## Fills `target`, `weight` and the hands' turn for this frame.
func plan(rig: RigMeasure, skeleton: Skeleton3D) -> void:
	weight = [0.0, 0.0]
	oriented = [0.0, 0.0]
	if not view.is_valid():
		return
	var eyes: Transform3D = view.call() as Transform3D
	var hands: bool = rig.has_hands()
	if _has_item():
		match grip.style:
			ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
				var frame: Transform3D = _item_frame(eyes, hands)
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, frame.basis, draw)
				_aim_hand(RIGHT, frame.origin, draw)
				if grip.style == ItemGrip.Style.TWO_HANDS:
					var placed: Transform3D = HeldPose.item_from_palm(frame, grip, _contact[RIGHT])
					_contact[LEFT] = _grip_hand(hands, LEFT, grip, grip.palm_left, frame.basis, draw)
					_aim_hand(LEFT, placed * _contact[LEFT], draw)
			ItemGrip.Style.HANG:
				var body: Basis = _body_basis(rig, skeleton) * grip.turn
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, body, draw)
				_aim_hand(RIGHT, _body_point(rig, skeleton, _hang_point(rig)), draw)
			ItemGrip.Style.HUG:
				var origin: Vector3 = _hug_origin(rig)
				var hugged: Basis = _body_basis(rig, skeleton) * grip.turn
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, hugged, draw)
				_contact[LEFT] = _grip_hand(hands, LEFT, grip, grip.palm_left, hugged, draw)
				_aim_hand(RIGHT, _body_point(rig, skeleton, origin + grip.turn * _contact[RIGHT]), draw)
				_aim_hand(LEFT, _body_point(rig, skeleton, origin + grip.turn * _contact[LEFT]), draw)
	var side: int = torch_side()
	if torch != null and torch_grip != null and side >= 0 and torch_amount > 0.0:
		var lit: Transform3D = _torch_frame(eyes, side)
		_torch_contact = _grip_hand(hands, side, torch_grip, torch_grip.palm, lit.basis, torch_amount)
		_aim_hand(side, lit.origin, torch_amount)


func _held_at(hands: bool) -> Vector3:
	return grip.hand_grip(RIGHT).contact if hands else grip.palm


## Where the palm with the item is: before the body, or with the camcorder on its way to the eyes.
func _item_frame(eyes: Transform3D, hands: bool) -> Transform3D:
	var frame: Transform3D = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount)
	if lift <= 0.0:
		return frame
	var at: Vector3 = _held_at(hands)
	var placed: Transform3D = CamcorderPose.place(eyes, HeldPose.item_from_palm(frame, grip, at), lift)
	return Transform3D(placed.basis, placed * at)


## Where the camcorder hangs on its strap (world).
static func hip_place(rig: RigMeasure, skeleton: Skeleton3D) -> Transform3D:
	var turned: Basis = _body_basis(rig, skeleton) * Basis.from_euler(HIP_TURN)
	return Transform3D(turned, _body_point(rig, skeleton, Vector3(0.0, rig.hips_rest.y, 0.0) + HIP * rig.scale))


## The way of its strap over the body: the side of the neck, the chest (world).
static func strap_way(rig: RigMeasure, skeleton: Skeleton3D) -> PackedVector3Array:
	var hips: Vector3 = Vector3(0.0, rig.hips_rest.y, 0.0)
	return PackedVector3Array([
		_body_point(rig, skeleton, hips + STRAP_NECK * rig.scale), _body_point(rig, skeleton, hips + STRAP_CHEST * rig.scale),
	])


## Where the palm with the torch is, shaken or not.
func _torch_frame(eyes: Transform3D, side: int) -> Transform3D:
	var frame: Transform3D = HeldPose.palm_frame(eyes, torch_grip, side, tuck_amount)
	if phone_lift > 0.0:
		var at: Vector3 = torch_grip.hand_grip(side).contact
		var placed: Transform3D = PhonePose.place(eyes, HeldPose.item_from_palm(frame, torch_grip, at), phone_lift, is_own)
		return Transform3D(placed.basis, placed * at)
	if shake <= 0.0:
		return frame
	var time: float = Time.get_ticks_msec() * 0.001
	var swing: float = sin(time * 27.0) * shake
	var turn: Basis = Basis.from_euler(Vector3(0.16 * swing, 0.10 * sin(time * 23.0) * shake, 0.22 * swing))
	var move: Vector3 = Vector3(0.012 * sin(time * 25.0) * shake, 0.026 * swing, 0.018 * sin(time * 31.0) * shake)
	return Transform3D(frame.basis * turn, frame.origin + eyes.basis * move)


## Turns one hand onto a held thing (models with hands; `held` is how the thing is turned in the world) and returns the
## thing's point that sits in the palm: on its surface for a real hand, its grip point for the older rig's flat one.
func _grip_hand(hands: bool, side: int, held_grip: ItemGrip, at: Vector3, held: Basis, amount: float) -> Vector3:
	if not hands:
		return at
	var sits: HandGrip = held_grip.hand_grip(side)
	normal[side] = (held * sits.normal).normalized()
	thumb[side] = (held * sits.thumb).normalized()
	oriented[side] = clampf(amount, 0.0, 1.0)
	shape[side] = sits.shape
	return sits.contact


## Where a thing is in the world when it sits fast in the posed hand of one side.
func _in_hand(rig: RigMeasure, skeleton: Skeleton3D, shown: Transform3D, side: int, sits: HandGrip) -> Transform3D:
	var hand: Transform3D = shown * skeleton.get_bone_global_pose(rig.hand[side])
	var turned: Basis = rig.hand_basis(side, sits.normal, sits.thumb)
	var hand_on_thing: Transform3D = Transform3D(turned, sits.contact - turned * rig.palm_in_hand[side])
	return hand.orthonormalized() * hand_on_thing.affine_inverse()


## Puts the item and the torch in the palms where the solve left them (`palms` canonical).
func place(rig: RigMeasure, skeleton: Skeleton3D, palms: Array[Vector3]) -> void:
	if not view.is_valid():
		return
	var eyes: Transform3D = view.call() as Transform3D
	var shown: Transform3D = RigMeasure.shown(skeleton)
	var world_palm: Array[Vector3] = [shown * rig.to_skeleton(palms[LEFT]), shown * rig.to_skeleton(palms[RIGHT])]
	if _has_item():
		var in_hand: Transform3D
		if lift > 0.0:
			# Before the eyes it is exactly where the picture needs it; the hand follows.
			var hold: Transform3D = _item_frame(eyes, rig.has_hands())
			in_hand = HeldPose.item_from_palm(hold, grip, _held_at(rig.has_hands()))
		elif rig.has_hands() and grip.style != ItemGrip.Style.HUG:
			in_hand = _in_hand(rig, skeleton, shown, RIGHT, grip.hand_grip(RIGHT))
		else:
			in_hand = _between_palms(world_palm, eyes, _body_basis(rig, skeleton))
		var pocket: Transform3D = HeldPose.pocket_transform(eyes)
		item.global_transform = pocket.interpolate_with(in_hand, ease(clampf(draw, 0.0, 1.0), 0.6))
	var side: int = torch_side()
	if torch != null and torch_grip != null:
		torch.visible = side >= 0 and torch_amount > 0.02
		if torch.visible:
			var frame: Transform3D = _torch_frame(eyes, side)
			var held: Transform3D = _in_hand(rig, skeleton, shown, side, torch_grip.hand_grip(side)) if rig.has_hands() \
				else HeldPose.item_from_palm(Transform3D(frame.basis, world_palm[side]), torch_grip, _torch_contact)
			if phone_lift > 0.0:
				held = HeldPose.item_from_palm(frame, torch_grip, torch_grip.hand_grip(side).contact)
			torch.global_transform = HeldPose.pocket_transform(eyes).interpolate_with(held, ease(torch_amount, 0.6))


## An item hugged between two palms, or lying in the flat hand of a model without fingers.
func _between_palms(world_palm: Array[Vector3], eyes: Transform3D, body: Basis) -> Transform3D:
	match grip.style:
		ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
			var turned: Basis = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount).basis
			return HeldPose.item_from_palm(Transform3D(turned, world_palm[RIGHT]), grip, _contact[RIGHT])
		ItemGrip.Style.HANG:
			return HeldPose.item_from_palm(Transform3D(body * grip.turn, world_palm[RIGHT]), grip, _contact[RIGHT])
	var middle: Vector3 = (world_palm[RIGHT] + world_palm[LEFT]) / 2.0
	return HeldPose.item_from_palm(Transform3D(body * grip.turn, middle), grip, (_contact[RIGHT] + _contact[LEFT]) / 2.0)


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
	return RigMeasure.shown(skeleton) * (moved * rig.to_skeleton(canonical))


## Which way the body faces in the world (canonical axes), level.
static func _body_basis(rig: RigMeasure, skeleton: Skeleton3D) -> Basis:
	var facing: Basis = (RigMeasure.shown(skeleton).basis * rig.canon.inverse()).orthonormalized()
	var forward: Vector3 = -facing.z
	return Basis(Vector3.UP, atan2(-forward.x, -forward.z))
