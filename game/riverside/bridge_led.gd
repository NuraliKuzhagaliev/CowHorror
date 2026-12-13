class_name BridgeLed
extends Node
## The LED strip on the bridge: the colour changes in ragged chunks of a few segments, and now
## and then one segment goes dark for a moment. The segments are the bridge_led_000... meshes.

@export var segments: Array[MeshInstance3D] = []
@export var palette: Array[Color] = [Color("ff1a99"), Color("1accff"), Color("4d33ff"), Color("ffd9a0")]
@export var energy: float = 4.0
## Pause between jerks, seconds.
@export var min_step: float = 0.08
@export var max_step: float = 0.5

var _materials: Array[StandardMaterial3D] = []
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _left: float = 0.0


func _ready() -> void:
	_random.randomize()
	segments.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return String(a.name) < String(b.name))
	var first: Color = palette[_random.randi() % palette.size()]
	for segment: MeshInstance3D in segments:
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(0.08, 0.08, 0.08)
		material.emission_enabled = true
		material.emission = first
		material.emission_energy_multiplier = energy
		segment.set_surface_override_material(0, material)
		_materials.append(material)


func _process(delta: float) -> void:
	if _materials.is_empty():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = _random.randf_range(min_step, max_step)
	var colour: Color = palette[_random.randi() % palette.size()]
	var start: int = _random.randi() % _materials.size()
	var run: int = _random.randi_range(2, 10)
	for step: int in run:
		var index: int = start + step
		if index >= _materials.size():
			break
		_materials[index].emission = colour
		_materials[index].emission_energy_multiplier = 0.0 if _random.randf() < 0.08 else energy
