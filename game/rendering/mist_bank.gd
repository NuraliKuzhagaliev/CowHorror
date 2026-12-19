class_name MistBank
extends Node3D
## A low bank of mist standing in one place (assets/shaders/mist_card.gdshader): one MultiMesh of soft cards, so the
## whole bank is a single draw call, and a weak cold light inside it, so that whatever comes out of it is seen as a
## dark shape against it. Cosmetic, the same on every peer (the places come from the seed).

const SHADER: Shader = preload("res://assets/shaders/mist_card.gdshader")
## The smallest and the largest card (metres).
const CARD_SIZE: Vector2 = Vector2(4.0, 7.5)
const LIGHT_COLOUR: Color = Color(0.5, 0.62, 0.85)
const LIGHT_ENERGY: float = 1.1
## Farther than this nobody can tell it from the night's own haze.
const SEEN_TO: float = 170.0

var _material: ShaderMaterial
var _light: OmniLight3D


static func create(radius: float, height: float, cards: int, seed_value: int) -> MistBank:
	var bank: MistBank = MistBank.new()
	bank.name = "MistBank"
	bank._build(radius, height, cards, seed_value)
	return bank


## 0 rolls slowly, 1 boils.
func stir(amount: float) -> void:
	_material.set_shader_parameter(&"stir", clampf(amount, 0.0, 1.0))
	_light.light_energy = LIGHT_ENERGY * (1.0 + 1.6 * clampf(amount, 0.0, 1.0))


func _build(radius: float, height: float, cards: int, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _material
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = cards
	for index: int in cards:
		var angle: float = rng.randf() * TAU
		var out: float = sqrt(rng.randf()) * radius
		var up: float = rng.randf_range(0.2, height) * (1.0 - 0.6 * out / radius)
		var size: float = rng.randf_range(CARD_SIZE.x, CARD_SIZE.y)
		var place: Transform3D = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(cos(angle) * out, up, sin(angle) * out))
		many.set_instance_transform(index, place)
		many.set_instance_custom_data(index, Color(rng.randf(), 0.0, 0.0))
	var bank: MultiMeshInstance3D = MultiMeshInstance3D.new()
	bank.name = "Cards"
	bank.multimesh = many
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	bank.visibility_range_end = SEEN_TO
	bank.custom_aabb = AABB(Vector3(-radius, -1.0, -radius), Vector3(radius, height, radius) * 2.0).grow(CARD_SIZE.y)
	add_child(bank)
	_light = OmniLight3D.new()
	_light.name = "Glow"
	_light.light_color = LIGHT_COLOUR
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = radius * 2.2
	_light.position = Vector3.UP * 1.6
	_light.light_specular = 0.0
	add_child(_light)
