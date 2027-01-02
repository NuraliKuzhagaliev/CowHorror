class_name HudNotice
extends PanelContainer
## A short card at the top of the screen, clear of the subtitles and messages at the bottom: "Objective updated" with the
## new objective when the notebook's objective changes, and the hints the host gives a stuck team (`Notebook.give_hint`).
## One card at a time, the rest wait; the same words do not come again within `REPEAT_AFTER` seconds, and of several
## objectives in a row only the last is shown. While the player cannot read it (a scene, dead) the cards wait, and so they do
## under the open notebook, which lies over the same place: the card comes back with the time it had left.
## It is a dark thing that happens to the player (`DreadCard`, `DreadSounds`): a nail writes an objective, a hint is whispered.

const OBJECTIVE_SECONDS: float = 5.0
const HINT_SECONDS: float = 9.0
const REPEAT_AFTER: float = 60.0
const MAX_WAITING: int = 3
const FADE: float = 0.25
const WIDTH: float = 664.0
const TOP: float = 0.06
## The words are there, all of them, after this; what runs over the card needs longer.
const WRITTEN_IN: float = 0.9
const RUNS_FOR: float = 6.0
const SOUND: Dictionary[Kind, StringName] = {Kind.OBJECTIVE: &"goal", Kind.HINT: &"hint"}

enum Kind { OBJECTIVE, HINT }

## The card on screen: {"kind": Kind, "text": key}, or {}.
var current: Dictionary = {}
## Cards that wait for their turn, oldest first.
var waiting: Array[Dictionary] = []

var _objective: String = ""
var _left: float = 0.0
var _clock: float = 0.0
var _shown_at: Dictionary[String, float] = {}
## Seconds the card on screen has been read.
var _age: float = 0.0
var _title: Label
var _text: Label
var _runs: TextureRect
var _voice: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_runs = DreadCard.dress(self)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = DreadCard.line(DreadCard.TITLE_SIZE, GrimTheme.TITLE)
	_text = DreadCard.line(DreadCard.TEXT_SIZE, GrimTheme.INK)
	for label: Label in [_title, _text] as Array[Label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = TOP
	anchor_bottom = TOP
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	grow_vertical = Control.GROW_DIRECTION_END
	modulate.a = 0.0
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _text != null:
		_write()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		DreadSounds.cut(_voice)


## The notebook's objective, every frame: a change (to something) is a card.
func watch_objective(key: String) -> void:
	if key == _objective:
		return
	_objective = key
	if key != "":
		push(Kind.OBJECTIVE, key)


## Asks for a card. False when the same words were shown a moment ago or are already waiting.
func push(kind: Kind, key: String, codes: Dictionary = {}) -> bool:
	var words: String = _words(key, codes)
	if key == "" or current.get("text", "") == key and current.get("codes", {}) == codes:
		return false
	if _shown_at.has(words) and _clock - _shown_at[words] < REPEAT_AFTER:
		return false
	for card: Dictionary in waiting:
		if card["text"] == key and card.get("codes", {}) == codes:
			return false
	if kind == Kind.OBJECTIVE:
		# An objective that was overtaken before it was shown is old news.
		waiting = waiting.filter(func(card: Dictionary) -> bool: return card["kind"] != Kind.OBJECTIVE)
	waiting.append({"kind": kind, "text": key, "codes": codes})
	while waiting.size() > MAX_WAITING:
		waiting.pop_front()
	return true


## `may_show` false while the player cannot read it; `book_open` while the notebook is held open (it says what an objective says).
func advance(delta: float, may_show: bool, book_open: bool) -> void:
	_clock += delta
	if book_open:
		waiting = waiting.filter(func(card: Dictionary) -> bool: return card["kind"] != Kind.OBJECTIVE)
		if current.get("kind", -1) == Kind.OBJECTIVE:
			_left = 0.0
		# Not one frame of the one text over the other.
		modulate.a = 0.0
	var is_read: bool = may_show and not book_open
	if not current.is_empty():
		if is_read:
			_left -= delta
			_age += delta
		if _left <= 0.0:
			current = {}
	# The next card comes when the last one has faded out.
	if current.is_empty() and is_read and not waiting.is_empty() and modulate.a <= 0.0:
		current = waiting.pop_front()
		_left = OBJECTIVE_SECONDS if current["kind"] == Kind.OBJECTIVE else HINT_SECONDS
		_shown_at[_words(str(current["text"]), current["codes"] as Dictionary)] = _clock
		_age = 0.0
		_write()
		DreadSounds.cut(_voice)
		_voice = DreadSounds.play(self, SOUND[current["kind"] as Kind])
	if not current.is_empty():
		_text.visible_ratio = clampf(_age / WRITTEN_IN, 0.0, 1.0)
		DreadCard.run(_runs, _age / RUNS_FOR)
		_title.self_modulate.a = DreadCard.light(_age)
	var wanted: float = 1.0 if not current.is_empty() and is_read else 0.0
	modulate.a = move_toward(modulate.a, wanted, delta / FADE)
	visible = modulate.a > 0.0


## Another chapter has begun: a hint about the last one that was not read in time (the player lay dead) is old news.
func forget_hints() -> void:
	waiting = waiting.filter(func(card: Dictionary) -> bool: return card["kind"] != Kind.HINT)
	if current.get("kind", -1) == Kind.HINT:
		current = {}


## A session is over: nothing waits, nothing is remembered, nothing is on screen.
func clear() -> void:
	waiting.clear()
	current = {}
	_shown_at.clear()
	_objective = ""
	_left = 0.0
	modulate.a = 0.0
	visible = false


## True while a card is on screen (or fading in).
func is_showing() -> bool:
	return not current.is_empty()


## What tells one card from another, whatever the language.
static func _words(key: String, codes: Dictionary) -> String:
	return key if codes.is_empty() else "%s %s" % [key, codes]


func _write() -> void:
	if current.is_empty():
		return
	if current["kind"] == Kind.OBJECTIVE:
		_title.text = tr("HUD_OBJ_UPDATED") % ControlBindings.label_of(&"notebook")
	else:
		_title.text = tr("HUD_HINT")
	# A hint may name a key, whatever it is bound to.
	# An objective is a few words, a hint is often three lines: those are in letters one can read at a glance.
	var is_hint: bool = current["kind"] == Kind.HINT
	_text.add_theme_font_override(&"font", GrimTheme.PLAIN if is_hint else _title.get_theme_font(&"font"))
	_text.add_theme_font_size_override(&"font_size", DreadCard.HINT_SIZE if is_hint else DreadCard.TEXT_SIZE)
	_text.text = Notebook.fill(str(current["text"]), current["codes"] as Dictionary).format({"interact": ControlBindings.label_of(&"interact")})
