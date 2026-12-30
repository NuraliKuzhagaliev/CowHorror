class_name HeldHands
extends RefCounted
## What a body holds this frame: a light in the left hand (a flashlight, the phone), an item in the right one.
## Asked by InteractionPose while it solves, so the hands follow the newest view, and again after the solve, so that what
## is held sits exactly in the palms that were posed: a thing never travels by itself, only in a hand (HandPath).
## Same inputs on every peer (the replicated view, the item, the light), so everybody sees the same hold.
## Each hand is also turned so its palm lies on the thing and its fingers close round it as that thing's grip says
## (ItemGrip.hand_grip, worked out on its real model); the thing then sits fast in the posed hand.

const RIGHT: int = RigMeasure.RIGHT
const LEFT: int = RigMeasure.LEFT
## Where the right shoulder is from the eyes, by the heading: between where its owner has it and where the others see it.
const SHOULDER: Vector3 = Vector3(0.17, -0.25, 0.03)
## Elbows bend down, out and a little back.
const ARM_POLE: Vector3 = Vector3(0.55, -1.0, 0.35)
## With the phone before the face the elbow hangs straight down, out of the picture.
const READING_POLE: Vector3 = Vector3(0.05, -1.0, -0.15)
## A full canister hangs from the hand, the arm straight down, a hand's width out from the thigh (canonical, scale 1).
const HANG_OFFSET: Vector3 = Vector3(0.07, 0.0, 0.03)
const HANG_REACH: float = 0.95
## Its carrier sees it: the hand, the handle and the shoulders of it stand in the lower corner of the picture (metres, seen
## from the eyes along their heading), and looking down it is there beside the leg.
const OWN_HANG: Vector3 = Vector3(0.31, -0.34, -0.56)
const OWN_HANG_LOW: Vector3 = Vector3(0.30, -0.74, -0.30)
## A hugged thing sits in front of the belly (canonical, scale 1).
const HUG_CENTRE: Vector3 = Vector3(0.0, 0.12, -0.30)
## The camcorder on its strap hangs here from the hips (canonical, scale 1), turned a little outwards.
const HIP: Vector3 = Vector3(0.17, 0.02, -0.15)
const STRAP_NECK: Vector3 = Vector3(-0.08, 0.48, -0.06)
const STRAP_CHEST: Vector3 = Vector3(0.0, 0.30, -0.19)
const HIP_TURN: Vector3 = Vector3(-0.35, -0.5, 0.0)
## Putting something down the hand goes down and ahead before it opens (metres, seen from the eyes).
const PUT_DOWN: Vector3 = Vector3(-0.02, -0.15, -0.12)
## A thing taken out there hangs on the arm from the moment the hand leaves the place it lay on (share of the way back).
const LIFTS_OFF: float = 0.85
## So much of the swing of a hanging and of a hugged thing the hands themselves go along with.
const HANG_GOES_ALONG: float = 0.4
const HUG_GOES_ALONG: float = 0.7

## A thing looked over before the eyes lies on the open hand: which way its palm faces and its fingers point, seen from the
## eyes (the right one), how deep it lies in it (metres), and how fast the hand comes under it and goes (seconds).
const STUDY_PALM: Vector3 = Vector3(-0.14, 0.72, 0.68)
const STUDY_FINGERS: Vector3 = Vector3(-0.45, 0.30, -0.84)
const STUDY_DEEP: float = 0.006
const STUDY_COMES: float = 0.18
const STUDY_GOES: float = 0.14

## The hand has lifted this off the place it lay on: now it weighs.
signal lifted(thing: WorldItem)

## Returns the world transform of the eyes (the camera for the carrier, the replicated head for others).
var view: Callable
var item: WorldItem
var grip: ItemGrip
## The two hands of a player (HandSlot, left and right). Empty for others (Arman): then `draw` and `torch_amount` are set
## by whoever poses them.
var slots: Array[HandSlot] = []
## 0 in the pocket, 1 in the hand.
var draw: float = 0.0
var torch: Node3D
var torch_grip: ItemGrip
## 0 torch away, 1 torch held up.
var torch_amount: float = 0.0
## The hand for the light. A player's is always the left one: the right one takes, holds and opens.
var torch_hand: int = LEFT
## How far the camcorder is on its way from the hand to the eyes (CamcorderPose).
var lift: float = 0.0
## How far it has come round for its files (CamcorderPose.place).
var leaf: float = 0.0
## How far it is held before the breast for others to look too (CamcorderPose.shared_place). Its holder never sees that.
var shared: float = 0.0
## The head with the heading of the body, before the hands are posed (world), and the size of the body.
var _head: Transform3D = Transform3D.IDENTITY
var _scale: float = 1.0
## How far the phone in the place of the torch is on its way to the face (PhonePose), its owner's own view or not.
var phone_lift: float = 0.0
var is_own: bool = false
## Own body: so much further behind the eyes than while it holds something standing up (metres).
var behind: float = 0.0
## The viewer's own hands move a little of themselves (HandSway); null for everybody else.
var sway: HandSway
## The weight of what the right hand holds, and of the light in the other one: everybody's, worked out by every peer.
var heft: HandWeight = HandWeight.new()
var torch_heft: HandWeight = HandWeight.new()
## Own body: what is inside the thing in the hand, heard as the hand moves it.
var inside: ItemInside = ItemInside.new()
## How far the right hand is still at something out there (0 to 1).
var reaching: float = 0.0
## Own body: asked with the way a palm faces (seen from the eyes), it says where the underside of what is looked over is
## for that palm (world; the axes are the view's); not finite: nothing is looked over.
var study: Callable
var _study_at: Transform3D = Transform3D.IDENTITY
var _study_side: int = -1
var _study_share: float = 0.0
var _hung: WorldItem
var _is_to_lift: bool = false
## What `sway` goes by: the pace on foot (m/s), a sprint, the fear (0..1), and the seconds since the last frame.
var pace: float = 0.0
var is_running: bool = false
var fear: float = 0.0
var delta: float = 0.0
## Where the item is kept when it is not a pocket (the strap of the camcorder; world), else INF.
var kept_at: Vector3 = Vector3.INF
## Eating or drinking: 0 in front of the body, 1 at the mouth, and how far it is tipped for a bite or a gulp (MouthPose).
var at_mouth: float = 0.0
var gulp: float = 0.0
## 0 held, 1 the hand is where it opens to put the item down.
var put_down: float = 0.0
## The item is brought to a place in the world (a part to the truck, a can to the filler): there, and how much of the way
## (0 to 1). At the end of it the item is exactly there, the hands on it as far as they reach.
var offer: Transform3D = Transform3D.IDENTITY
var offer_share: float = 0.0
## The shoulders come out this far for it (metres): more on the viewer's own body, whose shoulders are out of sight.
const OFFER_SHOULDER: float = 0.12
const OWN_OFFER_SHOULDER: float = 0.42
## A thing just taken out there goes over into the hand from where it lay: per hand, that place and how much of it is left.
var from: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var from_share: Array[float] = [0.0, 0.0]
## A thing that goes past the hands into the backpack: it goes along with the hand that took it.
var scoop: WorldItem
var scoop_side: int = RIGHT
var _scoop_palm: Vector3 = Vector3.INF
var _scoop_lay: Transform3D = Transform3D.IDENTITY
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


## The hand the light is in; none while both arms are round something big (-1).
func torch_side() -> int:
	return -1 if is_hugging() or (_has_hold() and grip.style == ItemGrip.Style.TWO_HANDS) else torch_hand


## True while this hand holds an item or the torch.
func is_busy(side: int) -> bool:
	if _has_hold() and (side == RIGHT or grip.two_handed()):
		return true
	return torch_amount > 0.0 and torch_side() == side


## True while both arms are round one big thing.
func is_hugging() -> bool:
	return _has_hold() and grip.style == ItemGrip.Style.HUG


## How far the shoulders come out for what is brought somewhere.
func shoulder_out() -> float:
	return (OWN_OFFER_SHOULDER if is_own else OFFER_SHOULDER) * smoothstep(0.0, 1.0, offer_share) if offer_share > 0.0 else 0.0


## This thing goes with the hand on `side` from where it lies, on its way into the backpack.
func scoop_up(thing: WorldItem, side: int, lay: Transform3D) -> void:
	scoop = thing
	scoop_side = side
	_scoop_lay = lay
	_scoop_palm = Vector3.INF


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
	if not slots.is_empty():
		draw = slots[RIGHT].shown()
		torch_amount = slots[LEFT].shown()
	if sway != null:
		sway.step(eyes, pace, is_running, fear, delta)
	_take_the_weight()
	if shared > 0.0:
		_scale = rig.scale
		_head = Transform3D(_body_basis(rig, skeleton), RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(rig.head).origin)
	if _has_hold():
		var share: float = HandPath.arm_share(draw)
		match grip.style:
			_ when offer_share > 0.0:
				var brought: Transform3D = _offered(rig, skeleton, eyes)
				for side: int in 2:
					if side == RIGHT or grip.two_handed():
						_contact[side] = _grip_hand(hands, side, grip, grip.palm if side == RIGHT else grip.palm_left, brought.basis, share)
						_aim_hand(side, brought * _contact[side], share)
			ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
				heft.step(_way_of_the_hand(eyes).origin, _mass(), delta)
				var frame: Transform3D = _item_frame(eyes, hands)
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, frame.basis, share)
				_aim_hand(RIGHT, frame.origin, share)
				_ease_hand(rig, RIGHT, eyes)
				if grip.style == ItemGrip.Style.TWO_HANDS:
					var placed: Transform3D = HeldPose.item_from_palm(frame, grip, _contact[RIGHT])
					_contact[LEFT] = _grip_hand(hands, LEFT, grip, grip.palm_left, frame.basis, share)
					_aim_hand(LEFT, placed * _contact[LEFT], share)
					_ease_hand(rig, LEFT, eyes)
				elif shared > 0.0 and hands and torch_amount <= 0.0:
					_support(HeldPose.item_from_palm(frame, grip, _held_at(hands)), share * smoothstep(0.0, 1.0, shared * lift))
			ItemGrip.Style.HANG:
				heft.step(_hang_place(rig, skeleton, eyes).origin, _mass(), delta)
				var hangs: Transform3D = _hanging(rig, skeleton, eyes)
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, hangs.basis, share)
				_aim_hand(RIGHT, hangs.origin, share)
				if is_own:
					_ease_hand(rig, RIGHT, eyes)
			ItemGrip.Style.HUG:
				heft.step(_body_point(rig, skeleton, _hug_origin(rig)), _mass(), delta)
				var hugged: Transform3D = _hugged(rig, skeleton)
				_contact[RIGHT] = _grip_hand(hands, RIGHT, grip, grip.palm, hugged.basis, share)
				_contact[LEFT] = _grip_hand(hands, LEFT, grip, grip.palm_left, hugged.basis, share)
				_aim_hand(RIGHT, hugged * _contact[RIGHT], share)
				_aim_hand(LEFT, hugged * _contact[LEFT], share)
		if is_own and _has_item() and item.visible:
			var strength: float = inside.step(heft.push, delta)
			if strength > 0.0:
				ItemInside.whisper(item, strength)
	var side: int = torch_side()
	if torch != null and torch_grip != null and side >= 0 and torch_amount > 0.0:
		torch_heft.step(_way_of_the_light(eyes, side).origin, ItemMatter.kg(ItemCatalog.data(torch_grip.kind)), delta)
		var lit: Transform3D = _torch_frame(eyes, side)
		var up: float = HandPath.arm_share(torch_amount)
		_torch_contact = _grip_hand(hands, side, torch_grip, torch_grip.palm, lit.basis, up)
		_aim_hand(side, lit.origin, up)
		_ease_hand(rig, side, eyes)
	_hold_up_for_a_look()


## The left hand comes under the front of the camera that is held for others.
func _support(camera: Transform3D, amount: float) -> void:
	_aim_hand(LEFT, camera * CamcorderPose.UNDER_AT, amount)
	normal[LEFT] = (camera.basis * CamcorderPose.UNDER_PALM).normalized()
	thumb[LEFT] = (camera.basis * CamcorderPose.UNDER_PALM.cross(CamcorderPose.UNDER_FINGERS)).normalized()
	oriented[LEFT] = clampf(amount, 0.0, 1.0)
	shape[LEFT] = HandRig.cupped()


## The hand lies under what its owner looks over (ItemInspect), instead of holding it as usual.
func _hold_up_for_a_look() -> void:
	var at: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)
	if study.is_valid():
		at = study.call(HeldPose.side_point(STUDY_PALM, maxi(_study_side, 0) if _study_share > 0.0 else RIGHT).normalized()) as Transform3D
	var is_on: bool = at.origin.is_finite()
	if is_on:
		if _study_share <= 0.0:
			_study_side = _hand_for_a_look()
		_study_at = at
	_study_share = move_toward(_study_share, 1.0 if is_on else 0.0, delta / (STUDY_COMES if is_on else STUDY_GOES))
	if _study_share <= 0.0 or _study_side < 0:
		return
	var side: int = _study_side
	var share: float = smoothstep(0.0, 1.0, _study_share)
	var palm: Vector3 = (_study_at.basis * HeldPose.side_point(STUDY_PALM, side)).normalized()
	var fingers: Vector3 = _study_at.basis * HeldPose.side_point(STUDY_FINGERS, side)
	fingers = (fingers - palm * fingers.dot(palm)).normalized()
	var along: Vector3 = fingers.cross(palm) * (1.0 if side == RIGHT else -1.0)
	var under: Vector3 = _study_at.origin + palm * STUDY_DEEP
	var was: float = weight[side]
	target[side] = target[side].lerp(under, share) if was > 0.001 else under
	weight[side] = maxf(was, share)
	var turned: bool = oriented[side] > 0.001
	normal[side] = normal[side].lerp(palm, share).normalized() if turned else palm
	thumb[side] = thumb[side].lerp(along, share).normalized() if turned else along
	shape[side] = HandRig.blend(shape[side], HandRig.cupped(), share) if turned else HandRig.cupped()
	oriented[side] = maxf(oriented[side], share)


## How far a hand is under what is looked over (0 to 1).
func study_share() -> float:
	return _study_share if _study_side >= 0 else 0.0


## The hand that has it; for something it only lifts up to look at, a free one. -1: both are full.
func _hand_for_a_look() -> int:
	if not (_has_item() and item.visible):
		return RIGHT
	return LEFT if torch_amount <= 0.0 and not grip.two_handed() else -1


## Where the item is on its way from the hands to the place it is brought to.
func _offered(rig: RigMeasure, skeleton: Skeleton3D, eyes: Transform3D) -> Transform3D:
	var held: Transform3D
	match grip.style:
		ItemGrip.Style.HANG:
			held = _hanging(rig, skeleton, eyes)
			held.origin -= held.basis * grip.palm
		ItemGrip.Style.HUG:
			held = _hugged(rig, skeleton)
		_:
			held = HeldPose.item_from_palm(_item_frame(eyes, rig.has_hands()), grip, _held_at(rig.has_hands()))
	return held.orthonormalized().interpolate_with(offer.orthonormalized(), smoothstep(0.0, 1.0, offer_share))


func _mass() -> float:
	return ItemMatter.kg(item.data) if is_instance_valid(item) else 0.0


## Something else is in the hand; and once it has left the place it was taken from, it is the arm that bears it.
func _take_the_weight() -> void:
	var now: WorldItem = item if _has_item() else null
	if now != _hung:
		_hung = now
		heft.still()
		inside.still()
		_is_to_lift = now != null and from_share[RIGHT] > 0.0
	if _is_to_lift and reaching < LIFTS_OFF:
		_is_to_lift = false
		heft.load_up(_mass())
		lifted.emit(item)


## How the light in the hand is turned behind the view (radians about the axes of the view), for its beam.
func light_turn() -> Vector3:
	if sway == null:
		return Vector3.ZERO
	return sway.turn + torch_heft.lean(HeldPose.steady_basis(view.call() as Transform3D)) if view.is_valid() else sway.turn


## A thing carried by its handle: how it is turned, swinging, and where the palm is (world).
func _hanging(rig: RigMeasure, skeleton: Skeleton3D, eyes: Transform3D) -> Transform3D:
	var place: Transform3D = _hang_place(rig, skeleton, eyes)
	return Transform3D(heft.swing() * place.basis * grip.turn, place.origin + heft.offset * HANG_GOES_ALONG)


## Where the hand with a carried handle is and which way the thing on it faces, as if it hung still (world).
func _hang_place(rig: RigMeasure, skeleton: Skeleton3D, eyes: Transform3D) -> Transform3D:
	if not is_own:
		return Transform3D(_body_basis(rig, skeleton), _body_point(rig, skeleton, _hang_point(rig)))
	var heading: Basis = HeldPose.heading_basis(eyes)
	return Transform3D(heading, eyes.origin + heading * OWN_HANG.lerp(OWN_HANG_LOW, smoothstep(0.0, 1.0, tuck_amount)))


## A thing in both arms (world).
func _hugged(rig: RigMeasure, skeleton: Skeleton3D) -> Transform3D:
	var at: Vector3 = _body_point(rig, skeleton, _hug_origin(rig))
	return Transform3D(heft.hug_sway() * _body_basis(rig, skeleton) * grip.turn, at + heft.offset * HUG_GOES_ALONG)


## Which way this arm's elbow points (seen from the body, for the right one).
func pole(side: int) -> Vector3:
	return ARM_POLE.lerp(READING_POLE, phone_lift) if side == torch_side() else ARM_POLE


func _held_at(hands: bool) -> Vector3:
	return grip.hand_grip(RIGHT).contact if hands else grip.palm


## Where the palm with the item is meant to be, as if it weighed nothing.
func _way_of_the_hand(eyes: Transform3D) -> Transform3D:
	var frame: Transform3D = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount)
	if sway != null:
		frame = sway.apply(frame, eyes, 1.0 - clampf(lift, 0.0, 1.0))
	if put_down > 0.0:
		frame.origin += HeldPose.steady_basis(eyes) * PUT_DOWN * put_down
	return HandPath.on_the_way(frame, eyes, grip.aims, RIGHT, draw, is_own, kept_at)


## Where the palm with the item is: before the body, or with the camcorder on its way to the eyes.
func _item_frame(eyes: Transform3D, hands: bool) -> Transform3D:
	var frame: Transform3D = heft.apply(_way_of_the_hand(eyes), HeldPose.steady_basis(eyes), 1.0 - clampf(lift, 0.0, 1.0))
	if lift <= 0.0 and at_mouth <= 0.0:
		return frame
	var at: Vector3 = _held_at(hands)
	if at_mouth > 0.0:
		var sips: Transform3D = MouthPose.place(eyes, HeldPose.item_from_palm(frame, grip, at), grip.bounds, at_mouth, gulp)
		return Transform3D(sips.basis, sips * at)
	var in_hand: Transform3D = HeldPose.item_from_palm(frame, grip, at)
	var placed: Transform3D = CamcorderPose.place(eyes, in_hand, lift, leaf)
	if shared > 0.0:
		var low: Transform3D = in_hand.interpolate_with(CamcorderPose.shared_place(_head, _scale), smoothstep(0.0, 1.0, lift))
		placed = placed.interpolate_with(low, smoothstep(0.0, 1.0, shared))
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


## Where the palm with the light is meant to be, as if it weighed nothing.
func _way_of_the_light(eyes: Transform3D, side: int) -> Transform3D:
	var frame: Transform3D = HeldPose.palm_frame(eyes, torch_grip, side, tuck_amount)
	return sway.apply(frame, eyes, 1.0 - phone_lift) if sway != null else frame


## Before the reader's own face the hand is behind the keys (PhonePose.HAND_OFF).
func _under_the_phone() -> Vector3:
	return PhonePose.HAND_OFF * smoothstep(0.0, 1.0, phone_lift) if is_own else Vector3.ZERO


## Where the palm with the torch is, shaken or not.
func _torch_frame(eyes: Transform3D, side: int) -> Transform3D:
	var frame: Transform3D = torch_heft.apply(_way_of_the_light(eyes, side), HeldPose.steady_basis(eyes), 1.0 - phone_lift)
	if phone_lift > 0.0:
		var at: Vector3 = torch_grip.hand_grip(side).contact
		var under: Vector3 = _under_the_phone()
		var placed: Transform3D = PhonePose.place(eyes, HeldPose.item_from_palm(frame, torch_grip, at), phone_lift, is_own)
		frame = Transform3D(placed.basis, placed * (at + under))
	frame = HandPath.on_the_way(frame, eyes, torch_grip.aims, side, torch_amount, is_own)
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
	shape[side] = HandRig.open_palm() if not slots.is_empty() and slots[side].is_letting_go else sits.shape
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
		if offer_share > 0.0:
			in_hand = _offered(rig, skeleton, eyes)
		elif lift > 0.0:
			# Before the eyes it is exactly where the picture needs it; the hand follows.
			var hold: Transform3D = _item_frame(eyes, rig.has_hands())
			in_hand = HeldPose.item_from_palm(hold, grip, _held_at(rig.has_hands()))
		elif grip.style == ItemGrip.Style.HANG:
			# It hangs by its handle: upright, however the hand turns.
			in_hand = HeldPose.item_from_palm(Transform3D(_hanging(rig, skeleton, eyes).basis, world_palm[RIGHT]), grip, _contact[RIGHT])
		elif rig.has_hands() and grip.style != ItemGrip.Style.HUG:
			in_hand = _in_hand(rig, skeleton, shown, RIGHT, grip.hand_grip(RIGHT))
		else:
			in_hand = _between_palms(world_palm, eyes, heft.hug_sway() * _body_basis(rig, skeleton))
		item.global_transform = _come_from(RIGHT, in_hand)
	var side: int = torch_side()
	if torch != null and torch_grip != null:
		torch.visible = side >= 0 and torch_amount > 0.02 and (slots.is_empty() or slots[LEFT].thing != null)
		if torch.visible:
			var frame: Transform3D = _torch_frame(eyes, side)
			var held: Transform3D = _in_hand(rig, skeleton, shown, side, torch_grip.hand_grip(side)) if rig.has_hands() \
				else HeldPose.item_from_palm(Transform3D(frame.basis, world_palm[side]), torch_grip, _torch_contact)
			if phone_lift > 0.0:
				# Before the face it is exactly where it is read; the hand follows.
				var read: Transform3D = HeldPose.item_from_palm(frame, torch_grip, torch_grip.hand_grip(side).contact + _under_the_phone())
				held = held.orthonormalized().interpolate_with(read.orthonormalized(), smoothstep(0.7, 1.0, torch_amount))
			torch.global_transform = _come_from(side, held)
	if is_instance_valid(scoop):
		if not _scoop_palm.is_finite():
			_scoop_palm = world_palm[scoop_side]
		scoop.global_transform = Transform3D(_scoop_lay.basis, _scoop_lay.origin + world_palm[scoop_side] - _scoop_palm)


## Where the thing in this hand is drawn: in the hand, or a little still where the hand took it.
func _come_from(side: int, in_hand: Transform3D) -> Transform3D:
	if from_share[side] <= 0.0:
		return in_hand
	return from[side].orthonormalized().interpolate_with(in_hand.orthonormalized(), smoothstep(0.0, 1.0, 1.0 - from_share[side]))


## An item hugged between two palms, or lying in the flat hand of a model without fingers.
func _between_palms(world_palm: Array[Vector3], eyes: Transform3D, body: Basis) -> Transform3D:
	match grip.style:
		ItemGrip.Style.ONE_HAND, ItemGrip.Style.TWO_HANDS:
			var turned: Basis = HeldPose.palm_frame(eyes, grip, RIGHT, tuck_amount).basis
			return HeldPose.item_from_palm(Transform3D(turned, world_palm[RIGHT]), grip, _contact[RIGHT])
	var middle: Vector3 = (world_palm[RIGHT] + world_palm[LEFT]) / 2.0
	return HeldPose.item_from_palm(Transform3D(body * grip.turn, middle), grip, (_contact[RIGHT] + _contact[LEFT]) / 2.0)


## The right hand holds something, or has just opened and is on its way down.
func _has_hold() -> bool:
	return _has_item() or (grip != null and draw > 0.0 and not slots.is_empty() and slots[RIGHT].is_letting_go)


## Only an item still held: one thrown or dropped this frame flies on its own and is never pulled back to the palm.
func _has_item() -> bool:
	return is_instance_valid(item) and item.state == WorldItem.State.HELD and grip != null and draw > 0.0


## What the wrist cannot do for a hold before the eyes the hand gives up here, by the view alone (WristJoint.eased).
func _ease_hand(rig: RigMeasure, side: int, eyes: Transform3D) -> void:
	if oriented[side] <= 0.0:
		return
	var heading: Basis = HeldPose.heading_basis(eyes)
	var shoulder: Vector3 = eyes.origin + heading * HeldPose.side_point(SHOULDER, side)
	var turned: Basis = WristJoint.eased(
		rig, side, rig.hand_basis(side, normal[side], thumb[side]), shoulder, target[side], heading * HeldPose.side_point(pole(side), side)
	)
	normal[side] = turned * rig.palm_normal[side]
	thumb[side] = turned * rig.thumb_side[side]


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
