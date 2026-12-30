class_name SettingsMenu
extends PanelContainer
## Volumes, controls, accessibility and the PS1 look. Every change is applied and saved at once.

signal closed

enum Kind { SLIDER, CHECK, CHOICE, WORD, BRIGHTNESS }

## Each row: translation key, setting name, kind, then minimum, maximum, step (a slider) or the
## translation keys of the choices in order (a choice: the setting holds the chosen index; a word: it holds the word or
## the number of the list after the keys).
## The brightness is not set here but in the dark: its row opens BrightnessScreen.
const ROWS: Array[Array] = [
	["SET_VOLUME_MASTER", "volume_master", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_SFX", "volume_sfx", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_VOICE", "volume_voice", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_MUSIC", "volume_music", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_AMBIENCE", "volume_ambience", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_MOUSE_SENSITIVITY", "mouse_sensitivity", Kind.SLIDER, 0.1, 10.0, 0.1],
	["SET_FIELD_OF_VIEW", "field_of_view", Kind.SLIDER, 60.0, 100.0, 1.0],
	["SET_BRIGHTNESS", "brightness", Kind.BRIGHTNESS],
	["SET_INVERT_Y", "invert_y", Kind.CHECK],
	["SET_CROUCH_TOGGLE", "crouch_toggle", Kind.CHECK],
	["SET_PHONE_CONTROL", "phone_control", Kind.WORD, ["SET_PHONE_ARROWS", "SET_PHONE_MOUSE"], ["arrows", "mouse"]],
	["SET_HEAD_BOB", "head_bob", Kind.CHECK],
	["SET_CAMERA_SHAKE", "camera_shake", Kind.SLIDER, 0.0, 1.0, 0.5],
	["SET_SCARES", "scares", Kind.CHOICE, ["SET_SCARES_FULL", "SET_SCARES_SOFT"]],
	["SET_SUBTITLES", "subtitles", Kind.CHECK],
	["SET_SUBTITLE_SIZE", "subtitle_size", Kind.SLIDER, 0.8, 1.8, 0.2],
	["SET_HINTS", "hints", Kind.CHECK],
	["SET_MIC_DETECTION", "mic_detection", Kind.CHOICE, ["SET_MIC_OFF", "SET_MIC_REDUCED", "SET_MIC_FULL"]],
	["SET_QUALITY", "quality", Kind.CHOICE, GraphicsLevels.NAMES],
	["SET_PICTURE", "picture", Kind.CHOICE, ["SET_PICTURE_PIXELS", "SET_PICTURE_SMOOTH"]],
	["SET_FRAME_LIMIT", "frame_limit", Kind.WORD, FramePace.NAMES, FramePace.LIMITS],
	["SET_VSYNC", "vsync", Kind.CHECK],
	["SET_SHOW_FPS", "show_fps", Kind.CHECK],
	["SET_PSX_EFFECT", "psx_effect", Kind.CHOICE, ["SET_PSX_OFF", "SET_PSX_WEAK", "SET_PSX_DEFAULT", "SET_PSX_STRONG"]],
	["SET_PSX_DITHER", "psx_dither", Kind.CHECK],
	["SET_PSX_VIGNETTE", "psx_vignette", Kind.CHECK],
]


## Kept free above and below the panel; the title and the three buttons stay in sight while the rows scroll.
const SCREEN_MARGIN: float = 24.0
const BACK: Color = Color(0.05, 0.05, 0.06, 0.94)
const PADDING: float = 16.0
## Wide enough for "Full screen: 2560 × 1600" in Russian.
const CONTROL_WIDTH: float = 300.0
const HINT_SIZE: int = 13
const HINT_COLOUR: Color = Color(0.7, 0.7, 0.68)

var _scroll: ScrollContainer
var _rows: VBoxContainer
var _box: VBoxContainer
var _controls: ControlsMenu


func _ready() -> void:
	var back_style: StyleBoxFlat = StyleBoxFlat.new()
	back_style.bg_color = BACK
	back_style.set_content_margin_all(PADDING)
	add_theme_stylebox_override(&"panel", back_style)
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = "UI_SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_rows.add_child(_make_language_row())
	_rows.add_child(_make_screen_row())
	for row: Array in ROWS:
		_rows.add_child(_make_row(row))
		if row[1] == "picture":
			_rows.add_child(_make_hint("SET_PICTURE_HINT" if WorldPicture.can_be_smooth() else "SET_PICTURE_ONLY"))
	var clean: Button = Button.new()
	clean.text = "UI_CLEAN_PRESET"
	clean.pressed.connect(_clean_preset)
	box.add_child(clean)
	var controls: Button = Button.new()
	controls.text = "UI_CONTROLS"
	controls.pressed.connect(_show_controls)
	box.add_child(controls)
	var back: Button = Button.new()
	back.text = "UI_BACK"
	back.pressed.connect(closed.emit)
	box.add_child(back)
	_box = box
	_controls = ControlsMenu.new()
	_controls.visible = false
	_controls.closed.connect(_hide_controls)
	add_child(_controls)
	if not get_viewport().size_changed.is_connected(_fit_to_screen):
		get_viewport().size_changed.connect(_fit_to_screen)
	_fit_to_screen()


## The rows are as tall as they need, or as the window lets them.
func _fit_to_screen() -> void:
	var wanted: float = _rows.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = 0.0
	var others: float = _box.get_combined_minimum_size().y + PADDING * 2.0
	var room: float = get_viewport_rect().size.y - SCREEN_MARGIN * 2.0 - others
	_scroll.custom_minimum_size.y = maxf(minf(wanted, room), 0.0)


func _clean_preset() -> void:
	Settings.apply_clean_preset()
	# Rebuild the rows so the sliders and checks show the new values.
	for child: Node in _box.get_children():
		child.queue_free()
	_box.queue_free()
	_controls.queue_free()
	_ready.call_deferred()


## Esc: out of the controls, then out of the settings.
func step_back() -> void:
	if _controls.visible:
		_hide_controls()
	else:
		closed.emit()


func _show_controls() -> void:
	_box.visible = false
	_controls.visible = true


func _hide_controls() -> void:
	_controls.visible = false
	_box.visible = true


func _make_line(key: String) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	var label: Label = Label.new()
	# A key, not words: the label follows a change of the language by itself.
	label.text = key
	label.custom_minimum_size = Vector2(340.0, 0.0)
	label.clip_text = true
	line.add_child(label)
	return line


## A small line under a row that says what the choice does not do.
func _make_hint(key: String) -> Control:
	var line: HBoxContainer = _make_line("")
	var hint: Label = Label.new()
	hint.text = key
	hint.add_theme_font_size_override(&"font_size", HINT_SIZE)
	hint.add_theme_color_override(&"font_color", HINT_COLOUR)
	line.add_child(hint)
	return line


## Each language under its own name, so it can be found from any other one.
func _make_language_row() -> Control:
	var line: HBoxContainer = _make_line("SET_LANGUAGE")
	var choice: OptionButton = OptionButton.new()
	choice.name = "Language"
	choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	choice.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
	var codes: Array[String] = Settings.LANGUAGES.keys()
	for code: String in codes:
		choice.add_item(Settings.LANGUAGES[code])
	choice.selected = codes.find(Settings.current_language())
	choice.item_selected.connect(func(index: int) -> void: Settings.choose_language(codes[index]))
	line.add_child(choice)
	return line


func _make_screen_row() -> Control:
	var line: HBoxContainer = _make_line("SET_SCREEN")
	var choice: ScreenChoice = ScreenChoice.new()
	choice.name = "Screen"
	choice.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
	line.add_child(choice)
	return line


func _make_row(row: Array) -> Control:
	var line: HBoxContainer = _make_line(row[0])
	var setting: String = row[1]
	if row[2] == Kind.CHECK:
		# A toggle button that says On or Off: the default check box is invisible when unchecked.
		var check: Button = Button.new()
		check.toggle_mode = true
		check.custom_minimum_size = Vector2(80.0, 0.0)
		check.button_pressed = bool(Settings.get(setting))
		check.text = "UI_ON" if check.button_pressed else "UI_OFF"
		check.toggled.connect(_toggled.bind(setting, check))
		line.add_child(check)
	elif row[2] == Kind.CHOICE:
		var choice: OptionButton = OptionButton.new()
		choice.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
		for key: String in row[3]:
			choice.add_item(key)
		choice.selected = clampi(int(Settings.get(setting)), 0, choice.item_count - 1)
		if setting == "picture" and not WorldPicture.can_be_smooth():
			# What is stored stays: the same file may be used with a better card.
			choice.selected = Settings.Picture.PIXELS
			choice.set_item_disabled(Settings.Picture.SMOOTH, true)
		choice.item_selected.connect(_changed.bind(setting))
		line.add_child(choice)
	elif row[2] == Kind.WORD:
		var word: OptionButton = OptionButton.new()
		word.name = "Word"
		word.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
		for key: String in row[3]:
			word.add_item(key)
		word.selected = maxi((row[4] as Array).find(Settings.get(setting)), 0)
		word.item_selected.connect(func(index: int) -> void: _changed((row[4] as Array)[index], setting))
		line.add_child(word)
	elif row[2] == Kind.BRIGHTNESS:
		var open: Button = Button.new()
		open.name = "Brightness"
		open.text = "BRIGHT_SET"
		open.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
		open.pressed.connect(func() -> void: BrightnessScreen.open(self, self))
		line.add_child(open)
	else:
		var slider: HSlider = HSlider.new()
		slider.min_value = row[3]
		slider.max_value = row[4]
		slider.step = row[5]
		slider.value = float(Settings.get(setting))
		slider.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(_changed.bind(setting))
		line.add_child(slider)
	return line


func _toggled(value: bool, setting: String, button: Button) -> void:
	button.text = "UI_ON" if value else "UI_OFF"
	_changed(value, setting)


func _changed(value: Variant, setting: String) -> void:
	Settings.set(setting, value)
	Settings.apply()
	Settings.save()
