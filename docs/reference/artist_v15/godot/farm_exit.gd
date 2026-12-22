extends Node
## CowHorror v15: выезд с фермы (конец главы 2) — погода, вторая поломка, корова и фермер. Узел FarmExit создаёт cowhorror_setup.gd.
## Модели и анимации фермера и коровы не трогает: только считает время и даёт сигналы и точки.
##
##   begin()            — ворота выбиты, пикап выехал (auto: пикап или игрок прошёл trigger_farm_exit): гроза, дождь, фермер бежит следом;
##   → signal stalled   — пикап доехал до marker_exit_stall и заглох. Останови машину, покажи старание стартера;
##   → signal farmer_caught(pos)     — фермер догнал до marker_farmer_caught: корова выскакивает из кукурузы и ест его (сцена eat_time с);
##   → signal cow_transformed(pos)   — молния бьёт рядом, стадия 5; В ТОТ ЖЕ МИГ engine_ready: мотор схватил;
##   → signal engine_ready           — можно ехать. drive_time секунд на то, чтобы тронуться;
##   drove_off()        — зови, когда пикап тронулся. Не позвали за drive_time → signal cow_rush: стадия 5 бежит и рвёт всех.
##   → signal finished  — пикап прошёл marker_exit_end, затемнение, глава 3 начинается под тем же дождём.

signal begun
signal stalled
signal farmer_caught(pos: Vector3)
signal cow_transformed(pos: Vector3)
signal engine_ready
signal cow_rush(from: Vector3)
signal finished

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
@export var auto := true
@export var farmer_delay := 7.0        ## сколько после поломки фермер добегает, с
@export var eat_time := 4.5
@export var drive_time := 9.0          ## сколько ждём, пока тронутся
var state := 0                         # 0 ждёт, 1 едем, 2 заглох, 3 ест, 4 завелось, 5 уехали, 6 смерть
var storm: Node
var _root: Node
var _t := 0.0


func setup_from(root: Node, storm_node: Node) -> void:
	_root = root
	storm = storm_node


func pos(nm: String) -> Vector3:
	var n := _root.find_child(nm, true, false) as Node3D
	return n.global_position if n else Vector3.ZERO


func begin() -> void:
	if state != 0:
		return
	state = 1
	storm.call("start", 7.0)
	begun.emit()


func stall() -> void:
	if state != 1:
		return
	state = 2
	_t = 0.0
	stalled.emit()


func drove_off() -> void:
	if state == 4:
		state = 5


func _physics_process(dt: float) -> void:
	_t += dt
	match state:
		0:
			if auto and _near("trigger_farm_exit", 5.0):
				begin()
		1:
			if auto and _near("marker_exit_stall", 5.0):
				stall()
		2:
			if _t > farmer_delay:
				state = 3
				_t = 0.0
				farmer_caught.emit(pos("marker_farmer_caught"))
		3:
			if _t > eat_time:
				state = 4
				_t = 0.0
				var p := pos("marker_farmer_caught")
				storm.call("strike", p + Vector3(2.5, 0, 1.5))
				var bl := _root.find_child("event_farmer_blood", true, false) as Node3D
				if bl:
					bl.visible = true
				cow_transformed.emit(p)
				engine_ready.emit()
		4:
			if auto and not _near("marker_exit_stall", 7.0) and _near_any_path():
				drove_off()
			elif _t > drive_time:
				state = 6
				cow_rush.emit(pos("marker_farmer_caught"))
		5:
			if _near("marker_exit_end", 9.0):
				state = 7
				finished.emit()


func _targets() -> Array[Node3D]:
	var out := Fx.players(self)
	for n in _root.get_tree().get_nodes_in_group("pickup_truck"):
		if n is Node3D:
			out.append(n)
	return out


func _near(nm: String, r: float) -> bool:
	var p := pos(nm)
	for q in _targets():
		if Vector2(q.global_position.x - p.x, q.global_position.z - p.z).length() < r and absf(q.global_position.y - p.y) < 6.0:
			return true
	return false


## уехали именно вперёд по колее, а не пошли пешком назад
func _near_any_path() -> bool:
	var a := pos("marker_exit_stall")
	var b := pos("path_exit_after")
	for q in _targets():
		if (q.global_position - a).dot((b - a).normalized()) > 6.0:
			return true
	return false
