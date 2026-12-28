class_name StepLines
extends Node
## What the heroes say, once in the whole game, about what their own feet and clothes did to them on the farm: the board
## that groaned, the fence that would not let go. The host decides; the words go through the story's narrator.

const BOARD: String = "GAIT_BOARD"
const CAUGHT: String = "GAIT_CAUGHT"
const JUST_THE_FENCE: String = "GAIT_FENCE"
## Somebody finds the breath to say it so long after the board (seconds).
const AFTER_THE_BOARD: float = 0.9
const AFTER_THE_FENCE: float = 1.2

static var current: StepLines

var _narrator: StoryNarrator
var _farmer: FarmsteadFarmer
var _said: Dictionary[String, bool] = {}
## What is about to be said: the key, the seconds left, the one who says it.
var _next: String = ""
var _next_in: float = 0.0
var _speaker: Player
var _answer: String = ""
var _answer_in: float = 0.0


static func create(level: Node3D, narrator: StoryNarrator, farmer: FarmsteadFarmer) -> StepLines:
	var lines: StepLines = StepLines.new()
	lines.name = "StepLines"
	lines._narrator = narrator
	lines._farmer = farmer
	level.add_child(lines)
	return lines


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	add_to_group(&"stateful")
	set_physics_process(multiplayer.is_server())
	if multiplayer.is_server() and NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


func _physics_process(delta: float) -> void:
	if _next == "":
		return
	_next_in -= delta
	if _next_in > 0.0:
		return
	var line: String = _next
	_next = ""
	if is_instance_valid(_speaker) and _speaker.is_inside_tree() and not _speaker.is_dead and not _farmer.is_hunting():
		_said[line] = true
		_narrator.player_line(line, _speaker.global_position, [_speaker.character])
		if _answer != "":
			say_once(_answer, _speaker, _answer_in)
	_answer = ""


## Host: `who` says it in `after` seconds, if nobody has said it yet and nobody is hunted then.
func say_once(line: String, who: Player, after: float) -> void:
	if not multiplayer.is_server() or _said.has(line) or _next == line or who == null:
		return
	_next = line
	_next_in = after
	_speaker = who


## Host: the same, but only as the answer to a line that this hero has said.
func say_after(line: String, answer: String, who: Player, after: float) -> void:
	if _next == line or (_said.has(line) and who == _speaker):
		_answer = answer
		_answer_in = after
		if _next == "":
			say_once(answer, who, after)
			_answer = ""


func _on_noise(_at: Vector3, _radius: float, kind: NoiseSystem.Kind, source_peer: int) -> void:
	if kind != NoiseSystem.Kind.CREAK or _said.has(BOARD) or _farmer.is_hunting():
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == source_peer:
			say_once(BOARD, node as Player, AFTER_THE_BOARD)


func get_state() -> Dictionary:
	return {"said": _said.keys()}


func set_state(state: Dictionary) -> void:
	_said.clear()
	_next = ""
	for line: Variant in state.get("said", []) as Array:
		if line is String:
			_said[line as String] = true
