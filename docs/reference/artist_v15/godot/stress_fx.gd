extends CanvasLayer
## CowHorror v8.1: шкала стресса/страха (глава 1, после того как Арман ушёл за дерево) — визуальная часть.
## Добавь узел в сцену игрока, укажи camera. Игровая логика сама решает, когда пугать:
##   add_stress(0.35)  — мычание коровы после просмотра записи на камере Армана (шкала растёт, но не до предела);
##   add_stress(0.02)  — каждую секунду в темноте без фонарика и т. п.
## Что видно: от 0,3 — лёгкая тряска и муть в глазах; от 0,7 — персонажа «штормит», пульс по краям экрана.
## Если стресс держится на 1,0 дольше fatal_time — сигнал heart_attack (смерть от инфаркта решает игра).
## Сам по себе стресс медленно спадает (calm_rate в секунду), когда не пугают.

signal stress_changed(value: float)
signal stress_peak
signal heart_attack

@export var camera: Camera3D
@export var calm_rate := 0.03
@export var fatal_time := 4.0
@export var shake_strength := 0.035

var stress := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _at_max := 0.0
var _beat := 0.0
var _t := 0.0
var _dead := false


func _ready() -> void:
	layer = 50
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://cowhorror_assets/godot/stress_screen.gdshader")
	_rect.material = _mat
	add_child(_rect)


func add_stress(v: float) -> void:
	set_stress(stress + v)


func set_stress(v: float) -> void:
	var old := stress
	stress = clamp(v, 0.0, 1.0)
	if stress >= 1.0 and old < 1.0:
		stress_peak.emit()
	stress_changed.emit(stress)


func _process(delta: float) -> void:
	_t += delta
	if stress < 1.0:
		stress = max(0.0, stress - calm_rate * delta)
		_at_max = 0.0
	else:
		_at_max += delta
		if _at_max >= fatal_time and not _dead:
			_dead = true
			heart_attack.emit()
	# сердцебиение: чаще при стрессе
	var bpm: float = lerp(70.0, 170.0, stress)
	_beat = fmod(_beat + delta * bpm / 60.0, 1.0)
	var pulse: float = exp(-_beat * 9.0) + 0.6 * exp(-abs(_beat - 0.22) * 14.0)
	_mat.set_shader_parameter("stress", stress)
	_mat.set_shader_parameter("pulse", clamp(pulse, 0.0, 1.0))
	_rect.visible = stress > 0.01
	if camera:
		var k: float = smoothstep(0.3, 1.0, stress) * shake_strength
		camera.h_offset = (sin(_t * 23.0) * 0.6 + sin(_t * 37.0) * 0.4) * k
		camera.v_offset = (cos(_t * 19.0) * 0.6 + sin(_t * 41.0) * 0.4) * k
