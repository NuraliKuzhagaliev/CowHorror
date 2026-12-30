class_name FarLight
extends Node3D
## One warm light far out in the steppe, seen from the hill behind the bridge and from the road (docs/CHAPTER1_ALIVE.md 3.6): the
## farmer's lantern, in its own colour. It hangs over the line of the horizon where the farm lies, always as big on the screen,
## and whatever stands near hides it. It blinks when it is told to (LightTalk); every peer draws it for itself.

const NODE_NAME: String = "FarLight"
const COLOUR: Color = DarkLantern.WARM
## So wide on a picture of 360 lines (pixels): the point, of which the hard middle is four, and the soft glow round it.
const POINT: float = 9.0
const GLOW: float = 26.0
const GLOW_STRENGTH: float = 0.35
const LINES: float = 360.0
## So far from the eyes it is drawn (metres): behind everything that is near, before the end of what the camera draws.
const FAR: float = 420.0
## A lantern goes dark and comes up again in so many seconds.
const DIMS: float = 0.09
## It breathes a little, as a flame does.
const TREMBLE: float = 0.12
## A blink: dark for so long, then light for so long. The answer is quick, by itself it does it slowly.
const QUICK: Vector2 = Vector2(0.28, 0.32)
const SLOW: Vector2 = Vector2(0.75, 1.05)

## So high over the horizon (radians): from the hill, and over the corn of the steppe.
const OVER_THE_HILLS: float = 0.045
const OVER_THE_CORN: float = 0.08
const FOG_TAKES: Vector2 = Vector2(-135.0, -95.0)
const FOG_AGAIN: float = 60.0
const THIN: Vector2 = Vector2(0.45, 0.85)

## Which way it is: a place in the world, and how high over the horizon it stands (radians).
var place: Vector3
var above: float = 0.03
## 0 to 1: what is before it (fog).
var covered: float = 0.0
## Whether it burns at all.
var is_lit: bool = true

var _parts: Array[MeshInstance3D] = []
var _looks: Array[StandardMaterial3D] = []
var _light: float = 1.0
var _time: float = 0.0
## The blinks that are still to come: how many, what kind, and how long it goes on already.
var _blinks: int = 0
var _beat: Vector2 = QUICK
var _clock: float = 0.0


static func create(level: Node, at: Vector3, over_the_horizon: float) -> FarLight:
	var made: FarLight = FarLight.new()
	made.name = NODE_NAME
	made.place = at
	made.above = over_the_horizon
	level.add_child(made)
	return made


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for part: Vector2 in [Vector2(POINT, 1.0), Vector2(GLOW, GLOW_STRENGTH)]:
		var card: MeshInstance3D = LanternGlow.card(COLOUR, part.x, part.y)
		add_child(card)
		_parts.append(card)
		_looks.append((card.mesh as PrimitiveMesh).material as StandardMaterial3D if card.material_override == null else card.material_override as StandardMaterial3D)


## It goes dark and comes back so many times from now on.
func blink(times: int, beat: Vector2) -> void:
	_blinks = times
	_beat = beat
	_clock = 0.0


func is_blinking() -> bool:
	return _blinks > 0


## Whether it is dark just now, `clock` seconds after a blink of this kind began.
static func is_dark(clock: float, times: int, beat: Vector2) -> bool:
	var turn: float = beat.x + beat.y
	return clock < turn * times and fmod(clock, turn) < beat.x


## On the steppe's road the fog takes it before the bus stop (between these x), and gives it back, thinned out, behind the tree:
## what is before it there for an eye at `x` in fog of this `thickness` (0 to 1). In the field the farm's own lights come up
## instead of it (`others`: how strong they are).
static func cover_at(x: float, thickness: float, others: float) -> float:
	var fog: float = smoothstep(FOG_TAKES.x, FOG_TAKES.y, x) if x < FOG_AGAIN else smoothstep(THIN.x, THIN.y, thickness)
	return maxf(fog, clampf(others, 0.0, 1.0))


## The way to it from an eye.
func way_from(eye: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(place.x - eye.x, 0.0, place.z - eye.z).normalized()
	return flat * cos(above) + Vector3.UP * sin(above)


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _blinks > 0 and _clock >= (_beat.x + _beat.y) * _blinks:
		_blinks = 0
	var burns: bool = is_lit and not is_dark(_clock, _blinks, _beat)
	_light = move_toward(_light, 1.0 if burns else 0.0, delta / DIMS)
	var strength: float = _light * (1.0 - covered) * (1.0 - TREMBLE * (0.5 + 0.3 * sin(_time * 6.1) + 0.2 * sin(_time * 14.7)))
	var camera: Camera3D = get_viewport().get_camera_3d()
	visible = camera != null and strength > 0.01
	if not visible:
		return
	var eye: Vector3 = camera.get_global_transform_interpolated().origin
	global_position = eye + way_from(eye) * FAR
	# Cards are as wide as their pixels say: a pixel out there is so many metres.
	var pixel: float = 2.0 * FAR * tan(deg_to_rad(camera.fov) / 2.0) / LINES
	for index: int in _parts.size():
		_parts[index].scale = Vector3.ONE * pixel
		_looks[index].albedo_color = Color(strength, strength, strength) * (1.0 if index == 0 else GLOW_STRENGTH)
