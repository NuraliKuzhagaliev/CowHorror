class_name ScriptedMover
extends Node3D
## Something that walks or rides a fixed path while the host's clock runs: Arman on his bike, the
## visitor in the police post. The host moves it along `path` at `speed`; every peer shows the pose
## the host sends. No physics body, so nothing can push it or block it.

signal arrived

const SEND_EVERY_TICKS: int = 3
const SMOOTHING: float = 12.0

var path: PackedVector3Array = PackedVector3Array()
var speed: float = 0.0
## Metres walked along `path`.
var distance: float = 0.0
var is_moving: bool = false
## Set by the owner of the mover: how the model faces; 0 means "look along the path".
var facing_override: float = NAN

var _ticks: int = 0
var _target: Transform3D


func _ready() -> void:
	_target = transform


## Host: starts walking `new_path` from its first point.
func start(new_path: PackedVector3Array, new_speed: float) -> void:
	path = new_path
	speed = new_speed
	distance = 0.0
	is_moving = true
	_place_on_path()
	_teleport.rpc(transform)


## Host: stops where it is.
func halt() -> void:
	is_moving = false


## Host: puts it somewhere and turns it, without walking.
func place(at: Vector3, yaw: float) -> void:
	is_moving = false
	position = at
	rotation = Vector3(0.0, yaw, 0.0)
	_teleport.rpc(transform)


## Host: turns on the spot towards `yaw`, one step of `delta` seconds at `rate` radians a second.
func turn_to(yaw: float, rate: float, delta: float) -> void:
	if absf(angle_difference(rotation.y, yaw)) < 0.01:
		return
	rotation.y = rotate_toward(rotation.y, yaw, rate * delta)
	if _ticks % SEND_EVERY_TICKS == 0:
		_apply_pose.rpc(transform)


func remaining() -> float:
	return maxf(PathWalker.length(path) - distance, 0.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		transform = transform.interpolate_with(_target, clampf(delta * SMOOTHING, 0.0, 1.0))
		return
	advance(delta)


## Host: moves along the path by `delta` seconds of the clock (the physics tick calls this; tests may too).
func advance(delta: float) -> void:
	if is_moving:
		distance += speed * delta
		var total: float = PathWalker.length(path)
		if distance >= total:
			distance = total
			is_moving = false
			_place_on_path()
			_teleport.rpc(transform)
			arrived.emit()
			return
		_place_on_path()
	_ticks += 1
	if is_moving and _ticks % SEND_EVERY_TICKS == 0:
		_apply_pose.rpc(transform)


func _place_on_path() -> void:
	position = PathWalker.point_at(path, distance)
	if is_nan(facing_override):
		rotation.y = PathWalker.yaw_of(PathWalker.heading_at(path, distance))
	else:
		rotation.y = facing_override


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(where: Transform3D) -> void:
	_target = where


@rpc("authority", "call_local", "reliable")
func _teleport(where: Transform3D) -> void:
	transform = where
	_target = where
	reset_physics_interpolation()
