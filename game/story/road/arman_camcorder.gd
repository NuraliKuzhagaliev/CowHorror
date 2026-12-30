class_name ArmanCamcorder
extends Node3D
## Arman's camcorder (the owner's request of 2026-12-22): the camcorder model with its video light, held in his right
## hand from the ride on. Its lens is where `ArmanFootage` films from. Cosmetic, built the same on every peer.

const MODEL: PackedScene = preload("res://game/evidence/camcorder_model.tscn")
## The video light sits over the front of the lens: nothing of the hand that holds it is between it and the picture.
const LIGHT_AT: Vector3 = Vector3(0.002, 0.068, -0.076)
## The cracked one is smaller, and lies on its side with the open screen up: how far it is rolled past the picture it films,
## and where its light is.
const BROKEN_ROLL: float = 1.0
const BROKEN_LIGHT_AT: Vector3 = Vector3(0.03, 0.03, -0.08)
const LIGHT_ENERGY: float = 2.6
const LIGHT_RANGE: float = 30.0
const LIGHT_ANGLE: float = 38.0
## Turned right on somebody (`glare`): brighter and narrower, and whoever looks into it is dazzled a little.
const GLARE_ENERGY: float = 9.0
const GLARE_ANGLE: float = 20.0
const GLARE_SIZE: float = 2.6
const GLARE_COLOUR: Color = Color(0.55, 0.6, 0.7)
const HALO: Texture2D = preload("res://assets/sky/textures/tex_lamp_halo.png")

var light_on: bool = false

var _is_choked: bool = false
var _beam: SpotLight3D
var _glass: MeshInstance3D
var _look: CamcorderLook
var _halo: MeshInstance3D
## 0..1: how far the light is turned right on them.
var _glare: float = 0.0
var _wants_glare: bool = false


func _ready() -> void:
	top_level = true
	# Placed by his hand every frame (InteractionPose), so it is drawn where it is put.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model: CamcorderLook = MODEL.instantiate() as CamcorderLook
	model.cracked = false
	model.name = "Model"
	add_child(model)
	PsxMaterial.apply_to(model)
	_look = model
	_look.set_open(1.0)
	_beam = SpotLight3D.new()
	_beam.name = "Beam"
	_beam.position = LIGHT_AT
	_beam.light_color = Color(0.95, 0.96, 1.0)
	_beam.light_energy = LIGHT_ENERGY
	_beam.spot_range = LIGHT_RANGE
	_beam.spot_angle = LIGHT_ANGLE
	_beam.spot_attenuation = 0.7
	_beam.shadow_enabled = true
	add_child(_beam)
	_glass = _lamp_glass()
	add_child(_glass)
	set_light(light_on)


## The video light on or off (the red tally lamp shows it records).
func set_light(on: bool) -> void:
	light_on = on
	if _beam == null:
		return
	_beam.visible = on and not _is_choked
	_glass.visible = on and not _is_choked
	_look.set_recording(on)


## Every peer: its light gives out while something kills the lamps round it, and comes back with them.
func choke(on: bool) -> void:
	if on != _is_choked:
		_is_choked = on
		set_light(light_on)


## Every peer: the light is turned right on them (or not any more).
func glare(on: bool) -> void:
	_wants_glare = on
	if on and _halo == null:
		_build_halo()


func _process(delta: float) -> void:
	if not _wants_glare and _glare <= 0.0:
		return
	_glare = move_toward(_glare, 1.0 if _wants_glare else 0.0, delta * 2.2)
	_beam.light_energy = lerpf(LIGHT_ENERGY, GLARE_ENERGY, _glare)
	_beam.spot_angle = lerpf(LIGHT_ANGLE, GLARE_ANGLE, _glare)
	var eyes: Camera3D = get_viewport().get_camera_3d()
	_halo.visible = eyes != null and light_on and _glare > 0.0
	if _halo.visible:
		var at_them: float = maxf(-global_basis.z.normalized().dot((eyes.global_position - global_position).normalized()), 0.0)
		_halo.scale = Vector3.ONE * GLARE_SIZE * _glare * smoothstep(0.75, 1.0, at_them)
		_halo.visible = _halo.scale.x > 0.01


## The light in the eyes: a soft white star before the lamp.
func _build_halo() -> void:
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.disable_fog = true
	glow.albedo_texture = HALO
	glow.albedo_color = GLARE_COLOUR
	var card: QuadMesh = QuadMesh.new()
	card.material = glow
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = card
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = LIGHT_AT + Vector3(0.0, 0.0, -0.12)
	# Not in its own picture.
	_halo.layers = 1 << 1
	add_child(_halo)


## It has hit the ground: from now on it looks like `broken`, a model with the same front (-Z), its screen open and cracked.
func crack(broken: Node3D) -> void:
	if broken == null or broken.get_parent() == self:
		return
	broken.get_parent().remove_child(broken)
	broken.owner = null
	add_child(broken)
	broken.transform = Transform3D(Basis(Vector3.FORWARD, BROKEN_ROLL), Vector3.ZERO)
	_beam.position = BROKEN_LIGHT_AT
	_glass.position = BROKEN_LIGHT_AT
	broken.visible = true
	_look.visible = false


## Somebody has it in their hands: the camera itself is their item now, only its light is still this one's.
func leave_the_light() -> void:
	for part: Node in get_children():
		if part is Node3D and part != _beam:
			(part as Node3D).visible = false


## Where it films from, in the world: the lens, looking out of the front.
func lens() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, CamcorderLook.LENS)


## A small square of white on top: the lamp itself, seen from the road.
func _lamp_glass() -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.034, 0.014, 0.003)
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.95, 0.97, 1.0)
	box.material = glow
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = box
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = LIGHT_AT + Vector3(0.0, 0.0, -0.003)
	return glass
