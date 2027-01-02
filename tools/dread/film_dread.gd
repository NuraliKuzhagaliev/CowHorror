extends Node
## The dark cards and the notebook in the real game (the farm by night), for a film with sound. Not shipped.
##   godot --path . --resolution 1280x720 --write-movie OUT.avi --fixed-fps 30 res://tools/dread/film_dread.tscn -- en|ru
## Prints the second at which it is worth looking (FILM_FROM).

const MAIN: PackedScene = preload("res://core/main.tscn")
const AT: Vector3 = Vector3(60.0, 0.05, -20.0)

var _main: Node
var _frames_gone: int = 0


func _process(_delta: float) -> void:
	_frames_gone += 1


func _ready() -> void:
	Settings.choose_language(OS.get_cmdline_user_args()[0])
	_main = MAIN.instantiate()
	add_child(_main)
	await _wait(0.7)
	for menu: Node in _main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	CutscenePlayer.enabled = false
	_main.call(&"_start_chapter", 2)
	var level: Node3D = null
	while level == null or Graybox.players(get_tree()).is_empty():
		await get_tree().process_frame
		for node: Node in _main.find_children("*", "FarmsteadStory", true, false):
			level = node.get_parent() as Node3D
	await _wait(6.0)
	var player: Player = Graybox.players(get_tree())[0]
	level.story.set_physics_process(false)
	level.story._write_checklist()
	(level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["TorchBarnTable"].take(player)
	player.global_position = AT
	player.reset_physics_interpolation()
	var notice: HudNotice = _main.find_child("Notice", true, false) as HudNotice
	notice.clear()
	notice.watch_objective(Notebook.current.objective_key)
	notice.clear()
	notice._objective = Notebook.current.objective_key
	await _wait(2.0)
	print("FILM_FROM %.2f" % (_frames_gone / 30.0))
	await _wait(1.0)
	notice.push(HudNotice.Kind.OBJECTIVE, "F2_OBJ_KEY")
	await _wait(6.5)
	notice.push(HudNotice.Kind.HINT, "F2_HINT_KEY_BACK")
	await _wait(6.5)
	Input.action_press(&"notebook")
	await _wait(9.0)
	Input.action_release(&"notebook")
	await _wait(2.5)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
