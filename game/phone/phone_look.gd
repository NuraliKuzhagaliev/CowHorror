class_name PhoneLook
extends Node3D
## The phone TELKO M2 as it is seen: four cases, one for each hero, with a live screen, keys that go in, and the lamp.
## It stands upright: the keys and the screen look at its owner (+Z), the lamp on its back away from them. Root of
## data/models/phone.tscn.

const CASES: Dictionary[StringName, PackedScene] = {
	&"f1": preload("res://assets/items/models/item_phone_f1.glb"), &"f2": preload("res://assets/items/models/item_phone_f2.glb"),
	&"m1": preload("res://assets/items/models/item_phone_m1.glb"), &"m2": preload("res://assets/items/models/item_phone_m2.glb"),
}
const LCD: Shader = preload("res://assets/shaders/lcd.gdshader")
const HALO: Shader = preload("res://assets/shaders/torch_halo.gdshader")
## Where the lamp is: on the "back", like the flash of later phones, or on the "top" edge. The models have both.
const TORCH_AT: String = "back"
## The glass in the model: its middle and size (metres).
const SCREEN_AT: Vector3 = Vector3(0.0, 0.0674, 0.0097)
const SCREEN_SIZE: Vector2 = Vector2(0.031, 0.0388)
## The trinket hangs: it does not count for how the phone is held.
const LOOSE: String = "charm_*"
const HALO_NAME: StringName = &"Halo"
const HALO_SIZE: float = 0.09
const HALO_POWER: float = 0.8
## What the lit screen gives the hand and the face behind it.
const GLOW_ENERGY: float = 0.35
const GLOW_REACH: float = 0.6
## On the viewer's own fingers the same light is close and in the way of the eyes: this much of it.
const OWN_GLOW: float = 0.3
const PRESS_DEPTH: float = 0.0009
const PRESS_SECONDS: float = 0.12
const LENS_GLOW: float = 4.0
const KEY_NODES: Dictionary[StringName, String] = {
	&"star": "key_s", &"hash": "key_h", &"soft_l": "key_soft_l", &"soft_r": "key_soft_r", &"call": "key_call", &"end": "key_end",
	&"up": "key_joy", &"down": "key_joy", &"left": "key_joy", &"right": "key_joy", &"ok": "key_joy",
}

## In the viewer's own hand: no glow round the lamp on its back, which only others can see, and a weaker screen light.
var is_own: bool = false:
	set(value):
		is_own = value
		_glow.light_energy = GLOW_ENERGY * (OWN_GLOW if value else 1.0)
var _case: StringName = &""
var _body: Node3D
var _glass: ShaderMaterial = ShaderMaterial.new()
var _lens: StandardMaterial3D
var _halo: MeshInstance3D
var _glow: OmniLight3D = OmniLight3D.new()
var _presses: Dictionary[Node3D, Tween] = {}


func _init() -> void:
	_glass.shader = LCD
	_glow.name = "ScreenLight"
	_glow.light_color = Color(0.72, 0.82, 1.0)
	_glow.light_energy = GLOW_ENERGY
	_glow.omni_range = GLOW_REACH
	_glow.position = SCREEN_AT + Vector3(0.0, 0.0, 0.07)
	add_child(_glow)
	dress(PhoneBook.CASES[0])


## The look inside this node (an item, a hand's thing), or null.
static func inside(node: Node) -> PhoneLook:
	if node is PhoneLook:
		return node as PhoneLook
	for child: Node in node.find_children("*", "Node3D", true, false) if node != null else []:
		if child is PhoneLook:
			return child as PhoneLook
	return null


static func case_of(character: int) -> StringName:
	return PhoneBook.CASES[character] if character >= 0 and character < PhoneBook.CASES.size() else PhoneBook.CASES[0]


func dress(case: StringName) -> void:
	if case == _case or not CASES.has(case):
		return
	if _body != null:
		_presses.clear()
		remove_child(_body)
		_body.free()
	_case = case
	_body = CASES[case].instantiate() as Node3D
	_body.name = "Case"
	add_child(_body)
	(_body.find_child("phone_screen", true, false) as MeshInstance3D).material_override = _glass
	_build_lamp()
	set_lamp(false)
	rest()


func _build_lamp() -> void:
	var lens: MeshInstance3D = _body.find_child("phone_%s_lens" % ("back" if TORCH_AT == "back" else "torch"), true, false) as MeshInstance3D
	_lens = (lens.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_lens.emission_enabled = true
	_lens.emission = Color(0.8, 0.9, 1.0)
	lens.material_override = _lens
	_halo = MeshInstance3D.new()
	_halo.name = HALO_NAME
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * HALO_SIZE
	_halo.mesh = quad
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = HALO
	glow.set_shader_parameter(&"power", HALO_POWER)
	_halo.material_override = glow
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = lamp_at()
	_body.add_child(_halo)


## Where the lamp is in the model.
func lamp_at() -> Vector3:
	return (_body.find_child("phone_%s_anchor" % ("back" if TORCH_AT == "back" else "torch"), true, false) as Node3D).position


func set_lamp(on: bool) -> void:
	_lens.emission_energy_multiplier = LENS_GLOW if on else 0.0
	_halo.visible = on and not is_own


## What its screen shows; it is lit.
func set_picture(picture: Texture2D) -> void:
	_glass.set_shader_parameter(&"screen", picture)
	_glass.set_shader_parameter(&"backlight", 1.0)


## Nobody uses it (a friend's phone, one that lies about): the wallpaper of its owner, half lit.
func rest() -> void:
	var paper: Image = PhoneUi.WALLPAPERS.get_image()
	var owner_number: int = maxi(PhoneBook.CASES.find(_case), 0)
	var size_px: Vector2i = PhoneUi.SIZE
	_glass.set_shader_parameter(&"screen", ImageTexture.create_from_image(paper.get_region(Rect2i(Vector2i(PhoneMemory.PAPERS[owner_number] * size_px.x, 0), size_px))))
	_glass.set_shader_parameter(&"pixels", Vector2(size_px))
	_glass.set_shader_parameter(&"backlight", 0.6)


## The key goes in and comes out again.
func press(key: StringName) -> void:
	var node: Node3D = _body.find_child(KEY_NODES.get(key, "key_" + String(key)), true, false) as Node3D
	if node == null or not is_inside_tree():
		return
	if _presses.has(node):
		_presses[node].kill()
		node.position.z = node.get_meta(&"rest_z")
	node.set_meta(&"rest_z", node.position.z)
	var tween: Tween = node.create_tween()
	tween.tween_property(node, ^"position:z", node.position.z - PRESS_DEPTH, PRESS_SECONDS * 0.35)
	tween.tween_property(node, ^"position:z", node.position.z, PRESS_SECONDS * 0.65)
	tween.finished.connect(func() -> void: _presses.erase(node))
	_presses[node] = tween
