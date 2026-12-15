class_name SettingsMenu
extends PanelContainer
## Volumes, controls, accessibility and the PS1 look. Every change is applied and saved at once.

signal closed

enum Kind { SLIDER, CHECK, CHOICE }

## Each row: translation key, setting name, kind, then minimum, maximum, step (a slider) or the
## translation keys of the choices in order (a choice: the setting holds the chosen index).
const ROWS: Array[Array] = [
	["SET_VOLUME_MASTER", "volume_master", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_SFX", "volume_sfx", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_VOICE", "volume_voice", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_MUSIC", "volume_music", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_AMBIENCE", "volume_ambience", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_MOUSE_SENSITIVITY", "mouse_sensitivity", Kind.SLIDER, 0.1, 10.0, 0.1],
	["SET_FIELD_OF_VIEW", "field_of_view", Kind.SLIDER, 60.0, 100.0, 1.0],
	["SET_INVERT_Y", "invert_y", Kind.CHECK],
	["SET_CROUCH_TOGGLE", "crouch_toggle", Kind.CHECK],
	["SET_HEAD_BOB", "head_bob", Kind.CHECK],
	["SET_CAMERA_SHAKE", "camera_shake", Kind.SLIDER, 0.0, 1.0, 0.5],
	["SET_SUBTITLES", "subtitles", Kind.CHECK],
	["SET_SUBTITLE_SIZE", "subtitle_size", Kind.SLIDER, 0.8, 1.8, 0.2],
	["SET_HINTS", "hints", Kind.CHECK],
	["SET_MIC_DETECTION", "mic_detection", Kind.CHOICE, ["SET_MIC_OFF", "SET_MIC_REDUCED", "SET_MIC_FULL"]],
	["SET_QUALITY", "quality", Kind.SLIDER, 0.0, 2.0, 1.0],
	["SET_PSX_EFFECT", "psx_effect", Kind.CHOICE, ["SET_PSX_OFF", "SET_PSX_WEAK", "SET_PSX_DEFAULT", "SET_PSX_STRONG"]],
	["SET_PSX_DITHER", "psx_dither", Kind.CHECK],
	["SET_PSX_VIGNETTE", "psx_vignette", Kind.CHECK],
]


var _box: VBoxContainer
var _controls: ControlsMenu


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = tr("UI_SETTINGS")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for row: Array in ROWS:
		box.add_child(_make_row(row))
	var clean: Button = Button.new()
	clean.text = tr("UI_CLEAN_PRESET")
	clean.pressed.connect(_clean_preset)
	box.add_child(clean)
	var controls: Button = Button.new()
	controls.text = tr("UI_CONTROLS")
	controls.pressed.connect(_show_controls)
	box.add_child(controls)
	var back: Button = Button.new()
	back.text = tr("UI_BACK")
	back.pressed.connect(closed.emit)
	box.add_child(back)
	_box = box
	_controls = ControlsMenu.new()
	_controls.visible = false
	_controls.closed.connect(_hide_controls)
	add_child(_controls)


func _clean_preset() -> void:
	Settings.apply_clean_preset()
	# Rebuild the rows so the sliders and checks show the new values.
	for child: Node in _box.get_children():
		child.queue_free()
	_box.queue_free()
	_controls.queue_free()
	_ready.call_deferred()


func _show_controls() -> void:
	_box.visible = false
	_controls.visible = true


func _hide_controls() -> void:
	_controls.visible = false
	_box.visible = true


func _make_row(row: Array) -> Control:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	var label: Label = Label.new()
	label.text = tr(row[0])
	label.custom_minimum_size = Vector2(340.0, 0.0)
	label.clip_text = true
	line.add_child(label)
	var setting: String = row[1]
	if row[2] == Kind.CHECK:
		# A toggle button that says On or Off: the default check box is invisible when unchecked.
		var check: Button = Button.new()
		check.toggle_mode = true
		check.custom_minimum_size = Vector2(80.0, 0.0)
		check.button_pressed = bool(Settings.get(setting))
		check.text = tr("UI_ON") if check.button_pressed else tr("UI_OFF")
		check.toggled.connect(_toggled.bind(setting, check))
		line.add_child(check)
	elif row[2] == Kind.CHOICE:
		var choice: OptionButton = OptionButton.new()
		choice.custom_minimum_size = Vector2(220.0, 0.0)
		for key: String in row[3]:
			choice.add_item(tr(key))
		choice.selected = clampi(int(Settings.get(setting)), 0, choice.item_count - 1)
		choice.item_selected.connect(_changed.bind(setting))
		line.add_child(choice)
	else:
		var slider: HSlider = HSlider.new()
		slider.min_value = row[3]
		slider.max_value = row[4]
		slider.step = row[5]
		slider.value = float(Settings.get(setting))
		slider.custom_minimum_size = Vector2(220.0, 0.0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(_changed.bind(setting))
		line.add_child(slider)
	return line


func _toggled(value: bool, setting: String, button: Button) -> void:
	button.text = tr("UI_ON") if value else tr("UI_OFF")
	_changed(value, setting)


func _changed(value: Variant, setting: String) -> void:
	Settings.set(setting, value)
	Settings.apply()
	Settings.save()
