class_name GoalHint
extends PanelContainer
## A card that slides in from the right when the player has been on the same objective for a long time: which key shows
## the current objective. Off with the hints setting. The HUD drives it, each player has their own clock.

## Seconds on one objective before the card comes, and before it comes again (also after the notebook was opened).
const WAIT: float = 120.0
const AGAIN: float = 240.0
const SHOWN: float = 9.0
const SLIDE: float = 0.45
const WIDTH: float = 330.0
const MARGIN: float = 16.0
const BACK: Color = Color(0.05, 0.05, 0.06, 0.86)
const ACCENT: Color = Color(0.86, 0.68, 0.36)

## Seconds spent on the objective since it changed, the card left or the notebook was opened.
var waited: float = 0.0

var _objective: String = ""
var _next: float = WAIT
var _left: float = 0.0
var _out: float = 0.0
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BACK
	box.border_color = ACCENT
	box.border_width_left = 4
	box.set_content_margin_all(14.0)
	add_theme_stylebox_override(&"panel", box)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.3
	anchor_bottom = 0.3
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _label != null:
		_write()


func _write() -> void:
	_label.text = tr("HINT_GOALS") % ControlBindings.label_of(&"notebook")


## True while the card is called in.
func is_called() -> bool:
	return _left > 0.0


## `may_show` is false while the player cannot or need not read it (dead, reading a page, a scene).
func advance(delta: float, objective: String, may_show: bool, book_open: bool) -> void:
	if objective != _objective:
		_objective = objective
		_rest(WAIT)
	if book_open:
		_rest(AGAIN)
		# The book lies over its edge: it goes at once.
		_out = 0.0
	if not Settings.hints or objective == "":
		_rest(WAIT)
	elif _left > 0.0:
		_left = maxf(_left - delta, 0.0) if may_show else 0.0
	elif may_show:
		waited += delta
		if waited >= _next:
			_rest(AGAIN)
			_left = SHOWN
			_write()
	_out = move_toward(_out, 1.0 if _left > 0.0 else 0.0, delta / SLIDE)
	_place()


func _rest(next: float) -> void:
	waited = 0.0
	_next = next
	_left = 0.0


func _place() -> void:
	visible = _out > 0.0
	offset_right = lerpf(WIDTH + MARGIN, -MARGIN, ease(_out, 0.4))
	offset_left = offset_right - WIDTH
