class_name Liquid
extends MeshInstance3D
## Water in a clear bottle: this mesh is the room inside, and the shader leaves out all of it that is over the water. The
## water stays level while the bottle tips, climbs up the side the bottle hurries to, and swings when it stops. Pure looks.

const SHADER: Shader = preload("res://assets/shaders/liquid.gdshader")
const FULL: float = 0.86
## A gulp takes this long to go down (shares of a full bottle a second).
const SINKS: float = 1.1
const GRAVITY: float = 9.8
## The swing (radians a second), its damping, and how steep the water gets.
const SWING: float = 13.2
const DAMPING: float = 0.12
const STEEPEST: float = 0.7
const SPEED_FOLLOW: float = 30.0
const LONGEST_STEP: float = 1.0 / 120.0
## Further in one frame it was put there (metres).
const CUT: float = 0.5

@export var water: Color = Color(0.17, 0.40, 0.52)
@export var top: Color = Color(0.42, 0.66, 0.76)
## The room inside (metres).
@export var height: float = 0.13
@export var radius: float = 0.028

## How full it is meant to be and is (1: as it is sold).
var wanted: float = 1.0
var level: float = 1.0
## Which way the water leans off level (world, the tangent of the angle).
var lean: Vector3 = Vector3.ZERO

var _own: ShaderMaterial
var _last: Vector3 = Vector3.INF
var _speed: Vector3 = Vector3.ZERO
var _lean_speed: Vector3 = Vector3.ZERO


func _ready() -> void:
	_own = ShaderMaterial.new()
	_own.shader = SHADER
	_own.set_shader_parameter(&"water", water)
	_own.set_shader_parameter(&"top", top)
	HeldLook.adopt(_own)
	material_override = _own
	_show()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		_last = Vector3.INF
		return
	level = move_toward(level, wanted, SINKS * delta)
	_swing(global_position, delta)
	_show()


## One frame with the bottle at `at` (world).
func _swing(at: Vector3, delta: float) -> void:
	if not _last.is_finite() or at.distance_to(_last) > CUT:
		_last = at
		_speed = Vector3.ZERO
		_lean_speed = Vector3.ZERO
		lean = Vector3.ZERO
		return
	var goes: Vector3 = (at - _last) / delta
	_last = at
	var steps: int = maxi(ceili(delta / LONGEST_STEP), 1)
	var part: float = delta / steps
	for i: int in steps:
		var before: Vector3 = _speed
		_speed = _speed.lerp(goes, 1.0 - exp(-SPEED_FOLLOW * part))
		var hurry: Vector3 = (_speed - before) / part * Vector3(1.0, 0.0, 1.0) / GRAVITY
		_lean_speed += ((hurry - lean) * SWING * SWING - _lean_speed * 2.0 * DAMPING * SWING) * part
		lean = (lean + _lean_speed * part).limit_length(STEEPEST)


## Up as the water has it, in the bottle's own space, and how far along it from the middle the water goes.
func surface() -> Vector4:
	var up: Vector3 = (global_basis.orthonormalized().inverse() * (Vector3.UP + lean).normalized()).normalized()
	var room: float = absf(up.y) * height + sqrt(maxf(1.0 - up.y * up.y, 0.0)) * radius * 2.0
	return Vector4(up.x, up.y, up.z, (level * FULL - 0.5) * room if level > 0.001 else -1.0)


func _show() -> void:
	_own.set_shader_parameter(&"surface", surface() if is_inside_tree() else Vector4(0.0, 1.0, 0.0, 0.0))
