extends Node3D
## CowHorror: ворота гаража на ферме — таран пикапом. Узел GateRam создаёт cowhorror_setup.gd, если в сцене есть
## gate_leaf_L_s0 / gate_leaf_R_s0 (farm_capture.py). Ворота заперты снаружи цепью, с первого раза не выбить:
## каждый удар — створки сильнее смяты (s0 → s1 → s2), на hits_needed-м ударе цепь рвётся и створки распахиваются.
## Первый же удар — громкий: сигнал gate_hit(1) — тут фермер бежит к гаражу.
## Удар засчитывается, когда в датчик перед воротами въезжает тело (VehicleBody3D/RigidBody3D/CharacterBody3D)
## быстрее min_speed. Можно звать ram() и вручную.

signal gate_hit(stage: int)
signal gate_broken

@export var hits_needed := 3
@export var min_speed := 2.5
@export var open_deg := 80.0

var stage := 0
var broken := false
var _leaves := {}            # "L"/"R" → {s0, s1, s2, mesh0}
var _chain: Node3D
var _chain_broken: Node3D
var _cool := 0.0


func setup_from(root: Node) -> void:
	for side in ["L", "R"]:
		var s0 := _find(root, "gate_leaf_%s_s0" % side) as Node3D
		if s0 == null:
			continue
		var d := {"s0": s0, "s1": _find(s0, "gate_leaf_%s_s1" % side), "s2": _find(s0, "gate_leaf_%s_s2" % side)}
		if s0 is MeshInstance3D:
			d["mesh0"] = (s0 as MeshInstance3D).mesh
		for k in ["s1", "s2"]:
			if d[k]:
				(d[k] as Node3D).visible = false
		_leaves[side] = d
	_chain = _find(root, "farm_garage_gate_chain") as Node3D
	_chain_broken = _find(root, "farm_garage_gate_chain_broken") as Node3D
	if _chain_broken:
		_chain_broken.visible = false
	if _leaves.size() == 2:
		var a: Vector3 = (_leaves["L"]["s0"] as Node3D).global_position
		var b: Vector3 = (_leaves["R"]["s0"] as Node3D).global_position
		var c := (a + b) * 0.5
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.4, 2.4, a.distance_to(b) + 0.4)
		cs.shape = bs
		area.add_child(cs)
		add_child(area)
		area.global_position = c + Vector3(-0.8, 1.2, 0.0)          # внутри гаража перед створками
		area.body_entered.connect(_on_body)


func _process(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)


func _on_body(b: Node3D) -> void:
	var v := Vector3.ZERO
	if b is RigidBody3D:
		v = (b as RigidBody3D).linear_velocity
	elif b is CharacterBody3D:
		v = (b as CharacterBody3D).velocity
	if v.length() >= min_speed:
		ram(v.length())


func ram(_speed := 5.0) -> void:
	if broken or _cool > 0.0:
		return
	_cool = 0.8
	stage += 1
	gate_hit.emit(stage)
	if stage >= hits_needed:
		_break()
		return
	for side in _leaves:
		var d: Dictionary = _leaves[side]
		var s0: Node3D = d["s0"]
		if s0 is MeshInstance3D:
			(s0 as MeshInstance3D).mesh = null                  # дети (s1/s2) остаются видимыми
		for k in ["s1", "s2"]:
			if d[k]:
				(d[k] as Node3D).visible = (k == "s%d" % mini(stage, 2))
		var base := s0.rotation.y
		var dir := -1.0 if side == "L" else 1.0
		var tw := create_tween()                                   # створку отбрасывает и она пружинит обратно
		tw.tween_property(s0, "rotation:y", base + dir * deg_to_rad(5.0 * stage), 0.08)
		tw.tween_property(s0, "rotation:y", base + dir * deg_to_rad(1.5 * stage), 0.35).set_trans(Tween.TRANS_BOUNCE)


func _break() -> void:
	broken = true
	if _chain:
		_chain.visible = false
	if _chain_broken:
		_chain_broken.visible = true
	for side in _leaves:
		var d: Dictionary = _leaves[side]
		var s0: Node3D = d["s0"]
		if s0 is MeshInstance3D:
			(s0 as MeshInstance3D).mesh = null
		if d["s2"]:
			(d["s2"] as Node3D).visible = true
		if d["s1"]:
			(d["s1"] as Node3D).visible = false
		var dir := -1.0 if side == "L" else 1.0
		var tw := create_tween()
		tw.tween_property(s0, "rotation:y", s0.rotation.y + dir * deg_to_rad(open_deg), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	gate_broken.emit()


func _find(root: Node, nm: String) -> Node:
	var st := [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if String(n.name) == nm:
			return n
		for c in n.get_children():
			st.append(c)
	return null
