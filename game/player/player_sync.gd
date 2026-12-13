class_name PlayerSync
extends MultiplayerSynchronizer
## The owner publishes where its body is; everyone else shows it, smoothed.

## Another player's flashlight casts shadows only this close to the viewer.
const SHADOW_DISTANCE: float = 20.0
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
var net_sprinting: bool = false
## Out of breath: the host makes the heavy-breathing noise of a client (MOVEMENT_CONTROLS.md sections 3 and 13).
var net_exhausted: bool = false

var _interpolator: NetInterpolator = NetInterpolator.new()


func _ready() -> void:
	if is_multiplayer_authority():
		_publish()
		return
	synchronized.connect(_on_synchronized)


func _physics_process(delta: float) -> void:
	# Only the owner's copy knows its vehicle; everybody else finds it from the seats.
	animator.seated = player.vehicle != null or Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null
	animator.carrying = player.inventory != null and player.inventory.model.heavy != ""
	if is_multiplayer_authority():
		_publish()
		animator.update(player.velocity, net_crouched, net_yaw, net_pitch, delta)
	elif _interpolator.sample(_now()):
		var travelled: Vector3 = _interpolator.position - player.global_position
		# The host's copy of a client's body must know what the owner is doing (monsters read it).
		player.is_sprinting = net_sprinting
		player.global_position = _interpolator.position
		player.rotation.y = _interpolator.yaw
		# A jump of several metres is a respawn, not running.
		var velocity: Vector3 = travelled / delta if travelled.length() < TELEPORT_METRES else Vector3.ZERO
		animator.update(velocity, net_crouched, player.rotation.y, net_pitch, delta)
		_show_flashlight()


## The owner did something with its hands: everyone sees the clip on this body.
func gesture(clip: StringName) -> void:
	if is_multiplayer_authority():
		_apply_gesture.rpc(clip)


@rpc("authority", "call_local", "unreliable")
func _apply_gesture(clip: StringName) -> void:
	if clip in [&"throw", &"interact"]:
		animator.gesture(clip)


func _publish() -> void:
	net_position = player.global_position
	net_yaw = player.rotation.y
	net_crouched = (player.get_node(^"%Stance") as Stance).is_crouched
	net_pitch = player.get_pitch()
	net_flashlight = flashlight.is_on
	net_sprinting = player.is_sprinting
	net_exhausted = (player.get_node(^"%Stamina") as Stamina).is_exhausted


func _show_flashlight() -> void:
	head.position.y = Stance.CROUCH_EYE if net_crouched else Stance.STAND_EYE
	head.rotation.x = net_pitch
	if flashlight.is_on != net_flashlight:
		flashlight.set_on(net_flashlight)
	var viewer: Camera3D = player.get_viewport().get_camera_3d()
	if viewer != null:
		var distance: float = viewer.global_position.distance_to(flashlight.global_position)
		flashlight.shadow_enabled = distance <= SHADOW_DISTANCE


func _on_synchronized() -> void:
	_interpolator.push(_now(), net_position, net_yaw)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0
