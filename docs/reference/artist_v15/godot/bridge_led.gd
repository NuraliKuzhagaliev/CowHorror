@tool
extends Node
## LED-полоса моста: цвет меняется не плавно, а «рвано» — кусками по несколько сегментов,
## иногда сегмент на миг гаснет. Сегменты — объекты bridge_led_000… из .glb (по 6 м).
## cowhorror_setup.gd создаёт этот узел сам; цвета и темп можно поменять в инспекторе.

@export var segments: Array[MeshInstance3D] = []
@export var palette: Array[Color] = [Color("ff1a99"), Color("1accff"), Color("4d33ff"), Color("ffd9a0")]
@export var energy := 4.0
## Пауза между «рывками», секунды.
@export var min_step := 0.08
@export var max_step := 0.5

var _mats: Array[StandardMaterial3D] = []
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func _ready() -> void:
	_rng.randomize()
	segments.sort_custom(func(a, b): return String(a.name) < String(b.name))
	var first: Color = palette[_rng.randi() % palette.size()]
	for s in segments:
		var d := StandardMaterial3D.new()
		d.albedo_color = Color(0.08, 0.08, 0.08)
		d.emission_enabled = true
		d.emission = first
		d.emission_energy_multiplier = energy
		s.set_surface_override_material(0, d)
		_mats.append(d)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _mats.is_empty():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = _rng.randf_range(min_step, max_step)
	var c: Color = palette[_rng.randi() % palette.size()]
	var start := _rng.randi() % _mats.size()
	var run := _rng.randi_range(2, 10)
	for i in run:
		var k := start + i
		if k >= _mats.size():
			break
		_mats[k].emission = c
		_mats[k].emission_energy_multiplier = 0.0 if _rng.randf() < 0.08 else energy
