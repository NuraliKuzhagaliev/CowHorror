class_name CharacterAnimator
extends Node
## Drives a character model from its body: animation, body turning, head look, what the hands hold and the feet on
## the ground. Everything here runs on every peer from replicated state, so a body looks the same on every screen.

## Slower than this counts as standing still.
const MOVING_SPEED: float = 0.4
## Faster than this is a run: between Player.walk_speed and Player.sprint_speed.
const RUN_SPEED: float = 4.4
## Rising or falling faster than this counts as being in the air.
const AIR_SPEED: float = 1.6
const BLEND_SECONDS: float = 0.15
## Faster than this nobody talks with their hands.
const TALKS_BELOW: float = 2.6
## The speed each moving animation was drawn for, in metres per second.
const DRAWN_SPEED: Dictionary[StringName, float] = {&"walk": 3.74, &"run": 5.2, &"crouch_walk": 1.4}
const LOOPED: Array[StringName] = [&"idle", &"walk", &"run", &"crouch_idle", &"crouch_walk", &"sit", &"carry"]
## Visual layer of the viewer's own body, so their flashlight can ignore its shadow.
const OWN_BODY_LAYER: int = 1 << 1
## The viewer's own body sits behind the camera, so that looking down shows the legs.
const OWN_STANDING_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.2)
## With something held up in front of the eyes the body comes forward, so that the real arm reaches it.
## Walking a bike the body stands a little further forward than usual, or the arms would not reach the bar.
const OWN_PUSHING_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.1)
const OWN_HOLDING_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.06)
## The own body is not drawn inside a ball round its neck (metres, for a character of scale 1): the neck, the collar,
## the headphones and the tops of the shoulders the camera sits among. It follows the posed neck every frame, so the
## clip's bounce, a crouch or a rider's lean never brings them into view; the hands and held things are further out.
const OWN_NECK_HIDE: float = 0.2
## A rider's arms reach forward close under the neck: only the neck and collar go.
const OWN_NECK_HIDE_RIDING: float = 0.13
## In the saddle the body stays with the bars while the eyes go round: looking back over the shoulder they are inside the
## own collar. From the first angle (degrees off the way of the body) to the second the hidden ball grows to this.
const OWN_NECK_HIDE_BACK: float = 0.42
const LOOKS_BACK: Vector2 = Vector2(65.0, 110.0)
## The ball's centre is this far below the head bone (the middle of the neck).
const OWN_NECK_DROP: float = 0.07
## A crouched body leans forward and is taller than the crouched camera.
const OWN_CROUCHED_OFFSET: Vector3 = Vector3(0.0, -0.18, 0.40)
const OFFSET_SPEED: float = 2.0
## On all fours the eyes are where the face is, a little over the hands.
const OWN_CRAWLING_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.28)
## With a hand out over an edge the shoulder stays this much further behind the eyes, or they would look into the sleeve.
const OWN_HOLDS_OUT: float = 0.2
const OWN_FALLEN_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.78)
## In a hiding place the own body sits a little behind the eyes.
const OWN_HIDING_OFFSET: Dictionary[HideSpot.Pose, Vector3] = {
	HideSpot.Pose.STAND: Vector3(0.0, 0.0, 0.14), HideSpot.Pose.HUDDLE: Vector3(0.0, 0.0, 0.12), HideSpot.Pose.LIE: Vector3(0.0, 0.0, 0.12),
}
## Looking down moves it further back still, or the chest would hide the legs.
const LOOK_DOWN_EXTRA: float = 0.14
const LOOK_DOWN_FULL: float = deg_to_rad(65.0)
## Seconds for the torch to come up into the hand, for whoever waits for it.
const TORCH_SECONDS: float = 0.25
## A thing is in the hand for use from here on (HandSlot.amount), and seen in it from here on.
const IN_HAND: float = 0.95
const SEEN: float = 0.02
## Taking something out there: it stays where it lies until the hand has come this far of the way, or this long has passed;
## without any hand on its way (it was handed over by the story) it is not waited for.
const HAND_IS_THERE: float = 0.88
const WAIT_FOR_HAND: float = 0.34
const NO_HAND_COMES: float = 0.10
## Further from the eyes than this nothing is taken by hand (metres).
const TAKE_REACH: float = 2.8
## A taken thing goes over into the hand in this many seconds, a big one in both arms a little slower.
const OVER_SECONDS: float = 0.16
const OVER_BIG_SECONDS: float = 0.34
## A thing for the backpack is out of sight when the hand has come back this far.
const SCOOP_UNTIL: float = 0.3
## Putting down: the hand goes there and opens (Inventory lets go of the item then).
const PUT_DOWN_SECONDS: float = 0.13
## A wall or a steep look down lowers and raises the hands no faster than this (a share a second).
const OFFER_LASTS: float = 0.1
## Shaken by a friend, a sleeper's body rolls so far (radians), so often (radians a second), and this long after a word of it.
const ROCK: float = 0.07
const ROCK_RATE: float = 11.0
const ROCK_LASTS: float = 0.35
const OFFER_SPEED: float = 3.2
const TUCK_DOWN: float = 6.5
const TUCK_UP: float = 4.5
## Hand sounds of one hand are at least this far apart (seconds).
const RUSTLE_EVERY: float = 0.18
## How quickly the hand begins and stops to shake a flashlight (a share a second).
const SHAKE_SPEED: float = 8.0
## A rider's torch arm goes this far round from straight ahead, and this far down (radians).
const TORCH_TURN: float = deg_to_rad(50.0)
const TORCH_DOWN: float = deg_to_rad(35.0)
## Holding something up, the body turns after the look this early (radians), so the arm never reaches across it.
const HOLDING_TURN_START: float = deg_to_rad(15.0)

## The kind (HideSpot.Kind) of the spot a hiding body is in: hay and grass use another clip than a locker.
var hiding_kind: int = -1
## How the body holds still there (HideSpot.Pose), which way it faces (radians, the world) and how far back it lies.
var hide_pose: HideSpot.Pose = HideSpot.Pose.STAND
var hide_yaw: float = 0.0
var hide_back: float = 0.0
var hide_bend: float = 0.0
## The own body lies across its own view there, or is bent into it: nothing of it is drawn.
var hides_own: bool = false

var _player: AnimationPlayer
var _model: Node3D
## The characters of the shared rig_human (HumanRig) play baked clips for the legs and rides; both rigs get the
## interaction layer (gestures, holds, trunk) and the feet on the ground.
var _human: bool = false
var _skeleton: Skeleton3D
var _human_ride: float = 0.0
var _head_look: HeadLook
var _feet: FootPlanter
## The legs, the trunk and the arms of a body on foot, and the clock they go by. A player's own clock is turned by the
## ground covered (FootstepEmitter); a body without one is turned here.
var gait: GaitPose
var clock: GaitClock = GaitClock.new()
var clock_is_turned: bool = false
## What this body does while its line is typed (`SpeakingBodies`), or null. Its owner sees nothing of it.
var speech: SpeechGesture
var _turn: BodyTurn = BodyTurn.new()
var _is_own: bool = false
## Set by the owner of the body before each update: in a vehicle seat, or hugging a heavy thing.
var seated: bool = false
var carrying: bool = false
## The vehicle and seat this body rides; the interaction layer puts hands on the bars and feet on the pedals.
var ride: Vehicle
var ride_seat: int = 0
## Whose body this is and which of the characters: what the pickup asks to seat it.
var ride_peer: int = 0
var character: int = 0
## The item in the hands (or null) and the flashlight burning.
var held: WorldItem
var light_on: bool = false
## Which light it is: the flashlight or the phone (item kinds).
var light_kind: StringName = ItemGrip.TORCH_KIND
## The carried flashlight that is meant, null for a pocket light.
var light_item: WorldItem
## The hand shakes the light.
var light_shaken: bool = false
## How far the camcorder in the hands is on its way to the eyes (CamcorderPose).
var camera_lift: float = 0.0
## How far the camcorder has come round for its files, and the angle of view it is drawn with then (0: the eyes' own).
var camera_leaf: float = 0.0
var camera_angle: float = 0.0
## How far it is held before the breast for others to look too (CameraStrap.shown_shared).
var camera_shared: float = 0.0
## Somebody else's body: what the eyes rest on, wherever the view of its owner points (`gaze_at`).
const GAZE_SECONDS: float = 0.35
const GAZE_LASTS: float = 0.15
## The eyes are so far over the head bone (metres).
const EYES_OVER_HEAD: float = 0.09
## Bent over what is looked at, the trunk leans so far (radians).
const GAZE_LEAN: float = 0.12
var _gaze: Vector3 = Vector3.ZERO
var _gazes_for: float = 0.0
var _gaze_share: float = 0.0
## How far the phone is on its way to the face (PhonePose), and whether its lamp burns.
var phone_lift: float = 0.0
var phone_lamp: bool = false
## The angle of view the phone before the own face is drawn with, 0 while it is not up.
var phone_angle: float = 0.0
## The throw button is held down: the arm waits cocked back.
var throw_ready: bool = false
## 0 hands up in front of the eyes, 1 lowered (a wall ahead, a steep look down).
var tuck: float = 0.0
## Returns the world transform of the eyes this body looks from (set by its PlayerSync).
var view_source: Callable
## Cowering in a hiding place (known on the owner's and the host's copy of the body).
var hiding: bool = false
## Seconds left of a one-shot gesture (a throw, a press); the movement animation waits for it.
var _gesture_left: float = 0.0
var _driver: InteractionDriver = InteractionDriver.new()
var _truck: TruckRider = TruckRider.new()
## The bike this body walks by the handlebar, and on which side of it the bike is (+1 right).
var pushed: Vehicle
var pushed_side: int = 1
## Who has this body in his hands, or null.
var carried_by: CarrySeat
var _carried: CarriedPose
## Asleep: the body lies on its back, limp; waking it gets up (`Player.set_asleep`).
var asleep: bool = false
## Where a body is: on its feet, on a bike, in a hiding place. From one to the other it goes, with a clip where the model
## has one, instead of being there at once.
enum Place { FEET, SADDLE, HIDING }
const GO_SECONDS: Dictionary[Place, float] = {Place.FEET: 0.5, Place.SADDLE: 0.62, Place.HIDING: 0.7}
const GO_HOP: Dictionary[Place, float] = {Place.FEET: 0.04, Place.SADDLE: 0.1, Place.HIDING: 0.0}
## Further than this it was put there (a checkpoint, a respawn).
const GO_FARTHEST: float = 4.0
const LIE_DOWN_SECONDS: float = 0.5
const GET_UP_SECONDS: float = 1.7
## A lying body is as long as it was high: it is moved forward by half of that, so that its middle is where it stood.
const LYING_SHIFT: float = 0.85
var _lying: float = 0.0
## The older model lies on its belly: its feet so far behind the middle of it, its front so high over the ground.
const FLAT_FEET_BACK: float = 0.9
const FLAT_HEIGHT: float = 0.17
var _flat: float = 0.0
var _limp: KillPose
var _idle_rate: float = 1.0
const GLANCE_EVERY: Vector2 = Vector2(2.5, 5.0)
const GLANCE_SECONDS: float = 0.5
const GLANCE_TURN: float = 0.75
var _glance_in: float = 2.5
var _glance_side: float = 1.0

var _context: InteractionContext = InteractionContext.new()
var _hands: HeldHands = HeldHands.new()
## Left and right (RigMeasure): what each hand holds and how far up it is.
var _slots: Array[HandSlot] = [HandSlot.new(), HandSlot.new()]
## What is just being taken out there, where it lies, for how long already, and whether it only goes past the hands.
var _taking: WorldItem
var _taking_lay: Transform3D = Transform3D.IDENTITY
var _taking_for: float = 0.0
var _has_it: bool = false
## What the hand has just worked loose stays in it while it comes back from the work.
var _worked_loose: WorldItem
var _over_seconds: float = OVER_SECONDS
## The meal: seconds since it began, or -1 (MouthPose).
var _meal: float = -1.0
var _meal_way: MouthPose.Way = MouthPose.Way.EAT
var _putting_down: float = -1.0
## What is held goes to a place: how far, and how long that word still counts (seconds).
var _offer_wanted: float = 0.0
var _offered_for: float = 0.0
var _laid_by_for: float = 0.0
var _borne: Array[Vector3] = []
var _borne_for: float = 0.0
var _rocked_for: float = 0.0
var _was_up: Array[bool] = [false, false]
var _rustled: Array[float] = [1.0, 1.0]
## The fear of whoever plays this body (0..1), for their own hands.
var fear: float = 0.0
var is_sprinting: bool = false
## The own eyes are so far ahead of the feet, the body goes with them (metres; Player).
var own_ahead: float = 0.0
## Own body: the phone's angle and the share of the depth the hands were last drawn with, and ticks since then.
var _drawn: Vector3 = Vector3.INF
var _drawn_for: int = 0
const LOOK_AGAIN: int = 12
const NOTHING_BORNE: Array[Vector3] = []
var _held_out: Array[HandHold] = []
var _held_out_for: float = 0.0
var _place: Place = Place.FEET
## A bike is walked by its handlebar.
var _walked_one: bool = false
var _place_known: bool = false
var _go_clip: StringName = &""
var _go_from: Vector3 = Vector3.ZERO
var _go_left: float = 0.0
var _anchor_last: Vector3 = Vector3.ZERO
var _torch: Node3D
var _lights: Dictionary[StringName, Node3D] = {}
## The phone, when the light in the hand is one.
var _phone: PhoneLook
var _torch_kind: StringName = ItemGrip.TORCH_KIND
## The torch's lens in its own space (the middle of its front face).
var _torch_lens: Vector3 = Vector3.ZERO
## The own body's meshes, which hide the ball round the neck.
var _own_meshes: Array[GeometryInstance3D] = []
## Where the model stands inside its Body node, before the mount slide.
var _offset_now: Vector3 = Vector3.ZERO


## The animation for a body with this velocity.
static func pick(velocity: Vector3, crouched: bool, in_seat: bool = false, hugging: bool = false) -> StringName:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if in_seat:
		return &"sit"
	if hugging and not crouched and speed <= MOVING_SPEED and absf(velocity.y) <= AIR_SPEED:
		return &"carry"
	if crouched:
		return &"crouch_walk" if speed > MOVING_SPEED else &"crouch_idle"
	if absf(velocity.y) > AIR_SPEED:
		return &"jump"
	if speed > RUN_SPEED:
		return &"run"
	return &"walk" if speed > MOVING_SPEED else &"idle"


## Takes over a character model. An own model is the one its viewer plays.
func setup(model: Node3D, is_own: bool) -> void:
	_model = model
	_is_own = is_own
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or skeletons.is_empty():
		push_error("The character model has no animations or no skeleton.")
		return
	_player = found[0] as AnimationPlayer
	_skeleton = skeletons[0] as Skeleton3D
	_human = HumanRig.is_human(_skeleton)
	if _human:
		HumanRig.set_loops(_player)
	else:
		for animation_name: StringName in LOOPED:
			_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	# Four people standing together do not breathe in step.
	_idle_rate = randf_range(0.93, 1.07)
	_player.play(&"idle")
	_player.seek(randf() * _player.current_animation_length)
	# Modifiers run in child order: the feet first (they lower the hips onto a step), then the interaction layer
	# (so the hands and what they hold follow the lowered body), then the head.
	_driver.setup(_skeleton, not _human)
	_driver.modifier.hands = _hands
	_hands.slots = _slots
	_hands.is_own = is_own
	if is_own:
		_hands.sway = HandSway.new()
		_hands.lifted.connect(HandFeel.lifted.bind(get_parent() as Player))
	_driver.is_own = is_own
	_feet = FootPlanter.new()
	_feet.name = "FootPlanter"
	_feet.rig = _driver.rig
	_skeleton.add_child(_feet)
	_skeleton.move_child(_feet, _driver.modifier.get_index())
	gait = GaitPose.new()
	gait.name = "GaitPose"
	gait.rig = _driver.rig
	gait.crawl.arms = _driver.modifier
	_skeleton.add_child(gait)
	_skeleton.move_child(gait, _feet.get_index())
	_build_torch()
	if is_own:
		_hide_own_head()
		HairSway.add_to(_skeleton)
		return
	_head_look = HeadLook.new()
	# The human models face +Z inside a holder turned half a turn: their pitch axis points the other way.
	_head_look.flip_pitch = _human
	_skeleton.add_child(_head_look)
	HairSway.add_to(_skeleton)


## Lifted off the ground by somebody: the pose is made the first time it is needed.
func _pose_carried() -> void:
	if carried_by == null and _carried == null:
		return
	if _carried == null:
		_carried = CarriedPose.new()
		_carried.name = "CarriedPose"
		_skeleton.add_child(_carried)
		_carried.setup(_skeleton, _human)
	_carried.fold = carried_by.fold() if carried_by != null else 0.0


## A light made this frame is added to the tree only later: free it with the animator if it never got there.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for light: Node3D in _lights.values():
		if is_instance_valid(light) and light.get_parent() == null:
			light.free()


## The light in the hand (flashlight, phone): a real model, on every peer. Each is made once and kept.
func _build_torch() -> void:
	var is_new: bool = not _lights.has(_torch_kind)
	if is_new:
		_lights[_torch_kind] = ItemCatalog.data(_torch_kind).model.instantiate() as Node3D
	_torch = _lights[_torch_kind]
	_torch.name = "HandTorch"
	_phone = PhoneLook.inside(_torch)
	if _phone != null:
		_phone.dress(PhoneLook.case_of(character))
	if is_new:
		_add_light()
	_hands.torch = _torch
	var bounds: AABB = ItemGrip.bounds_of(_torch)
	_hands.torch_grip = ItemGrip.make(_torch_kind, bounds)
	_torch_lens = _phone.lamp_at() if _phone != null else Vector3(bounds.get_center().x, bounds.get_center().y, bounds.position.z)


func _add_light() -> void:
	_torch.top_level = true
	_torch.visible = false
	# Placed by the hand every frame (InteractionPose), so it is drawn where it is put.
	_torch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child.call_deferred(_torch)
	PsxMaterial.apply_to(_torch)
	for node: Node in _torch.find_children("*", "GeometryInstance3D", true, false):
		var mesh: GeometryInstance3D = node as GeometryInstance3D
		if _is_own:
			# Lit by the flashlight but no shadow of its own (it would be a black blob in the beam).
			mesh.layers = OWN_BODY_LAYER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _is_own and _phone != null:
		_phone.is_own = true


## Another light comes up only when the last one is out of sight.
func _change_torch(kind: StringName) -> void:
	if kind == _torch_kind:
		return
	_torch.visible = false
	_torch.name = "Kept_%s" % _torch_kind
	_torch_kind = kind
	_build_torch()
	_drawn = Vector3.INF


## False in a seat or a hiding place: the hands hold the bars or the body cowers, and items stay in the pocket.
func hands_free() -> bool:
	return not seated and not hiding and pushed == null


## The left hand can hold a light: also off the bars of a bike, ridden or walked, and in the pickup for whoever does not
## drive it.
func light_hand_free() -> bool:
	if hiding:
		return false
	return not seated or _rides_bike() or _is_passenger()


## Beside or behind the driver of the pickup: nothing for the hands to do.
func _is_passenger() -> bool:
	return seated and _truck.is_seated() and ride_seat != 0


## On a bike one hand can leave the bars for the torch (Vehicle: the balance suffers).
func _rides_bike() -> bool:
	return seated and not hiding and InteractionDriver.is_alive(ride) and ride.kind == Vehicle.Kind.BIKE and ride_seat == 0


## Where a rider holds the torch: before the eyes, but never further round than the arm goes from a body that faces the bars.
func _ride_view() -> Transform3D:
	var eyes: Transform3D = view_source.call() as Transform3D
	if not InteractionDriver.is_alive(ride):
		# The level went with the bike since the last update.
		return eyes
	var ahead: float = ride.global_rotation.y
	var look: Vector3 = eyes.basis.get_euler()
	var turn: float = clampf(angle_difference(ahead, look.y), -TORCH_TURN, TORCH_TURN)
	return Transform3D(Basis.from_euler(Vector3(maxf(look.x, -TORCH_DOWN), ahead + turn, 0.0)), eyes.origin)


## The model of this kind of light in the hand, null while it is another one (or the last one still goes back).
func light_model(kind: StringName) -> Node3D:
	return _torch if _torch_kind == kind and _torch != null and _torch.is_inside_tree() else null


## The neck and the chest, where a strap lies (world); empty without a body.
func strap_way() -> PackedVector3Array:
	var pose: InteractionPose = pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton() if pose != null else null
	if skeleton == null or pose.rig == null or not skeleton.is_inside_tree():
		return PackedVector3Array()
	return HeldHands.strap_way(pose.rig, skeleton)


## How far up the light of this kind is (0 in the pocket, 1 in the hand).
func light_amount(kind: StringName) -> float:
	var left: HandSlot = _slots[RigMeasure.LEFT]
	return left.amount if left.thing is StringName and (left.thing as StringName) == kind else 0.0


## How far up this item is in the right hand (0 not in it, 1 held).
func item_amount(item: WorldItem) -> float:
	var right: HandSlot = _slots[RigMeasure.RIGHT]
	return right.amount if is_instance_valid(right.thing) and right.thing == item else 0.0


## Nothing is to be seen in the right hand any more: what was in it is put away (`lay_by`).
func right_hand_is_empty() -> bool:
	var right: HandSlot = _slots[RigMeasure.RIGHT]
	return right.thing == null or right.amount <= SEEN


## Whether this carried item is seen: in the hand, still where it lies while the hand comes for it, or on its way past the
## hands into the backpack.
func shows_item(item: WorldItem) -> bool:
	return item == _taking or item == _hands.scoop or item_amount(item) > SEEN


## The right hand can hold something: also beside or behind the driver of the pickup.
func right_hand_free() -> bool:
	return hands_free() or _is_passenger()


## The hand is still on its way to this.
func is_taking(item: WorldItem) -> bool:
	return item == _taking


## The hand is still at the place it went to, and has not begun to come back.
func is_out_there() -> bool:
	return _driver.hand_weight() > HeldHands.LIFTS_OFF


## Every peer: an item that lay at `lay` belongs to this body from now on. The hand that goes for it (the gesture) finds it
## there and brings it.
## `has_it`: the hand is at it already (it has just worked it loose), so it is in it from this moment.
func take(item: WorldItem, lay: Transform3D, has_it: bool = false) -> void:
	_forget_what_is_taken()
	var anchor: Node3D = get_parent() as Node3D
	if _player == null or anchor == null or not hands_free() or lay.origin.distance_to(anchor.global_position + Vector3.UP * 1.3) > TAKE_REACH:
		return
	_taking = item
	_taking_lay = lay
	_taking_for = 0.0
	_has_it = has_it


## The left hand opens, if it is this light that it holds: it goes on its own from now on (a dead flashlight,
## one that is put down).
func let_go_of_light(kind: StringName) -> void:
	if light_amount(kind) <= 0.0:
		return
	_slots[RigMeasure.LEFT].let_go()
	_torch.visible = false


## Food in the right hand goes to the mouth.
func eat(way: MouthPose.Way) -> void:
	_meal = 0.0
	_meal_way = way


func stop_eating() -> void:
	if _meal >= 0.0 and _meal < MouthPose.DONE[_meal_way]:
		_meal = -1.0
		# Nothing of it is used up before the last gulp.
		ItemInside.fill(_hands.item, 1.0)


## Every peer, each frame it lasts: what the hands hold is brought to `place` in the world, `share` of the way (0 to 1).
func offer(place: Transform3D, share: float) -> void:
	_hands.offer = place
	_offer_wanted = share
	_offered_for = OFFER_LASTS


## Every peer: a blow through what the right hand holds (world, metres a second).
func jolt(push: Vector3) -> void:
	_hands.heft.kick(push)


## Own body: what is looked over lies on the hand (`under`: HeldHands.study).
func study(under: Callable) -> void:
	_hands.study = under


## Every peer, each frame it lasts: this body bears one end of a thing, its hands (left, right) under it there (world).
func bear(under: Array[Vector3]) -> void:
	_borne = under
	_borne_for = OFFER_LASTS


## Every peer, each frame it lasts: a scene has these hands on something out there (a wrist, a friend's jacket).
func hold_out(hands: Array[HandHold]) -> void:
	_held_out = hands
	_held_out_for = OFFER_LASTS


## Every peer, as long as it goes on: somebody shakes this sleeping body.
func rock(on: bool) -> void:
	_rocked_for = ROCK_LASTS if on else 0.0


## Every peer, each frame it lasts: what the right hand holds is what the work itself shows now (the belt on its wheels,
## the jack under the truck): it is not in the hand meanwhile.
func lay_by() -> void:
	_laid_by_for = OFFER_LASTS


## The viewer's own hands give under a blow (metres).
func shock(metres: float) -> void:
	if _hands.sway != null:
		_hands.sway.jolt(metres)


## The turn of the hands behind the view, for the beam to go with the lamp (radians about the axes of the view).
func sway_turn() -> Vector3:
	return _hands.light_turn()


## How far the hands are from their place because of the steps, the breath and the fear (metres, seen from the eyes).
func sway_offset() -> Vector3:
	return _hands.sway.offset if _hands.sway != null else Vector3.ZERO


## Where a thing on a strap hangs in the world: at the hip, a hand's width before it, moving with the trunk.
func hip_place() -> Transform3D:
	var pose: InteractionPose = pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton() if pose != null else null
	if skeleton == null or pose.rig == null or not skeleton.is_inside_tree():
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	return HeldHands.hip_place(pose.rig, skeleton)


## The render layers of what this body's hands hold.
func light_layers() -> int:
	return OWN_BODY_LAYER if _is_own else 1


## True while the torch is up in a hand.
func torch_in_hand() -> bool:
	return _torch != null and _torch.visible and _slots[RigMeasure.LEFT].amount >= IN_HAND


## Where the torch's lens is and which way it points (its front is -Z), for another player's light to shine from it.
func torch_tip() -> Transform3D:
	return Transform3D(_torch.global_basis, _torch.global_transform * _torch_lens)


## Call once per physics frame. Yaw and pitch are where the owner looks.
func update(
	velocity: Vector3, crouched: bool, look_yaw: float, look_pitch: float, delta: float
) -> void:
	if _player == null:
		return
	_gesture_left = maxf(_gesture_left - delta, 0.0)
	_watch_the_place(delta)
	var truck: PickupTruck = ride as PickupTruck if InteractionDriver.is_alive(ride) else null
	if truck != null and truck.shown_seat(ride_peer) >= 0:
		_update_in_truck(truck, look_yaw, look_pitch, delta)
		return
	_leave_truck(delta)
	var in_air: bool = clock.air_for > GaitPose.AIR_AFTER if clock_is_turned else absf(velocity.y) > AIR_SPEED
	_hands.pace = Vector2(velocity.x, velocity.z).length() if not seated and not in_air else 0.0
	_hands.is_running = is_sprinting and _hands.pace > RUN_SPEED
	if _gesture_left <= 0.0:
		_animate(velocity, crouched)
	_update_hands(delta)
	_pose_carried()
	var moving: bool = Vector2(velocity.x, velocity.z).length() > MOVING_SPEED
	var body_offset: float = 0.0
	var twist: float = 0.0
	var riding: bool = _is_riding() and InteractionDriver.is_alive(ride)
	if riding:
		# A rider faces where the vehicle goes; only the head follows the look.
		_turn.reset(ride.global_rotation.y)
		body_offset = angle_difference(look_yaw, _turn.yaw)
		twist = clampf(-body_offset, -BodyTurn.MAX_TWIST, BodyTurn.MAX_TWIST)
	elif hiding:
		# The body keeps still, only the head turns.
		_turn.reset(hide_yaw)
		body_offset = angle_difference(look_yaw, _turn.yaw)
		twist = clampf(-body_offset, -BodyTurn.MAX_TWIST, BodyTurn.MAX_TWIST)
	elif InteractionDriver.is_alive(pushed):
		# The bike turns with the player at once: the body faces its bars, or they would swing round behind the back.
		_turn.hold_front(look_yaw, delta)
		body_offset = angle_difference(look_yaw, _turn.yaw)
	else:
		var start: float = HOLDING_TURN_START if _holds_up() else BodyTurn.START_ANGLE
		twist = _turn.step(look_yaw, moving, delta, start)
		body_offset = -twist
	_context.grounded = not in_air
	_talk(delta, is_on_foot() and not in_air and pushed == null and clock.crawl <= 0.0 and _hands.pace < TALKS_BELOW)
	_update_interaction(velocity, crouched, look_yaw, look_pitch, twist, delta)
	_model.rotation.y = body_offset
	if _head_look != null:
		# Standing, the chest takes a share of the turn (InteractionDriver) and the head the rest.
		_head_look.twist = twist if riding else twist * (1.0 - InteractionDriver.SPINE_TWIST_SHARE) + _glance(delta)
		_head_look.pitch = look_pitch + _driver.head_pitch_comp()
		_rest_the_eyes(look_yaw + body_offset, delta)
		_move_the_head()
	if _is_own:
		var offset: Vector3 = OWN_CROUCHED_OFFSET if crouched else OWN_STANDING_OFFSET
		if not crouched and (_holds_up() or _driver.is_reaching()):
			offset = OWN_HOLDING_OFFSET
		if not crouched:
			offset.z += LOOK_DOWN_EXTRA * clampf(-look_pitch / LOOK_DOWN_FULL, 0.0, 1.0)
		if maxf(clock.crawl, clock.flat) > 0.0:
			offset = offset.lerp(OWN_CRAWLING_OFFSET.lerp(OWN_FALLEN_OFFSET, clock.flat), maxf(clock.crawl, clock.flat))
			offset.z += OWN_HOLDS_OUT * _driver.hands_out
		if pushed != null:
			offset = OWN_PUSHING_OFFSET
		if _is_riding():
			offset = Vector3.ZERO
		if hiding:
			offset = OWN_HIDING_OFFSET[hide_pose]
		_offset_now = _offset_now.move_toward(offset + Vector3.FORWARD * own_ahead, OFFSET_SPEED * delta)
		_hands.behind = maxf(_offset_now.z + own_ahead - OWN_HOLDING_OFFSET.z, 0.0)
	var parent: Node3D = _model.get_parent() as Node3D
	var slide: Vector3 = parent.global_basis.inverse() * ride_slide() if parent != null else Vector3.ZERO
	# Reaching for something a little too far, the body goes ahead with the hand.
	_model.position = _offset_now + slide + Basis(Vector3.UP, body_offset) * Vector3.FORWARD * _driver.reach_slide
	if _feet != null:
		_feet.grounded = is_on_foot() and not in_air
		_feet.floor_height = (get_parent() as Node3D).global_position.y if get_parent() is Node3D else 0.0
	_walk_on(velocity, crouched, look_yaw + body_offset, in_air, delta)
	_lay_flat(body_offset)
	if _is_own:
		_model.visible = not (hiding and hides_own)
	if _human:
		_seat_human(parent, delta, slide)
	_lie(delta, body_offset)


## The words move the head, and the hands that are free.
func _talk(delta: float, may_use_arms: bool) -> void:
	_driver.speech = null
	if speech == null:
		return
	speech.advance(delta, may_use_arms)
	if speech.is_over():
		speech = null
	elif not _is_own:
		_driver.speech = speech


func _move_the_head() -> void:
	if speech != null:
		var talks: Vector2 = speech.head()
		_head_look.twist += talks.x
		_head_look.pitch += talks.y


## Every peer, each frame it lasts: the head bends to this point (world).
func gaze_at(point: Vector3) -> void:
	_gaze = point
	_gazes_for = GAZE_LASTS


## The head goes over from the look of its owner to what the eyes rest on, and back.
func _rest_the_eyes(body_yaw: float, delta: float) -> void:
	_gazes_for -= delta
	_gaze_share = move_toward(_gaze_share, 1.0 if _gazes_for > 0.0 else 0.0, delta / GAZE_SECONDS)
	if _gaze_share <= 0.0:
		return
	var eyes: Vector3 = RigMeasure.shown(_skeleton) * _skeleton.get_bone_global_pose(_skeleton.find_bone(HeadLook.HEAD_BONE)).origin
	var way: Vector3 = _gaze - eyes - Vector3.UP * EYES_OVER_HEAD
	var share: float = smoothstep(0.0, 1.0, _gaze_share)
	var turned: float = clampf(angle_difference(body_yaw, atan2(-way.x, -way.z)), -BodyTurn.MAX_TWIST, BodyTurn.MAX_TWIST)
	_head_look.twist = lerpf(_head_look.twist, turned, share)
	_head_look.pitch = lerpf(_head_look.pitch, atan2(way.y, Vector2(way.x, way.z).length()) + GAZE_LEAN, share)


## The legs of a body on foot go by the ground it covers; in a seat, a hiding place, somebody's arms or at a ledge the clip
## and the pose of that place have them.
func _walk_on(velocity: Vector3, crouched: bool, body_yaw: float, in_air: bool, delta: float) -> void:
	if not clock_is_turned:
		clock.crouched = crouched
		clock.bend_down(delta)
		if in_air:
			clock.fly(delta)
		else:
			if clock.air_for > GaitPose.AIR_AFTER:
				clock.land(velocity.y)
			clock.touch_down()
			clock.advance(velocity * delta, delta)
	gait.clock = clock
	if _hands.sway != null:
		_hands.sway.clock = clock
	gait.style = GaitPose.STYLES[clampi(character, 0, GaitPose.STYLES.size() - 1)]
	gait.on_foot = is_on_foot()
	gait.way = angle_difference(atan2(-clock.heading.x, -clock.heading.z), body_yaw)
	gait.eyes_at = _offset_now.z if _is_own else INF
	var stage: Node3D = _model.get_parent() as Node3D
	gait.shift = stage.global_basis * _offset_now if stage != null and stage.is_inside_tree() else Vector3.ZERO


## On its own feet: nothing else has its legs.
func is_on_foot() -> bool:
	return (
		carried_by == null and not seated and not hiding and not asleep and _lying <= 0.0 and not _is_riding()
		and not (_human and (_go_left > 0.0 or _gesture_left > 0.0)) and _driver.gesture_kind != InteractionDriver.Gesture.CLIMB
	)


## Whoever is close to breaking looks round at nothing: the head snaps aside and comes back (radians). Only a friend sees it.
func _glance(delta: float) -> float:
	if _is_own or clock.fear < GaitClock.FEARFUL or not is_on_foot():
		_glance_in = GLANCE_EVERY.x
		return 0.0
	_glance_in -= delta
	if _glance_in <= -GLANCE_SECONDS:
		_glance_in = randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y) / (1.6 if clock.fear > GaitClock.FEARFUL else 1.0)
		_glance_side = -1.0 if randf() < 0.5 else 1.0
	if _glance_in > 0.0:
		return 0.0
	var part: float = -_glance_in / GLANCE_SECONDS
	return _glance_side * GLANCE_TURN * smoothstep(0.0, 0.18, part) * (1.0 - smoothstep(0.7, 1.0, part))


## Flat on the belly in a hiding place, the head where the eyes are. The human models have a clip for it; the older one is
## tipped over whole.
func _lay_flat(body_offset: float) -> void:
	var wanted: float = 1.0 if hiding and hide_pose == HideSpot.Pose.LIE else 0.0
	_flat = move_toward(_flat, wanted, get_physics_process_delta_time() / LIE_DOWN_SECONDS)
	if _flat <= 0.0:
		return
	var amount: float = smoothstep(0.0, 1.0, _flat)
	var back: Vector3 = Basis(Vector3.UP, body_offset) * Vector3.BACK
	_model.position += back * hide_back * amount
	if not _human:
		_model.position += (back * FLAT_FEET_BACK + Vector3.UP * FLAT_HEIGHT) * amount
		_model.rotation.x = -PI / 2.0 * amount


## Lies down or gets up: the whole model tips over backwards while its limbs go limp.
func _lie(delta: float, body_offset: float) -> void:
	var down: bool = asleep or (carried_by != null and carried_by.lies() > 0.3)
	if not down and _lying <= 0.0:
		return
	_lying = move_toward(_lying, 1.0 if down else 0.0, delta / (LIE_DOWN_SECONDS if down else GET_UP_SECONDS))
	var amount: float = smoothstep(0.0, 1.0, _lying)
	if _limp == null:
		_limp = KillPose.new()
		_limp.name = "LimpPose"
		_skeleton.add_child(_limp)
		_limp.setup(_skeleton, _human)
	_limp.active = amount > 0.0
	_limp.limp = amount
	_rocked_for -= delta
	_model.rotation.z = sin(GameClock.msec() * 0.001 * ROCK_RATE) * ROCK * amount * clampf(_rocked_for / ROCK_LASTS, 0.0, 1.0)
	_model.rotation.x = amount * (PI / 2.0 + (carried_by.tip() if carried_by != null else 0.0))
	_model.position += Vector3.UP * KillBody.LIE_HEIGHT * amount + Basis(Vector3.UP, body_offset) * Vector3.FORWARD * LYING_SHIFT * amount
	if _feet != null:
		_feet.grounded = _feet.grounded and amount <= 0.0


## How far the body lies, 0 to 1 (tests).
func lying() -> float:
	return _lying


## In the pickup, or on the way into it or out of it: the truck says where the body is, the clip of the seat how it sits,
## and the hands of the driver are on the wheel once he is in.
func _update_in_truck(truck: PickupTruck, look_yaw: float, look_pitch: float, delta: float) -> void:
	_gesture_left = 0.0
	_human_ride = 0.0
	_hands.pace = 0.0
	_hands.is_running = false
	TruckClips.add_to(_player, character)
	_truck.update(truck, ride_peer, character, _model, delta)
	if _truck.is_on_foot():
		_animate_walk(_truck.pace)
	else:
		_truck.play(_player)
	_update_hands(delta)
	_turn.reset(_truck.body_yaw)
	var twist: float = clampf(angle_difference(_truck.body_yaw, look_yaw), -BodyTurn.MAX_TWIST, BodyTurn.MAX_TWIST) * _truck.settled
	_update_interaction(Vector3.ZERO, false, look_yaw, look_pitch, 0.0, delta)
	if _head_look != null:
		_head_look.facing = angle_difference(truck.global_rotation.y, _truck.body_yaw) if not _truck.is_on_foot() else 0.0
		_head_look.twist = twist
		_head_look.pitch = look_pitch * maxf(_truck.settled, 1.0 if _truck.is_on_foot() else 0.0)
		_talk(delta, false)
		_move_the_head()
	_offset_now = Vector3.ZERO
	if _feet != null:
		_feet.grounded = false


func _leave_truck(delta: float) -> void:
	if _truck.leave(delta):
		_model.rotation = Vector3.ZERO
		if _head_look != null:
			_head_look.facing = 0.0


## The walk to the door (metres a second; backwards below 0).
func _animate_walk(pace: float) -> void:
	var clip: StringName = HumanRig.pick(absf(pace), false, false) if _human else pick(Vector3(0.0, 0.0, pace), false)
	var rate: float = HumanRig.pace(clip, absf(pace)) if _human else absf(pace) / DRAWN_SPEED.get(clip, absf(pace)) as float
	_player.speed_scale = rate * (-1.0 if pace < 0.0 else 1.0)
	if _player.assigned_animation != clip:
		_player.play(clip, BLEND_SECONDS)


## Something is held up in front of the eyes (an item or the torch): the body follows the look early, and the
## owner's body comes forward so the arm can reach.
func _holds_up() -> bool:
	if _slots[RigMeasure.LEFT].amount > 0.5:
		return true
	return is_instance_valid(held) and _hands.grip != null and _hands.grip.in_view()


func _update_hands(delta: float) -> void:
	var left: HandSlot = _slots[RigMeasure.LEFT]
	var right: HandSlot = _slots[RigMeasure.RIGHT]
	_bring_what_is_taken(delta)
	var in_hands: WorldItem = held if is_instance_valid(held) and held != _taking else null
	if in_hands != null and not hands_free() and not (_is_passenger() and (in_hands.data.is_on_strap or in_hands.hold_grip().style == ItemGrip.Style.ONE_HAND)):
		in_hands = null
	if not _driver.works_with(RigMeasure.RIGHT):
		_worked_loose = null
	if in_hands != null and in_hands != _worked_loose and _driver.works_with(RigMeasure.RIGHT) and in_hands.hold_grip().style == ItemGrip.Style.ONE_HAND:
		# Two hands full and something to be done: the thing goes into the pocket for as long as the work lasts.
		in_hands = null
	_laid_by_for -= delta
	if _laid_by_for > 0.0:
		in_hands = null
	if right.thing != null and not _still_holds(right.thing):
		right.let_go()
		_dress_as_own(null)
	right.wanted = in_hands
	if right.step(delta):
		_dress_as_own(right.thing as WorldItem)
	# A flashlight that the hand is still reaching for is not in it yet.
	var is_coming: bool = _taking != null and _taking == light_item
	left.wanted = light_kind if light_on and light_hand_free() and not is_coming else null
	if left.step(delta) and left.thing != null:
		_change_torch(left.thing as StringName)
	for side: int in 2:
		_hands.from_share[side] = move_toward(_hands.from_share[side], 0.0, delta / _over_seconds)
		_rustle(side, delta)
	_eat_on(delta)
	if _putting_down >= 0.0:
		_putting_down += delta
		if _putting_down > PUT_DOWN_SECONDS * 3.0:
			_putting_down = -1.0
	_hands.put_down = smoothstep(0.0, PUT_DOWN_SECONDS, _putting_down) * (1.0 - smoothstep(PUT_DOWN_SECONDS * 2.0, PUT_DOWN_SECONDS * 3.0, _putting_down))
	_offered_for -= delta
	_hands.offer_share = move_toward(_hands.offer_share, _offer_wanted if _offered_for > 0.0 else 0.0, delta * OFFER_SPEED)
	_hands.kept_at = hip_place().origin if _hands.item != null and _hands.item.data.is_on_strap else Vector3.INF
	var tuck_goal: float = tuck if camera_lift <= 0.0 else 0.0
	_hands.tuck_amount = move_toward(_hands.tuck_amount, tuck_goal, delta * (TUCK_DOWN if tuck_goal > _hands.tuck_amount else TUCK_UP))
	_hands.lift = camera_lift
	_hands.leaf = camera_leaf
	_hands.shared = camera_shared
	_hands.phone_lift = phone_lift if _phone != null else 0.0
	_hands.fear = fear
	_hands.reaching = _driver.hand_weight() if _driver.gesture_side() == RigMeasure.RIGHT else 0.0
	if _phone != null:
		_phone.set_lamp(phone_lamp)
	_hands.shake = move_toward(_hands.shake, 1.0 if light_shaken else 0.0, delta * SHAKE_SPEED)
	_hands.view = _ride_view if _rides_bike() and view_source.is_valid() else view_source
	if _is_own:
		_draw_as_own()


## The item is still this body's own: not dropped, thrown, eaten, or carried between two.
func _still_holds(thing: Variant) -> bool:
	if not is_instance_valid(thing):
		return false
	var item: WorldItem = thing as WorldItem
	return item.state == WorldItem.State.HELD and item.helper_id == 0 and (item == held or item.holder_id == ride_peer or ride_peer == 0)


## The right hand has this item now (null: nothing): how it is held, and how its carrier sees it.
func _dress_as_own(item: WorldItem) -> void:
	if _is_own and is_instance_valid(_hands.item) and _hands.item != item:
		_light_as_own(_hands.item, false)
		HeldLook.show(_hands.item, 0.0, 1.0)
	_hands.item = item
	if item == null:
		return
	_hands.grip = item.hold_grip()
	if _is_own:
		_light_as_own(item, true)
	_drawn = Vector3.INF


## What was just taken stays where it lies until the hand is there, then goes with it: into the hand, or past it into the
## backpack.
func _bring_what_is_taken(delta: float) -> void:
	if _hands.scoop != null and (not _driver.uses_a_hand() or _driver.hand_weight() < SCOOP_UNTIL or not is_instance_valid(_hands.scoop) or _hands.scoop.state != WorldItem.State.HELD):
		_hands.scoop = null
	if _taking == null:
		return
	_taking_for += delta
	if not is_instance_valid(_taking) or _taking.state != WorldItem.State.HELD or not hands_free():
		_taking = null
		return
	var comes: bool = _driver.uses_a_hand() or _has_it
	if _has_it and _taking != held and _taking_for < WAIT_FOR_HAND:
		return
	if not _has_it and comes and _driver.hand_weight() < HAND_IS_THERE and _taking_for < WAIT_FOR_HAND:
		return
	if not comes and _taking_for < NO_HAND_COMES:
		return
	var item: WorldItem = _taking
	_taking = null
	_worked_loose = item if _has_it else null
	if not comes:
		# Nobody reached for it: out of the pocket like anything else.
		return
	var kind: StringName = ItemGrip.kind_of(item.data)
	if item == held:
		_seize(RigMeasure.RIGHT, item, _taking_lay, item.hold_grip().style != ItemGrip.Style.ONE_HAND)
		_dress_as_own(item)
	elif item.data.tool == ItemData.Tool.TORCH and light_on and light_kind == kind and _driver.gesture_side() == RigMeasure.LEFT:
		_change_torch(kind)
		_seize(RigMeasure.LEFT, kind, _taking_lay, false)
	else:
		_hands.scoop_up(item, _driver.gesture_side(), _taking_lay)


## The hand has closed on a thing at `lay`: it is in it now and comes along. Something big comes up into both arms.
func _seize(side: int, thing: Variant, lay: Transform3D, is_big: bool) -> void:
	_slots[side].seize(thing)
	if is_big:
		_slots[side].amount = 0.0
		_slots[side].before = 0.0
	_hands.from[side] = lay
	_hands.from_share[side] = 1.0
	_over_seconds = OVER_BIG_SECONDS if is_big else OVER_SECONDS
	_was_up[side] = true


func _forget_what_is_taken() -> void:
	_taking = null
	_hands.scoop = null


## The hand goes to the mouth, bites or gulps, and comes down, with or without the thing.
func _eat_on(delta: float) -> void:
	if _meal < 0.0:
		_hands.at_mouth = move_toward(_hands.at_mouth, 0.0, delta / MouthPose.DOWN)
		return
	var bites: Array = MouthPose.BITES[_meal_way]
	for bite: float in bites:
		if _meal < bite and _meal + delta >= bite:
			ItemInside.fill(_hands.item, ItemInside.left_after(bites.find(bite) + 1, bites.size()))
			ItemSounds.play(get_parent() as Node3D, "drink_gulp" if _meal_way == MouthPose.Way.DRINK else "eat_bite", -8.0, 8.0)
	_meal += delta
	_hands.at_mouth = MouthPose.amount(_meal_way, _meal)
	_hands.gulp = MouthPose.gulp(_meal_way, _meal)
	if _meal > MouthPose.DONE[_meal_way] + MouthPose.DOWN:
		_meal = -1.0
		_hands.at_mouth = 0.0


## Cloth, when a hand goes into the pocket or comes out of it: one sound for each time it really turns round.
func _rustle(side: int, delta: float) -> void:
	_rustled[side] += delta
	var slot: HandSlot = _slots[side]
	var is_up: bool = slot.thing != null and slot.wanted != null and typeof(slot.thing) == typeof(slot.wanted) and slot.thing == slot.wanted
	if is_up == _was_up[side]:
		return
	_was_up[side] = is_up
	if slot.is_letting_go or _rustled[side] < RUSTLE_EVERY:
		return
	_rustled[side] = 0.0
	ItemSounds.play(get_parent() as Node3D, "hand_out" if is_up else "hand_in", -15.0, 6.0)


## How the viewer's own hands and what they hold are drawn (HeldLook): never cut by a wall, except while a hand goes to
## something out there; the phone and its arm with their own angle of view.
func _draw_as_own() -> void:
	var height: float = float(get_window().size.y) if is_inside_tree() else 0.0
	phone_angle = PhonePose.angle_at(_hands.phone_lift, _view_angle(), PhonePose.angle_for(height)) if _hands.phone_lift > 0.0 else 0.0
	var leaf: float = camera_leaf * minf(camera_lift, 1.0)
	camera_angle = PhonePose.angle_at(leaf, _view_angle(), CamcorderPose.leaf_angle(height)) if leaf > 0.0 else 0.0
	# Put down or eaten this very frame: it may be gone already.
	var held: Node3D = _hands.item if is_instance_valid(_hands.item) else null
	# At its real depth while it goes out there, and under what is looked over, which is drawn at its own.
	var near: float = lerpf(HeldLook.near_for(held), 1.0, maxf(maxf(_driver.hand_weight(), _driver.hands_out), _hands.study_share()))
	_drawn_for += 1
	if _drawn.is_equal_approx(Vector3(phone_angle, near, camera_angle)) and _drawn_for < LOOK_AGAIN:
		return
	# Also now and then without a change: a flame or a screen may have been made for the thing meanwhile.
	_drawn_for = 0
	_drawn = Vector3(phone_angle, near, camera_angle)
	OwnBodyLook.show_arms(_own_meshes, maxf(phone_angle, camera_angle), near, 0.0 if _human else smoothstep(0.35, 0.95, _hands.phone_lift), camera_angle > 0.0)
	if _torch != null and _torch.visible:
		HeldLook.show(_torch, phone_angle if _phone != null else 0.0, near)
	if is_instance_valid(_hands.item):
		HeldLook.show(_hands.item, camera_angle, near)


func _view_angle() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.fov if camera != null else Settings.field_of_view


## What the viewer holds is lit like their hands: not by their own beam, which starts behind it (Flashlight.spare_own_body).
static func _light_as_own(item: WorldItem, is_own: bool) -> void:
	for node: Node in item.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = OWN_BODY_LAYER if is_own else 1


## Puts the synthetic bike crank at an angle (tests and the capture stage).
func set_crank_phase(phase: float) -> void:
	_driver.crank.phase = phase


## How far the body is in a ride pose, 0 to 1.
func ride_weight() -> float:
	if _truck.is_aboard():
		return 1.0
	return maxf(_driver.ride_weight, _human_ride)


## How far the owner's camera follows the rider's head instead of a standing person's eye height.
func eye_weight() -> float:
	if _truck.eyes > 0.0:
		return smoothstep(0.0, 1.0, _truck.eyes)
	if _human:
		return _human_ride if ride != null and ride.kind == Vehicle.Kind.BIKE else 0.0
	return _driver.eye_weight()


## Where the eyes sit in the world while riding (the view of the owner's own camera).
func ride_eye() -> Vector3:
	if _truck.is_aboard():
		# Drawn between two ticks, like the truck round it.
		var bone: int = _skeleton.find_bone(HumanRig.CAMERA_BONE) if _human else _driver.rig.head
		var in_bone: Vector3 = Vector3.ZERO if _human else _driver.rig.to_skeleton(PosePlanner.EYE_IN_HEAD * _driver.rig.scale)
		return RigMeasure.shown(_skeleton) * (_skeleton.get_bone_global_pose(bone) * in_bone)
	if _human:
		return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(HumanRig.CAMERA_BONE)).origin
	return _driver.eye_world()


## What is left of the way onto a bike, off it, into a hiding place or out of it (world), for the owner's camera to follow.
func ride_slide() -> Vector3:
	if _driver.is_riding():
		return _driver.slide()
	if _go_left <= 0.0:
		return Vector3.ZERO
	var gone: float = 1.0 - _go_left / GO_SECONDS[_place]
	return _go_from * (1.0 - smoothstep(0.0, 1.0, gone)) + Vector3.UP * GO_HOP[_place] * sin(PI * gone)


## The body has got on a bike, off it, into hiding or out: it goes there from where it was, and everybody near hears it.
func _watch_the_place(delta: float) -> void:
	_go_left = maxf(_go_left - delta, 0.0)
	var body: Node3D = get_parent() as Node3D
	if body == null:
		return
	var anchor: Vector3 = body.global_position
	var is_on_bike: bool = seated and InteractionDriver.is_alive(ride) and ride.kind == Vehicle.Kind.BIKE
	var now: Place = Place.SADDLE if is_on_bike else (Place.HIDING if hiding else Place.FEET)
	if now != _place:
		var before: Place = _place
		_place = now
		var jump: Vector3 = _anchor_last - anchor
		if _place_known and jump.length() <= GO_FARTHEST and not (seated and not is_on_bike):
			_go_from = jump
			# The older rig has its own way onto a saddle and off it (InteractionDriver).
			_go_left = GO_SECONDS[now] if _human or Place.SADDLE not in [now, before] else 0.0
			_go_clip = {Place.SADDLE: &"bike_mount", Place.HIDING: &"locker_enter", Place.FEET: &"bike_dismount" if before == Place.SADDLE else &"locker_exit"}[now]
			_hear_the_way(now if now != Place.FEET else before)
	var walks_one: bool = InteractionDriver.is_alive(pushed)
	if walks_one != _walked_one and _place_known and not is_on_bike:
		_hear_the_way(Place.SADDLE)
	_walked_one = walks_one
	_place_known = true
	_anchor_last = anchor


func _hear_the_way(place: Place) -> void:
	var sound: String = "bike_stand"
	if place == Place.HIDING:
		sound = "body_hay" if hiding_kind in [HideSpot.Kind.HAY, HideSpot.Kind.TALL_GRASS] else "body_cloth"
	WorldSfx.play_at(self, sound, (get_parent() as Node3D).global_position + Vector3.UP * 0.6, -6.0, 1.0, 12.0)


## The pose the interaction layer asked for last (tests).
func current_targets() -> PoseTargets:
	return _driver.current_targets()


## The interaction layer's modifier (tests read where the palms ended up).
func pose_modifier() -> InteractionPose:
	return _driver.modifier


## True while the body is on a seat (the older rig blends into it, the human rig is moved onto it).
func _is_riding() -> bool:
	return _driver.is_riding() or _truck.is_aboard() or (_human and _human_ride > 0.001)


## Puts the bone `bike_seat` of a human model on the saddle (or the car seat) while seated, blended in and out.
func _seat_human(parent: Node3D, delta: float, slide: Vector3) -> void:
	var alive: bool = InteractionDriver.is_alive(ride) and seated
	_human_ride = move_toward(_human_ride, 1.0 if alive else 0.0, delta / 0.3)
	if not alive or parent == null or _human_ride <= 0.0:
		return
	var seat_bone: int = _skeleton.find_bone(HumanRig.BIKE_SEAT_BONE)
	var target: Vector3 = ride.seat_transform(ride_seat).origin + Vector3.UP * HumanRig.CAR_SEAT_HEIGHT
	if ride.kind == Vehicle.Kind.BIKE:
		var saddle: Node3D = RideMarkers.find(ride, RideMarkers.SADDLE)
		if saddle != null:
			target = saddle.global_position - Vector3.UP * HumanRig.SADDLE_SINK
	var rest_offset: Vector3 = _skeleton.global_basis * _skeleton.get_bone_global_rest(seat_bone).origin
	var anchor: Node3D = get_parent() as Node3D
	var goal: Vector3 = parent.global_basis.inverse() * (target - rest_offset - anchor.global_position)
	_model.position = _model.position.lerp(goal + slide, smoothstep(0.0, 1.0, _human_ride))


func _update_interaction(
	velocity: Vector3, crouched: bool, look_yaw: float, look_pitch: float, twist: float, delta: float
) -> void:
	var anchor: Node3D = get_parent() as Node3D
	_context.vehicle = ride if InteractionDriver.is_alive(ride) else null
	_context.pushed = pushed if InteractionDriver.is_alive(pushed) else null
	_context.push_side = pushed_side
	_context.own = _is_own
	_context.seat = ride_seat
	_context.clip_ride = _truck.is_aboard()
	_context.hands_on = not _context.clip_ride or _truck.is_seated()
	var pickup: PickupTruck = ride as PickupTruck if _context.vehicle != null else null
	if pickup != null:
		_context.gas_ankle = pickup.body.frame() * TruckClips.gas_ankle(character)
		_context.knee_way = pickup.body.frame().basis * TruckClips.KNEE_WAY
	_context.body_world = anchor.global_position if anchor != null else Vector3.ZERO
	_context.look_yaw = look_yaw
	_context.look_pitch = look_pitch
	_context.velocity = velocity
	_context.crouched = crouched
	# The human models have a clip with the hands before the chest.
	_context.hiding = hiding and not _human and hide_pose == HideSpot.Pose.STAND and not _is_own
	_context.bend = hide_bend
	_context.huddled = hiding and hide_pose == HideSpot.Pose.HUDDLE
	_context.throw_ready = throw_ready and not seated and not hiding
	_borne_for -= delta
	_context.borne = _borne if _borne_for > 0.0 else NOTHING_BORNE
	_held_out_for -= delta
	if _held_out_for <= 0.0 and not _held_out.is_empty():
		_held_out = []
	_context.hands_out = _held_out
	_context.body_yaw = look_yaw - twist
	_context.twist = twist
	_context.bent = GAZE_LEAN * smoothstep(0.0, 1.0, _gaze_share)
	_driver.update(_context, delta)


## A one-shot animation on top of walking: &"throw", &"interact", &"take", &"work" (goes on while repeated) or &"climb". `point` is what the hand
## reaches for or the ledge climbed to (Vector3.INF: not known). Ignored in a seat. The hands are posed by the
## interaction layer on both rigs; the human rig climbs with its baked clip.
func gesture(clip: StringName, point: Vector3 = Vector3.INF) -> void:
	match clip:
		&"eat":
			eat(MouthPose.Way.EAT)
			return
		&"drink":
			eat(MouthPose.Way.DRINK)
			return
		&"stop":
			stop_eating()
			return
		&"put_down":
			_putting_down = 0.0
			return
	if _player == null or seated:
		return
	if _human and clip == &"climb":
		if _player.has_animation(&"climb_ledge"):
			_gesture_left = _player.get_animation(&"climb_ledge").length
			_player.speed_scale = 1.0
			_player.play(&"climb_ledge", 0.08)
		return
	var anchor: Node3D = get_parent() as Node3D
	var forward: Vector3 = -anchor.global_basis.z if anchor != null else Vector3.FORWARD
	_driver.start_gesture(clip, point, forward)
	if _human or not _player.has_animation(clip) or clip == &"throw":
		return
	_gesture_left = _player.get_animation(clip).length
	_player.speed_scale = 1.0
	_player.play(clip, 0.05)


## Faces the body where the player looks, without turning there slowly.
func face(look_yaw: float) -> void:
	_turn.reset(look_yaw)


func _animate(velocity: Vector3, crouched: bool) -> void:
	if _human:
		_animate_human(velocity, crouched)
		return
	var wanted: StringName = pick(velocity, crouched or (hiding and hide_pose == HideSpot.Pose.HUDDLE), seated, carrying)
	var rate: float = 1.0
	if is_on_foot():
		# The legs are GaitPose's: the clip under them only breathes, or hugs what the arms are round.
		wanted = &"crouch_idle" if crouched else (&"carry" if carrying else &"idle")
	if DRAWN_SPEED.has(wanted):
		rate = Vector2(velocity.x, velocity.z).length() / DRAWN_SPEED[wanted]
	_player.speed_scale = rate if DRAWN_SPEED.has(wanted) else _idle_rate
	if _player.assigned_animation != wanted:
		_player.play(wanted, BLEND_SECONDS)


func _animate_human(velocity: Vector3, crouched: bool) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var wanted: StringName
	var rate: float = 1.0
	if _go_left > 0.0 and _player.has_animation(_go_clip) and (_place != Place.FEET or speed < MOVING_SPEED):
		_player.speed_scale = _player.get_animation(_go_clip).length / GO_SECONDS[_place]
		if _player.assigned_animation != _go_clip:
			_player.play(_go_clip, BLEND_SECONDS * 0.5 * _player.speed_scale)
		return
	if seated:
		var pedalling: bool = InteractionDriver.is_alive(ride) and absf(ride.speed) > 0.3
		wanted = &"bike_ride" if pedalling and ride.kind == Vehicle.Kind.BIKE else &"bike_idle"
		if wanted == &"bike_ride":
			rate = HumanRig.pace(wanted, absf(ride.speed))
	elif hiding:
		wanted = {HideSpot.Pose.STAND: &"locker_idle", HideSpot.Pose.HUDDLE: &"crouch_idle", HideSpot.Pose.LIE: &"hay_hide"}[hide_pose]
	else:
		wanted = &"crouch_idle" if crouched else (&"idle_scared" if clock.fear >= GaitClock.FEARFUL and not _is_own else &"idle")
		rate = _idle_rate
	_player.speed_scale = rate
	if _player.assigned_animation != wanted:
		_player.play(wanted, BLEND_SECONDS)


## A spectator's camera sits inside this head: hide it while keeping its shadow.
func show_head(is_shown: bool) -> void:
	for node: Node in _head_meshes():
		(node as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_shown
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		)
		(node as MeshInstance3D).visible = is_shown


## The camera sits inside the head: keep its shadow, never draw it.
func _hide_own_head() -> void:
	_offset_now = OWN_STANDING_OFFSET
	_model.position = OWN_STANDING_OFFSET
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.layers = OWN_BODY_LAYER
		if HumanRig.is_head_mesh(String(mesh.name)):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_own_meshes.append(mesh)
		OwnBodyLook.apply(mesh, _driver.rig)
	_skeleton.skeleton_updated.connect(_hide_own_neck)


## Every posed frame: the ball round the own neck goes where the neck is drawn. Only while the player's own camera
## shows the view: a cutscene or a security camera sees the whole body.
func _hide_own_neck() -> void:
	var rig: RigMeasure = _driver.rig
	if rig == null or not rig.valid or not is_inside_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not get_parent().is_ancestor_of(camera):
		OwnBodyLook.hide_sphere(_own_meshes, Vector3.ZERO, 0.0)
		return
	if carried_by != null and carried_by.pose != CarrySeat.Pose.HELD_UP:
		# The eyes of somebody who is carried are not on their neck: on the way up or down they pass the own chest and collar.
		var passing: float = smoothstep(0.0, 0.3, sin(PI * clampf(carried_by.up, 0.0, 1.0)))
		OwnBodyLook.hide_sphere(_own_meshes, camera.global_position, lerpf(OWN_NECK_HIDE, OWN_NECK_HIDE_BACK, passing))
		return
	var head: Vector3 = RigMeasure.shown(_skeleton) * _skeleton.get_bone_global_pose(rig.head).origin
	var radius: float = OWN_NECK_HIDE_RIDING if _is_riding() or pushed != null else OWN_NECK_HIDE
	if _is_riding():
		var back: float = smoothstep(LOOKS_BACK.x, LOOKS_BACK.y, rad_to_deg(absf(wrapf(_model.rotation.y, -PI, PI))))
		radius = lerpf(radius, OWN_NECK_HIDE_BACK, back)
	OwnBodyLook.hide_sphere(_own_meshes, head + Vector3.DOWN * OWN_NECK_DROP * rig.scale, radius * rig.scale)


## The head of the model: "Head" of the older ones, "p2_head", "p3_head" or "p4_head" of the human rig.
func _head_meshes() -> Array[Node]:
	var out: Array[Node] = []
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		if HumanRig.is_head_mesh(String(node.name)):
			out.append(node)
	return out
