extends Node3D
## CowHorror v14: генератор сна. Бесконечный мир вокруг спящего внутри его куба (env_farm_dreams.glb).
## Создаёт dream_controller.gd — по одному на куб. Мир строится кусками 16×16 м вокруг игрока и «закольцован»:
## когда игрок отходит от центра куба дальше wrap_dist, весь мир и игрок незаметно сдвигаются назад на целое число
## кусков (сигнал wrapped(shift) — сдвиньте на столько же своих монстров в этом сне). Содержимое кусков зависит
## только от координат и зерна сна, поэтому вернувшись назад, игрок видит то же самое.
##
## Темы (scene_name куба):
##   bridge — бесконечный проезд под мостом: бетонные опоры, настил над головой (неба не видно), граффити, мусор,
##            лужи, бочки с огнём; дальше от старта в настиле бывают дыры, а в земле — провалы в пустоту;
##   house  — бесконечная квартира: комнаты 4×4 м, двери, окна в соседние комнаты и во дворы, где видно небо-шум;
##   field  — кукурузный лабиринт: ряды выше головы, тропы, пугала, туши, ржавая техника; небо чёрное до раскрытия;
##   tree   — поля с одинокими сухими деревьями (одно и то же дерево снова и снова), заборы, тюки, обрывы.
## Начало у каждого сна своё (впереди идут трое «друзей», игрок медленно за ними):
##   мост — по одному заходят за опоры и не выходят; дом — один в левую комнату, другой в правую, третий за угол;
##   поле — на развилке расходятся в три стороны прямо в кукурузу; дерево — все заходят за ствол.
## Они идут быстрее игрока и прибавляют шаг, если он догоняет; исчезают, только когда он их не видит. Дойдя до
## места, где они были, игрок никого не находит — сигнал realized: «это сон». Дальше работает «режиссёр» пугалок.

signal wrapped(shift: Vector3)
signal fell(world: Node3D)
signal npc_cue(what: String)
signal realized_now
signal caught(reason: String)

const CH := 16.0
const CELL := 4.0
const INTROS := {"bridge": Rect2(-10, -34, 20, 46), "house": Rect2(-12, -24, 24, 36),
	"field": Rect2(-12, -32, 24, 44), "tree": Rect2(-12, -36, 24, 48)}      # место начала сна (координаты мира сна)
const NPC_SPEED := 1.9                                   # «друзья» идут быстрее медленного шага игрока (~1,3 м/с)
const EYE := 1.6

@export var view_radius := 3
@export var wrap_dist := 24.0
@export var builds_per_frame := 1
@export var use_placeholder_npcs := true                 # игра может выключить и водить свои модели по npc_cue

var theme := "house"
var seed_ := 1
var player: Node3D = null
var lethal := false                                      # можно ли сейчас убить (решает контроллер по lethality)
var pressure := 0.0
var W: Node3D                                            # всё содержимое сна (сдвигается при закольцовке)
var chunks := {}
var mats := {}
var lights: Array = []
var npcs: Array = []
var ghosts: Array = []                                   # силуэты/охотники
var is_realized := false
var _queue: Array = []
var _safe := Vector3.ZERO
var _safe_t := 0.0
var _dir_t := 0.0
var INTRO := Rect2()
var npc_scenes: Array = []                               # PackedScene моделей «друзей»; пусто — капсулы-заглушки
var friends_count := 3                                   # v15: сколько «друзей» идёт впереди (1..4), порядок npc_scenes: первый — Арман
var friends_gone := false                                # если use_placeholder_npcs = false — игра ставит true сама
var _routes: Array = []                                  # на каждого: {pts, hide:[центр, радиус] | null, corn: bool, delay}
var _realize_at := Vector3.ZERO
var _realize_r := 3.0
var _black: StandardMaterial3D
var _flicker_t := 0.0
var _started := false


# ------------------------------------------------------------------ запуск
func setup(theme_name: String, seed_value: int, materials: Dictionary) -> void:
	theme = theme_name
	INTRO = INTROS.get(theme, INTROS["house"])
	seed_ = seed_value
	for k in materials:
		var m: Material = (materials[k] as Material).duplicate()
		if m is BaseMaterial3D:
			(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			(m as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mats[k] = m
	_black = StandardMaterial3D.new()
	_black.albedo_color = Color(0, 0, 0)
	_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.8, 0.5)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.7, 0.4)
	bulb.emission_energy_multiplier = 3.0
	mats["_bulb"] = bulb
	var fire := bulb.duplicate() as StandardMaterial3D
	fire.emission = Color(1.0, 0.45, 0.1)
	mats["_fire"] = fire


func start(p: Node3D) -> void:
	clear()
	player = p
	is_realized = false
	friends_gone = false
	set_meta("gone_t", 0.0)
	_started = true
	W = Node3D.new()
	W.name = "W"
	add_child(W)
	_build_intro()
	var c := Vector2i.ZERO
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_build_chunk(c + Vector2i(dx, dz))
	var sp := Vector3(0, 0.05, 8.5)
	p.global_position = W.to_global(sp)
	p.global_rotation = Vector3(0, global_rotation.y, 0)
	if p is CharacterBody3D:
		(p as CharacterBody3D).velocity = Vector3.ZERO
	_safe = sp
	if use_placeholder_npcs:
		_spawn_npcs()
	npc_cue.emit("start")
	npc_cue.emit("slow_walk_on")


func clear() -> void:
	_started = false
	for g in ghosts:
		if is_instance_valid(g):
			g.queue_free()
	ghosts.clear()
	npcs.clear()
	lights.clear()
	chunks.clear()
	_queue.clear()
	if W and is_instance_valid(W):
		W.queue_free()
	W = null
	player = null


# ------------------------------------------------------------------ кадр
func _physics_process(dt: float) -> void:
	if not _started or player == null or not is_instance_valid(player) or W == null:
		return
	var local := to_local(player.global_position)
	# закольцовка
	var sh := Vector3.ZERO
	if absf(local.x) > wrap_dist:
		sh.x = CH * roundf(local.x / CH)
	if absf(local.z) > wrap_dist:
		sh.z = CH * roundf(local.z / CH)
	if sh != Vector3.ZERO:
		W.position -= sh
		player.global_position = to_global(local - sh)
		local -= sh
		wrapped.emit(sh)
	var v := local - W.position                          # координаты в мире сна
	# куски вокруг
	var pc := Vector2i(roundi(v.x / CH), roundi(v.z / CH))
	for dz in range(-view_radius, view_radius + 1):
		for dx in range(-view_radius, view_radius + 1):
			var c := pc + Vector2i(dx, dz)
			if not chunks.has(c) and not _queue.has(c):
				_queue.append(c)
	_queue.sort_custom(func(a, b): return (a - pc).length_squared() < (b - pc).length_squared())
	var n := 0
	while n < builds_per_frame and not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		if absi(c.x - pc.x) <= view_radius + 1 and absi(c.y - pc.y) <= view_radius + 1:
			_build_chunk(c)
			n += 1
	for c in chunks.keys():
		if absi(c.x - pc.x) > view_radius + 1 or absi(c.y - pc.y) > view_radius + 1:
			(chunks[c] as Node).queue_free()
			chunks.erase(c)
	# безопасная точка / падение
	_safe_t += dt
	if _safe_t > 0.5:
		_safe_t = 0.0
		if player is CharacterBody3D and (player as CharacterBody3D).is_on_floor():
			_safe = v
		for l in lights:                                     # светят только ближние (дешевле и темнее вдали)
			if is_instance_valid(l):
				(l as Light3D).visible = ((l as Node3D).global_position - player.global_position).length() < 26.0
	if local.y < -14.0:
		fell.emit(self)
	_update_npcs(dt, v)
	_update_ghosts(dt, v)
	_director(dt, v)
	_update_flicker(dt)


func return_to_safe() -> void:
	if player == null:
		return
	player.global_position = W.to_global(_safe + Vector3.UP * 0.1)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO


# ------------------------------------------------------------------ геометрия
class Builder:
	var st := {}
	var shapes: Array = []
	var mats: Dictionary
	var org: Vector3

	func _init(m: Dictionary, origin: Vector3) -> void:
		mats = m
		org = origin

	func _tool(mk: String) -> SurfaceTool:
		if not st.has(mk):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[mk] = s
		return st[mk]

	func face(mk: String, p: Array, nrm: Vector3, uv: Array) -> void:
		var s := _tool(mk)
		for i in [0, 1, 2, 0, 2, 3]:
			s.set_normal(nrm)
			s.set_uv(uv[i])
			s.add_vertex(p[i])

	func box(a: Vector3, b: Vector3, mk: String, tile := 2.0, collide := true) -> void:
		var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
		var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
		var w := org                                     # мировые координаты сна — текстура без швов между кусками
		var P := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
			Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
		var F := [[[4, 5, 6, 7], Vector3.UP, 1], [[3, 2, 1, 0], Vector3.DOWN, 1], [[0, 1, 5, 4], Vector3.FORWARD, 2],
			[[2, 3, 7, 6], Vector3.BACK, 2], [[1, 2, 6, 5], Vector3.RIGHT, 0], [[3, 0, 4, 7], Vector3.LEFT, 0]]
		for f in F:
			var pts := []
			var uvs := []
			for i in f[0]:
				var q: Vector3 = P[i]
				pts.append(q)
				var g := q + w
				match int(f[2]):
					0: uvs.append(Vector2(g.z, -g.y) / tile)
					1: uvs.append(Vector2(g.x, g.z) / tile)
					_: uvs.append(Vector2(g.x, -g.y) / tile)
			face(mk, pts, f[1], uvs)
		if collide:
			shapes.append([(lo + hi) * 0.5, hi - lo])

	func limb(a: Vector3, c: Vector3, r0: float, r1: float, mk: String) -> void:      # сук: 4-гранная призма, к концу тоньше
		var d := (c - a).normalized()
		var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var t := d.cross(s).normalized()
		var L := (c - a).length()
		for k in 4:
			var p0 := s if k == 0 else (t if k == 1 else (-s if k == 2 else -t))
			var p1 := t if k == 0 else (-s if k == 1 else (-t if k == 2 else s))
			face(mk, [c + p0 * r1, c + p1 * r1, a + p1 * r0, a + p0 * r0], (p0 + p1).normalized(), [Vector2(k * 0.25, L), Vector2(k * 0.25 + 0.25, L), Vector2(k * 0.25 + 0.25, 0), Vector2(k * 0.25, 0)])

	func branch(q: Vector3, d: Vector3, L: float, r: float, mk: String, rng: RandomNumberGenerator, depth := 1) -> void:
		var n := 5
		for i in n:
			var d2 := (d + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.15, 0.35), rng.randf_range(-0.35, 0.35))).normalized()
			var q2 := q + d2 * (L / n)
			limb(q, q2, r * (1.0 - float(i) / (n + 0.6)), r * (1.0 - float(i + 1) / (n + 0.6)), mk)
			if depth > 0 and i > 0:
				branch(q2, (d2 + Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 0.7), rng.randf_range(-1, 1))).normalized(), L * 0.42, r * 0.4, mk, rng, depth - 1)
			q = q2
			d = d2

	func card(c: Vector3, yaw: float, w: float, h: float, mk: String, lean := Vector3.ZERO, u0 := 0.0, u1 := 1.0) -> void:
		var d := Vector3(cos(yaw), 0, -sin(yaw)) * (w * 0.5)
		var n := Vector3(sin(yaw), 0, cos(yaw))
		var top := Vector3(0, h, 0) + lean
		face(mk, [c - d, c + d, c + d + top, c - d + top], n, [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)])

	func flat(c: Vector3, sx: float, sz: float, yaw: float, mk: String, y := 0.02) -> void:
		var ax := Vector3(cos(yaw), 0, -sin(yaw)) * sx * 0.5
		var az := Vector3(sin(yaw), 0, cos(yaw)) * sz * 0.5
		var b := c + Vector3(0, y, 0)
		face(mk, [b - ax - az, b + ax - az, b + ax + az, b - ax + az], Vector3.UP, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])

	func commit(node: Node3D) -> void:
		var mesh := ArrayMesh.new()
		for mk in st:
			var arr := (st[mk] as SurfaceTool).commit_to_arrays()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mats.get(mk, null))
		if mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.layers = 1 << 19
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
		if not shapes.is_empty():
			var sb := StaticBody3D.new()
			for s in shapes:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = (s[1] as Vector3).max(Vector3(0.02, 0.02, 0.02))
				cs.shape = bs
				cs.position = s[0]
				sb.add_child(cs)
			node.add_child(sb)


func _new_light(parent: Node3D, p: Vector3, col: Color, energy := 0.9, rng_ := 6.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_
	l.light_cull_mask = 1 << 19
	l.shadow_enabled = false
	l.set_meta("e0", energy)
	parent.add_child(l)
	lights.append(l)
	return l


func _h(a: int, b: int, c: int) -> int:
	return absi(hash(Vector4i(a, b, c, seed_)))


func _in_intro(x: float, z: float, pad := 0.0) -> bool:
	return x > INTRO.position.x - pad and x < INTRO.end.x + pad and z > INTRO.position.y - pad and z < INTRO.end.y + pad


func _build_chunk(c: Vector2i) -> void:
	if chunks.has(c):
		return
	var node := Node3D.new()
	node.position = Vector3(c.x * CH, 0, c.y * CH)
	W.add_child(node)
	chunks[c] = node
	var b := Builder.new(mats, node.position)
	var rng := RandomNumberGenerator.new()
	rng.seed = _h(c.x, c.y, 77)
	var far := maxi(absi(c.x), absi(c.y))
	match theme:
		"house": _gen_house(b, node, c, rng)
		"bridge": _gen_bridge(b, node, c, rng, far)
		"field": _gen_field(b, node, c, rng, far)
		_: _gen_tree(b, node, c, rng, far)
	b.commit(node)


func _chasm(c: Vector2i, far: int) -> bool:
	return far >= 3 and _h(c.x, c.y, 5) % 100 < 9


# ---------------------------------------------------------------- house: бесконечная квартира
func _gen_house(b: Builder, node: Node3D, c: Vector2i, rng: RandomNumberGenerator) -> void:
	var H := 2.7
	var T := 0.08
	var ox := c.x * CH - CH * 0.5
	var oz := c.y * CH - CH * 0.5
	b.box(Vector3(-8, -0.3, -8), Vector3(8, 0, 8), "mat_fh_floor", 2.0)
	for iz in 4:
		for ix in 4:
			var gx := int(floor((ox + ix * CELL) / CELL))
			var gz := int(floor((oz + iz * CELL) / CELL))
			var x0 := gx * CELL - node.position.x
			var z0 := gz * CELL - node.position.z
			var court := _is_court(gx, gz)
			var wx := gx * CELL
			var wz := gz * CELL
			var intro := _in_intro(wx + 2.0, wz + 2.0, 1.0)
			if court:
				b.box(Vector3(x0, 0, z0), Vector3(x0 + CELL, 0.02, z0 + CELL), "mat_ug_mudfloor", 2.0, false)
				if rng.randf() < 0.5:
					_dead_tree(b, Vector3(x0 + 2, 0, z0 + 2), rng, 0.6)
				_new_light(node, Vector3(x0 + 2, 2.4, z0 + 2), Color(0.45, 0.55, 0.85), 0.35, 6.0)
			elif intro:
				pass                                                     # свой потолок строит начало сна
			elif _roof_hole(gx, gz):
				var u0 := x0 + 0.7 + float(_h(gx, gz, 42) % 8) * 0.1
				var v0 := z0 + 0.7 + float(_h(gx, gz, 43) % 8) * 0.1
				b.box(Vector3(x0, H, z0), Vector3(x0 + CELL, H + 0.15, v0), "mat_fh_ceiling", 2.0)
				b.box(Vector3(x0, H, v0 + 1.9), Vector3(x0 + CELL, H + 0.15, z0 + CELL), "mat_fh_ceiling", 2.0)
				b.box(Vector3(x0, H, v0), Vector3(u0, H + 0.15, v0 + 1.9), "mat_fh_ceiling", 2.0)
				b.box(Vector3(u0 + 1.9, H, v0), Vector3(x0 + CELL, H + 0.15, v0 + 1.9), "mat_fh_ceiling", 2.0)
				for k in 4:                                              # торчащие доски и обломки на полу
					var a := u0 + 0.2 + k * 0.45
					b.box(Vector3(a, H - rng.randf_range(0.0, 0.5), v0 - 0.1), Vector3(a + 0.12, H + 0.04, v0 + rng.randf_range(0.2, 0.9)), "mat_wood_planks", 1.0, false)
					b.box(Vector3(a, 0, v0 + 0.3 + rng.randf()), Vector3(a + 0.3, rng.randf_range(0.06, 0.2), v0 + 1.4), "mat_fh_ceiling", 1.0, false)
			else:
				b.box(Vector3(x0, H, z0), Vector3(x0 + CELL, H + 0.15, z0 + CELL), "mat_fh_ceiling", 2.0)
			if intro:
				continue
			# стена на западной (−x) и северной (−z) стороне клетки
			for side in 2:
				var nb_court := _is_court(gx - 1, gz) if side == 0 else _is_court(gx, gz - 1)
				if court and nb_court:
					continue
				var hh := _h(gx, gz, 11 + side)
				var line_idx := gz if side == 0 else gx
				var door := (posmod(line_idx, 3) == 1) or (hh % 100 < 55) or (side == 0 and gz == -6)
				var win := (not door) and (hh % 100 < 75 or court or nb_court)
				var along_a := (z0 if side == 0 else x0)
				var dpos := 1.0 + float(hh % 7) * 0.2               # 1.0..2.2
				var holes := []
				if door:
					holes.append([dpos, dpos + 1.0, 0.0, 2.1])
				elif win:
					holes.append([dpos, dpos + 1.1, 0.9, 1.9])
				_wall(b, side, (x0 if side == 0 else z0), along_a, along_a + CELL, H, T, holes,
					"mat_fh_wallpaper" if (hh / 7) % 4 != 0 else "mat_fh_wall_int")
			if court:
				continue
			# обстановка
			var r := rng.randf()
			var cx := x0 + 2.0
			var cz := z0 + 2.0
			if r < 0.18:                                                 # кровать с бельём
				b.box(Vector3(x0 + 0.4, 0, z0 + 0.4), Vector3(x0 + 1.4, 0.45, z0 + 2.4), "mat_wood_planks", 1.0)
				b.box(Vector3(x0 + 0.45, 0.45, z0 + 0.45), Vector3(x0 + 1.35, 0.6, z0 + 2.35), "mat_bloody_clothes" if rng.randf() < 0.3 else "mat_fh_ceiling", 1.0, false)
			elif r < 0.34:                                               # шкаф у стены
				b.box(Vector3(x0 + 0.25, 0, z0 + 2.6), Vector3(x0 + 0.85, 2.1, z0 + 3.8), "mat_wood_planks", 1.0)
			elif r < 0.5:                                                # стол и стулья
				b.box(Vector3(cx - 0.6, 0.72, cz - 0.4), Vector3(cx + 0.6, 0.78, cz + 0.4), "mat_wood_planks", 1.0)
				for k in 4:
					var lx := cx + (0.52 if k % 2 == 1 else -0.52)
					var lz := cz + (0.32 if k >= 2 else -0.32)
					b.box(Vector3(lx - 0.04, 0, lz - 0.04), Vector3(lx + 0.04, 0.72, lz + 0.04), "mat_wood_planks", 1.0)
				if rng.randf() < 0.5:                                    # опрокинутый стул
					b.box(Vector3(cx + 0.9, 0, cz - 0.2), Vector3(cx + 1.3, 0.45, cz + 0.2), "mat_wood_planks", 1.0)
			elif r < 0.58:                                               # куча одежды и кровь
				b.box(Vector3(cx - 0.4, 0, cz - 0.3), Vector3(cx + 0.3, 0.25, cz + 0.35), "mat_bloody_clothes", 1.0, false)
				b.flat(Vector3(cx, 0, cz), 1.6, 1.6, rng.randf() * TAU, "mat_blood_decal")
			elif r < 0.64:                                               # детская кроватка-клетка
				for k in 6:
					b.box(Vector3(x0 + 2.6 + k * 0.18, 0, z0 + 0.4), Vector3(x0 + 2.64 + k * 0.18, 0.9, z0 + 0.44), "mat_metal_rust", 1.0)
				b.box(Vector3(x0 + 2.6, 0.88, z0 + 0.4), Vector3(x0 + 3.6, 0.92, z0 + 1.2), "mat_metal_rust", 1.0)
			if rng.randf() < 0.07:                                       # голая лампочка
				_new_light(node, Vector3(cx, H - 0.35, cz), Color(1.0, 0.78, 0.5), 0.8, 5.5)
				b.box(Vector3(cx - 0.05, H - 0.42, cz - 0.05), Vector3(cx + 0.05, H - 0.3, cz + 0.05), "_bulb", 1.0, false)
				b.box(Vector3(cx - 0.01, H - 0.3, cz - 0.01), Vector3(cx + 0.01, H, cz + 0.01), "mat_metal_rust", 1.0, false)


func _is_court(gx: int, gz: int) -> bool:
	if _in_intro(gx * CELL + 2.0, gz * CELL + 2.0, 1.0):
		return false
	return _h(gx, gz, 3) % 100 < 13


func _roof_hole(gx: int, gz: int) -> bool:                # провал в потолке: видно небо
	return not _is_court(gx, gz) and _h(gx, gz, 41) % 100 < 14


func _wall(b: Builder, side: int, c: float, a0: float, a1: float, h: float, t: float, holes: Array, mk: String) -> void:
	## side 0 — стена вдоль z на x = c; side 1 — вдоль x на z = c. holes: [[от, до, низ, верх]] по длине от a0
	var spans := [[a0, a1]]
	var segs := []
	var cur := a0
	holes.sort_custom(func(p, q): return p[0] < q[0])
	for hl in holes:
		var s0: float = a0 + hl[0]
		var s1: float = a0 + hl[1]
		if s0 > cur:
			segs.append([cur, s0, 0.0, h])
		if hl[2] > 0.0:
			segs.append([s0, s1, 0.0, hl[2]])
		segs.append([s0, s1, hl[3], h])
		cur = s1
	if cur < a1:
		segs.append([cur, a1, 0.0, h])
	for s in segs:
		if s[1] - s[0] < 0.01 or s[3] - s[2] < 0.01:
			continue
		if side == 0:
			b.box(Vector3(c - t, s[2], s[0]), Vector3(c + t, s[3], s[1]), mk, 2.0)
		else:
			b.box(Vector3(s[0], s[2], c - t), Vector3(s[1], s[3], c + t), mk, 2.0)


# ---------------------------------------------------------------- bridge: бесконечно под мостом
func _gen_bridge(b: Builder, node: Node3D, c: Vector2i, rng: RandomNumberGenerator, far: int) -> void:
	var chasm := _chasm(c, far)
	var intro := _in_intro(node.position.x, node.position.z, 6.0)
	if not chasm:
		b.box(Vector3(-8, -0.3, -8), Vector3(8, 0, 8), "mat_ug_mudfloor" if posmod(c.x + c.y, 3) != 0 else "mat_l3_asphalt", 3.0)
	var gap := far >= 3 and _h(c.x, c.y, 9) % 100 < 18
	if not gap:
		b.box(Vector3(-8, 6.5, -8), Vector3(8, 7.4, 8), "mat_bridge_old_concrete", 4.0, false)
		for k in 2:                                                  # балки настила
			var z := -4.0 + k * 8.0
			b.box(Vector3(-8, 5.7, z - 0.5), Vector3(8, 6.5, z + 0.5), "mat_bridge_old_concrete", 2.0, false)
	if chasm:
		for s in 4:                                                  # обломанные края провала
			var a := s * PI / 2
			var d := Vector3(cos(a), 0, sin(a))
			b.box(d * 7.5 + Vector3(-0.4, -1.2, -0.4), d * 7.5 + Vector3(0.4, 0.2, 0.4), "mat_bridge_old_concrete", 1.0)
		return
	for px in [-4.0, 4.0]:
		for pz in [-4.0, 4.0]:
			var wx: float = node.position.x + px
			var wz: float = node.position.z + pz
			if _in_intro(wx, wz, 1.0):
				continue
			if _h(int(wx), int(wz), 21) % 100 < 70:
				var mk := "mat_graffiti_a" if _h(int(wx), int(wz), 22) % 3 == 0 else ("mat_graffiti_b" if _h(int(wx), int(wz), 22) % 3 == 1 else "mat_bridge_old_concrete")
				b.box(Vector3(px - 0.7, 0, pz - 0.7), Vector3(px + 0.7, 5.7, pz + 0.7), mk, 2.0)
	if intro:
		return
	var n := rng.randi_range(1, 4)
	for k in n:
		var p := Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		var r := rng.randf()
		if r < 0.3:                                                  # кусок стены с граффити
			var yaw := rng.randf() * PI
			var L := rng.randf_range(3, 7)
			var d := Vector3(cos(yaw), 0, sin(yaw)) * L * 0.5
			var nrm := Vector3(-d.z, 0, d.x).normalized() * 0.15
			b.box(p - d - nrm, p + d + nrm + Vector3(0, rng.randf_range(2.2, 3.4), 0), "mat_graffiti_b" if rng.randf() < 0.5 else "mat_graffiti_a", 2.0)
		elif r < 0.5:                                                # бочка с огнём
			b.box(p + Vector3(-0.3, 0, -0.3), p + Vector3(0.3, 0.9, 0.3), "mat_metal_rust", 1.0)
			b.box(p + Vector3(-0.22, 0.9, -0.22), p + Vector3(0.22, 1.0, 0.22), "_fire", 1.0, false)
			var l := _new_light(node, p + Vector3(0, 1.4, 0), Color(1.0, 0.5, 0.2), 1.2, 7.0)
			l.set_meta("fire", true)
		elif r < 0.7:                                                # лужа
			b.flat(p, rng.randf_range(2, 4), rng.randf_range(1.5, 3), rng.randf() * TAU, "mat_dream_water", 0.015)
		elif r < 0.82:                                               # тряпьё, кровь
			b.box(p + Vector3(-0.5, 0, -0.3), p + Vector3(0.5, 0.2, 0.3), "mat_bloody_clothes", 1.0, false)
			b.flat(p + Vector3(0.6, 0, 0), 1.5, 1.2, rng.randf() * TAU, "mat_blood_decal")
		else:                                                        # брошенный велик / тележка
			b.box(p + Vector3(-0.8, 0.2, -0.05), p + Vector3(0.8, 0.9, 0.05), "mat_metal_rust", 1.0, false)


# ---------------------------------------------------------------- field: кукурузный лабиринт
func _corn_cell(b: Builder, x0: float, z0: float, rng: RandomNumberGenerator, h := 2.9) -> void:
	for r in 4:
		var z := z0 + 0.5 + r
		var x := x0 + rng.randf_range(0, 0.5)
		while x < x0 + CELL - 0.3:
			var x1 := minf(x + rng.randf_range(1.6, 2.2), x0 + CELL)
			var lean := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
			b.card(Vector3((x + x1) * 0.5, -0.05, z + rng.randf_range(-0.2, 0.2)), rng.randf_range(-0.15, 0.15), x1 - x, h * rng.randf_range(0.85, 1.15), "mat_l3_corn_row", lean)
			x = x1
		var xc := x0 + rng.randf_range(0.3, 1.5)
		while xc < x0 + CELL:
			b.card(Vector3(xc, -0.05, z + rng.randf_range(-0.3, 0.3)), PI / 2 + rng.randf_range(-0.5, 0.5), 1.2, h * rng.randf_range(0.8, 1.1), "mat_l3_corn_row", Vector3.ZERO, 0.0, 0.6)
			xc += rng.randf_range(1.3, 2.0)


func _is_path(gx: int, gz: int) -> bool:
	if posmod(gx, 3) == 0 or posmod(gz, 3) == 0:
		return _h(gx, gz, 31) % 100 < 80
	return _h(gx, gz, 32) % 100 < 12


func _gen_field(b: Builder, node: Node3D, c: Vector2i, rng: RandomNumberGenerator, far: int) -> void:
	if _chasm(c, far):
		return
	b.box(Vector3(-8, -0.3, -8), Vector3(8, 0, 8), "mat_field_soil", 3.0)
	var ox := c.x * CH - CH * 0.5
	var oz := c.y * CH - CH * 0.5
	for iz in 4:
		for ix in 4:
			var gx := int(floor((ox + ix * CELL) / CELL))
			var gz := int(floor((oz + iz * CELL) / CELL))
			var x0 := gx * CELL - node.position.x
			var z0 := gz * CELL - node.position.z
			if _in_intro(gx * CELL + 2.0, gz * CELL + 2.0, 0.5):
				continue
			if not _is_path(gx, gz):
				_corn_cell(b, x0, z0, rng)
				continue
			var r := rng.randf()
			var p := Vector3(x0 + 2, 0, z0 + 2)
			if r < 0.05:
				_scarecrow(b, p, rng)
			elif r < 0.09:                                              # туша коровы
				b.box(p + Vector3(-1.0, 0, -0.45), p + Vector3(1.0, 0.7, 0.45), "mat_bloody_clothes", 1.0)
				b.flat(p, 2.6, 2.0, rng.randf() * TAU, "mat_blood_decal")
			elif r < 0.11:                                              # ржавый комбайн
				b.box(p + Vector3(-1.6, 0, -1.2), p + Vector3(1.6, 2.4, 1.2), "mat_metal_rust", 1.5)
				b.box(p + Vector3(-1.9, 0.3, -1.5), p + Vector3(-1.6, 1.1, 1.5), "mat_metal_rust", 1.0)
			elif r < 0.14:
				b.box(p + Vector3(-0.6, 0, -0.45), p + Vector3(0.6, 0.9, 0.45), "mat_hay", 1.0)


func _scarecrow(b: Builder, p: Vector3, rng: RandomNumberGenerator) -> void:
	b.box(p + Vector3(-0.05, 0, -0.05), p + Vector3(0.05, 2.4, 0.05), "mat_wood_planks", 1.0)
	b.box(p + Vector3(-0.8, 1.75, -0.04), p + Vector3(0.8, 1.83, 0.04), "mat_wood_planks", 1.0, false)
	b.box(p + Vector3(-0.32, 1.0, -0.15), p + Vector3(0.32, 1.85, 0.15), "mat_bloody_clothes", 1.0, false)
	b.box(p + Vector3(-0.16, 1.9, -0.16), p + Vector3(0.16, 2.25, 0.16), "mat_hay", 1.0, false)


func _dead_tree(b: Builder, p: Vector3, rng: RandomNumberGenerator, sc := 1.0) -> void:
	var hgt := 5.5 * sc
	b.limb(p + Vector3(0, -0.2, 0), p + Vector3(0, hgt, 0), 0.34 * sc, 0.17 * sc, "mat_tree_bark")
	b.shapes.append([p + Vector3(0, hgt * 0.5, 0), Vector3(0.45 * sc, hgt, 0.45 * sc)])
	for k in 5:
		var a := rng.randf() * TAU
		var y := hgt * rng.randf_range(0.45, 0.95)
		var L := rng.randf_range(1.2, 2.6) * sc
		var d := Vector3(cos(a), rng.randf_range(0.2, 0.7), sin(a)).normalized()
		b.branch(p + Vector3(0, y, 0), d, L * 1.3, 0.11 * sc, "mat_tree_bark", rng)
	b.branch(p + Vector3(0, hgt - 0.1, 0), Vector3.UP, 2.2 * sc, 0.17 * sc, "mat_tree_bark", rng)


# ---------------------------------------------------------------- tree: поля с одинокими деревьями
func _gen_tree(b: Builder, node: Node3D, c: Vector2i, rng: RandomNumberGenerator, far: int) -> void:
	if _chasm(c, far):
		for k in 6:                                                 # край обрыва — сухая трава свисает
			var a := k * TAU / 6
			b.card(Vector3(cos(a), 0, sin(a)) * 7.6, a, 2.5, 0.7, "mat_l3_wheat_row")
		return
	b.box(Vector3(-8, -0.3, -8), Vector3(8, 0, 8), "mat_ground_grass_dry", 3.0)
	var intro := _in_intro(node.position.x, node.position.z, 4.0)
	for k in 26:                                                    # низкая сухая трава
		var p := Vector3(rng.randf_range(-7.5, 7.5), -0.03, rng.randf_range(-7.5, 7.5))
		if _in_intro(node.position.x + p.x, node.position.z + p.z, 0.5):
			continue
		b.card(p, rng.randf() * PI, rng.randf_range(1.2, 2.4), rng.randf_range(0.5, 1.0), "mat_l3_wheat_row")
	if intro:
		return
	if posmod(c.x * 3 + c.y * 5, 4) == 0:                          # то самое дерево — снова впереди
		var p := Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		_dead_tree(b, p, RandomNumberGenerator.new(), 1.3)
		if rng.randf() < 0.5:                                       # штатив с камерой Армана
			var q := p + Vector3(1.5, 0, 1.0)
			for s in 3:
				var a := s * TAU / 3
				b.box(q + Vector3(cos(a) * 0.3, 0, sin(a) * 0.3) - Vector3(0.02, 0, 0.02), q + Vector3(cos(a) * 0.05, 1.3, sin(a) * 0.05) + Vector3(0.02, 0, 0.02), "mat_metal_rust", 1.0, false)
			b.box(q + Vector3(-0.12, 1.3, -0.06), q + Vector3(0.12, 1.45, 0.06), "mat_pickup_body", 1.0, false)
		if rng.randf() < 0.5:                                       # качели на верёвке
			b.box(p + Vector3(1.6, 1.0, -0.25), p + Vector3(2.4, 1.06, 0.25), "mat_wood_planks", 1.0, false)
			b.box(p + Vector3(1.62, 1.06, -0.01), p + Vector3(1.64, 3.9, 0.01), "mat_hay", 1.0, false)
			b.box(p + Vector3(2.36, 1.06, -0.01), p + Vector3(2.38, 3.9, 0.01), "mat_hay", 1.0, false)
	var r := rng.randf()
	if r < 0.35:                                                    # покосившийся забор
		var a := rng.randf() * PI
		var p := Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var d := Vector3(cos(a), 0, sin(a))
		for s in 5:
			var q := p + d * (s * 1.5 - 3.0)
			b.box(q + Vector3(-0.06, 0, -0.06), q + Vector3(0.06, 1.3, 0.06), "mat_wood_planks", 1.0)
		b.box(p - d * 3.1 + Vector3(0, 0.9, 0) - Vector3(0.03, 0, 0.03), p + d * 3.1 + Vector3(0, 1.0, 0) + Vector3(0.03, 0, 0.03), "mat_wood_planks", 1.0, false)
	elif r < 0.5:
		var p := Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
		b.box(p + Vector3(-0.7, 0, -0.5), p + Vector3(0.7, 1.0, 0.5), "mat_hay", 1.0)
	elif r < 0.58:
		var p := Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
		_scarecrow(b, p, rng)
	elif r < 0.78:                                                  # развалины кирпичного сарая
		var p := Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var L := rng.randf_range(3.0, 6.0)
		var hgt := rng.randf_range(1.2, 3.2)
		var along := rng.randi() % 2
		var holes := [[L * 0.4, L * 0.4 + 0.9, 0.9, 1.9]] if hgt > 2.2 else []
		_wall(b, along, p.x if along == 0 else p.z, (p.z if along == 0 else p.x) - L * 0.5, (p.z if along == 0 else p.x) + L * 0.5, hgt, 0.18, holes, "mat_brick_red")
	for k in 3:                                                     # высокий сухой бурьян
		var q := Vector3(rng.randf_range(-7, 7), -0.03, rng.randf_range(-7, 7))
		b.card(q, rng.randf() * PI, rng.randf_range(1.0, 1.8), rng.randf_range(1.3, 1.9), "mat_l3_wheat_row")


# ---------------------------------------------------------------- начало сна: в каждом сне своё
func _build_intro() -> void:
	var node := Node3D.new()
	node.name = "intro"
	W.add_child(node)
	var b := Builder.new(mats, Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 31 + 7
	_routes.clear()
	match theme:
		"bridge": _intro_bridge(b, node, rng)
		"house": _intro_house(b, node, rng)
		"field": _intro_field(b, node, rng)
		_: _intro_tree(b, node, rng)
	b.commit(node)


func _route(pts: Array, delay: float, spd := NPC_SPEED, hide = null, corn := false) -> void:
	_routes.append({"pts": pts, "delay": delay, "speed": spd, "hide": hide, "corn": corn})


## Мост: длинный неф под настилом. «Друзья» идут вместе и по одному заходят ЗА ОПОРЫ — с другой стороны никто не выходит.
func _intro_bridge(b: Builder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var mk := "mat_bridge_old_concrete"
	for s in [-1.0, 1.0]:
		for q in 5:                                                # опоры
			var z := 4.0 - q * 8.0
			b.box(Vector3(s * 3.8 - 0.8, 0, z - 0.8), Vector3(s * 3.8 + 0.8, 5.7, z + 0.8), "mat_graffiti_a" if (q + int(s > 0)) % 3 == 0 else ("mat_graffiti_b" if (q + int(s > 0)) % 3 == 1 else mk), 2.0)
			b.box(Vector3(s * 3.8 - 1.0, 5.3, z - 1.0), Vector3(s * 3.8 + 1.0, 5.75, z + 1.0), mk, 2.0, false)
		b.box(Vector3(s * 9.5, 0, -16.0), Vector3(s * 9.9, 6.5, 12.0), mk, 3.0)              # подпорные стены: неба не видно
		b.box(Vector3(s * 9.5, 0, -34.0), Vector3(s * 9.9, 6.5, -21.0), mk, 3.0)
	b.box(Vector3(-9.9, 0, 11.6), Vector3(9.9, 6.5, 12.0), "mat_graffiti_a", 3.0)
	for k in 6:
		b.flat(Vector3(rng.randf_range(-2, 2), 0, 6.0 - k * 6.5), rng.randf_range(1.5, 3), rng.randf_range(1, 2), rng.randf() * TAU, "mat_dream_water", 0.015)
	for k in 5:
		var p := Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(5.6, 8.6), 0, 7.0 - k * 8.0)
		b.box(p + Vector3(-0.5, 0, -0.3), p + Vector3(0.5, rng.randf_range(0.2, 0.7), 0.3), "mat_bloody_clothes" if k == 3 else "mat_metal_rust", 1.0, k != 3)
	_new_light(node, Vector3(0, 5.0, 3.0), Color(1.0, 0.55, 0.25), 1.3, 11.0)
	_new_light(node, Vector3(0, 5.0, -13.0), Color(1.0, 0.55, 0.25), 1.0, 10.0)
	_new_light(node, Vector3(0, 5.0, -27.0), Color(1.0, 0.45, 0.2), 0.5, 8.0)
	for z in [3.0, -13.0, -27.0]:
		b.box(Vector3(-0.25, 5.25, z - 0.1), Vector3(0.25, 5.35, z + 0.1), "_fire", 1.0, false)
	_route([Vector3(-0.7, 0, 1.5), Vector3(-0.9, 0, -4.5), Vector3(-1.9, 0, -13.9)], 0.3, NPC_SPEED, [Vector3(-3.8, 0, -12.0), 1.45])
	_route([Vector3(0.6, 0, 0.6), Vector3(0.8, 0, -4.5), Vector3(1.9, 0, -14.0)], 0.6, NPC_SPEED * 0.95, [Vector3(3.8, 0, -12.0), 1.45])
	_route([Vector3(0.0, 0, 2.2), Vector3(0.0, 0, -14.0), Vector3(-1.9, 0, -21.8)], 0.5, NPC_SPEED * 1.08, [Vector3(-3.8, 0, -20.0), 1.45])
	_realize_at = Vector3(0, 0, -17.5)
	_realize_r = 4.0


## Дом: длинный коридор. Один сворачивает в левую комнату, второй в правую (комнаты пустые, без второй двери), третий — за угол.
func _intro_house(b: Builder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var H := 2.7
	var pap := "mat_fh_wallpaper"
	var ext := "mat_fh_plaster_ext"
	# коридор x −1.1..1.1, z −23.1..11; в конце поворот налево (z −23.1..−20.9), выход на западе в бесконечные комнаты
	var hr := [[9.7, 10.65, 0.0, 2.1], [26.5, 27.8, 0.9, 1.95]]    # справа: дверь у z −13.4, окно во двор у z 3.4
	var hl := [[14.7, 15.65, 0.0, 2.1], [6.5, 7.8, 0.9, 1.95]]     # слева: дверь у z −6.2, окно у z −14.4
	_wall(b, 0, 1.18, -23.1, 11.0, H, 0.08, hr.duplicate(true), pap)
	_wall(b, 0, 1.27, -23.1, 11.0, H, 0.01, hr.duplicate(true), ext)
	_wall(b, 0, -1.18, -20.9, 11.0, H, 0.08, hl.duplicate(true), pap)
	_wall(b, 0, -1.27, -20.9, 11.0, H, 0.01, hl.duplicate(true), ext)
	b.box(Vector3(-1.26, 0, 11.0), Vector3(1.26, H, 11.15), pap, 2.0)
	b.box(Vector3(-12.0, 0, -23.25), Vector3(1.26, H, -23.1), pap, 2.0)
	b.box(Vector3(-12.0, 0, -20.9), Vector3(-1.1, H, -20.75), pap, 2.0)
	b.box(Vector3(-1.3, H, -20.8), Vector3(1.3, H + 0.15, 11.2), "mat_fh_ceiling", 2.0)
	b.box(Vector3(-12.0, H, -23.3), Vector3(1.3, H + 0.15, -20.8), "mat_fh_ceiling", 2.0)
	for rm in [[-4.8, -1.26, -8.6, -3.0], [1.26, 4.8, -15.6, -10.2]]:                       # две глухие комнаты
		var x0: float = rm[0]
		var x1: float = rm[1]
		var z0: float = rm[2]
		var z1: float = rm[3]
		var out: float = x0 if x0 < -2.0 else x1
		b.box(Vector3(out - 0.08, 0, z0), Vector3(out + 0.08, H, z1), "mat_fh_wall_int", 2.0)
		b.box(Vector3(x0, 0, z0 - 0.08), Vector3(x1, H, z0 + 0.08), "mat_fh_wall_int", 2.0)
		b.box(Vector3(x0, 0, z1 - 0.08), Vector3(x1, H, z1 + 0.08), "mat_fh_wall_int", 2.0)
		b.box(Vector3(x0, H, z0), Vector3(x1, H + 0.15, z1), "mat_fh_ceiling", 2.0)
	b.box(Vector3(-4.6, 0, -8.4), Vector3(-3.6, 0.5, -6.4), "mat_wood_planks", 1.0)          # левая: голая кровать
	b.box(Vector3(2.9, 0.42, -13.1), Vector3(3.35, 0.47, -12.65), "mat_wood_planks", 1.0)    # правая: один стул посреди
	b.box(Vector3(3.3, 0.0, -13.1), Vector3(3.35, 1.0, -12.65), "mat_wood_planks", 1.0)
	b.box(Vector3(2.9, 0.0, -13.1), Vector3(2.95, 0.42, -12.65), "mat_wood_planks", 1.0)
	for k in 5:                                                     # заколоченные двери вдоль коридора
		var z := 9.0 - k * 5.4
		var s := 1.0 if k % 2 == 0 else -1.0
		if (s > 0 and (absf(z - 3.6) < 1.4 or absf(z + 13.0) < 1.6)) or (s < 0 and (absf(z + 5.7) < 1.6 or absf(z + 13.8) < 1.6)):
			continue
		b.box(Vector3(s * 1.06, 0, z), Vector3(s * 1.11, 2.1, z + 0.9), "mat_wood_planks", 1.0, false)
	for c in [[1.4, 12.0, -10.0, 12.0], [-12.0, -1.4, -2.9, 12.0], [-12.0, -4.9, -20.7, -2.9]]:                    # дворы за окнами
		b.box(Vector3(c[0], 0.0, c[2]), Vector3(c[1], 0.03, c[3]), "mat_ug_mudfloor", 2.0, false)
	_dead_tree(b, Vector3(6.0, 0, 5.5), rng, 0.8)
	_dead_tree(b, Vector3(-7.5, 0, -12.0), rng, 0.8)
	_new_light(node, Vector3(5.0, 3.2, 4.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	_new_light(node, Vector3(-5.5, 3.2, -13.0), Color(0.5, 0.6, 0.95), 0.6, 7.0)
	for z in [5.5, -4.0, -17.0]:
		_new_light(node, Vector3(0, H - 0.4, z), Color(1.0, 0.78, 0.5), 0.55 if z > -10.0 else 0.35, 6.5)
		b.box(Vector3(-0.05, H - 0.47, z - 0.05), Vector3(0.05, H - 0.35, z + 0.05), "_bulb", 1.0, false)
	_route([Vector3(-0.35, 0, 0.6), Vector3(-0.3, 0, -5.6), Vector3(-2.2, 0, -5.75), Vector3(-3.6, 0, -3.8)], 0.3)
	_route([Vector3(0.4, 0, 1.6), Vector3(0.3, 0, -12.9), Vector3(2.0, 0, -13.0), Vector3(3.8, 0, -11.0)], 0.5)
	_route([Vector3(0.0, 0, 2.6), Vector3(0.0, 0, -22.0), Vector3(-4.0, 0, -22.0), Vector3(-10.5, 0, -22.0)], 0.4, NPC_SPEED * 1.12)
	_realize_at = Vector3(0, 0, -20.7)
	_realize_r = 3.0


## Поле: тропа в кукурузе и развилка. «Друзья» разом расходятся в три стороны и шагают прямо в кукурузу.
func _intro_field(b: Builder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var fork := Vector2(0, -15.0)
	var arms := [Vector2(-11.0, -24.0), Vector2(11.0, -21.5), Vector2(1.0, -31.5)]
	var seg_d := func(p: Vector2, a: Vector2, c: Vector2) -> float:
		var t := clampf((p - a).dot(c - a) / (c - a).length_squared(), 0.0, 1.0)
		return p.distance_to(a.lerp(c, t))
	var path := func(x: float, z: float) -> bool:
		var p := Vector2(x, z)
		if seg_d.call(p, Vector2(0.6 * sin(z * 0.3), 11.0), fork) < 1.35 or p.distance_to(fork) < 2.4:
			return true
		for a in arms:
			if seg_d.call(p, fork, a) < 1.05:
				return true
		return false
	for gz in range(-8, 3):
		for gx in range(-3, 3):
			_corn_masked(b, gx * CELL, gz * CELL, rng, path)
	_scarecrow(b, Vector3(1.9, 0, -17.2), rng)                      # пугало на развилке смотрит на тропу
	_route([Vector3(-0.5, 0, 1.4), Vector3(-0.3, 0, -14.6), Vector3(-5.0, 0, -19.1), Vector3(-5.6, 0, -23.6)], 0.4, NPC_SPEED, null, true)
	_route([Vector3(0.5, 0, 0.8), Vector3(0.5, 0, -14.8), Vector3(5.6, 0, -18.3), Vector3(8.6, 0, -15.0)], 0.6, NPC_SPEED, null, true)
	_route([Vector3(0.0, 0, 2.4), Vector3(0.0, 0, -15.6), Vector3(0.5, 0, -23.0), Vector3(4.6, 0, -25.5)], 0.5, NPC_SPEED * 1.08, null, true)
	_realize_at = Vector3(0, 0, -15.0)
	_realize_r = 2.6


## Дерево: открытое поле, старая ограда ведёт к огромному сухому дереву. Все трое заходят за ствол — и за ним никого.
func _intro_tree(b: Builder, node: Node3D, rng: RandomNumberGenerator) -> void:
	var tp := Vector3(0, 0, -26.0)
	for s in [-1.0, 1.0]:                                           # покосившаяся ограда вдоль тропы
		for k in 13:
			var z := 10.0 - k * 2.4
			var x: float = s * (3.2 + 0.4 * sin(k * 1.3 + s))
			if (k * 5 + int(s)) % 7 == 0:
				continue
			b.box(Vector3(x - 0.06, 0, z - 0.06), Vector3(x + 0.06, 1.25, z + 0.06), "mat_wood_planks", 1.0)
			if (k + int(s)) % 4 != 0:
				b.box(Vector3(x - 0.03, 0.85, z - 2.4), Vector3(x + 0.03, 0.97, z), "mat_wood_planks", 1.0, false)
	var tr := [Vector3(0, -0.3, 0), Vector3(0.05, 1.6, 0.0), Vector3(-0.08, 3.6, 0.06), Vector3(0.06, 6.0, 0.0), Vector3(0.1, 8.4, 0.05)]
	var rr := [1.45, 1.15, 0.95, 0.68, 0.36]                         # ствол шире человека, кверху тоньше
	for y in 4:
		b.limb(tp + tr[y], tp + tr[y + 1], rr[y], rr[y + 1], "mat_tree_bark")
	b.shapes.append([tp + Vector3(0, 2.5, 0), Vector3(1.7, 5.4, 1.7)])
	for k in 6:                                                     # корни
		var a := k * TAU / 6 + 0.4
		b.limb(tp + Vector3(cos(a) * 0.7, 0.55, sin(a) * 0.7), tp + Vector3(cos(a), -0.02, sin(a)) * 2.1, 0.32, 0.08, "mat_tree_bark")
	for k in 9:                                                     # голые ветви
		var a := k * TAU / 9 + rng.randf_range(-0.2, 0.2)
		var q := tp + Vector3(0, rng.randf_range(4.0, 7.6), 0)
		var d := Vector3(cos(a), rng.randf_range(0.25, 0.8), sin(a)).normalized()
		b.branch(q, d, rng.randf_range(4.0, 6.5), 0.26, "mat_tree_bark", rng, 2)
	b.branch(tp + Vector3(0.1, 8.2, 0), Vector3.UP, 4.0, 0.34, "mat_tree_bark", rng, 2)
	for k in 26:                                                    # трава по сторонам тропы
		var p := Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(1.8, 11.0), -0.03, rng.randf_range(-34.0, 11.0))
		b.card(p, rng.randf() * PI, rng.randf_range(1.2, 2.4), rng.randf_range(0.5, 1.2), "mat_l3_wheat_row")
	var cq := tp + Vector3(2.6, 0, 2.4)                             # камера Армана на штативе, снимает дерево
	for s in 3:
		var a := s * TAU / 3
		for t in 5:
			var pt := cq + Vector3(cos(a) * 0.34 * (1.0 - t / 5.0), t * 0.26, sin(a) * 0.34 * (1.0 - t / 5.0))
			b.box(pt - Vector3(0.018, 0, 0.018), pt + Vector3(0.018, 0.27, 0.018), "mat_metal_rust", 1.0, false)
	b.box(cq + Vector3(-0.12, 1.3, -0.07), cq + Vector3(0.12, 1.46, 0.07), "mat_pickup_body", 1.0, false)
	b.box(cq + Vector3(0.08, 1.46, 0.0), cq + Vector3(0.10, 1.48, 0.02), "_fire", 1.0, false)
	_new_light(node, cq + Vector3(0.1, 1.6, 0.1), Color(1.0, 0.1, 0.05), 0.3, 2.5)
	_route([Vector3(-0.6, 0, 0.8), Vector3(-0.5, 0, -14.0), Vector3(-2.0, 0, -25.0)], 0.3, NPC_SPEED * 1.1, [tp, 1.75])
	_route([Vector3(0.6, 0, 1.6), Vector3(0.5, 0, -14.0), Vector3(2.0, 0, -25.0)], 0.5, NPC_SPEED * 1.05, [tp, 1.75])
	_route([Vector3(0.0, 0, 2.6), Vector3(0.0, 0, -14.0), Vector3(-2.0, 0, -24.8)], 0.9, NPC_SPEED * 1.15, [tp, 1.75])
	_realize_at = tp
	_realize_r = 3.6


func _corn_masked(b: Builder, x0: float, z0: float, rng: RandomNumberGenerator, path: Callable) -> void:
	for r in 8:
		var z := z0 + 0.25 + r * 0.5
		var x := x0
		while x < x0 + CELL:
			var x1 := x + rng.randf_range(0.9, 1.3)
			var xm := (x + x1) * 0.5
			if not path.call(xm, z) and not path.call(xm, z + 0.6) and not path.call(xm, z - 0.6):
				b.card(Vector3(xm, -0.05, z), rng.randf_range(-0.3, 0.3) + (PI / 2 if r % 2 == 1 else 0.0), x1 - x, 2.9 * rng.randf_range(0.9, 1.15), "mat_l3_corn_row", Vector3(rng.randf_range(-0.2, 0.2), 0, 0))
			x = x1


# ---------------------------------------------------------------- «друзья» впереди
func _spawn_npcs() -> void:
	## v15: их столько, сколько было в компании без самого игрока: в соло один Арман, вчетвером — трое друзей и Арман.
	## Первым всегда идёт Арман: его маршрут — средний, самый длинный.
	var all := _routes.duplicate()
	if all.size() >= 3:
		var order: Array = [all[2], all[0], all[1]]
		var late: Dictionary = (all[0] as Dictionary).duplicate()
		late["delay"] = float(late["delay"]) + 1.3              # четвёртый идёт следом за первой парой
		var lp: Array = (late["pts"] as Array).duplicate()
		lp[0] = (lp[0] as Vector3) + Vector3(0.5, 0, 1.2)
		late["pts"] = lp
		order.append(late)
		_routes = order.slice(0, clampi(friends_count, 1, 4))
	var cols := [Color(0.25, 0.28, 0.4), Color(0.4, 0.22, 0.2), Color(0.22, 0.35, 0.25)]
	for i in _routes.size():
		var n: Node3D
		if npc_scenes.is_empty():
			n = _figure(1.75, cols[i % 3])
		else:
			n = (npc_scenes[i % npc_scenes.size()] as PackedScene).instantiate() as Node3D
			W.add_child(n)
			for m in n.find_children("*", "VisualInstance3D", true, false):
				(m as VisualInstance3D).layers = 1 << 19
			if n.has_method("set_walking"):
				n.call("set_walking", true)
		n.position = _routes[i]["pts"][0]
		n.set_meta("seg", 1)
		n.set_meta("delay", _routes[i]["delay"])
		n.set_meta("end_t", 0.0)
		npcs.append(n)


func _figure(h: float, col: Color, black := false) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.27
	cm.height = h - 0.25
	mi.mesh = cm
	mi.position.y = (h - 0.25) * 0.5
	mi.layers = 1 << 19
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	head.mesh = sm
	head.position.y = h - 0.14
	head.layers = 1 << 19
	if black:
		mi.material_override = _black
		head.material_override = _black
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		mi.material_override = m
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.75, 0.6, 0.5)
		head.material_override = hm
	n.add_child(mi)
	n.add_child(head)
	W.add_child(n)
	return n


func _all_gone() -> bool:
	if not use_placeholder_npcs:
		return friends_gone
	return not npcs.any(func(q): return is_instance_valid(q) and q.visible)


## Видит ли игрок точку p (в координатах мира сна): в кадре и не закрыта стеной/опорой/стволом.
func _sees(v: Vector3, p: Vector3) -> bool:
	var to := p - v
	to.y = 0
	if to.length() > 2.5 and _forward().dot(to.normalized()) < 0.35:
		return false
	var side := Vector3(-to.z, 0, to.x).normalized() * 0.34
	var ss := get_world_3d().direct_space_state
	for o in [Vector3(0, 1.0, 0), side + Vector3(0, 1.0, 0), -side + Vector3(0, 1.0, 0), Vector3(0, 1.7, 0)]:
		var q := PhysicsRayQueryParameters3D.create(W.to_global(v + Vector3.UP * EYE), W.to_global(p + o))
		if player is CollisionObject3D:
			var ex: Array[RID] = []
			ex.append((player as CollisionObject3D).get_rid())
			q.exclude = ex
		if ss.intersect_ray(q).is_empty():
			return true
	return false


func _update_npcs(dt: float, v: Vector3) -> void:
	if is_realized or not _started:
		return
	if _all_gone():
		set_meta("gone_t", float(get_meta("gone_t", 0.0)) + dt)
		var rd := Vector2(v.x - _realize_at.x, v.z - _realize_at.z).length()
		if rd < _realize_r or v.z < _realize_at.z - 1.0 or float(get_meta("gone_t")) > 14.0:
			_realize()                                             # дошёл до места, где они были, — никого
			return
	for i in npcs.size():
		var n: Node3D = npcs[i]
		if not is_instance_valid(n) or not n.visible:
			continue
		var d: float = n.get_meta("delay")
		if d > 0.0 and Vector2(n.position.x - v.x, n.position.z - v.z).length() > 5.0:
			n.set_meta("delay", d - dt)
			continue
		n.set_meta("delay", 0.0)
		var rt: Dictionary = _routes[i]
		var pts: Array = rt["pts"]
		var seg: int = n.get_meta("seg")
		var hide = rt["hide"]
		var last := seg >= pts.size()
		var tgt: Vector3 = pts[mini(seg, pts.size() - 1)]
		if last and hide != null:                                  # держится за опорой/стволом с дальней от игрока стороны
			var c: Vector3 = hide[0]
			var away := c - v
			away.y = 0
			tgt = c + away.normalized() * float(hide[1])
			var cur := n.position - c
			cur.y = 0
			var ang := cur.signed_angle_to(away, Vector3.UP)          # идёт вокруг, а не сквозь
			if absf(ang) > 0.5:
				tgt = c + cur.normalized().rotated(Vector3.UP, clampf(ang, -0.5, 0.5)) * float(hide[1])
		var to := tgt - n.position
		to.y = 0
		var gap := Vector2(n.position.x - v.x, n.position.z - v.z).length()
		var spd: float = float(rt["speed"]) + clampf((9.0 - gap) * 0.55, 0.0, 3.0)      # игрок догоняет — прибавляют шаг
		if to.length() > 0.25:
			n.position += to.normalized() * minf(spd * dt, to.length())
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, dt * 8.0))
		elif not last:
			n.set_meta("seg", seg + 1)
		else:
			n.set_meta("end_t", float(n.get_meta("end_t")) + dt)
		# пропадает, только когда игрок его не видит
		var gone := false
		if rt["corn"]:
			gone = last                                            # ушёл в глубь кукурузы
		elif seg >= pts.size() - 1:
			gone = not _sees(v, n.position)
		if not gone and float(n.get_meta("end_t")) > 6.0:            # всё ещё на виду — гаснет свет, и его нет
			_flicker_t = 0.35
			gone = true
		if gone:
			n.visible = false
			npc_cue.emit("vanish" if _all_gone() else "friend_gone")


func _realize() -> void:
	is_realized = true
	set_meta("gone_t", 0.0)
	for n in npcs:
		if is_instance_valid(n):
			n.visible = false
	npc_cue.emit("slow_walk_off")
	realized_now.emit()
	_dir_t = -4.0


# ---------------------------------------------------------------- режиссёр: пугает, а убивает только когда можно
func _director(dt: float, v: Vector3) -> void:
	if not is_realized:
		return
	_dir_t += dt
	var period := lerpf(20.0, 6.0, pressure)
	if _dir_t < period:
		return
	_dir_t = randf_range(-3.0, 0.0)
	var fwd := _forward()
	var r := randf()
	if lethal and r < 0.55:
		_spawn_hunter(v, fwd, true)
		return
	if r < 0.22:
		_peek(v, fwd)
	elif r < 0.36:
		_behind(v, fwd)
	elif r < 0.52:
		_flicker_t = randf_range(1.2, 2.5)
		npc_cue.emit("lights_out")
	elif r < 0.62:
		_friend_in_corner(v, fwd)
	elif r < 0.74:
		_spawn_hunter(v, fwd, false)                              # бежит, но в последний миг исчезает
	elif r < 0.82:
		npc_cue.emit("sky_flash")
	elif r < 0.9:
		npc_cue.emit("tilt_tease")
	else:
		npc_cue.emit(["whisper", "footsteps", "cowbell", "whistle", "scream_far", "door_slam", "farmer_breath"][randi() % 7])


func _forward() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var b := cam.global_transform.basis if cam and player.is_ancestor_of(cam) else player.global_transform.basis
	var f := -(W.global_transform.basis.inverse() * b.z)
	f.y = 0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _clear_spot(from_v: Vector3, to_v: Vector3) -> bool:
	var ss := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(W.to_global(from_v + Vector3.UP * EYE), W.to_global(to_v + Vector3.UP * 1.2))
	if player is CollisionObject3D:
		var ex: Array[RID] = []
		ex.append((player as CollisionObject3D).get_rid())
		q.exclude = ex
	if not ss.intersect_ray(q).is_empty():
		return false
	var dq := PhysicsRayQueryParameters3D.create(W.to_global(to_v + Vector3.UP * 1.0), W.to_global(to_v + Vector3.DOWN * 1.5))
	return not ss.intersect_ray(dq).is_empty()


func _ghost(v: Vector3, h: float, life: float, kind: String) -> Node3D:
	var g := _figure(h, Color.BLACK, true)
	g.position = v
	g.set_meta("life", life)
	g.set_meta("kind", kind)
	g.set_meta("seen", 0.0)
	ghosts.append(g)
	return g


func _peek(v: Vector3, fwd: Vector3) -> void:
	for tries in 8:
		var a := randf_range(-0.5, 0.5)
		var d := fwd.rotated(Vector3.UP, a) * randf_range(10.0, 22.0)
		var p := v + d
		p.y = 0
		if _clear_spot(v, p):
			var g := _ghost(p, randf_range(2.1, 2.6), 7.0, "peek")
			g.rotation.y = atan2(-(v - p).x, -(v - p).z)
			npc_cue.emit("peek")
			return


func _behind(v: Vector3, fwd: Vector3) -> void:
	var p := v - fwd * 3.2
	p.y = 0
	var g := _ghost(p, 2.0, 6.0, "behind")
	g.rotation.y = atan2(fwd.x, fwd.z)
	npc_cue.emit("breath_behind")


func _friend_in_corner(v: Vector3, fwd: Vector3) -> void:
	for tries in 8:
		var p := v + fwd.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * randf_range(7.0, 12.0)
		p.y = 0
		if _clear_spot(v, p):
			var n := _figure(1.75, Color(0.25, 0.28, 0.4))
			n.position = p
			n.rotation.y = atan2(-fwd.x, -fwd.z)                      # стоит спиной к игроку
			n.set_meta("life", 12.0)
			n.set_meta("kind", "friend")
			n.set_meta("seen", 0.0)
			ghosts.append(n)
			npc_cue.emit("friend_back")
			return


func _spawn_hunter(v: Vector3, fwd: Vector3, kill_on_touch: bool) -> void:
	for tries in 10:
		var p := v + fwd.rotated(Vector3.UP, randf_range(-1.0, 1.0)) * randf_range(14.0, 24.0)
		p.y = 0
		if _clear_spot(v, p) or tries == 9:
			var g := _ghost(p, randf_range(2.2, 2.8), 14.0, "hunter_kill" if kill_on_touch else "hunter_fake")
			g.set_meta("speed", lerpf(4.0, 8.5, pressure) if kill_on_touch else 6.5)
			npc_cue.emit("hunter")
			return


func _update_ghosts(dt: float, v: Vector3) -> void:
	var fwd := _forward()
	for g in ghosts.duplicate():
		if not is_instance_valid(g):
			ghosts.erase(g)
			continue
		var life: float = g.get_meta("life") - dt
		g.set_meta("life", life)
		var to: Vector3 = v - g.position
		to.y = 0
		var dist := to.length()
		var kind: String = g.get_meta("kind")
		var looked := fwd.dot(-to.normalized()) > 0.93 if dist > 0.01 else true
		var gone := life <= 0.0
		match kind:
			"peek":
				if looked:
					g.set_meta("seen", g.get_meta("seen") + dt)
				gone = gone or g.get_meta("seen") > 0.5 or dist < 7.0
			"behind":
				gone = gone or fwd.dot(-to.normalized()) > 0.2
			"friend":
				gone = gone or dist < 3.5
			"hunter_fake", "hunter_kill":
				var spd: float = g.get_meta("speed")
				g.position += to.normalized() * minf(spd * dt, dist)
				g.rotation.y = atan2(to.x, to.z) + PI
				if dist < (0.8 if kind == "hunter_kill" else 1.6):
					if kind == "hunter_kill" and lethal:
						caught.emit("shadow")
					else:
						npc_cue.emit("jumpscare")
					gone = true
		if gone:
			ghosts.erase(g)
			g.queue_free()


func _update_flicker(dt: float) -> void:
	var out := _flicker_t > 0.0
	if out:
		_flicker_t -= dt
	var t := Time.get_ticks_msec() * 0.001
	for l in lights.duplicate():
		if not is_instance_valid(l):
			lights.erase(l)
			continue
		var e0: float = l.get_meta("e0")
		var e := e0
		if out:
			e = 0.0 if fmod(t * 13.0 + l.position.x, 1.0) < 0.85 else e0 * 0.3
		elif l.has_meta("fire"):
			e = e0 * (0.8 + 0.25 * sin(t * 9.0 + l.position.z) + 0.1 * sin(t * 23.0))
		elif pressure > 0.3:
			e = e0 * (1.0 if fmod(t * (2.0 + 6.0 * pressure) + l.position.z, 1.0) > 0.15 * pressure else 0.1)
		(l as Light3D).light_energy = e
