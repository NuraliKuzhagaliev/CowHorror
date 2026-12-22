class_name KillCamera
extends Camera3D
## The victim's own view of the kill (docs/KILL_SCENE.md): it leaves the victim's eyes, swings out to the side and watches
## from a little above, closer for the bite, and rises over the body at the end. Only on the victim's peer; the others see
## the scene from wherever they stand. A wall between the shot and the bodies pulls the camera in front of it.
## Shake follows the hits and the "Camera shake" setting (0 = none).

## Seconds to blend from the eyes to the first shot, and how fast later shots ease into each other.
const BLEND_IN: float = 0.45
const FOLLOW_RATE: float = 4.0
const WALL_MARGIN: float = 0.25
const MAX_SHAKE_ANGLE: float = deg_to_rad(3.0)
const MAX_SHAKE_OFFSET: float = 0.06
const SHAKE_DECAY: float = 1.4
const SHAKE_RATE: float = 34.0

## Where the shot wants to be and what it looks at, set every frame by the scene.
var want_position: Vector3 = Vector3.ZERO
var want_focus: Vector3 = Vector3.ZERO
var want_fov: float = 62.0

var _from: Transform3D = Transform3D.IDENTITY
var _blend: float = 0.0
var _position: Vector3 = Vector3.ZERO
var _focus: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _clock: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _previous: Camera3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.seed = 17


## Takes over the view from `eyes` (the victim's camera), which gets it back in `give_back`.
func begin(eyes: Camera3D) -> void:
	_previous = eyes
	if eyes != null and eyes.is_inside_tree():
		_from = eyes.global_transform
		fov = eyes.fov
	else:
		_from = global_transform
	_blend = 0.0
	_position = want_position
	_focus = want_focus
	global_transform = _from
	make_current()


## The picture goes back to the camera before, unless another scene has taken it meanwhile.
func give_back() -> void:
	if current and _previous != null and is_instance_valid(_previous) and _previous.is_inside_tree():
		_previous.make_current()
	_previous = null


func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_blend = minf(_blend + delta / BLEND_IN, 1.0)
	var ease_rate: float = 1.0 - exp(-FOLLOW_RATE * delta)
	_position = _position.lerp(want_position, ease_rate)
	_focus = _focus.lerp(want_focus, ease_rate)
	var place: Vector3 = _clear_of_walls(_focus, _position)
	var shot: Transform3D = Transform3D(Basis.IDENTITY, place).looking_at(_focus, Vector3.UP) if place.distance_to(_focus) > 0.05 else Transform3D(Basis.IDENTITY, place)
	var smooth: float = _blend * _blend * (3.0 - 2.0 * _blend)
	var view: Transform3D = _from.interpolate_with(shot, smooth)
	view = _shaken(view, delta)
	global_transform = view
	fov = lerpf(fov, want_fov, ease_rate)


## Pulls the camera in front of anything solid between the focus and the wanted place (level geometry only).
func _clear_of_walls(focus: Vector3, place: Vector3) -> Vector3:
	if not is_inside_tree() or get_world_3d() == null:
		return place
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus, place, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return place
	var point: Vector3 = hit["position"]
	return point + (focus - point).normalized() * WALL_MARGIN


func _shaken(view: Transform3D, delta: float) -> Transform3D:
	_trauma = maxf(_trauma - SHAKE_DECAY * delta, 0.0)
	var strength: float = _trauma * _trauma * Settings.camera_shake
	if strength <= 0.0:
		return view
	var t: float = _clock * SHAKE_RATE
	var turn: Basis = Basis.from_euler(Vector3(_noise.get_noise_2d(t, 0.0), _noise.get_noise_2d(t, 50.0), _noise.get_noise_2d(t, 100.0)) * MAX_SHAKE_ANGLE * strength)
	var shift: Vector3 = Vector3(_noise.get_noise_2d(200.0, t), _noise.get_noise_2d(300.0, t), 0.0) * MAX_SHAKE_OFFSET * strength
	return Transform3D(view.basis * turn, view.origin + view.basis * shift)
