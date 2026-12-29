class_name PlayerSync
extends MultiplayerSynchronizer
## The owner publishes where its body is; everyone else shows it, smoothed.

## Another player's flashlight casts shadows only this close to the viewer.
const SHADOW_DISTANCE: float = 20.0
## What a body may be told to do with its hands.
const GESTURES: Array[StringName] = [
	&"throw", &"interact", &"door", &"take", &"take_light", &"work", &"push", &"climb", &"put_down", &"eat", &"drink", &"stop",
]
## A gesture's target point further than this from the body is ignored.
const MAX_GESTURE_POINT_DISTANCE: float = 8.0
## Moving further than this in one physics tick is not animated.
const TELEPORT_METRES: float = 1.0

@export var player: Player
@export var animator: CharacterAnimator
@export var head: Node3D
@export var flashlight: Flashlight

## Replicated values.
var net_position: Vector3 = Vector3.ZERO
var net_yaw: float = 0.0
var net_crouched: bool = false
var net_pitch: float = 0.0
var net_flashlight: bool = false
## The flashlight is in the hand, lit or dark.
var net_torch_out: bool = false
var net_sprinting: bool = false
## Out of breath: the host makes the heavy-breathing noise of a client (MOVEMENT_CONTROLS.md sections 3 and 13).
var net_exhausted: bool = false
## The throw button is held down: everyone sees the arm cocked back.
var net_throw_ready: bool = false
## The owner's word on whether the body is solid to the other players (Player.wants_solid).
var net_solid: bool = true
## How the body is, in bits: 1 it stands on a floor, 2 it lies knocked down, 4 and 8 how afraid it is (0 to 3).
var net_body: int = 0
const BODY_STANDS: int = 1
const BODY_LIES: int = 2
const BODY_FEAR: int = 2
const BODY_MOST: int = 15
## The fear bar from which on the others see it in the body: uneasy, afraid, close to breaking.
const FEAR_LEVELS: Array[float] = [30.0, 50.0, 75.0]
## Every peer: how the body moves, also another player's.
var motion: Vector3 = Vector3.ZERO

var _interpolator: NetInterpolator = NetInterpolator.new()
## Where the flashlight sits under the head when it is not shining from a torch in the hand.
var _light_rest: Transform3D = Transform3D.IDENTITY


func _ready() -> void:
	animator.view_source = player.hands_view
	animator.clock = player.gait
	animator.clock_is_turned = true
	player.gait.cadence = GaitPose.STYLES[clampi(player.character, 0, GaitPose.STYLES.size() - 1)].w
	_light_rest = flashlight.transform
	if is_multiplayer_authority():
		_publish()
		return
	synchronized.connect(_on_synchronized)


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		net_solid = player.wants_solid()
	player.apply_solid(net_solid)
	# Only the owner's copy knows its vehicle; everybody else finds it from the seats.
	var peer: int = player.get_multiplayer_authority()
	var ridden: Vehicle = player.vehicle if is_instance_valid(player.vehicle) else Vehicle.of_peer(peer, get_tree())
	animator.ride = ridden
	animator.ride_seat = maxi(ridden.shown_seat(peer), 0) if ridden != null else 0
	animator.ride_peer = peer
	animator.character = player.character
	animator.seated = ridden != null
	animator.held = _held_item()
	# The older rig's baked "carry" clip hugs: only for something hugged, not for a canister hanging from one hand.
	animator.carrying = animator.held != null and animator.held.hold_grip().style == ItemGrip.Style.HUG
	_show_the_left_hand(ridden != null or BikePush.of_peer(peer, get_tree()) != null)
	animator.phone_lift = player.pocket_light.lift if player.pocket_light != null else 0.0
	animator.phone_lamp = player.pocket_light != null and player.pocket_light.is_lamp_on
	animator.camera_lift = player.camera_strap.shown_lift()
	animator.camera_leaf = player.camera_strap.leaf
	animator.camera_shared = player.camera_strap.shown_shared()
	animator.light_shaken = flashlight.is_shaking
	animator.is_sprinting = player.is_sprinting
	player.gait.fear = shown_fear()
	player.gait.lies = says_it_lies() and ridden == null and player.carrier == null and not player.is_dead
	if is_multiplayer_authority():
		animator.fear = StressDirector.current.own_value / StressMeter.MAXIMUM if StressDirector.current != null and StressDirector.current.own_active else 0.0
	animator.tuck = HeldPose.tuck(player.view_transform(), HeldPose.wall_distance(player, player.view_transform()))
	# The place may leave the world a moment before the player does (another level).
	var spot: HideSpot = player.hiding.spot if player.hiding != null and is_instance_valid(player.hiding.spot) else null
	animator.hiding_kind = spot.kind if spot != null else -1
	if spot != null and spot.is_inside_tree():
		animator.hide_pose = spot.pose
		animator.hide_yaw = spot.global_rotation.y + spot.body_turn
		animator.hide_back = spot.body_back
		animator.hide_bend = spot.bend()
		animator.hides_own = spot.bend() > 0.0 or not is_zero_approx(spot.body_turn)
	animator.carried_by = player.carrier
	animator.hiding = player.hiding != null and player.hiding.is_in_spot()
	var push: BikePush = BikePush.of_peer(peer, get_tree())
	animator.pushed = push.bike if push != null else null
	animator.pushed_side = push.side if push != null else 1
	if is_multiplayer_authority():
		_publish()
		animator.throw_ready = net_throw_ready
		if push != null:
			# Placed now, before the hands are posed on it.
			push.place(player)
		motion = player.velocity
		animator.update(player.velocity, net_crouched, net_yaw, net_pitch, delta)
	elif player.carrier != null:
		# Every peer sees the one who carries them: no waiting for word from the owner.
		player.hang()
		motion = Vector3.ZERO
		animator.update(Vector3.ZERO, false, player.rotation.y, 0.0, delta)
	elif _interpolator.sample(_now()):
		var travelled: Vector3 = _interpolator.position - player.global_position
		# The host's copy of a client's body must know what the owner is doing (monsters read it).
		player.is_sprinting = net_sprinting
		player.global_position = _interpolator.position
		player.rotation.y = _interpolator.yaw
		if ridden != null and ridden.places_riders():
			# In the truck with everybody else in it, not where its owner saw it a moment ago.
			player.global_position = ridden.place_of(player)
			travelled = Vector3.ZERO
		# A jump of several metres is a respawn, not running.
		var velocity: Vector3 = travelled / delta if travelled.length() < TELEPORT_METRES else Vector3.ZERO
		motion = velocity
		animator.throw_ready = net_throw_ready
		if push != null:
			push.place(player)
		animator.update(velocity, net_crouched, player.rotation.y, net_pitch, delta)
		_show_flashlight()


## What is in the left hand: a pocket light, else the flashlight. A dark one is put away on a bike: that hand is needed.
func _show_the_left_hand(has_a_bike: bool) -> void:
	var pocket: PocketLight.Kind = player.pocket_light.kind if player.pocket_light != null else PocketLight.Kind.NONE
	var is_looked_at: bool = player.inspect != null and flashlight.item != null and player.inspect.shows(flashlight.item)
	# (With the camera held for all to see the other hand is under it.)
	var has_torch: bool = flashlight.is_in_hand() and (flashlight.is_on or not has_a_bike) and not is_looked_at and player.camera_strap.shown_shared() <= 0.0
	animator.light_on = (has_torch or pocket != PocketLight.Kind.NONE) and not player.is_dead
	if animator.light_on:
		animator.light_kind = PocketLight.IDS[pocket] if pocket != PocketLight.Kind.NONE else flashlight.kind()
	animator.light_item = flashlight.item if pocket == PocketLight.Kind.NONE and is_instance_valid(flashlight.item) else null


## The owner did something with its hands: everyone sees the clip on this body. `point` is what the hand
## reaches for or climbs to, so that the other peers can aim the arm (INF when there is none).
func gesture(clip: StringName, point: Vector3 = Vector3.INF) -> void:
	if is_multiplayer_authority():
		_apply_gesture.rpc(clip, point)


@rpc("authority", "call_local", "unreliable")
func _apply_gesture(clip: StringName, point: Vector3) -> void:
	if clip not in GESTURES:
		return
	# A point is only believed when it is finite and near the body.
	var near: bool = point.is_finite() and point.distance_to(player.global_position) <= MAX_GESTURE_POINT_DISTANCE
	animator.gesture(clip, point if near else Vector3.INF)


func _publish() -> void:
	net_position = player.global_position
	net_yaw = player.rotation.y
	net_crouched = (player.get_node(^"%Stance") as Stance).is_crouched
	net_pitch = player.get_pitch()
	net_flashlight = flashlight.is_on
	net_torch_out = flashlight.is_out
	net_sprinting = player.is_sprinting
	net_exhausted = (player.get_node(^"%Stamina") as Stamina).is_exhausted
	net_throw_ready = player.inventory != null and player.inventory.is_charging_throw()
	net_body = (BODY_STANDS if player.is_on_floor() else 0) | (BODY_LIES if player.down_left > Stance.RISES_FOR else 0) | (_own_fear() << BODY_FEAR)


## How afraid whoever plays here is, as the others see it.
func _own_fear() -> int:
	var stress: StressDirector = StressDirector.current
	if stress == null or not stress.own_active:
		return 0
	return fear_level(stress.own_value)


static func fear_level(value: float) -> int:
	var level: int = 0
	for from: float in FEAR_LEVELS:
		level += 1 if value >= from else 0
	return level


func says_it_stands() -> bool:
	return net_body & BODY_STANDS != 0


func says_it_lies() -> bool:
	return net_body & BODY_LIES != 0


## 0 none to 3 close to breaking.
func shown_fear() -> int:
	return (net_body >> BODY_FEAR) & 3


## The item in this player's hands for the animator: not one carried between two (it hangs between them).
func _held_item() -> WorldItem:
	if player.inventory == null or player.is_dead:
		return null
	var item: WorldItem = player.inventory.held_item()
	if item != null and item.data.tool == ItemData.Tool.TORCH:
		# Lights belong to the left hand.
		return null
	return item if item != null and item.helper_id == 0 else null


func _show_flashlight() -> void:
	head.position.y = lerpf(Stance.CROUCH_EYE, Stance.CRAWL_EYE, player.gait.crawl) if net_crouched else Stance.STAND_EYE
	if animator.eye_weight() > 0.0:
		head.global_position = head.global_position.lerp(animator.ride_eye(), animator.eye_weight())
	head.rotation.x = net_pitch
	flashlight.follow(net_torch_out or net_flashlight, net_flashlight)
	flashlight.position = _light_rest.origin
	if animator.torch_in_hand():
		# Another player's beam starts at the torch in their hand but keeps shining where they look.
		flashlight.global_position = animator.torch_tip().origin
	# A pose can still arrive while the level is being left, when the player has no viewport any more.
	var viewer: Camera3D = player.get_viewport().get_camera_3d() if player.is_inside_tree() else null
	if viewer != null:
		var distance: float = viewer.global_position.distance_to(flashlight.global_position)
		flashlight.shadow_enabled = distance <= SHADOW_DISTANCE and Settings.flashlight_shadows()


func _on_synchronized() -> void:
	net_body &= BODY_MOST
	net_pitch = clampf(net_pitch, -PI / 2.0, PI / 2.0) if is_finite(net_pitch) else 0.0
	# A place that is none would stay in the body, and in everything that measures its distance to it.
	if not PoseCheck.is_place(net_position) or not PoseCheck.is_angle(net_yaw):
		return
	_interpolator.push(_now(), net_position, net_yaw)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0
