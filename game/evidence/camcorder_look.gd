class_name CamcorderLook
extends Node3D
## The camcorder OPTIKA DV-30 as it is seen: the flip screen that opens, the cross of keys beside it, the lamps, the cracks.
## The keys on its side (PLAY, DISP, EDIT, MENU) are only there to be seen. It is whole while Arman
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
## The keys beside the flip screen: up, down, left, right, the middle and back. How deep one goes in, how the case nods for
## it (radians a second), and the colour it lights up in.
const KEYS: Array[StringName] = [&"up", &"down", &"left", &"right", &"ok", &"back"]
const WAYS: Dictionary[StringName, Vector2] = {
	&"up": Vector2(0.0, 1.0), &"down": Vector2(0.0, -1.0), &"left": Vector2(-1.0, 0.0), &"right": Vector2(1.0, 0.0),
}
const KEY_DEPTH: Vector3 = Vector3(-0.0014, 0.0, 0.0)
const KEY_NOD: float = 0.42
const KEY_NODS_ALL: Vector3 = Vector3(-0.12, -0.35, 0.0)
const KEY_PUSH: float = -0.05
const KEY_COLOUR: Color = Color(1.0, 0.52, 0.16)
const KEY_FLASH: float = 0.5
## What the open screen throws on the faces before it.
const FACE_LIGHT: Color = Color(0.64, 0.79, 1.0)
const FACE_REACH: float = 1.5
## It leaves the glass here, thrown up and back (degrees from square to the glass) in a wide cone (degrees off its middle):
## faces round it are lit from below, chests and the ground hardly.
const FACE_AT: Vector3 = Vector3(-0.059, 0.037, -0.01)
const FACE_TIP: float = 52.0
const FACE_CONE: float = 84.0
const FACE_EDGE: float = 0.15
## So little of it is lost on the way: the far faces are as light as the near one.
const FACE_LOSS: float = 0.2
## Before one's own eyes it lights the case and the keys beside it instead, a little.
const CASE_LIGHT: float = 0.4
const CASE_REACH: float = 0.6
const CASE_AT: Vector3 = Vector3(-0.059, 0.037, 0.075)

@export var cracked: bool = true:
	set(value):
		cracked = value
		if is_node_ready():
			_dress()

var keys: LivingKeys = LivingKeys.new(KEY_COLOUR, KEY_FLASH)

var _faces: SpotLight3D
var _case: OmniLight3D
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
	for key: StringName in KEYS:
		var way: Vector2 = WAYS.get(key, Vector2.ZERO)
		var nods: Vector3 = Vector3(-way.y, way.x, 0.0) * KEY_NOD + KEY_NODS_ALL
		keys.add(key, find_child("cam_key_" + key, true, false) as MeshInstance3D, KEY_DEPTH, Vector3.ZERO, nods, KEY_PUSH)
	_dress()


func _process(delta: float) -> void:
	if keys.tick(delta):
		(get_child(0) as Node3D).transform = nod()


## How the case has nodded under a key (the place of the model in this node).
func nod() -> Transform3D:
	return Transform3D(Basis.from_euler(keys.turn), Vector3(0.0, 0.0, keys.push))


## The screen lights the faces round it, so strongly (0: it does not).
func light_faces(energy: float) -> void:
	if _faces == null:
		if energy <= 0.0:
			return
		_faces = SpotLight3D.new()
		_faces.name = "FaceLight"
		_faces.light_color = FACE_LIGHT
		_faces.spot_range = FACE_REACH
		_faces.spot_attenuation = FACE_LOSS
		_faces.spot_angle = FACE_CONE
		_faces.spot_angle_attenuation = FACE_EDGE
		_faces.shadow_enabled = false
		_faces.light_specular = 0.0
		_faces.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(FACE_TIP), PI, 0.0)), FACE_AT)
		_faces.add_to_group(RoomLight.CARRIED)
		add_child(_faces)
	_faces.light_energy = energy
	_faces.visible = energy > 0.0


## Before one's own eyes: so much (0..1) of the light on the case and its keys.
func light_case(share: float) -> void:
	if _case == null:
		if share <= 0.0:
			return
		_case = OmniLight3D.new()
		_case.name = "CaseLight"
		_case.light_color = FACE_LIGHT
		_case.omni_range = CASE_REACH
		_case.omni_attenuation = 0.7
		_case.light_specular = 0.0
		_case.shadow_enabled = false
		_case.position = CASE_AT
		_case.add_to_group(RoomLight.CARRIED)
		add_child(_case)
	_case.light_energy = CASE_LIGHT * share
	_case.visible = share > 0.0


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
		OwnPaint.give(mesh, 0, own)
	_glass.set_shader_parameter(&"crack_tex", load(TEXTURES % "tex_cam_crack") as Texture2D)
	_glass.set_shader_parameter(&"crack", 1.0 if cracked else 0.0)
	crack_in_its_corner(_glass)


## The glass of the flip screen is cracked in its lower right corner, beside what it shows and not across it: the same in the hand and
## in the full picture over it (CameraMenu).
static func crack_in_its_corner(glass: ShaderMaterial) -> void:
	glass.set_shader_parameter(&"hit_in_texture", Vector2(0.867, 0.833))
	glass.set_shader_parameter(&"hit_at", Vector2(0.975, 0.965))
	glass.set_shader_parameter(&"reach", 0.17)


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
