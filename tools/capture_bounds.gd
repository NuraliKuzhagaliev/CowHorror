extends Node
## Screenshots of the edge of a map (run with --write-movie): the view 20 m, 5 m and 1 m from the invisible wall.
##   godot --path . --write-movie captures/bounds/f.png --fixed-fps 30 --quit-after 200 res://tools/capture_bounds.tscn -- n2_farm

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HOLD: int = 30
const DISTANCES: Array[float] = [20.0, 5.0, 1.0]

var _level: Node3D
var _player: Player
var _frame: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level_name: String = args[0] if args.size() > 0 else "n2_farm"
	SeedService.seed_value = 4242
	for helper: Node in [NoiseSystem.new(), Notebook.new(), TapeLog.new(), DialogueDirector.new(), ChapterDirector.new()]:
		add_child(helper)
	CutscenePlayer.enabled = false
	_level = (load("res://levels/%s/%s.tscn" % [level_name, level_name]) as PackedScene).instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.get(&"spawn_point") as Vector3
	add_child(_player)
	_player.input_locked = true


func _process(_delta: float) -> void:
	var index: int = _frame / HOLD
	if _frame % HOLD == 0 and index < DISTANCES.size():
		_look_at_the_edge(DISTANCES[index])
	_frame += 1
	if _frame >= HOLD * DISTANCES.size():
		get_tree().quit()


## Stands `away` metres inside the middle of the first wall, facing it.
func _look_at_the_edge(away: float) -> void:
	var bounds: MapBounds = _level.get_node(^"MapBounds") as MapBounds
	var from: Vector2 = bounds.ring[0]
	var to: Vector2 = bounds.ring[1]
	var out: Vector2 = Vector2(-(to - from).y, (to - from).x).normalized()
	if Geometry2D.is_point_in_polygon((from + to) / 2.0 + out * 0.1, bounds.ring):
		out = -out
	var at: Vector2 = (from + to) / 2.0 - out * away
	_player.global_position = Vector3(at.x, 0.1, at.y)
	_player.rotation.y = atan2(-out.x, -out.y)
	_player.velocity = Vector3.ZERO
