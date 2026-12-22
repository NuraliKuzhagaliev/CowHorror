extends Node
## CowHorror v15: фонарик садится, батареек никто не разбрасывает — зато в логичном месте лежит другой фонарик.
## Узел FlashlightSpares создаёт cowhorror_setup.gd на ферме (модели pickup_item_flashlight_01…07 расставлены на верстаках и полках).
##   first()                 — вызвать на старте фермы, если никто не купил фонарик на заправке: откроет один в доме;
##   battery_dead(от_кого)   — у игрока сел фонарик: ближайший спрятанный запасной появляется там, где его сейчас не видят.
##                             Возвращает узел (или null, если кончились). Живёт фонарик сколько решит игра: совет — 4–5 минут света.
## Взяли — узел скрой сам (pick(node)).

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
@export var min_dist := 9.0
var spares: Array[Node3D] = []


func setup_from(root: Node) -> void:
	for i in range(1, 20):
		var n := root.find_child("pickup_item_flashlight_%02d" % i, true, false) as Node3D
		if n:
			n.visible = false
			spares.append(n)


func first() -> Node3D:
	return _show(spares[0]) if not spares.is_empty() else null


func battery_dead(from: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for s in spares:
		var d := s.global_position.distance_to(from)
		if s.visible:
			if d < 40.0:
				return s                         # рядом уже лежит непобранный
			continue
		var seen := false
		for p in Fx.players(self):
			seen = seen or p.global_position.distance_to(s.global_position) < min_dist
		if not seen and d < bd:
			bd = d; best = s
	return _show(best) if best else null


func pick(n: Node3D) -> void:
	spares.erase(n)
	n.visible = false


func _show(n: Node3D) -> Node3D:
	n.visible = true
	return n
