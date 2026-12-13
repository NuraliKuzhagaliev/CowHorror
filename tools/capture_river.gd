extends Node
## Capture scene for the riverside start of chapter 1 (run with --write-movie).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HOLD: int = 8

var _level: Node3D
var _player: Player
var _shots: Array[Callable] = []
var _frame: int = 0


func _ready() -> void:
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	var director: ChapterDirector = ChapterDirector.new()
	director.chapter = 1
	add_child(director)
	_level = (load("res://levels/ch1_steppe/ch1_steppe.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.get("spawn_point") as Vector3
	add_child(_player)
	_player.input_locked = true
	var start: Vector3 = _level.get("spawn_point") as Vector3
	_shots.append(_shot(start, start + Vector3(-4.0, 1.3, -40.0)))
	_shots.append(_shot(start, start + Vector3(10.0, 3.0, 40.0)))
	_shots.append(_shot(Vector3(-38.0, 2.4, 300.0), Vector3(-30.0, 1.0, 250.0)))
	_shots.append(_shot(Vector3(-17.0, 0.5, 120.0), Vector3(-5.0, 1.0, 40.0)))
	_shots.append(_shot(Vector3(-6.0, 0.5, 30.0), Vector3(0.0, 1.0, -60.0)))
	_shots.append(_shot(Vector3(0.0, 0.5, -20.0), Vector3(-8.0, 1.5, 60.0)))
	_shots.append(_shot(Vector3(0.0, 40.0, 60.0), Vector3(0.0, 0.0, 0.0)))


func _process(_delta: float) -> void:
	var index: int = _frame / HOLD
	if _frame % HOLD == 0 and index < _shots.size():
		_shots[index].call()
	_frame += 1
	if index >= _shots.size():
		get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	_player.global_position = from
	var flat: Vector3 = at - from
	_player.rotation.y = atan2(-flat.x, -flat.z)
	_player.set_pitch(atan2(at.y - (from.y + 1.6), Vector2(flat.x, flat.z).length()))
	_player.velocity = Vector3.ZERO


func _shot(from: Vector3, at: Vector3) -> Callable:
	return func() -> void: _look(from, at)
