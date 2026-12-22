extends Node
## CowHorror v15: стеклянная дверь магазина АЗС (azs_door_shop + табличка azs_door_sign). Узел ShopDoor создаёт cowhorror_setup.gd.
## Дверь качается в обе стороны — всегда от того, кто её толкает. open(от_кого), close(), slam() — захлопнуть с ударом.
## auto = true: сама открывается, когда игрок подходит на 1,3 м, и закрывается за ним. locked — кассир держит дверь.

signal opened
signal closed
const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
@export var auto := true
@export var locked := false
@export var open_deg := 95.0

var door: Node3D
var sign_node: Node3D
var is_open := false
var _y0 := 0.0
var _swing := 0.0
var _t := 0.0
var _tw: Tween
var _sign_rot := Vector3.ZERO


func setup_from(root: Node) -> void:
	door = root.find_child("azs_door_shop", true, false)
	sign_node = root.find_child("azs_door_sign", true, false)
	if door:
		_y0 = door.rotation.y
	if sign_node:
		_sign_rot = sign_node.rotation


func open(from := Vector3.INF) -> void:
	if locked or is_open or door == null:
		return
	is_open = true
	var side := 1.0
	if from != Vector3.INF:
		# локальная ось Z двери (Godot) смотрит наружу: стоит снаружи → открываем внутрь
		side = 1.0 if (door.global_transform.affine_inverse() * from).z > 0.0 else -1.0
	_turn(_y0 + deg_to_rad(open_deg) * side, 0.55, Tween.TRANS_CUBIC)
	_swing = 0.5
	opened.emit()


func close() -> void:
	if not is_open or door == null:
		return
	is_open = false
	_turn(_y0, 0.8, Tween.TRANS_SINE)
	_swing = 0.35
	closed.emit()


func slam() -> void:
	if door == null:
		return
	is_open = false
	_turn(_y0, 0.09, Tween.TRANS_QUAD)
	Fx.sound(self, "door_slam", door.global_position, 4.0)
	Fx.shake(self, 0.25, 0.5, door.global_position, 14.0)
	_swing = 1.0
	closed.emit()


func _turn(y: float, sec: float, trans: Tween.TransitionType) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(door, "rotation:y", y, sec).set_trans(trans).set_ease(Tween.EASE_OUT)


func _process(dt: float) -> void:
	_t += dt
	if sign_node and _swing > 0.002:
		_swing = maxf(0.0, _swing - dt * (0.12 + _swing * 0.45))
		sign_node.rotation = _sign_rot + Vector3(sin(_t * 7.0) * 0.5 * _swing, 0, sin(_t * 5.3) * 0.22 * _swing)


func _physics_process(_dt: float) -> void:
	if not auto or door == null or Engine.is_editor_hint():
		return
	var c := door.get_parent() as Node3D
	var mid := (c.global_transform * Transform3D(Basis(Vector3.UP, _y0), door.position)) * Vector3(0.59, 1.0, 0.0)
	var near := Vector3.INF
	for p in Fx.players(self):
		var d := p.global_position - mid
		if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < (1.9 if is_open else 1.3):
			near = p.global_position
	if near != Vector3.INF:
		open(near)
	elif is_open:
		close()
