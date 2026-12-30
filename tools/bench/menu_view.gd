extends Node
## Pictures of the settings menu (its graphics rows) in both languages: out=FOLDER. Nothing is saved.


func _ready() -> void:
	var out: String = "user://"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.02, 0.025, 0.04)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for language: String in ["en", "ru"]:
		TranslationServer.set_locale(language)
		var menu: SettingsMenu = SettingsMenu.new()
		menu.set_anchors_preset(Control.PRESET_FULL_RECT)
		back.add_child(menu)
		await get_tree().process_frame
		await get_tree().process_frame
		for node: Node in menu.find_children("*", "Label", true, false):
			if (node as Label).text == "SET_SHOW_FPS":
				for bar: Node in menu.find_children("*", "ScrollContainer", true, false):
					(bar as ScrollContainer).ensure_control_visible(node as Control)
		for frame: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [out, language])
		menu.free()
	get_tree().quit()
