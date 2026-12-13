extends Node
## Capture scene for chapter 1 and 2 (run with --write-movie, the chapter name after "--").
## One shot is HOLD frames long; the last frame of each is the one to look at.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HOLD: int = 8

var _level: Node3D
var _player: Player
var _shots: Array[Callable] = []
var _frame: int = 0
var _chapter: String = "ch2"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_chapter = args[0]
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	var director: ChapterDirector = ChapterDirector.new()
	director.chapter = 1 if _chapter == "ch1" else 2
	add_child(director)
	var path: String = "res://levels/ch1_steppe/ch1_steppe.tscn" if _chapter == "ch1" else "res://levels/ch2_police/ch2_police.tscn"
	_level = (load(path) as PackedScene).instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.get("spawn_point") as Vector3
	add_child(_player)
	_player.input_locked = true
	if _chapter == "ch1":
		_build_ch1_shots()
	else:
		_build_ch2_shots()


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


func _build_ch1_shots() -> void:
	var story: Ch1Story = _level.get("story") as Ch1Story
	var arman: ScriptedMover = _level.get_node("Arman") as ScriptedMover
	var fire: CampFire = _level.get_node("Fire") as CampFire
	_shots.append(func() -> void:
		for i: int in 8:
			arman.advance(0.25)
			story.tick(0.25)
		_look(arman.global_position + Vector3(0.0, 0.5, 7.0), arman.global_position + Vector3(0.0, 1.2, 0.0)))
	_shots.append(func() -> void:
		for i: int in 400:
			arman.advance(0.25)
			story.tick(0.25)
			_player.global_position = arman.global_position + Vector3(0.0, 0.5, 6.0)
		_look(Ch1Rules.CAMP + Vector3(5.0, 0.5, 6.0), Ch1Rules.FIRE_PIT + Vector3(0.0, 0.5, 0.0)))
	_shots.append(func() -> void:
		fire._apply_branches.rpc(3)
		fire._apply_lit.rpc()
		_look(Ch1Rules.CAMP + Vector3(4.0, 0.5, 4.0), Ch1Rules.FIRE_PIT + Vector3(0.0, 0.6, 0.0)))
	_shots.append(_shot(Ch1Rules.CAMP + Vector3(0.0, 0.5, 0.0), Ch1Rules.KURGAN + Vector3(0.0, 6.0, 0.0)))
	_shots.append(_shot(Ch1Rules.KURGAN + Vector3(0.0, Ch1Rules.KURGAN_HEIGHT + 0.5, 0.0), Ch1Rules.CAMP + Vector3(0.0, 1.0, 0.0)))
	_shots.append(func() -> void:
		(_level.get_node("RidgeCow") as Node3D).visible = true
		_look(Vector3(-250.0, 0.5, -1470.0), Ch1Rules.RIDGE_COW + Vector3(0.0, 2.0, 0.0)))
	_shots.append(_shot(Vector3(Ch1Rules.END_ZONE_X - 40.0, 0.5, -1440.0), Vector3(Ch1Rules.END_ZONE_X + 20.0, 2.0, -1440.0)))
	_shots.append(_shot(Ch1Rules.WELL + Vector3(5.0, 0.5, 5.0), Ch1Rules.WELL + Vector3(0.0, 0.8, 0.0)))


func _build_ch2_shots() -> void:
	var story: Ch2Story = _level.get("story") as Ch2Story
	var visitor: ScriptedMover = _level.get_node("Visitor") as ScriptedMover
	_shots.append(_shot(Ch2Rules.SPAWN, Vector3(0.0, 1.5, 0.0)))
	_shots.append(_shot(Vector3(-4.0, 0.5, 5.4), Vector3(-3.0, 0.9, 3.4)))
	_shots.append(_shot(Vector3(-8.5, 0.5, 0.6), Vector3(-6.5, 1.0, 0.9)))
	_shots.append(_shot(Vector3(8.5, 0.5, 5.2), Vector3(6.0, 0.9, 3.0)))
	_shots.append(_shot(Vector3(-4.0, 0.5, -5.0), Vector3(-8.0, 1.0, -4.0)))
	_shots.append(_shot(Vector3(2.4, 0.5, -2.8), Vector3(1.0, 0.2, -4.4)))
	_shots.append(_shot(Vector3(9.0, 0.5, -2.8), Vector3(7.9, 0.95, -5.5)))
	_shots.append(_shot(Vector3(12.0, 0.5, 6.0), Ch2Rules.PAYPHONE))
	_shots.append(_shot(Vector3(0.0, 0.5, 4.2), Vector3(1.6, 1.0, 4.5)))
	_shots.append(func() -> void:
		var event: HideEvent = _level.get_node("Event") as HideEvent
		event.begin()
		for i: int in 120:
			visitor.advance(0.25)
			story.tick(0.25)
			if visitor.visible and visitor.global_position.x < 8.0 and visitor.global_position.z > -2.0:
				break
		_look(Vector3(-3.0, 0.5, -1.0), visitor.global_position + Vector3(0.0, 1.4, 0.0)))
	_shots.append(func() -> void:
		var event: HideEvent = _level.get_node("Event") as HideEvent
		for i: int in 200:
			visitor.advance(0.25)
			story.tick(0.25)
			if event.state == HideEvent.State.AT_FRIDGE:
				break
		_look(Vector3(5.8, 0.5, -2.6), Vector3(7.9, 1.2, -5.2)))
