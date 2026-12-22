extends Node
## CowHorror v15: мост у заправки «садится», но не падает (локация 2). Узел BridgeCollapse создаёт cowhorror_setup.gd,
## если в куске есть event_bridge_sag (кусок моста со стороны заправки, ось поворота на опоре) и event_bridge_sag_pier.
##
## warn()     — первый игрок заехал на кусок: скрип, мелкая дрожь, сыплется крошка.
## collapse() — группа на середине: опора проседает, конец куска с грохотом ложится на дальний пролёт. До этого между
##              ними ступенька ~2,1 м (не проехать), после — можно бежать дальше. stress_hit → подними шкалу стресса.
## settle()   — вся группа на дальней стороне: ближний конец соскальзывает с опоры, мост остаётся стоять перекошенным,
##              сзади ступенька 1,7 м и невидимая стена — назад не залезть.
## auto = true — всё это само, по положению игроков (группа «players», в демо — камера). В коопе поставь auto = false
## и вызывай три метода с сервера у всех одновременно.

signal warned
signal collapse_started
signal stress_hit(amount: float)
signal landed
signal settled

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")

@export var auto := true
@export var tip_drop := 2.0             ## на сколько опускается дальний конец, м
@export var fall_time := 0.95
@export var settle_drop := 1.7          ## на сколько соскальзывает ближний конец, м
@export var roll_deg := 2.6             ## крен после окончательной посадки
@export var stress_amount := 0.85
@export var stop_traffic := true

const LEN := 42.0                       # от оси до конца куска, м
const PIER := 24.0                      # от оси до средней опоры, м

var state := 0                          # 0 — стоит, 1 — скрипит, 2 — падает, 3 — лёг, 4 — сел окончательно
var sag: Node3D
var pier: Node3D
var _sag0 := Transform3D()
var _pier_y := 0.0
var _chunks: Array[Node3D] = []
var _wall: Array[CollisionShape3D] = []
var _marks := {}
var _ang := 0.0
var _drop := 0.0
var _roll := 0.0
var _t := 0.0


func _ready() -> void:
	call_deferred("_collect")


func _collect() -> void:
	var st: Array[Node] = [get_parent()]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			st.append(c)
			var nm := String(c.name)
			if nm == "event_bridge_sag": sag = c
			elif nm.begins_with("event_bridge_sag_pier"): pier = c
			elif nm.begins_with("bridge_fall_chunk_"): _chunks.append(c)
			elif nm.begins_with("bridge_back_wall"):
				if c is CollisionShape3D: _wall.append(c)
				for s in c.find_children("*", "CollisionShape3D", true, false): _wall.append(s)
			elif nm in ["trigger_bridge_warn", "trigger_bridge_collapse", "trigger_bridge_settle", "marker_bridge_tip"]:
				_marks[nm] = c
	if sag:
		_sag0 = sag.transform
	if pier:
		_pier_y = pier.position.y
	for w in _wall:
		w.disabled = true


func warn() -> void:
	if state != 0 or sag == null:
		return
	state = 1
	Fx.sound(self, "bridge_creak", sag.global_position, 2.0)
	Fx.shake(self, 0.06, 3.0, sag.global_position)
	_crumble(2)
	warned.emit()


func collapse() -> void:
	if state >= 2 or sag == null:
		return
	state = 2
	collapse_started.emit()
	if stop_traffic:
		get_tree().call_group("cowhorror_traffic", "clear_traffic")
	var pp := pier.global_position if pier else sag.global_position
	Fx.sound(self, "bridge_creak", pp, 4.0)
	Fx.shake(self, 0.16, 0.9, pp)
	await get_tree().create_timer(0.7).timeout           # полсекунды ужаса: сначала звук и дрожь
	Fx.sound(self, "bridge_crash", pp, 6.0, 250.0)
	stress_hit.emit(stress_amount)
	_crumble(99)
	var a := asin(tip_drop / LEN)
	var tw := create_tween()
	tw.tween_method(_set_ang, 0.0, a, fall_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Fx.shake(self, 0.6, 1.8, pp)
	Fx.dust(self, _tip(), 2.2, 34)
	Fx.dust(self, sag.global_transform * Vector3(0, 0.5, PIER), 4.0, 30)
	_sparks(_tip())
	tw = create_tween()                                   # отскок при ударе о дальний пролёт
	tw.tween_method(_set_ang, a, a * 0.93, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(_set_ang, a * 0.93, a, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	state = 3
	landed.emit()


func settle() -> void:
	if state != 3:
		return
	state = 4
	var at := sag.global_position
	Fx.sound(self, "bridge_crash", at, 4.0, 250.0)
	var a1 := asin((tip_drop - settle_drop) / LEN)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(_set_drop, 0.0, settle_drop, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(_set_ang, _ang, a1, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(_set_roll, 0.0, deg_to_rad(roll_deg), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Fx.shake(self, 0.4, 1.5, at, 90.0)
	Fx.dust(self, at, 4.5, 40)
	Fx.dust(self, _tip(), 2.0, 18)
	for w in _wall:
		w.disabled = false
	settled.emit()


func _set_ang(v: float) -> void:
	_ang = v; _apply()


func _set_drop(v: float) -> void:
	_drop = v; _apply()


func _set_roll(v: float) -> void:
	_roll = v; _apply()


func _apply() -> void:
	# поворот вокруг опоры: конец куска (+Z узла) вниз; крен вокруг продольной оси; сдвиг вниз
	sag.transform = Transform3D(_sag0.basis * Basis(Vector3.RIGHT, _ang) * Basis(Vector3.BACK, _roll),
			_sag0.origin + Vector3(0, -_drop, 0))
	if pier:
		pier.position.y = _pier_y - _drop - sin(_ang) * PIER


func _tip() -> Vector3:
	if _marks.has("marker_bridge_tip"):
		var m := _marks["marker_bridge_tip"] as Node3D
		return Vector3(m.global_position.x, (sag.global_transform * Vector3(0, 0.5, LEN)).y, m.global_position.z)
	return sag.global_transform * Vector3(0, 0.5, LEN)


func _physics_process(dt: float) -> void:
	if not auto or sag == null or state >= 4:
		return
	_t += dt
	if state == 1 and fmod(_t, 2.4) < dt:
		Fx.shake(self, 0.05, 1.2, sag.global_position)     # пока едут — вздрагивает
	if state == 0 and _passed("trigger_bridge_warn", false):
		warn()
	elif state == 1 and _passed("trigger_bridge_collapse", false):
		collapse()
	elif state == 3 and _passed("trigger_bridge_settle", true):
		settle()


## Прошли ли метку (вдоль моста, в коридоре настила): any — хоть один игрок, all — все.
func _passed(mark: String, all: bool) -> bool:
	if not _marks.has(mark):
		return false
	var m := _marks[mark] as Node3D
	var n := 0
	var ps := Fx.players(self)
	for p in ps:
		var l := _sag0_global().affine_inverse() * p.global_position
		var lm := _sag0_global().affine_inverse() * m.global_position
		if l.z > lm.z and l.z < lm.z + 45.0 and absf(l.x) < 7.0 and absf(l.y) < 8.0:
			n += 1
		elif all and l.z > lm.z + 45.0:
			n += 1
	return n == ps.size() if all else n > 0


func _sag0_global() -> Transform3D:
	return (sag.get_parent() as Node3D).global_transform * _sag0


func _crumble(count: int) -> void:
	for i in mini(count, _chunks.size()):
		var c := _chunks.pop_back() as Node3D
		var p := c.global_position
		var tw := c.create_tween().set_parallel(true)
		var d := i * 0.12
		tw.tween_property(c, "global_position", p + Vector3(0, -15.0, 0), 1.7).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "rotation", c.rotation + Vector3(2.0 + i, 0.4, 1.3), 1.7).set_delay(d)
		tw.chain().tween_callback(c.hide)


func _sparks(at: Vector3) -> void:
	var s := CPUParticles3D.new()
	s.one_shot = true; s.amount = 40; s.lifetime = 0.9; s.explosiveness = 0.9
	s.direction = Vector3.UP; s.spread = 80.0; s.initial_velocity_min = 2.0; s.initial_velocity_max = 7.0
	var b := BoxMesh.new(); b.size = Vector3(0.025, 0.025, 0.025)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.72, 0.3)
	b.material = m; s.mesh = b
	add_child(s); s.global_position = at; s.emitting = true
	get_tree().create_timer(2.0).timeout.connect(s.queue_free)
