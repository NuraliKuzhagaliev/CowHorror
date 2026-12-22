@tool
extends Light3D
## Мигание фонаря: короткие рваные вспышки и долгие провалы. Плафон гаснет вместе со светом.
## В редакторе не мигает — только в игре.

@export var lamp_mesh: MeshInstance3D
## Доля времени, когда лампа горит.
@export_range(0.0, 1.0) var on_chance := 0.55

var _base := 0.0
var _t := 0.0
var _mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_base = light_energy
	_rng.randomize()
	if lamp_mesh and lamp_mesh.mesh and lamp_mesh.mesh.get_surface_count() > 1:
		var m := lamp_mesh.get_active_material(1)  # поверхность 1 — плафон (emissive)
		if m is StandardMaterial3D:
			_mat = (m as StandardMaterial3D).duplicate()
			lamp_mesh.set_surface_override_material(1, _mat)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t -= delta
	if _t > 0.0:
		return
	var on := _rng.randf() < on_chance
	_t = _rng.randf_range(0.03, 0.12) if _rng.randf() < 0.7 else _rng.randf_range(0.4, 2.0)
	light_energy = _base * (_rng.randf_range(0.6, 1.0) if on else 0.0)
	if _mat:
		_mat.emission_energy_multiplier = 1.0 if on else 0.05
