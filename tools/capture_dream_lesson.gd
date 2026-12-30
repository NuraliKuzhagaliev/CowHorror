extends Node
## Arman shows the rule at the first fork, as a newcomer sees it whose eyes follow him; then the way to the right mark, its
## answer and the greeting of the next one. A strip of each, on the screen of the game.
## godot --path . --resolution 1280x720 res://tools/capture_dream_lesson.tscn -- THEME(0-3) pixels|smooth OUT_PREFIX [SEED] [short]

const PLACES: Array[Vector3] = [Vector3(0.0, 0.0, -17.0), Vector3(-14.5, 0.0, -16.0), Vector3(0.0, 0.0, -13.0), Vector3(0.0, 0.0, -22.0)]
const WAY_TEST: GDScript = preload("res://tests/test_dream_way.gd")
const TURNS: float = 3.0

var _stage: DreamStage
var _dream: Dream
var _prefix: String


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var theme: int = int(args[0])
	_prefix = args[2]
	_stage = DreamStage.create(self, theme, int(args[3]) if args.size() > 3 else 11, args[1])
	_dream = _stage.dream
	_dream.knows_the_rule = args.has("short")
	await _stage.wait(1.5)
	_stage.stand(PLACES[theme], Vector3.LEFT if theme == 1 else Vector3.FORWARD)
	_dream.friends.finish()
	for tick: int in 1200:
		if _dream.lesson.stage != DreamLesson.Stage.WAIT:
			break
		await get_tree().physics_frame
	print("FORK right at ", _dream.way.right_place(), " points ", _dream.way.right_way())
	var before: int = -1
	for picture: int in 24:
		await _stage.take()
		for tick: int in 30:
			_follow_him()
			if _dream.lesson.stage != before:
				before = _dream.lesson.stage
				print("STAGE ", before, " at picture ", picture)
			await get_tree().physics_frame
		if _dream.lesson.is_over():
			break
	await _stage.take()
	_stage.save_strip(_prefix + "lesson.png")
	Input.action_release(&"move_forward")
	await _on_to_the_right_one()
	get_tree().quit()


func _follow_him() -> void:
	if _dream.lesson.arman == null:
		return
	var to: Vector3 = DreamWay.flat(_dream.lesson.arman.position - _dream.walker.position)
	if to.normalized().dot(_dream.walker.forward()) < 0.0 and to.length() < 3.5:
		return
	_turn_to(to)
	# A newcomer goes after him, and stops when he stops.
	if to.length() > 5.5 and to.normalized().dot(_dream.walker.forward()) > 0.8:
		Input.action_press(&"move_forward")
	else:
		Input.action_release(&"move_forward")


func _turn_to(to: Vector3) -> void:
	var wanted: float = atan2(-to.x, -to.z)
	_dream.walker.rotation.y += clampf(angle_difference(_dream.walker.rotation.y, wanted), -TURNS / 60.0, TURNS / 60.0)


func _on_to_the_right_one() -> void:
	var reader: Object = (WAY_TEST.get(&"Reader") as GDScript).new()
	reader.set(&"dream", _dream)
	var way: Vector3 = _dream.way.right_way()
	for tick: int in 2400:
		if _dream.way.right_marks > 0:
			break
		if tick % 40 == 0:
			await _stage.take()
		reader.call(&"tick")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	_stage.save_strip(_prefix + "walk.png")
	for picture: int in 16:
		await _stage.take()
		for tick: int in 12:
			# The eyes go where it points.
			if picture >= 5 and _dream.theme != &"house":
				_turn_to(way)
			elif _dream.theme == &"house":
				reader.call(&"tick")
			await get_tree().physics_frame
	Input.action_release(&"move_forward")
	_stage.save_strip(_prefix + "answer.png")
