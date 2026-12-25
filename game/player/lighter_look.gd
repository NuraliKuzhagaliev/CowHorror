class_name LighterLook
extends Node3D
## What is seen on the lighter in a hand: the lid, the wheel, the sparks, the flame and a last thread of smoke. It hangs on
## the model's flame anchor; `PocketLighter` makes one for each model the hand gets and tells it what to show.

const FLAME: Shader = preload("res://assets/shaders/lighter_flame.gdshader")
const FLAME_SIZE: Vector3 = Vector3(0.034, 0.052, 0.034)
const LID_OPEN: float = deg_to_rad(122.0)
const LID_SPEED: float = 6.5
const WHEEL_TURN: float = -2.4
## The glow of the flame on the lighter itself and the fingers round it: from the holder's side, where the eyes are.
const GLOW_AT: Vector3 = Vector3(0.0, 0.035, 0.09)
const GLOW_ENERGY: float = 0.35
const GLOW_REACH: float = 0.45

var _lid: Node3D
var _wheel: Node3D
var _flame: MeshInstance3D
var _material: ShaderMaterial
var _sparks: CPUParticles3D
var _smoke: CPUParticles3D
var _glow: OmniLight3D
var _open: float = 0.0


## The look of this lighter model, drawn on the render layers `layers`.
static func dress(model: Node3D, layers: int) -> LighterLook:
	var anchor: Node3D = model.find_child("item_lighter_flame_anchor", true, false) as Node3D
	if anchor == null:
		return null
	var look: LighterLook = LighterLook.new()
	look.name = "LighterLook"
	look._lid = model.find_child("item_lighter_lid", true, false) as Node3D
	look._wheel = model.find_child("item_lighter_cog", true, false) as Node3D
	anchor.add_child(look)
	look._build(layers)
	return look


func _build(layers: int) -> void:
	_flame = MeshInstance3D.new()
	var plane: QuadMesh = QuadMesh.new()
	plane.center_offset = Vector3(0.0, 0.5, 0.0)
	_flame.mesh = plane
	_material = ShaderMaterial.new()
	_material.shader = FLAME
	_flame.material_override = _material
	_flame.scale = FLAME_SIZE
	_flame.visible = false
	add_child(_flame)
	_sparks = _particles(14, 0.32, Color(1.0, 0.8, 0.35), Color(1.0, 0.25, 0.05), 0.0022)
	_sparks.spread = 48.0
	_sparks.initial_velocity_min = 0.25
	_sparks.initial_velocity_max = 0.8
	_sparks.gravity = Vector3(0.0, -2.2, 0.0)
	_sparks.explosiveness = 0.95
	_smoke = _particles(10, 1.3, Color(0.55, 0.55, 0.58, 0.22), Color(0.4, 0.4, 0.42, 0.0), 0.0035)
	_smoke.spread = 9.0
	_smoke.initial_velocity_min = 0.05
	_smoke.initial_velocity_max = 0.13
	_smoke.gravity = Vector3(0.0, 0.05, 0.0)
	_smoke.scale_amount_max = 2.2
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.72, 0.42)
	_glow.omni_range = GLOW_REACH
	_glow.position = GLOW_AT
	_glow.light_cull_mask = layers
	_glow.visible = false
	for node: Node in get_children():
		(node as GeometryInstance3D).layers = layers
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)


func _particles(amount: int, life: float, from: Color, to: Color, size: float) -> CPUParticles3D:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.amount = amount
	burst.lifetime = life
	burst.one_shot = true
	burst.emitting = false
	burst.direction = Vector3.UP
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3.ONE * size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.material = paint
	burst.mesh = grain
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, to)
	burst.color_ramp = ramp
	add_child(burst)
	return burst


## One pull of the wheel.
func strike() -> void:
	_sparks.restart()
	if _wheel != null:
		create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z + WHEEL_TURN, 0.09)


## The flame has just gone out.
func smoke() -> void:
	_smoke.restart()


## `power` 0..1: the height and brightness of the flame; `lean` -1..1: how far it is bent aside.
func show_flame(power: float, lean: float, is_open: bool, delta: float) -> void:
	_open = move_toward(_open, 1.0 if is_open else 0.0, delta * LID_SPEED)
	if _lid != null:
		_lid.rotation.z = LID_OPEN * (1.0 - pow(1.0 - _open, 2.0))
	_flame.visible = power > 0.01
	_glow.visible = _flame.visible
	_glow.light_energy = GLOW_ENERGY * power
	_material.set_shader_parameter(&"power", power)
	_material.set_shader_parameter(&"lean", lean)
