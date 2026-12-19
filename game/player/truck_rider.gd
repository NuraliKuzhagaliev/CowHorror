class_name TruckRider
extends RefCounted
## One body in the pickup: where its model stands, which clip it plays and how far its owner's eyes have gone over to its
## real head. It only reads the truck (`TruckMove`, `TruckBody.frame`), so a rider looks the same on every screen.

enum Shown { NOT_IN, ON_FOOT, GETTING_IN, SEATED, GETTING_OUT }

const EYE_SECONDS: float = 0.3
const BLEND_SECONDS: float = 0.12

## How far the owner's camera has gone over to the head of the model (0 to 1).
var eyes: float = 0.0
## How far the head is free to look round: not while the body folds itself through a door.
var settled: float = 0.0
## Which way the trunk faces in the world (radians), and how fast the feet go on the way to the door.
var body_yaw: float = 0.0
var pace: float = 0.0

var _shown: Shown = Shown.NOT_IN
var _played: Shown = Shown.NOT_IN
var _seat: int = -1
var _played_seat: int = -1


func is_aboard() -> bool:
	return _shown != Shown.NOT_IN


func is_on_foot() -> bool:
	return _shown == Shown.ON_FOOT


func is_seated() -> bool:
	return _shown == Shown.SEATED


func update(truck: PickupTruck, peer: int, character: int, model: Node3D, delta: float) -> void:
	_seat = truck.shown_seat(peer)
	var move: TruckMove = truck.moves.get(peer)
	var spot: Vector3 = TruckClips.spot(character, _seat)
	var share: float = 1.0
	pace = 0.0
	if move == null:
		_shown = Shown.SEATED
	else:
		share = move.seated()
		match move.phase():
			TruckMove.Phase.WALK, TruckMove.Phase.STEP_BACK, TruckMove.Phase.DONE:
				_shown = Shown.ON_FOOT
				pace = move.pace()
			TruckMove.Phase.WAIT:
				_shown = Shown.SEATED
			_:
				_shown = Shown.GETTING_OUT if move.leaving else Shown.GETTING_IN
	if is_on_foot():
		var heading: float = truck.global_rotation.y + move.yaw()
		model.global_transform = Transform3D(Basis(Vector3.UP, heading), truck.to_global(move.stand()))
		body_yaw = heading
	else:
		# From the ground onto the springs of the truck.
		var ground: Transform3D = truck.global_transform
		var frame: Transform3D = ground.interpolate_with(truck.body.frame(), smoothstep(0.1, 0.7, share))
		model.global_transform = frame * Transform3D(Basis.IDENTITY, spot)
		body_yaw = truck.global_rotation.y + truck.seat_yaw(_seat) * smoothstep(0.35, 0.85, share)
	settled = smoothstep(0.7, 1.0, share) if not is_on_foot() else 0.0
	eyes = move_toward(eyes, 0.0 if is_on_foot() else 1.0, delta / EYE_SECONDS)


## Starts the clip that belongs to what is shown; it then runs by itself and stops on its last frame.
func play(player: AnimationPlayer) -> void:
	if _shown == _played and _seat == _played_seat:
		return
	var clip: StringName = TruckClips.full_name(_seat)
	var was_getting_in: bool = _played == Shown.GETTING_IN and _seat == _played_seat
	player.speed_scale = 1.0
	match _shown:
		Shown.GETTING_IN:
			player.play(clip, BLEND_SECONDS)
		Shown.GETTING_OUT:
			player.play(clip, 0.0, -1.0, true)
		Shown.SEATED:
			if not was_getting_in:
				player.play(clip, 0.0)
				player.seek(player.get_animation(clip).length, true)
	_played = _shown
	_played_seat = _seat


## The body is out of the truck: true on the first call after it was in.
func leave(delta: float) -> bool:
	eyes = move_toward(eyes, 0.0, delta / EYE_SECONDS)
	var was_in: bool = is_aboard()
	_shown = Shown.NOT_IN
	_played = Shown.NOT_IN
	_played_seat = -1
	if not is_aboard() and was_in:
		eyes = 0.0
	return was_in
