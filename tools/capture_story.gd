extends Node
## Boots the real Main scene solo, starts each chapter from the list and saves a picture of what the
## first player sees, with the PS1 look on. Run in a window (not headless), see the gd-capture skill:
##   godot --path . res://tools/capture_story.tscn -- <output folder>

const MAIN: PackedScene = preload("res://core/main.tscn")
const SHOTS_PER_CHAPTER: int = 2

var _out: String = "res://captures/story"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("res://") else _out)
	var main: Node = MAIN.instantiate()
	add_child(main)
	await _frames(30)
	for menu: Node in main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	for chapter: int in range(1, Chapters.count() + 1):
		main.call(&"_start_chapter", chapter)
		await _frames(40)
		_save("ch%d_card" % chapter)
		await get_tree().create_timer(6.5).timeout
		for shot: int in SHOTS_PER_CHAPTER:
			_save("ch%d_%d" % [chapter, shot])
			await _frames(60)
	get_tree().quit()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _save(name_: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [_out, name_])
