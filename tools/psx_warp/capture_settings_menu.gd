extends Node
## Screenshot of the settings menu with the "PS1 effect" row (Russian and English), for review.
## Run in a real window: godot --path . res://tools/psx_warp/capture_settings_menu.tscn


func _ready() -> void:
	for locale: String in ["ru", "en"]:
		TranslationServer.set_locale(locale)
		var menu: SettingsMenu = SettingsMenu.new()
		menu.position = Vector2(20.0, 10.0)
		add_child(menu)
		for _i: int in 4:
			await RenderingServer.frame_post_draw
		var choice: OptionButton = menu.find_children("*", "OptionButton", true, false).back() as OptionButton
		print(locale, " PS1 choice: ", choice.get_item_text(choice.selected), " of ", choice.item_count)
		get_viewport().get_texture().get_image().save_png("res://captures/psx_warp/settings_menu_%s.png" % locale)
		menu.queue_free()
		await get_tree().process_frame
	get_tree().quit()
