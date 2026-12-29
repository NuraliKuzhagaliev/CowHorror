class_name LivingKeys
extends RefCounted
## The keys of a thing that is used before the face (the phone, Arman's camcorder): a pressed one sinks into the case and
## lights up brighter than the others, goes dark when it is let go, and the case nods a little towards it. Only the look:
## who presses is told by `down`, `up` and `tap`; `tick` moves it on. Works the same for a friend's thing.

## A key that is only touched is seen in for so long (seconds).
const LEAST_SEEN: float = 0.1
## How quickly a key goes in, comes out, lights up and goes dark (shares and steps a second).
const SINKS: float = 60.0
const COMES_OUT: float = 20.0
const LIGHTS_UP: float = 40.0
const GOES_DARK: float = 7.0
## How bright the signs on the keys are: as they are, under the cursor, pressed.
const LIT: float = 0.9
const POINTED_AT: float = 2.2
const PRESSED: float = 5.2
## Pressed, the whole key glows and not only the sign on it.
const FLASH: float = 0.16
const FLASH_COLOUR: Color = Color(0.72, 0.86, 1.0)
## The spring that brings the case back after a press, and its brake.
const SPRING: float = 900.0
const BRAKE: float = 34.0
const LONGEST_STEP: float = 0.02


class Piece:
	extends RefCounted
	var node: Node3D
	var rest: Vector3
	var material: BaseMaterial3D
	var hot: float = 0.0


class Stud:
	extends RefCounted
	var piece: Piece
	## Where it goes when it is pressed (metres), how it leans (radians), and how that turns and pushes the case.
	var travel: Vector3
	var lean: Vector3
	var kick: Vector3
	var push: float
	var is_down: bool = false
	var seen_for: float = 0.0

	func is_in() -> bool:
		return is_down or seen_for > 0.0


## How the case is turned (radians) and pushed back (metres) now.
var turn: Vector3 = Vector3.ZERO
var push: float = 0.0
## The key under the cursor, or &"".
var pointed: StringName = &"":
	set(value):
		if value != pointed:
			pointed = value
			_is_still = false

var _pieces: Dictionary[Node3D, Piece] = {}
var _keys: Dictionary[StringName, Stud] = {}
var _colour: Color = FLASH_COLOUR
var _flash: float = FLASH
var _turning: Vector3 = Vector3.ZERO
var _pushing: float = 0.0
var _is_still: bool = false


func _init(colour: Color = FLASH_COLOUR, flash: float = FLASH) -> void:
	_colour = colour
	_flash = flash


## A key of the thing. Several may share one piece of the model (the five of a joystick).
func add(name: StringName, node: MeshInstance3D, travel: Vector3, lean: Vector3, kick: Vector3, pushes: float) -> void:
	if node == null:
		return
	if not _pieces.has(node):
		var piece: Piece = Piece.new()
		piece.node = node
		piece.rest = node.position
		piece.material = (node.get_active_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		piece.material.emission_enabled = true
		piece.material.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		node.material_override = piece.material
		_pieces[node] = piece
	var key: Stud = Stud.new()
	key.piece = _pieces[node]
	key.travel = travel
	key.lean = lean
	key.kick = kick
	key.push = pushes
	_keys[name] = key


func has(name: StringName) -> bool:
	return _keys.has(name)


func is_in(name: StringName) -> bool:
	return _keys.has(name) and _keys[name].is_in()


## How bright this key burns (0 as the others, 1 pressed).
func heat(name: StringName) -> float:
	return _keys[name].piece.hot if _keys.has(name) else 0.0


## Where the key rests in the model.
func rest_of(name: StringName) -> Vector3:
	return _keys[name].piece.rest if _keys.has(name) else Vector3.INF


func down(name: StringName) -> void:
	if not _keys.has(name):
		return
	var key: Stud = _keys[name]
	key.is_down = true
	key.seen_for = LEAST_SEEN
	key.piece.hot = 1.0
	_turning += key.kick
	_pushing += key.push
	_is_still = false


func up(name: StringName) -> void:
	if _keys.has(name):
		_keys[name].is_down = false


func tap(name: StringName) -> void:
	down(name)
	up(name)


## Nobody presses anything any more: the thing is put away.
func let_go() -> void:
	for key: Stud in _keys.values():
		key.is_down = false
	pointed = &""


## True when something has moved.
func tick(delta: float) -> bool:
	if _is_still:
		return false
	var step: float = minf(delta, LONGEST_STEP)
	_turning += (-turn * SPRING - _turning * BRAKE) * step
	turn += _turning * step
	_pushing += (-push * SPRING - _pushing * BRAKE) * step
	push += _pushing * step
	var moves: bool = turn.length() > 0.0001 or _turning.length() > 0.001 or absf(push) > 0.000005
	for piece: Piece in _pieces.values():
		moves = _move(piece, delta) or moves
	for key: Stud in _keys.values():
		key.seen_for = maxf(key.seen_for - delta, 0.0)
	if not moves:
		turn = Vector3.ZERO
		push = 0.0
		_is_still = true
	return true


func _move(piece: Piece, delta: float) -> bool:
	var travel: Vector3 = Vector3.ZERO
	var lean: Vector3 = Vector3.ZERO
	var is_pressed: bool = false
	var is_pointed: bool = false
	for name: StringName in _keys:
		var key: Stud = _keys[name]
		if key.piece != piece:
			continue
		is_pointed = is_pointed or name == pointed
		if key.is_in():
			is_pressed = true
			travel += key.travel
			lean += key.lean
	var share: float = minf(1.0, delta * (SINKS if is_pressed else COMES_OUT))
	piece.node.position = piece.node.position.lerp(piece.rest + travel, share)
	piece.node.rotation = piece.node.rotation.lerp(lean, share)
	piece.hot = move_toward(piece.hot, 1.0 if is_pressed else 0.0, delta * (LIGHTS_UP if is_pressed else GOES_DARK))
	piece.material.emission_energy_multiplier = LIT + PRESSED * piece.hot + (POINTED_AT if is_pointed else 0.0)
	piece.material.emission = _colour * (_flash * piece.hot + (_flash * 0.25 if is_pointed else 0.0))
	return is_pressed or piece.hot > 0.0 or piece.node.position.distance_to(piece.rest) > 0.000005
