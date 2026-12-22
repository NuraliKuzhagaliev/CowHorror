extends Node
## CowHorror v15: сценки на степной дороге (конец главы 1). Узел SteppeDirector создаёт cowhorror_setup.gd.
## Модели Армана и коровы — твои: передай узел, скрипт водит его по меткам. Без модели всё равно работает (сигналы, свет, туман, звук).
##
##   колючки     — auto: первый, кто въехал в trigger_thorns → сигнал thorns_hit, у всех BikeRig в сцене и в группе «bike_rigs» спускают шины;
##   take_arman(npc)  — крик (arman_scream), его за секунду утаскивает сквозь колючки (arman_taken). После этого на земле лежат
##                      камера, рюкзак и кровь (до этого event_tree_* спрятаны);
##   start_cow(npc)   — все у великов: туман расходится, корова стоит сзади под фонарём (cow_revealed: залочь взгляд на marker_cow_lock_look),
##                      через lock_time — cow_transform (стадия 4 → 4.5), ещё через transform_time — chase_started;
##   погоня           — держится в gap_m позади последнего игрока, фонари над ней лопаются (LampBurst), гром. Стоишь — догонит: caught(player);
##   у стада          — cow_vanished: корова пропадает, оставшиеся фонари гаснут; через секунду herd_burst(pos): вылезает уже за стадом.

signal thorns_hit
signal arman_scream
signal arman_taken
signal cow_revealed(pos: Vector3)
signal cow_transform(pos: Vector3)
signal chase_started
signal caught(player: Node3D)
signal cow_vanished
signal herd_burst(pos: Vector3)

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
@export var auto_thorns := true
@export var lock_time := 2.4
@export var transform_time := 2.6
@export var gap_m := 13.0              ## ближе не подбегает, пока игроки едут
@export var cow_speed := 11.0          ## быстрее велика (6–8 м/с)
@export var grace := 5.0               ## сколько секунд после старта погони прощает тех, кто ещё не сел

var state := 0                         # 0, 1 — колючки, 2 — Армана нет, 3 — корова стоит, 4 — погоня, 5 — у стада
var _root: Node
var _road: PackedVector3Array = []
var _cow: Node3D
var _s := 0.0
var _t := 0.0
var _snd: Node


func setup_from(root: Node) -> void:
	_root = root
	for nm in ["event_tree_camera", "event_tree_backpack", "event_tree_blood"]:
		var n := root.find_child(nm, true, false) as Node3D
		if n:
			n.visible = false
	_road.append(pos("marker_cow_stage4"))
	_road.append(pos("marker_bikes_parked"))
	for i in range(1, 40):
		var n := root.find_child("path_chase_%02d" % i, true, false) as Node3D
		if n == null:
			break
		_road.append(n.global_position)


func pos(nm: String) -> Vector3:
	var n := _root.find_child(nm, true, false) as Node3D
	return n.global_position if n else Vector3.ZERO


func puncture_all() -> void:
	if state != 0:
		return
	state = 1
	for r in _root.find_children("Rig", "", true, false) + get_tree().get_nodes_in_group("bike_rigs"):
		if r.has_method("puncture"):
			r.call("puncture")
	Fx.shake(self, 0.12, 0.5)
	thorns_hit.emit()


func take_arman(npc: Node3D = null) -> void:
	state = maxi(state, 2)
	arman_scream.emit()
	Fx.shake(self, 0.1, 0.6, pos("marker_tree_evidence"), 40.0)
	for i in range(1, 6):
		var p := pos("path_arman_drag_%02d" % i)
		if npc:
			var tw := create_tween()
			tw.tween_property(npc, "global_position", p, maxf(0.05, npc.global_position.distance_to(p) / 19.0))
			await tw.finished
		else:
			await get_tree().create_timer(0.18).timeout
		if i >= 2:
			_rustle(p)
	if npc:
		npc.visible = false
	for nm in ["event_tree_camera", "event_tree_backpack", "event_tree_blood"]:
		var n := _root.find_child(nm, true, false) as Node3D
		if n:
			n.visible = true
	arman_taken.emit()


func start_cow(npc: Node3D = null) -> void:
	if state >= 3:
		return
	state = 3
	_cow = npc if npc else Node3D.new()
	if npc == null:
		add_child(_cow)
	_cow.global_position = _road[0]
	_look(_road[1])
	var fog := _root.get_node_or_null("RoadFog")
	if fog:
		fog.call("clear_for_cow", 1.6)
	Fx.sound(self, "thunder_far", Vector3.INF, -3.0)
	cow_revealed.emit(_road[0])
	await get_tree().create_timer(lock_time).timeout
	Fx.shake(self, 0.3, transform_time, _road[0], 90.0)
	Fx.sound(self, "bridge_creak", _road[0], 2.0)
	cow_transform.emit(_road[0])
	await get_tree().create_timer(transform_time).timeout
	state = 4
	_s = 0.0
	_t = 0.0
	var lb := _root.get_node_or_null("LampBurst")
	if lb:
		lb.call("start_chase", _cow)
	_snd = Fx.sound(_cow, "cow_thunder_chase", _road[0] + Vector3.UP * 2.0, 7.0, 160.0)
	chase_started.emit()


func _physics_process(dt: float) -> void:
	if state == 0 and auto_thorns:
		var a := pos("trigger_thorns")
		var dir := (pos("marker_bikes_parked") - a).normalized()
		for p in Fx.players(self):
			var d := p.global_position - a
			if d.dot(dir) > 0.0 and d.length() < 14.0:
				puncture_all()
	elif state == 4:
		_t += dt
		var last := INF
		var who: Node3D = null
		for p in Fx.players(self):
			var ps := _project(p.global_position)
			if ps < last:
				last = ps; who = p
		var lim := last - (gap_m if _t < grace or _moving(who) else 0.0)
		_s = move_toward(_s, maxf(_s, lim), cow_speed * dt * (1.6 if last - _s > 30.0 else 1.0))
		var q := _at(_s)
		_cow.global_position = q
		_look(_at(_s + 3.0))
		if not is_instance_valid(_snd):
			_snd = Fx.sound(_cow, "cow_thunder_chase", q + Vector3.UP * 2.0, 7.0, 160.0)
		Fx.shake(self, 0.02, 0.2, q, 45.0)
		if who and _t > grace and last - _s < 1.6:
			caught.emit(who)
			_t = 0.0
		if _project(pos("marker_cow_vanish")) - _s < 2.0 or last > _project(pos("trigger_herd_cow_burst")):
			_herd()


func _herd() -> void:
	state = 5
	var lb := _root.get_node_or_null("LampBurst")
	if lb:
		lb.call("burst_at", pos("trigger_herd_cow_burst"), 70.0)
		lb.call("stop_chase")
	_cow.visible = false
	var fog := _root.get_node_or_null("RoadFog")
	if fog:
		fog.call("clear_all", 5.0)
	cow_vanished.emit()
	await get_tree().create_timer(1.1).timeout
	var h := pos("marker_cow_herd_behind")
	_cow.global_position = h
	_look(pos("trigger_herd_cow_burst"))
	_cow.visible = true
	Fx.sound(self, "thunder_near", h, 8.0, 200.0)
	Fx.shake(self, 0.5, 1.6, h, 120.0)
	herd_burst.emit(h)


var _prev := {}
func _moving(p: Node3D) -> bool:
	if p == null:
		return true
	var now := Time.get_ticks_msec()
	var e: Array = _prev.get(p, [p.global_position, now, true])
	if now - int(e[1]) > 700:
		e = [p.global_position, now, p.global_position.distance_to(e[0]) > 1.0]
	_prev[p] = e
	return e[2]


func _look(to: Vector3) -> void:
	var d := to - _cow.global_position
	d.y = 0.0
	if d.length() > 0.05:
		_cow.look_at(_cow.global_position - d, Vector3.UP)      # морда модели — в +Z (Blender −Y)


func _project(p: Vector3) -> float:
	var best := INF
	var out := 0.0
	var acc := 0.0
	for i in _road.size() - 1:
		var ab := _road[i + 1] - _road[i]
		var t := clampf((p - _road[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(_road[i] + ab * t)
		if d < best:
			best = d; out = acc + ab.length() * t
		acc += ab.length()
	return out


func _at(s: float) -> Vector3:
	for i in _road.size() - 1:
		var l := _road[i].distance_to(_road[i + 1])
		if s <= l:
			return _road[i].lerp(_road[i + 1], maxf(s, 0.0) / l)
		s -= l
	return _road[_road.size() - 1]


## клочья листьев там, где его протащило
func _rustle(p: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true; c.amount = 40; c.lifetime = 1.8; c.explosiveness = 0.9
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(1.0, 0.9, 1.0)
	c.direction = Vector3.UP; c.spread = 80.0; c.initial_velocity_min = 1.0; c.initial_velocity_max = 4.5; c.gravity = Vector3(0, -3.5, 0)
	c.angular_velocity_min = -260; c.angular_velocity_max = 260
	var q := QuadMesh.new(); q.size = Vector2(0.16, 0.05)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.32, 0.33, 0.18); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m; c.mesh = q
	add_child(c); c.global_position = p + Vector3.UP * 1.0; c.emitting = true
	get_tree().create_timer(3.0).timeout.connect(c.queue_free)
