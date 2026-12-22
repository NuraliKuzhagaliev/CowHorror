extends Node
## CowHorror v15: приятный в руках пикап фермера. Узел Rig сам появляется в veh_pickup_farm. Ездить им — дело твоего VehicleBody3D.
##   toggle("door_L" | "door_R" | "hood" | "tailgate")   — открыть/закрыть с пружинкой;
##   install("key" | "battery" | "fanbelt" | "wheel")    — деталь появляется на месте (модели prop_part_* / prop_pickup_key);
##   turn_key()        — ключ проворачивается, машина дрожит от стартера; если не хватает деталей → crank_failed;
##   engine_on / engine_off() / stall()   — мотор: дрожь кузова, дымок, приборка; stall — чихнул и встал;
##   lights(true)      — фары;   speed / steer — колёса и руль;   handbrake шкалы и звуки мотора — твои.

signal engine_started
signal crank_failed(missing: Array)
signal engine_stalled
const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
const FARM := "res://cowhorror_assets/assets/farm/models/"
@export var needs: PackedStringArray = ["key", "battery", "fanbelt", "wheel"]
var speed := 0.0
var steer := 0.0
var running := false
var installed := {}
var _n := {}
var _open := {}
var _rot0 := {}
var _body: Array[Node3D] = []
var _pos0 := {}
var _roll := 0.0
var _t := 0.0
var _shake := 0.0
var _lamps: Array[SpotLight3D] = []
var _smoke: CPUParticles3D

const PARTS := {"door_L": ["pickup_door_L", Vector3(0, -62, 0)], "door_R": ["pickup_door_R", Vector3(0, 62, 0)],
	"hood": ["pickup_hood", Vector3(0, 0, 52)], "tailgate": ["pickup_tailgate", Vector3(0, 0, 88)]}
const MODELS := {"key": ["prop_pickup_key", "part_slot_key"], "battery": ["prop_part_battery", "part_slot_battery"],
	"fanbelt": ["prop_part_fanbelt", "part_slot_fanbelt"], "wheel": ["prop_part_wheel", "part_slot_wheel_FR"]}


func _ready() -> void:
	var root := get_parent()
	for c in root.find_children("*", "Node3D", true, false):
		_n[String(c.name)] = c
	for k in PARTS:
		if _n.has(PARTS[k][0]):
			_rot0[k] = (_n[PARTS[k][0]] as Node3D).rotation
	for b in ["pickup_body", "pickup_interior", "pickup_glass", "pickup_hood", "pickup_tailgate", "pickup_door_L", "pickup_door_R", "pickup_steering_wheel"]:
		if _n.has(b):
			_body.append(_n[b]); _pos0[b] = (_n[b] as Node3D).position
	for s in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.spot_range = 28.0; l.spot_angle = 27.0; l.light_energy = 0.0; l.light_color = Color(1.0, 0.86, 0.6)
		root.add_child.call_deferred(l)
		l.position = Vector3(2.62, 0.82, s * 0.72); l.rotation = Vector3(-0.07, -PI / 2, 0)
		_lamps.append(l)


func is_open(part: String) -> bool:
	return _open.get(part, false)


func toggle(part: String) -> void:
	if not _rot0.has(part):
		return
	_open[part] = not is_open(part)
	var n := _n[PARTS[part][0]] as Node3D
	var d := (PARTS[part][1] as Vector3) * (PI / 180.0)
	var tw := create_tween()
	if _open[part]:
		tw.tween_property(n, "rotation", _rot0[part] + d, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(n, "rotation", _rot0[part], 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_shake = maxf(_shake, 0.35)
			Fx.sound(self, "door_slam", n.global_position, -10.0, 30.0))


func install(part: String) -> void:
	if installed.has(part) or not MODELS.has(part):
		return
	installed[part] = true
	var slot := _n.get(MODELS[part][1]) as Node3D
	var p := FARM + String(MODELS[part][0]) + ".glb"
	if slot and ResourceLoader.exists(p) and part != "wheel":
		var m := (load(p) as PackedScene).instantiate() as Node3D
		m.name = "installed_" + part
		slot.add_child(m)
	if part == "wheel" and _n.has("pickup_wheel_FR_flat") and _n.has("pickup_wheel_FL"):
		var fr := _n["pickup_wheel_FR_flat"] as MeshInstance3D       # спущенное → целое, как левое
		fr.mesh = (_n["pickup_wheel_FL"] as MeshInstance3D).mesh
		fr.position.y = (_n["pickup_wheel_FL"] as Node3D).position.y
	_shake = 0.25


func missing() -> Array:
	return Array(needs).filter(func(k): return not installed.has(k))


func turn_key(crank_time := 1.4) -> void:
	if running:
		return
	var k := _n.get("part_slot_key") as Node3D
	if k:
		var tw := create_tween()
		tw.tween_property(k, "rotation:x", k.rotation.x + 0.9, 0.15)
		tw.tween_interval(crank_time)
		tw.tween_property(k, "rotation:x", k.rotation.x, 0.2)
	var t0 := 0.0
	while t0 < crank_time:
		_shake = 0.5
		t0 += get_process_delta_time()
		await get_tree().process_frame
	if missing().is_empty():
		engine_on()
	else:
		crank_failed.emit(missing())


func engine_on() -> void:
	running = true
	_shake = 1.4
	lights(true)
	_make_smoke(true)
	engine_started.emit()


func engine_off() -> void:
	running = false
	_make_smoke(false)


func stall() -> void:
	_shake = 1.8
	engine_off()
	for l in _lamps:                                        # фары моргнули и просели
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 0.2, 0.08); tw.tween_property(l, "light_energy", 2.0, 0.1); tw.tween_property(l, "light_energy", 0.7, 0.4)
	engine_stalled.emit()


func lights(on: bool) -> void:
	for l in _lamps:
		l.create_tween().tween_property(l, "light_energy", 4.0 if on else 0.0, 0.25)


func _process(dt: float) -> void:
	_t += dt
	_shake = maxf(0.0, _shake - dt * 1.8)
	var k := 0.0035 * (1.0 if running else 0.0) + 0.02 * _shake
	if k > 0.0001 or running:
		var o := Vector3(0, sin(_t * 74.0) * k, sin(_t * 51.0) * k * 0.6)
		for b in _body:
			b.position = _pos0[String(b.name)] + o
	_roll = wrapf(_roll + speed / 0.36 * dt, -TAU, TAU)
	for w in ["pickup_wheel_FL", "pickup_wheel_FR_flat", "pickup_wheel_RL", "pickup_wheel_RR"]:
		if _n.has(w) and (w != "pickup_wheel_FR_flat" or installed.has("wheel")):
			var front: bool = "_F" in w
			(_n[w] as Node3D).basis = Basis(Vector3.UP, steer if front else 0.0) * Basis(Vector3.BACK, -_roll)
	if _n.has("pickup_steering_wheel"):
		var sw := _n["pickup_steering_wheel"] as Node3D
		if not sw.has_meta("b0"):
			sw.set_meta("b0", sw.basis)
		sw.basis = (sw.get_meta("b0") as Basis) * Basis(Vector3.RIGHT, -steer * 5.0)


func _make_smoke(on: bool) -> void:
	if _smoke == null and on and _n.has("exhaust"):
		_smoke = CPUParticles3D.new()
		_smoke.amount = 18; _smoke.lifetime = 1.6; _smoke.local_coords = false
		_smoke.direction = Vector3(-1, 0.25, 0); _smoke.spread = 16.0; _smoke.initial_velocity_min = 0.5; _smoke.initial_velocity_max = 1.4
		_smoke.gravity = Vector3(0, 0.35, 0); _smoke.scale_amount_min = 0.3; _smoke.scale_amount_max = 1.0
		var g := Gradient.new(); g.set_color(0, Color(0.3, 0.3, 0.32, 0.4)); g.set_color(1, Color(0.4, 0.4, 0.42, 0.0)); _smoke.color_ramp = g
		var q := QuadMesh.new(); q.size = Vector2(0.7, 0.7)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = load("res://cowhorror_assets/assets/weather/textures/tex_fog_puff.png")
		q.material = m; _smoke.mesh = q
		(_n["exhaust"] as Node3D).add_child(_smoke)
	if _smoke:
		_smoke.emitting = on
