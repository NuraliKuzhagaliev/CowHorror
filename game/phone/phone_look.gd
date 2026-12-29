class_name PhoneLook
extends Node3D
## The phone M2 as it is seen: four cases, one for each hero, with a live screen, keys that go in, and the lamp.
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
## A key goes in as deep as the case, no deeper: the case would cover it. The middle of the joystick goes deeper, its edge
## leans (radians) and slides a little.
const PRESS_DEPTH: float = 0.0010
const JOY_DEPTH: float = 0.0015
const JOY_LEAN: float = 0.34
const JOY_SLIDES: float = 0.0006
## How the case nods towards a key: for each metre the key is off its middle (radians a second), and how it is pushed back.
const MIDDLE: Vector2 = Vector2(0.0, 0.05)
const NOD: Vector3 = Vector3(-26.0, 34.0, -5.0)
const JOY_REACH: float = 0.012
const PUSHED: float = -0.085
## Half the size of a key, and how far from its middle the joystick is pressed and leant (metres): for the cursor.
const KEY_HALF: Vector2 = Vector2(0.0063, 0.0028)
const JOY_MIDDLE: float = 0.0026
const JOY_EDGE: float = 0.0066
## The height of the keys over the middle of the case: the cursor points at this plane.
const KEYS_AT: float = 0.0105
const LENS_GLOW: float = 4.0
const KEY_NODES: Dictionary[StringName, String] = {
	&"star": "key_s", &"hash": "key_h", &"soft_l": "key_soft_l", &"soft_r": "key_soft_r", &"call": "key_call", &"end": "key_end",
}
const JOYSTICK: String = "key_joy"
const JOY_WAYS: Dictionary[StringName, Vector2] = {
	&"up": Vector2(0.0, 1.0), &"down": Vector2(0.0, -1.0), &"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"ok": Vector2.ZERO,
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
## Its keys, and the nod of the case under them.
var keys: LivingKeys = LivingKeys.new()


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
		remove_child(_body)
		_body.free()
	_case = case
	_body = CASES[case].instantiate() as Node3D
	_body.name = "Case"
	add_child(_body)
	(_body.find_child("phone_screen", true, false) as MeshInstance3D).material_override = _glass
	_build_keys()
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


func _build_keys() -> void:
	keys = LivingKeys.new()
	for key: StringName in PhoneUi.KEYS:
		var way: Vector2 = JOY_WAYS.get(key, Vector2.ZERO)
		var is_joystick: bool = JOY_WAYS.has(key)
		var node: MeshInstance3D = _body.find_child(JOYSTICK if is_joystick else KEY_NODES.get(key, "key_" + String(key)), true, false) as MeshInstance3D
		if node == null:
			continue
		var travel: Vector3 = Vector3(way.x, way.y, 0.0) * JOY_SLIDES
		if way == Vector2.ZERO:
			travel.z = -JOY_DEPTH if is_joystick else -PRESS_DEPTH
		var off: Vector2 = Vector2(node.position.x, node.position.y) - MIDDLE + way * JOY_REACH
		keys.add(key, node, travel, Vector3(-way.y, way.x, 0.0) * JOY_LEAN, Vector3(off.y, off.x, off.x) * NOD, PUSHED)


func _process(delta: float) -> void:
	if keys.tick(delta):
		_body.transform = nod()


## How the case has nodded under a key (its place in this node).
func nod() -> Transform3D:
	return Transform3D(Basis.from_euler(keys.turn), Vector3(0.0, 0.0, keys.push))


## The key at a point of the plane of the keys (x, y in the model, metres), or &"".
func key_at(point: Vector2) -> StringName:
	for key: StringName in PhoneUi.KEYS:
		var rest: Vector3 = keys.rest_of(key)
		if not rest.is_finite():
			continue
		var off: Vector2 = point - Vector2(rest.x, rest.y)
		if JOY_WAYS.has(key):
			if off.length() < JOY_MIDDLE:
				return &"ok"
			if off.length() < JOY_EDGE:
				if absf(off.x) > absf(off.y):
					return &"right" if off.x > 0.0 else &"left"
				return &"up" if off.y > 0.0 else &"down"
		elif absf(off.x) < KEY_HALF.x and absf(off.y) < KEY_HALF.y:
			return key
	return &""
