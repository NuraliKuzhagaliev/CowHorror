extends Node
## CowHorror: свободная камера для облёта карт (только для проверки, в игру не идёт).
## Ставится один раз как Autoload (Project Settings → Globals → Autoload, имя DevFlyCam) и работает в любой сцене.
##
##   F1            — включить / выключить свободную камеру
##   ПКМ (держать) — смотреть мышью;  Esc — отпустить мышь
##   W A S D       — лететь;  E / Space — вверх;  Q / C — вниз
##   Shift         — быстро (×4);  Alt — медленно (×0.25);  колесо мыши — базовая скорость
##   Tab / Shift+Tab — следующая / предыдущая точка (спавны, метки, запчасти, клетки, сны)
##   1 2 3 4       — прыгнуть в сон 1–4 (мост, дом, поле, дерево), небо сразу открыто
##   0             — назад на spawn сцены
##   F             — фонарик;  L — дневной свет (видно всё, туман выкл.), ещё раз — вернуть ночь
##   H             — спрятать / показать подсказки на экране
##   P             — записать координаты в Output (Godot и Blender) — присылай их мне с описанием косяка
##   K             — скриншот в папку проекта _screens/
##   U             — открыть подземку (reveal_underground), G — удар тараном по воротам гаража
##   V             — следующее событие этой карты: АЗС и мост / колючки, Арман, корова / гроза и выезд с фермы
##   [ / ]         — давление сна (как будто будят тише / громче), когда ты в кубе сна
##
## ПРОГУЛКА ПО СНУ (на демо-сцене фермы, demo_farm.tscn):
##   F2            — тебя «поймали»: ты пешком в сне (по очереди 1 мост → 2 дом → 3 поле → 4 дерево → снова 1)
##   F3            — проснуться и выйти из сна;  R — начать этот же сон заново
##   ЛКМ — захватить мышь, Esc — отпустить;  WASD — идти, Shift — бег (в начале сна бега нет), Space — прыжок
##   [ / ]         — тебя будят тише / громче (давление 0..1; с ~0.5 сон начинает убивать)
##   X             — «никого свободного» (соло / все в клетках): сон сам нарастает за 60 с и убивает
##   N             — не ждать: небо сразу превращается в красный шум (за 6 с)
##   Z             — проверить: может ли сон сейчас убить (смертельно ли)
##   F — фонарик, H — подсказки, K — скриншот. Смерть во сне = «пробуждение», через 3 с сон начнётся заново

const POINT_PREFIXES := ["spawn_", "marker_", "part_spawn_", "cage_", "trigger_", "path_arrive_01", "dream_"]

var cam: Camera3D
var hud: Label
var light: SpotLight3D
var day_light: DirectionalLight3D
var on := false
var show_hud := true
var speed := 8.0
var yaw := 0.0
var pitch := 0.0
var points: Array[Node3D] = []
var pi_ := -1
var prev_cam: Camera3D
var day := false
var _env_saved := {}
# --- прогулка по сну
var walker: CharacterBody3D
var wcam: Camera3D
var wlight: SpotLight3D
var dcube: Node3D
var dream_i := 0
var d_auto := false
var d_auto_p := 0.0
var cues: Array = []
var slow := false
var wyaw := 0.0
var wpitch := 0.0
var dead_t := -1.0
var dead_msg := ""
var events: Node
var ev_text := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(12, 10)
	hud.add_theme_color_override("font_color", Color(1, 1, 0.75))
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	hud.visible = false
	layer.add_child(hud)


func _toggle() -> void:
	on = not on
	var vp := get_viewport()
	if on:
		prev_cam = vp.get_camera_3d()
		if cam == null or not is_instance_valid(cam):
			cam = Camera3D.new()
			cam.name = "DevFlyCam"
			cam.fov = 75
			cam.far = 3000
			cam.cull_mask = 0xFFFFF              # все 20 слоёв, включая сны (слой 20)
			light = SpotLight3D.new()
			light.spot_range = 30
			light.spot_angle = 26
			light.light_energy = 3
			light.position = Vector3(0.2, -0.25, 0)
			light.visible = false
			cam.add_child(light)
			get_tree().current_scene.add_child(cam)
			if prev_cam:
				cam.global_transform = prev_cam.global_transform
			else:
				_goto_first_spawn()
			var r := cam.global_rotation
			yaw = r.y
			pitch = r.x
		cam.current = true
		_collect_points()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if prev_cam and is_instance_valid(prev_cam):
			prev_cam.current = true
	hud.visible = on and show_hud


func _collect_points() -> void:
	points.clear()
	var st: Array[Node] = [get_tree().current_scene]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n is Node3D and not (n is MeshInstance3D):
			var nm := String(n.name)
			for p in POINT_PREFIXES:
				if nm.begins_with(p):
					if p == "dream_" and not nm.ends_with("player_spawn"):
						break
					points.append(n)
					break
		for c in n.get_children():
			st.append(c)
	points.sort_custom(func(a, b): return String(a.name) < String(b.name))


func _goto_first_spawn() -> void:
	var s := get_tree().current_scene.find_child("spawn_*", true, false) as Node3D
	if s:
		cam.global_position = s.global_position + Vector3.UP * 1.7
		cam.global_rotation = Vector3(0, s.global_rotation.y, 0)


func _jump(n: Node3D) -> void:
	cam.global_position = n.global_position + Vector3.UP * 1.7
	yaw = n.global_rotation.y
	pitch = 0.0
	cam.global_rotation = Vector3(pitch, yaw, 0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F2:
		_dream_play(true)
		return
	if dcube != null:
		_dream_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F1:
		_toggle()
		return
	if not on:
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mb.pressed else Input.MOUSE_MODE_VISIBLE
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			speed = minf(speed * 1.25, 200.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			speed = maxf(speed / 1.25, 0.5)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := e as InputEventMouseMotion
		yaw -= mm.relative.x * 0.0025
		pitch = clampf(pitch - mm.relative.y * 0.0025, -1.55, 1.55)
		cam.global_rotation = Vector3(pitch, yaw, 0)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).keycode
		var shift := (e as InputEventKey).shift_pressed
		match k:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_TAB:
				if not points.is_empty():
					pi_ = (pi_ + (-1 if shift else 1) + points.size()) % points.size()
					_jump(points[pi_])
			KEY_1, KEY_2, KEY_3, KEY_4:
				_dream(k - KEY_0)
			KEY_0:
				_goto_first_spawn()
				var r := cam.global_rotation
				yaw = r.y
				pitch = r.x
			KEY_F:
				light.visible = not light.visible
			KEY_L:
				_toggle_day()
			KEY_H:
				show_hud = not show_hud
				hud.visible = show_hud
			KEY_P:
				_print_pos()
			KEY_K:
				_shot()
			KEY_U:
				var s := _setup_node()
				if s:
					s.call("reveal_underground")
					print("[DevFlyCam] подземка открыта")
			KEY_G:
				var g := get_tree().current_scene.find_child("GateRam", true, false)
				if g:
					g.call("ram", 6.0)
					print("[DevFlyCam] таран, стадия ", g.get("stage"))
			KEY_V:
				if events == null:
					events = preload("res://cowhorror_assets/godot/dev_events.gd").new()
					add_child(events)
				ev_text = events.call("next", self)
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				var c := _cube_here()
				if c:
					var p := clampf(float(c.get("pressure")) + (0.1 if k == KEY_BRACKETRIGHT else -0.1), 0.0, 1.0)
					c.call("set_pressure", p)


func _physics_process(dt: float) -> void:
	if dcube == null or walker == null or not is_instance_valid(walker):
		return
	var v := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): v.z -= 1
	if Input.is_key_pressed(KEY_S): v.z += 1
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	walker.global_rotation = Vector3(0, wyaw, 0)
	wcam.rotation = Vector3(wpitch, 0, 0)
	var spd := 1.3 if slow else (5.5 if Input.is_key_pressed(KEY_SHIFT) else 3.0)
	var dir := (walker.global_transform.basis * v).normalized() * spd
	walker.velocity.x = dir.x
	walker.velocity.z = dir.z
	if walker.is_on_floor():
		if Input.is_key_pressed(KEY_SPACE) and not slow:
			walker.velocity.y = 4.2
	else:
		walker.velocity.y -= 9.8 * dt
	walker.move_and_slide()


func _dream_play(next: bool) -> void:
	var cubes := get_tree().current_scene.find_children("dream_cube_*", "Node3D", true, false)
	cubes = cubes.filter(func(c): return c.has_method("begin"))
	if cubes.is_empty():
		print("[DevFlyCam] в этой сцене нет снов — открой demo_farm.tscn")
		return
	cubes.sort_custom(func(a, b): return String(a.name) < String(b.name))
	if dcube != null:
		dcube.call("wake")
	if next:
		dream_i = dream_i % cubes.size() + 1
	dcube = cubes[dream_i - 1]
	if on:
		_toggle()
	if walker == null or not is_instance_valid(walker):
		walker = CharacterBody3D.new()
		walker.name = "DevDreamWalker"
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.75
		cs.shape = cap
		cs.position.y = 0.875
		walker.add_child(cs)
		wcam = Camera3D.new()
		wcam.position.y = 1.6
		wcam.fov = 75
		wcam.far = 400
		wcam.cull_mask = 0xFFFFF
		walker.add_child(wcam)
		wlight = SpotLight3D.new()
		wlight.spot_range = 22
		wlight.spot_angle = 26
		wlight.light_energy = 2.2
		wlight.position = Vector3(0.2, -0.25, 0)
		wcam.add_child(wlight)
		get_tree().current_scene.add_child(walker)
	for c in cubes:
		if not c.is_connected("npc_cue", _on_dream_cue):
			c.connect("npc_cue", _on_dream_cue)
			c.connect("dream_died", _on_dream_died)
	cues.clear()
	d_auto = false
	d_auto_p = 0.0
	dead_t = -1.0
	slow = true
	walker.visible = true
	dcube.call("begin", walker)
	wyaw = walker.global_rotation.y
	wpitch = 0.0
	wcam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.visible = show_hud


func _dream_stop() -> void:
	if dcube:
		dcube.call("wake")
	dcube = null
	if walker and is_instance_valid(walker):
		walker.visible = false
		walker.global_position = Vector3(0, -2000, 0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	var c := get_tree().current_scene.find_child("PlayerCamera", true, false) as Camera3D
	if c:
		c.current = true


func _on_dream_cue(cube: Node3D, what: String) -> void:
	if cube != dcube:
		return
	if what == "slow_walk_on":
		slow = true
	elif what == "slow_walk_off":
		slow = false
	cues.push_front(what)
	if cues.size() > 6:
		cues.pop_back()


func _on_dream_died(cube: Node3D, _p: Node3D, ms: int, reason: String) -> void:
	if cube != dcube:
		return
	dead_msg = "СМЕРТЬ ВО СНЕ (%s) через %d с — это пробуждение в клетке. Сон начнётся заново через 3 с" % [reason, ms / 1000]
	dead_t = 3.0
	print("[DevFlyCam] ", dead_msg)


func _dream_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := e as InputEventMouseMotion
		wyaw -= mm.relative.x * 0.0025
		wpitch = clampf(wpitch - mm.relative.y * 0.0025, -1.45, 1.45)
	elif e is InputEventKey and e.pressed and not e.echo:
		var p := float(dcube.get("pressure"))
		match (e as InputEventKey).keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F3:
				_dream_stop()
			KEY_R:
				_dream_play(false)
			KEY_BRACKETRIGHT:
				d_auto = false
				dcube.call("set_pressure", minf(p + 0.1, 1.0))
			KEY_BRACKETLEFT:
				d_auto = false
				dcube.call("set_pressure", maxf(p - 0.1, 0.0))
			KEY_X:
				d_auto = not d_auto
				d_auto_p = p
			KEY_N:
				dcube.call("reveal_sky", 6.0)
			KEY_Z:
				var ok: bool = dcube.call("kill", "test_Z")
				if not ok:
					cues.push_front("Z: пока НЕ смертельно (только пугает)")
			KEY_F:
				wlight.visible = not wlight.visible
			KEY_H:
				show_hud = not show_hud
				hud.visible = show_hud
			KEY_K:
				var dir := ProjectSettings.globalize_path("res://_screens")
				DirAccess.make_dir_recursive_absolute(dir)
				var path := "%s/dream_%s_%d.png" % [dir, dcube.name, Time.get_ticks_msec()]
				get_viewport().get_texture().get_image().save_png(path)
				print("[DevFlyCam] скрин: ", path)


func _dream_hud(dt: float) -> void:
	if dead_t > 0.0:
		dead_t -= dt
		if dead_t <= 0.0:
			_dream_play(false)
			return
	if d_auto:
		d_auto_p = minf(d_auto_p + dt / 60.0, 1.0)
		dcube.call("set_pressure", d_auto_p)
		if d_auto_p >= 1.0 and dead_t < 0.0:
			d_auto_p = 1.0
	if not hud.visible:
		return
	var w: Node = dcube.get("world")
	var leth := float(dcube.get("lethality")) >= float(dcube.get("fall_lethal"))
	var t := "СОН %s   (F2 следующий · R заново · F3 выйти)\n" % String(dcube.name).trim_prefix("dream_cube_")
	t += "давление %.1f [ / ]   смертельно: %s   понял, что сон: %s   нарастание X: %s\n" % [float(dcube.get("pressure")), "ДА" if leth else "нет", "да" if w.get("is_realized") else "нет", "вкл" if d_auto else "выкл"]
	t += "силуэтов рядом: %d   кусков мира: %d   бег: %s\n" % [(w.get("ghosts") as Array).size(), (w.get("chunks") as Dictionary).size(), "нет (медленно)" if slow else "Shift"]
	var sm := float(dcube.get("sky_morph"))
	t += "небо: %s   (N — превратить сразу)\n" % ("обычное" if sm <= 0.0 else ("шум" if sm >= 1.0 else "превращается, %d%%" % int(sm * 100.0)))
	t += "события: " + ", ".join(cues) + "\n"
	if dead_t > 0.0:
		t += dead_msg + "\n"
	t += "ЛКМ мышь · WASD · Space · F фонарь · Z можно ли убить · K скрин · H спрятать"
	hud.text = t


func _process(dt: float) -> void:
	if dcube != null:
		_dream_hud(dt)
		return
	if not on or cam == null or not is_instance_valid(cam) or not cam.is_inside_tree():
		return
	var v := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): v.z -= 1
	if Input.is_key_pressed(KEY_S): v.z += 1
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE): v.y += 1
	if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_C): v.y -= 1
	var s := speed
	if Input.is_key_pressed(KEY_SHIFT): s *= 4.0
	if Input.is_key_pressed(KEY_ALT): s *= 0.25
	if v != Vector3.ZERO:
		var b := cam.global_transform.basis
		cam.global_position += (b.x * v.x + Vector3.UP * v.y + b.z * v.z).normalized() * s * dt
	if hud.visible:
		var gp := cam.global_position
		var c := _cube_here()
		hud.text = "СВОБОДНАЯ КАМЕРА (F1 выкл, H спрятать)\nскорость %.1f м/с   Godot (%.1f, %.1f, %.1f)   Blender (%.1f, %.1f, %.1f)\n" % [speed, gp.x, gp.y, gp.z, gp.x, -gp.z, gp.y]
		hud.text += "точка: %s   [Tab] %d шт.\n" % [String(points[pi_].name) if pi_ >= 0 and pi_ < points.size() else "—", points.size()]
		if c:
			hud.text += "СОН %s   давление %.1f  ([ / ])\n" % [c.name, float(c.get("pressure"))]
		hud.text += "ПКМ смотреть · WASD/E/Q · Shift быстро · 1-4 сны · 0 спавн · F фонарь · L день · P коорд · K скрин · U подземка · G таран · V событие"
		if ev_text != "":
			hud.text += "\nсобытие " + ev_text


func _dream(n: int) -> void:
	var c := get_tree().current_scene.find_child("dream_cube_%d_*" % n, true, false) as Node3D
	if c == null:
		print("[DevFlyCam] в этой сцене нет снов (они в demo_farm)")
		return
	var sp := c.find_child("dream_%d_player_spawn" % n, true, false) as Node3D
	if sp:
		_jump(sp)
	if c.has_method("reveal_sky"):
		c.call("reveal_sky", 0.5)


func _cube_here() -> Node3D:
	if cam.global_position.y > -500:
		return null
	for n in get_tree().current_scene.find_children("dream_cube_*", "Node3D", true, false):
		var d := (n as Node3D).global_position - cam.global_position
		if absf(d.x) < 70 and absf(d.z) < 70:
			return n
	return null


func _setup_node() -> Node:
	var st: Array[Node] = [get_tree().current_scene]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n.has_method("reveal_underground"):
			return n
		for c in n.get_children():
			st.append(c)
	return null


func _toggle_day() -> void:
	day = not day
	var rf := get_tree().current_scene.find_child("RoadFog", true, false)
	if rf:
		rf.set_process(not day)
	for n in get_tree().current_scene.find_children("*", "WorldEnvironment", true, false):
		var env := (n as WorldEnvironment).environment
		if env == null:
			continue
		if day:
			_env_saved[env] = [env.fog_enabled, env.volumetric_fog_enabled, env.ambient_light_energy, env.ambient_light_color]
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
			env.ambient_light_color = Color(0.8, 0.8, 0.85)
			env.ambient_light_energy = 1.2
		elif _env_saved.has(env):
			var sv: Array = _env_saved[env]
			env.fog_enabled = sv[0]
			env.volumetric_fog_enabled = sv[1]
			env.ambient_light_energy = sv[2]
			env.ambient_light_color = sv[3]
	if day_light == null or not is_instance_valid(day_light):
		day_light = DirectionalLight3D.new()
		day_light.rotation_degrees = Vector3(-55, 30, 0)
		day_light.light_energy = 1.0
		get_tree().current_scene.add_child(day_light)
	day_light.visible = day


func _print_pos() -> void:
	var gp := cam.global_position
	var f := -cam.global_transform.basis.z
	print("[DevFlyCam] %s | Godot (%.2f, %.2f, %.2f) | Blender (%.2f, %.2f, %.2f) | смотрю на Blender (%.2f, %.2f, %.2f)" % [
		get_tree().current_scene.name, gp.x, gp.y, gp.z, gp.x, -gp.z, gp.y,
		gp.x + f.x * 3, -(gp.z + f.z * 3), gp.y + f.y * 3])


func _shot() -> void:
	var dir := ProjectSettings.globalize_path("res://_screens")
	DirAccess.make_dir_recursive_absolute(dir)
	var gp := cam.global_position
	var path := "%s/%s_%d_%d_%d.png" % [dir, get_tree().current_scene.name, int(gp.x), int(-gp.z), int(gp.y)]
	get_viewport().get_texture().get_image().save_png(path)
	print("[DevFlyCam] скрин: ", path)
	_print_pos()
