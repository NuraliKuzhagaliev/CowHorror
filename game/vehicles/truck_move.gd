class_name TruckMove
extends RefCounted
## Somebody getting into the pickup or out of it. Every peer runs its own copy from the moment the host's seat list
## tells it, so nothing of it travels over the network. In: the walk to the door (it opens meanwhile), then the clip of
## the seat. Out: the door opens, the clip runs backwards, two steps back clear of the door.

enum Phase { WALK, CLIP, WAIT, STEP_BACK, DONE }

var peer: int = 0
var seat: int = 0
var leaving: bool = false
## Where the clip starts and where one stands clear of the door, in the truck's space, on the ground.
var spot: Vector3 = Vector3.ZERO
var way: PackedVector3Array = PackedVector3Array()
var time: float = 0.0
## The way the body faced when it set off, against the truck (radians).
var from_yaw: float = 0.0

var _walk: float = 0.0
var _clip: float = 0.0


static func entering(of_peer: int, into: int, from: Vector3, yaw: float, clip_spot: Vector3) -> TruckMove:
	var move: TruckMove = TruckMove.new()
	move.peer = of_peer
	move.seat = into
	move.spot = clip_spot
	move.from_yaw = yaw
	move.way = TruckLayout.way_in(from, into, clip_spot)
	move._walk = TruckLayout.walk_seconds(move.way)
	move._clip = TruckLayout.clip_seconds(into)
	return move


static func getting_out(of_peer: int, out_of: int, clip_spot: Vector3) -> TruckMove:
	var move: TruckMove = TruckMove.new()
	move.peer = of_peer
	move.seat = out_of
	move.leaving = true
	move.spot = clip_spot
	move.way = PackedVector3Array([clip_spot, TruckLayout.clear_spot(out_of)])
	move._clip = TruckLayout.clip_seconds(out_of)
	return move


func door() -> int:
	return TruckLayout.door_of(seat)


func seconds() -> float:
	return TruckLayout.DOOR_LEAD + _clip + TruckLayout.STEP_BACK if leaving else _walk + _clip


func phase() -> Phase:
	if time >= seconds():
		return Phase.DONE
	if leaving:
		if time < TruckLayout.DOOR_LEAD:
			return Phase.WAIT
		return Phase.CLIP if time < TruckLayout.DOOR_LEAD + _clip else Phase.STEP_BACK
	return Phase.WALK if time < _walk else Phase.CLIP


## Seconds into the seat's clip (it is drawn going in): its start before it, its end once seated.
func clip_time() -> float:
	if leaving:
		return clampf(_clip - (time - TruckLayout.DOOR_LEAD), 0.0, _clip)
	return clampf(time - _walk, 0.0, _clip)


## How far in the seat the body is, 0 on the ground to 1 seated.
func seated() -> float:
	return clip_time() / _clip if _clip > 0.0 else 1.0


## Whether the door (or the gate) stands open for it now.
func wants_door() -> bool:
	return phase() != Phase.DONE


## The spot the body's model stands on, in the truck's space: along the way on foot, else where the clip starts.
func stand() -> Vector3:
	match phase():
		Phase.WALK:
			return TruckLayout.along(way, time / _walk)
		Phase.STEP_BACK, Phase.DONE:
			if leaving:
				return TruckLayout.along(way, (time - TruckLayout.DOOR_LEAD - _clip) / TruckLayout.STEP_BACK)
	return spot


## Which way the body faces while it is on foot, against the truck (radians): first as it stood, then along the way, at
## the sill to the nose like the clip's first frame.
func yaw() -> float:
	if phase() != Phase.WALK:
		return 0.0
	var share: float = time / _walk
	var ahead: Vector3 = TruckLayout.along(way, share + 0.06) - TruckLayout.along(way, share)
	var walked: float = atan2(-ahead.x, -ahead.z) if ahead.length() > 0.005 else 0.0
	var turned: float = lerp_angle(from_yaw, walked, smoothstep(0.0, 0.25, share))
	return lerp_angle(turned, 0.0, smoothstep(0.7, 1.0, share))


## Metres a second on foot, for the walking clip.
func pace() -> float:
	match phase():
		Phase.WALK:
			return TruckLayout.length_of(way) / _walk
		Phase.STEP_BACK:
			return -TruckLayout.length_of(way) / TruckLayout.STEP_BACK
	return 0.0
