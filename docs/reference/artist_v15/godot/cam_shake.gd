extends Node
## CowHorror v15: тряска текущей камеры через h_offset/v_offset (саму камеру и игрока не двигает).
## Складывается с тряской от стресса (stress_fx.gd). Создаётся сама из fx_util.gd: Fx.shake(self, 0.3, 1.5).

var _items: Array = []       # [сила, длительность, прошло]
var _t := 0.0
var _cam: Camera3D
var _base := Vector2.ZERO
var _last := Vector2.INF


func _init() -> void:
	process_priority = 1000


func add(strength: float, sec: float) -> void:
	_items.append([strength, maxf(sec, 0.05), 0.0])


func _process(dt: float) -> void:
	_t += dt
	var k := 0.0
	for it in _items:
		it[2] += dt
		k += it[0] * pow(maxf(0.0, 1.0 - it[2] / it[1]), 1.5)
	_items = _items.filter(func(it): return it[2] < it[1])
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cur := Vector2(cam.h_offset, cam.v_offset)
	if cam != _cam:
		if is_instance_valid(_cam) and _last != Vector2.INF:
			_cam.h_offset = _base.x; _cam.v_offset = _base.y
		_cam = cam; _base = cur
	elif cur != _last:
		_base = cur                      # кто-то (стресс) выставил своё — прибавляем к нему
	if k <= 0.0:
		if cur == _last and cur != _base:
			cam.h_offset = _base.x; cam.v_offset = _base.y
		_last = Vector2(cam.h_offset, cam.v_offset)
		return
	k = minf(k, 0.8)
	var o := Vector2(sin(_t * 41.0) * 0.6 + sin(_t * 67.0) * 0.4, cos(_t * 53.0) * 0.6 + sin(_t * 31.0) * 0.4) * k * 0.35
	cam.h_offset = _base.x + o.x
	cam.v_offset = _base.y + o.y
	_last = Vector2(cam.h_offset, cam.v_offset)
