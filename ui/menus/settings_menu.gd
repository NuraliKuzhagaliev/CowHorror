class_name SettingsMenu
extends PanelContainer
## Volumes, controls, accessibility and the PS1 look. Every change is applied and saved at once.

signal closed

enum Kind { SLIDER, CHECK }

## Each row: translation key, setting name, kind, minimum, maximum, step.
const ROWS: Array[Array] = [
	["SET_VOLUME_MASTER", "volume_master", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_SFX", "volume_sfx", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_VOICE", "volume_voice", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_VOLUME_MUSIC", "volume_music", Kind.SLIDER, 0.0, 1.0, 0.05],
	["SET_MOUSE_SENSITIVITY", "mouse_sensitivity", Kind.SLIDER, 0.1, 10.0, 0.1],
	["SET_FIELD_OF_VIEW", "field_of_view", Kind.SLIDER, 60.0, 100.0, 1.0],
	["SET_INVERT_Y", "invert_y", Kind.CHECK],
	["SET_CROUCH_TOGGLE", "crouch_toggle", Kind.CHECK],
	["SET_HEAD_BOB", "head_bob", Kind.CHECK],
	["SET_CAMERA_SHAKE", "camera_shake", Kind.SLIDER, 0.0, 1.0, 0.5],
	["SET_SUBTITLES", "subtitles", Kind.CHECK],
	["SET_HINTS", "hints", Kind.CHECK],
	["SET_QUALITY", "quality", Kind.SLIDER, 0.0, 2.0, 1.0],
	["SET_PSX_JITTER", "psx_jitter", Kind.SLIDER, 0.0, 1.0, 0.5],
	["SET_PSX_AFFINE", "psx_affine", Kind.CHECK],
	["SET_PSX_DITHER", "psx_dither", Kind.CHECK],
	["SET_PSX_VIGNETTE", "psx_vignette", Kind.CHECK],
]


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = tr("UI_SETTINGS")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for row: Array in ROWS:
		box.add_child(_make_row(row))
	var back: Button = Button.new()
	back.text = tr("UI_BACK")
	back.pressed.connect(closed.emit)
	box.add_child(back)


func _make_row(row: Array) -> Control:
	var line: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = tr(row[0])
	label.custom_minimum_size = Vector2(280.0, 0.0)
	line.add_child(label)
	var setting: String = row[1]
	if row[2] == Kind.CHECK:
		var check: CheckBox = CheckBox.new()
		check.button_pressed = bool(Settings.get(setting))
		check.toggled.connect(_changed.bind(setting))
		line.add_child(check)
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


func _changed(value: Variant, setting: String) -> void:
	Settings.set(setting, value)
	Settings.apply()
	Settings.save()
