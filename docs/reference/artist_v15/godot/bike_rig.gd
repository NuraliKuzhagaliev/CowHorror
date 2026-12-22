extends Node
## CowHorror v15: живой велосипед. Узел Rig сам появляется в каждом prop_bike_hero_* и veh_bike_hero (добавь этот скрипт к узлу-ребёнку).
## Велик не ездит сам — его двигает твой контроллер, а Rig крутит детали. Каждый кадр задавай speed (м/с) и steer (радианы).
##   puncture()            — обе шины сдулись (колючки): шипение, обод садится;
##   show_patch(true)      — заплатка из скотча на заднем и переднем колесе;
##   pump_step(0.12)       — один качок насоса; когда air дошёл до 1 → сигнал inflated;
##   take_pump() / return_pump() — насос снят с рамы (в руке) / вернулся;
##   ring()                — звонок на руле качнулся (звук свой).
## Точки: socket_seat, socket_hand_L/R, socket_foot_L/R (едут вместе с педалями), socket_backpack, marker_valve_front/rear.

signal punctured
signal inflated
const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
var speed := 0.0
var steer := 0.0
var air := 1.0
var lean := 0.0
var _n := {}
var _y := {}
var _roll := 0.0
var _crank := 0.0


func _ready() -> void:
	var root := get_parent()
	for c in root.find_children("*", "Node3D", true, false):
		var nm := String(c.name)
		for k in ["steer", "wheel_front", "wheel_rear", "crank", "pedal_L", "pedal_R", "tire_front", "tire_rear", "tire_front_flat", "tire_rear_flat", "patch_front", "patch_rear", "stand"]:
			if nm == String(root.name) + "_" + k:
				_n[k] = c
	for k in ["wheel_front", "wheel_rear"]:
		if _n.has(k):
			_y[k] = (_n[k] as Node3D).position.y
	show_patch(false)
	_show()


func _show() -> void:
	for s in ["front", "rear"]:
		if _n.has("tire_" + s):
			(_n["tire_" + s] as Node3D).visible = air > 0.5
		if _n.has("tire_%s_flat" % s):
			(_n["tire_%s_flat" % s] as Node3D).visible = air <= 0.5


func puncture() -> void:
	if air < 0.5:
		return
	create_tween().tween_method(func(v): air = v; _show(), 1.0, 0.0, 0.7)
	punctured.emit()


func show_patch(on: bool) -> void:
	for s in ["patch_front", "patch_rear"]:
		if _n.has(s):
			(_n[s] as Node3D).visible = on


func pump_step(v := 0.12) -> void:
	var was := air
	air = minf(1.0, air + v)
	_show()
	if air >= 1.0 and was < 1.0:
		inflated.emit()


func take_pump() -> Node3D:
	var p := get_parent().find_child("pickup_pump_*", true, false) as Node3D
	if p:
		p.visible = false
	return p


func return_pump() -> void:
	var p := get_parent().find_child("pickup_pump_*", true, false) as Node3D
	if p:
		p.visible = true


func _process(dt: float) -> void:
	if _n.is_empty():
		return
	_roll = wrapf(_roll + speed / 0.345 * dt, -TAU, TAU)
	if speed > 0.4:
		_crank = wrapf(_crank + speed / 0.345 * 0.42 * dt, -TAU, TAU)
	for k in ["wheel_front", "wheel_rear"]:
		if _n.has(k):
			(_n[k] as Node3D).rotation.z = -_roll
			(_n[k] as Node3D).position.y = _y[k] - 0.022 * (1.0 - air)
	if _n.has("crank"):
		(_n["crank"] as Node3D).rotation.z = -_crank
	for k in ["pedal_L", "pedal_R"]:
		if _n.has(k):
			(_n[k] as Node3D).rotation.z = _crank            # площадки остаются горизонтальными
	if _n.has("steer"):
		(_n["steer"] as Node3D).rotation.y = lerp_angle((_n["steer"] as Node3D).rotation.y, clampf(steer, -0.9, 0.9), minf(1.0, dt * 10.0))
	if _n.has("stand"):
		(_n["stand"] as Node3D).visible = absf(speed) < 0.2
