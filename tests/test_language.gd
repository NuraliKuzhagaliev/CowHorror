extends GutTest
## The language setting: the system's at first, the player's own afterwards, and everything on screen follows at once.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
const RU_LETTERS: String = "[а-яА-ЯёЁ]"

var _stored: String = ""


func before_each() -> void:
	_stored = Settings.language
	Settings.choose_language("en")


func after_each() -> void:
	Settings.language = _stored
	Settings.apply_language()
	Settings.save()


## What the player reads on every label and button under `root`.
func _words(root: Node) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in root.find_children("*", "Control", true, false):
		if node is Label or node is Button:
			var shown: String = str(node.get(&"text"))
			found.append(tr(shown) if node.can_auto_translate() else shown)
	return found


func _count_russian(words: PackedStringArray) -> int:
	var letters: RegEx = RegEx.create_from_string(RU_LETTERS)
	return Array(words).filter(func(word: String) -> bool: return letters.search(word) != null and word != "Русский").size()


func test_the_first_start_follows_the_system() -> void:
	assert_eq(Settings.language_for("", "ru_RU"), "ru")
	assert_eq(Settings.language_for("", "en_GB"), "en")
	assert_eq(Settings.language_for("", "de_DE"), "en", "no such language: English")
	assert_eq(Settings.language_for("en", "ru_RU"), "en", "the choice wins")
	assert_eq(Settings.language_for("xx", "ru_RU"), "ru", "a damaged file counts as no choice")


func test_the_choice_is_kept_in_the_file() -> void:
	Settings.choose_language("ru")
	Settings.language = ""
	Settings.load_from_disk()
	assert_eq(Settings.language, "ru")
	Settings.choose_language("nonsense")
	assert_eq(Settings.language, "ru", "an unknown language is not taken")


func test_the_row_in_the_settings_changes_the_open_menu_at_once() -> void:
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	assert_eq(_count_russian(_words(menu)), 1, "only the second name of the language row is Russian")
	var row: OptionButton = menu.find_child("Language", true, false) as OptionButton
	assert_not_null(row)
	assert_eq(row.get_item_text(row.selected), "English")
	assert_eq(row.get_item_text(1), "Русский")
	row.item_selected.emit(1)
	assert_eq(TranslationServer.get_locale(), "ru")
	var russian: PackedStringArray = _words(menu)
	assert_has(russian, "Настройки")
	assert_has(russian, "Вкл")
	assert_does_not_have(russian, "Settings")


func test_the_settings_fit_the_smallest_window() -> void:
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	for code: String in Settings.LANGUAGES:
		Settings.choose_language(code)
		await wait_process_frames(2)
		assert_lte(menu.get_combined_minimum_size().y, menu.get_viewport_rect().size.y, code)


func test_the_menus_hold_keys_and_not_words() -> void:
	for made: Control in [MainMenu.new(), PauseMenu.new(), ControlsMenu.new()] as Array[Control]:
		add_child_autofree(made)
		assert_lte(_count_russian(_words(made)), 1, "English first (the language row names itself in both)")
		Settings.choose_language("ru")
		assert_gt(_count_russian(_words(made)), 4, "Russian without opening it again")
		Settings.choose_language("en")


func test_the_hud_follows() -> void:
	var hud: Hud = add_child_autofree(HUD.instantiate())
	hud.show_message("MSG_PLAYER_LEFT", [PlayerRegistry.CHARACTERS[0]])
	hud.show_subtitle(PlayerRegistry.CHARACTERS[0], "HINT_LOCK_1", Color.WHITE)
	hud._on_prompt_changed("PROMPT_OPEN")
	var card: GoalHint = hud.get_node(^"%GoalHint") as GoalHint
	card.waited = GoalHint.WAIT
	card.advance(0.1, "N1_OBJ_RIDE", true, false)
	card.advance(GoalHint.WAIT + 0.1, "N1_OBJ_RIDE", true, false)
	for code: String in ["en", "ru"]:
		Settings.choose_language(code)
		assert_eq((hud.get_node(^"%Message") as Label).text, tr("MSG_PLAYER_LEFT") % tr(PlayerRegistry.CHARACTERS[0]))
		assert_string_contains((hud.get_node(^"%Subtitle") as RichTextLabel).text, tr("HINT_LOCK_1"))
		assert_eq((hud.get_node(^"%Prompt") as Label).text, "[E] " + tr("PROMPT_OPEN"))
		assert_eq((card.get_child(0) as Label).text, tr("HINT_GOALS") % ControlBindings.label_of(&"notebook"))
	assert_string_contains((hud.get_node(^"%Prompt") as Label).text, "Открыть")


func test_the_open_notebook_follows() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	book.set_objective("N1_OBJ_RIDE")
	book.add_hint("DOC_SANDBOX_NOTE_TITLE", "DOC_SANDBOX_NOTE")
	var main: Node = add_child_autofree((load("res://core/main.tscn") as PackedScene).instantiate())
	await wait_process_frames(2)
	var panel: NotebookPanel = main.find_children("*", "NotebookPanel", true, false)[0] as NotebookPanel
	Notebook.current.set_objective("N1_OBJ_RIDE")
	panel._open_reader({"title": "DOC_SANDBOX_NOTE_TITLE", "text": "DOC_SANDBOX_NOTE", "codes": {"code": "77"}})
	Settings.choose_language("ru")
	assert_string_contains((panel.get_node(^"%BookText") as RichTextLabel).text, tr("N1_OBJ_RIDE"))
	assert_string_contains((panel.get_node(^"%ReaderText") as RichTextLabel).text, "77")
	assert_eq(_count_russian(PackedStringArray([(panel.get_node(^"%ReaderText") as RichTextLabel).text])), 1)
	panel._reader.hide()
	NotebookPanel._reading = false


func test_every_text_exists_in_both_languages_with_the_same_blanks() -> void:
	var blanks: RegEx = RegEx.create_from_string("%[-+.0-9]*[sdf]|\\{\\w+\\}")
	var seen: Dictionary[String, String] = {}
	for file_name: String in DirAccess.get_files_at("res://localization"):
		if not file_name.ends_with(".csv"):
			continue
		var file: FileAccess = FileAccess.open("res://localization/" + file_name, FileAccess.READ)
		assert_eq(file.get_csv_line(), PackedStringArray(["keys", "en", "ru"]), file_name)
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row[0] == "":
				continue
			assert_false(seen.has(row[0]), "%s is in %s and %s" % [row[0], seen.get(row[0], ""), file_name])
			seen[row[0]] = file_name
			if row.size() != 3 or row[1].strip_edges() == "" or row[2].strip_edges() == "":
				fail_test("%s in %s needs both languages" % [row[0], file_name])
				continue
			var sides: Array[Array] = []
			for text: String in [row[1], row[2]]:
				var found: Array = blanks.search_all(text).map(func(hit: RegExMatch) -> String: return hit.get_string())
				if not text.contains("{"):
					sides.append(found)
				else:
					found.sort()
					sides.append(found)
			assert_eq(sides[0], sides[1], row[0])
