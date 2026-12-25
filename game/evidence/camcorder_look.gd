class_name CamcorderLook
extends Node3D
## The camcorder OPTIKA DV-30 as it is seen: the flip screen that opens, the lamps, the cracks. It is whole while Arman
## films with it; the one that fell behind the tree is cracked (glass, cover, lens). Root of camcorder_model.tscn.

const TEXTURES: String = "res://assets/items/textures/%s.png"
const LCD: Shader = preload("res://assets/shaders/lcd.gdshader")
const HINGE: float = deg_to_rad(-93.0)
## The front of the lens in the model (its front is -Z).
const LENS: Vector3 = Vector3(0.002, 0.038, -0.072)
## The glass of the open flip screen in the model: its middle and its size (metres). It faces +Z.
const SCREEN_AT: Vector3 = Vector3(-0.059, 0.037, -0.0276)
const SCREEN_SIZE: Vector2 = Vector2(0.052, 0.039)
## Pieces that hang or bend: no hand closes on them, they do not count for how it is held.
const LOOSE: Array[StringName] = [&"cam_lanyard", &"cam_strap"]
const LAMP_GLOW: float = 4.0

@export var cracked: bool = true:
	set(value):
		cracked = value
		if is_node_ready():
			_dress()

var _lid: Node3D
var _glass: ShaderMaterial
var _rec: StandardMaterial3D
var _infrared: StandardMaterial3D


func _ready() -> void:
	_lid = find_child("cam_lcd", true, false) as Node3D
	_glass = ShaderMaterial.new()
	_glass.shader = LCD
	_glass.set_shader_parameter(&"backlight", 0.0)
	(find_child("cam_lcd_screen", true, false) as MeshInstance3D).material_override = _glass
	_rec = _lamp("cam_rec_lamp")
	_infrared = _lamp("cam_ir_lamp")
	_dress()


## Its own materials are taken off before the meshes go: the renderer asks a mesh that is freed for them once more.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_surface_override_material(0, null)


## The look inside this node (an item, somebody's hand), or null.
static func inside(node: Node) -> CamcorderLook:
	if node == null:
		return null
	for child: Node in node.find_children("*", "Node3D", true, false):
		if child is CamcorderLook:
			return child as CamcorderLook
	return null


func _lamp(piece: String) -> StandardMaterial3D:
	var mesh: MeshInstance3D = find_child(piece, true, false) as MeshInstance3D
	var own: StandardMaterial3D = (mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	own.emission_enabled = true
	own.emission_energy_multiplier = 0.0
	mesh.material_override = own
	return own


## Whole or broken: the body, the lens, the glass of the flip screen.
func _dress() -> void:
	var suffix: String = "_cracked" if cracked else ""
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var source: StandardMaterial3D = mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if source == null or mesh.material_override != null:
			continue
		var picture: String = {"mat_cam_body": "tex_cam_body", "mat_cam_lens": "tex_cam_lens"}.get(source.resource_name, "")
		if picture == "":
			continue
		var own: StandardMaterial3D = source.duplicate() as StandardMaterial3D
		own.albedo_texture = load(TEXTURES % (picture + suffix)) as Texture2D
		own.emission_enabled = false
		mesh.set_surface_override_material(0, own)
	_glass.set_shader_parameter(&"crack_tex", load(TEXTURES % "tex_cam_crack") as Texture2D)
	_glass.set_shader_parameter(&"crack", 1.0 if cracked else 0.0)


## 0 the flip screen is shut, 1 it stands open; it lights up on the way.
func set_open(amount: float) -> void:
	_lid.rotation.y = HINGE * smoothstep(0.0, 1.0, clampf(amount / 0.85, 0.0, 1.0))
	_glass.set_shader_parameter(&"backlight", smoothstep(0.30, 0.62, amount))


## What the flip screen shows (a live picture is lifted a little out of the dark).
func set_picture(picture: Texture2D, pixels: Vector2, is_live: bool) -> void:
	_glass.set_shader_parameter(&"screen", picture)
	_glass.set_shader_parameter(&"pixels", pixels)
	_glass.set_shader_parameter(&"gamma", 0.8 if is_live else 1.0)


## The red lamp: it records.
func set_recording(on: bool) -> void:
	_rec.emission_energy_multiplier = LAMP_GLOW if on else 0.0


## The infrared lamp: NightShot is on.
func set_night(on: bool) -> void:
	_infrared.emission_energy_multiplier = 1.5 if on else 0.0
