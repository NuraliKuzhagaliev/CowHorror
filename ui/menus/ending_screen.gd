class_name EndingScreen
extends Control
## The ending: its text cards one after another (the last says the story goes on), then the summary (time, team
## deaths, survivors, endings found x/2) and a button back to the main menu.

signal closed

const CARD_SECONDS: float = 6.0

var ending: StringName = &"A"
var stats: Dictionary = {}

var _label: Label
var _button: Button
var _cards: Array = []
var _next_card: int = 0
var _is_summary: bool = false


static func show_on(parent: Node, picked: StringName, summary: Dictionary) -> EndingScreen:
	var screen: EndingScreen = EndingScreen.new()
	screen.ending = picked
	screen.stats = summary
	parent.add_child(screen)
	return screen


## The summary text; static so a test can read it without drawing anything.
static func summary_text(summary: Dictionary, translate: Callable) -> String:
	var seconds: int = int(summary.get("seconds", 0))
	var text: String = (
		"%s: %02d:%02d\n%s: %d\n%s: %d / %d\n%s: %d / %d"
		% [
			translate.call("END_STAT_TIME"), seconds / 60, seconds % 60,
			translate.call("END_STAT_DEATHS"), int(summary.get("deaths", 0)),
			translate.call("END_STAT_SURVIVORS"), int(summary.get("survivors", 1)), int(summary.get("team", 1)),
			translate.call("END_STAT_ENDINGS"), int(summary.get("endings", 0)), Profile.ENDINGS_TOTAL,
		]
	)
	# The story goes on: there is no ending to count yet.
	return text.substr(0, text.rfind("\n")) if bool(summary.get("is_pause", false)) else text


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	GrimTheme.wear(self)
	add_child(GrimTheme.stain())
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(900.0, 0.0)
	column.add_theme_constant_override(&"separation", 32)
	centre.add_child(column)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(900.0, 0.0)
	_label.add_theme_font_size_override(&"font_size", 24)
	column.add_child(_label)
	_button = Button.new()
	_button.text = "END_TO_MENU"
	_button.visible = false
	_button.custom_minimum_size = Vector2(380.0, 44.0)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(_close)
	column.add_child(_button)
	_cards = Chapters.ENDING_CARDS.get(ending, []) as Array
	_show_next()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _is_summary:
		_label.text = summary_text(stats, tr)


func _show_next() -> void:
	if _next_card < _cards.size():
		var key: String = String(_cards[_next_card])
		if key == "END_C_2" and bool(stats.get("burned", false)):
			key = "C5_END_C_2_BURNED"
		_label.text = key
		_next_card += 1
		_label.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(_label, "modulate:a", 1.0, 0.8)
		tween.tween_interval(CARD_SECONDS - 1.6)
		tween.tween_property(_label, "modulate:a", 0.0, 0.8)
		tween.tween_callback(_show_next)
		return
	_is_summary = true
	_label.text = summary_text(stats, tr)
	_label.modulate.a = 1.0
	_button.visible = true


func _close() -> void:
	closed.emit()
	queue_free()
