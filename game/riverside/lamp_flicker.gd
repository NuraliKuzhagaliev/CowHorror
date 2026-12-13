class_name LampFlicker
extends Light3D
## A broken street lamp: short ragged flashes and long dark gaps. The lamp shade (surface 1 of
## its mesh, emissive) goes dark with the light.

@export var lamp_mesh: MeshInstance3D
## The share of the time the lamp is lit.
@export_range(0.0, 1.0) var on_chance: float = 0.55

var _base: float = 0.0
var _left: float = 0.0
var _shade: StandardMaterial3D
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_base = light_energy
	_random.randomize()
	if lamp_mesh != null and lamp_mesh.mesh != null and lamp_mesh.mesh.get_surface_count() > 1:
		var source: StandardMaterial3D = lamp_mesh.get_active_material(1) as StandardMaterial3D
		if source != null:
			_shade = source.duplicate() as StandardMaterial3D
			lamp_mesh.set_surface_override_material(1, _shade)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var lit: bool = _random.randf() < on_chance
	_left = _random.randf_range(0.03, 0.12) if _random.randf() < 0.7 else _random.randf_range(0.4, 2.0)
	light_energy = _base * (_random.randf_range(0.6, 1.0) if lit else 0.0)
	if _shade != null:
		_shade.emission_energy_multiplier = 1.0 if lit else 0.05
