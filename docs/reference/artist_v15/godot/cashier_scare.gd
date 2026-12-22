extends Node
## CowHorror v15: сцена с кассиром на АЗС. Узел CashierScare создаёт cowhorror_setup.gd, если в куске есть путь path_azs_scare_*.
##
## arm()            — игра зовёт, когда кто-то взял скотч и за кассой никого. Дальше сам: первый, кто подошёл к двери, запускает сцену.
## start(npc)       — запустить сразу. npc — твоя модель кассира (без аргумента — кубический npc_cashier_placeholder).
##                    Дверь туалета вышибает, свет проседает, он за полсекунды оказывается у выхода, весь чёрный.
##                    Дверь магазина захлопывается и заперта. Сигнал scream — сюда крик.
## finish_talk()    — диалог кончился: он идёт за прилавок (сигнал at_counter), можно пробивать товар.
## release()        — расплатились: дверь снова открывается, туалет свободен (сигнал released) → дальше Арман и щупальца.

signal started
signal scream
signal blocked
signal revealed
signal at_counter
signal released

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
const Black := preload("res://cowhorror_assets/godot/cashier_black.gdshader")
@export var run_speed := 15.0
@export var walk_speed := 1.7
@export var hold_black := 1.3          ## сколько стоит чёрным, с
@export var reveal_time := 2.6         ## за сколько проступает текстура, с
@export var trigger_radius := 2.6

var state := 0                         # 0 ждёт, 1 взведён, 2 бежит, 3 стоит в дверях, 4 идёт к кассе, 5 за кассой, 6 отпустил
var npc: Node3D
var shop_door: Node
var _root: Node
var _wc: Node3D
var _mats: Array = []                  # [MeshInstance3D, поверхность, что было, ShaderMaterial]
var _mist: CPUParticles3D


func setup_from(root: Node, door_node: Node) -> void:
	_root = root
	shop_door = door_node
	_wc = root.find_child("azs_door_wc", true, false)


func _m(nm: String) -> Vector3:
	var n := _root.find_child(nm, true, false) as Node3D
	return n.global_position if n else Vector3.ZERO


func arm() -> void:
	if state == 0:
		state = 1


func _physics_process(_dt: float) -> void:
	if state != 1:
		return
	var t := _m("trigger_azs_leave")
	for p in Fx.players(self):
		var d := p.global_position - t
		if absf(d.y) < 2.5 and Vector2(d.x, d.z).length() < trigger_radius:
			start()
			return


func start(model: Node3D = null) -> void:
	if state >= 2:
		return
	state = 2
	npc = model if model else _root.find_child("npc_cashier_placeholder", true, false) as Node3D
	if npc == null:
		return
	started.emit()
	_paint(true)
	var pts: Array[Vector3] = []
	for nm in ["marker_azs_cashier_wc", "path_azs_scare_01", "path_azs_scare_02", "path_azs_scare_03", "marker_azs_cashier_block"]:
		pts.append(_m(nm))
	npc.global_position = pts[0]
	if _wc:
		create_tween().tween_property(_wc, "rotation:y", _wc.rotation.y - deg_to_rad(112.0), 0.07)
		Fx.sound(self, "door_slam", _wc.global_position, 5.0)
	_lights(0.12)
	Fx.shake(self, 0.35, 0.8, pts[0], 25.0)
	scream.emit()
	for i in range(1, pts.size()):
		var sec := pts[i].distance_to(pts[i - 1]) / run_speed
		_face(pts[i])
		var tw := create_tween()
		tw.tween_property(npc, "global_position", pts[i], sec)
		await tw.finished
	_face(_m("trigger_azs_leave"))
	if shop_door:
		shop_door.call("slam")
		shop_door.set("locked", true)
	Fx.shake(self, 0.45, 0.9, pts[-1], 20.0)
	state = 3
	blocked.emit()
	_lights(1.0, 1.4)
	await get_tree().create_timer(hold_black).timeout
	var tr := create_tween()
	tr.tween_method(_reveal, 0.0, 1.0, reveal_time)
	await tr.finished
	_paint(false)
	revealed.emit()


func finish_talk() -> void:
	if state != 3 or npc == null:
		return
	state = 4
	# за прилавок — вокруг его торца
	var way := [_m("path_azs_scare_03"), _m("marker_azs_counter_gap_1"), _m("marker_azs_counter_gap_2"), _m("marker_azs_counter_gap_3"), _m("marker_azs_cashier")]
	for p in way:
		_face(p)
		var tw := create_tween()
		tw.tween_property(npc, "global_position", p, maxf(0.05, npc.global_position.distance_to(p) / walk_speed))
		await tw.finished
	_face(_m("trigger_azs_leave"))
	state = 5
	at_counter.emit()


func release() -> void:
	state = 6
	if shop_door:
		shop_door.set("locked", false)
	released.emit()


func _face(p: Vector3) -> void:
	var d := p - npc.global_position
	d.y = 0
	if d.length() > 0.05:
		npc.look_at(npc.global_position - d, Vector3.UP)      # лицо модели смотрит в +Z (как у Blender −Y)


func _reveal(v: float) -> void:
	for e in _mats:
		(e[3] as ShaderMaterial).set_shader_parameter("reveal", v)
	if _mist:
		_mist.emitting = v < 0.45


func _paint(on: bool) -> void:
	if not on:
		for e in _mats:
			if is_instance_valid(e[0]):
				(e[0] as MeshInstance3D).set_surface_override_material(e[1], e[2])
		_mats.clear()
		if _mist:
			get_tree().create_timer(2.0).timeout.connect(_mist.queue_free)
			_mist = null
		return
	var list: Array[Node] = npc.find_children("*", "MeshInstance3D", true, false)
	if npc is MeshInstance3D:
		list.append(npc)
	for n in list:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var was := mi.get_surface_override_material(i)
			var src := mi.get_active_material(i)
			var m := ShaderMaterial.new()
			m.shader = Black
			if src is BaseMaterial3D:
				m.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
				m.set_shader_parameter("tint", (src as BaseMaterial3D).albedo_color)
			mi.set_surface_override_material(i, m)
			_mats.append([mi, i, was, m])
	_mist = CPUParticles3D.new()                              # чёрная мгла вокруг
	_mist.amount = 46; _mist.lifetime = 0.9; _mist.local_coords = false
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _mist.emission_box_extents = Vector3(0.3, 0.85, 0.25)
	_mist.gravity = Vector3(0, 0.8, 0); _mist.initial_velocity_max = 0.5; _mist.spread = 180.0
	_mist.scale_amount_min = 0.5; _mist.scale_amount_max = 1.2
	var g := Gradient.new(); g.set_color(0, Color(0, 0, 0, 0.75)); g.set_color(1, Color(0, 0, 0, 0)); _mist.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sm.albedo_texture = load("res://cowhorror_assets/assets/weather/textures/tex_fog_puff.png")
	q.material = sm; _mist.mesh = q
	npc.add_child(_mist)
	_mist.position = Vector3(0, 0.95, 0)


func _lights(k: float, sec := 0.05) -> void:
	for a in _root.find_children("light_u_azs_*", "", true, false):
		for l in a.find_children("*", "Light3D", true, false):
			if not l.has_meta("e0"):
				l.set_meta("e0", (l as Light3D).light_energy)
			create_tween().tween_property(l, "light_energy", float(l.get_meta("e0")) * k, sec)
