class_name PaperReader
extends Control
## Reading a paper before the eyes: a newspaper with its two sides, a torn-off half of a page, the farmer's diary spread
## by spread, where a half that was just found flies into its place (after the map artist's `paper_reader.gd`). Only on
## the peer who reads. The world goes on: a new step, a blow, somebody who hunts the reader, E or Esc put it away.
##   PaperReader.open(player, "news_05" | "diary_book" | "diary_07")
## X (`ItemInspect.ACTION`) shows the same words in print, in the player's language; the arrows or the wheel turn pages.

signal opened(id: String)
signal closed

enum Mode { NONE, NEWS, SHEET, DIARY }

const SOUNDS: String = "res://assets/audio/papers/%s.wav"
const PAGE: Vector2 = Vector2(384.0, 512.0)
const NEWS: Vector2 = Vector2(384.0, 528.0)
const COVER_PIECE: Rect2 = Rect2(0.0, 0.0, 181.0, 256.0)
## The share of the screen's height a page takes.
const FILL: float = 0.86
const BACK: Color = Color(0.02, 0.015, 0.01, 0.8)
const LEATHER: Color = Color(0.22, 0.09, 0.09)
const TAPE: Color = Color(0.82, 0.7, 0.4, 0.5)
const PLATE: Color = Color(0.05, 0.05, 0.06, 0.9)
const RISE: float = 0.32
const FLIP: float = 0.3
const FLY: float = 0.7
## Pages of his second handwriting show another page for a moment now and then.
const FLASH_SECONDS: float = 0.09
const FLASH_EVERY: Vector2 = Vector2(4.0, 9.0)
const FLASH_PAGE: int = 9
## A monster after somebody this near ends every reading.
const HUNTED_WITHIN: float = 30.0
const STEP_FROM: float = 0.2
const TEXT_WIDTH: float = 420.0
## The E or Esc that closes it does nothing else.
const CLOSE_GRACE_MSEC: int = 300

static var current: PaperReader
static var _closed_at: int = -CLOSE_GRACE_MSEC

var mode: Mode = Mode.NONE
var id: String = ""
## The diary: -1 the cover, then two pages each. A newspaper: 0 or 1, its side.
var spread: int = 0
var is_text_shown: bool = false

var _player: Player
var _rise: float = 0.0
var _flip: float = 0.0
var _way: int = 1
var _fly: float = 0.0
## The half that was just found (0: none).
var _new: int = 0
var _time: float = 0.0
var _flash_in: float = 0.0
## The feet stood still once since it was opened: from now on a step puts it away.
var _stood: bool = false
var _pictures: Dictionary[String, Texture2D] = {}
var _hint: Label
var _panel: PanelContainer
var _text: Label
var _speaker: AudioStreamPlayer


static func open(player: Player, id_of: String) -> void:
	if current != null and is_instance_valid(current):
		current._open(player, id_of)


## The diary out of the notebook, for the player of this peer. False when the team has nothing of it.
static func open_diary(tree: SceneTree) -> bool:
	if Diary.is_empty():
		return false
	for player: Player in Graybox.players(tree):
		if player.is_multiplayer_authority():
			open(player, "diary_book" if Diary.has_book() else "diary_%02d" % Diary.found()[0])
			return is_open()
	return false


static func is_open() -> bool:
	return current != null and is_instance_valid(current) and current.mode != Mode.NONE


## The use button belongs to the reader, or did a moment ago.
static func blocks_interaction() -> bool:
	return is_open() or Time.get_ticks_msec() - _closed_at < CLOSE_GRACE_MSEC


static func close_page() -> void:
	if is_open():
		current.close()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = Settings.BUS_SFX
	_speaker.volume_db = -8.0
	add_child(_speaker)
	_hint = _label(20)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -52.0
	_hint.offset_bottom = -18.0
	_hint.add_theme_stylebox_override(&"normal", _plate(4.0))
	add_child(_hint)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override(&"panel", _plate(20.0))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_right = -28.0
	add_child(_panel)
	_text = _label(22)
	_text.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_text)


static func _plate(margin: float) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE
	plate.set_content_margin_all(margin)
	plate.content_margin_left = maxf(margin, 12.0)
	plate.content_margin_right = maxf(margin, 12.0)
	return plate


static func _label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and mode != Mode.NONE:
		_write()


# ---- opening, turning, closing ----------------------------------------------------------------------------------------

func _open(player: Player, id_of: String) -> void:
	_player = player
	if _must_put_away():
		player.show_message("PAPER_MSG_NOT_NOW")
		return
	id = id_of
	_new = 0
	var number: int = Papers.sheet_number(id_of)
	if id_of.begins_with("news_"):
		mode = Mode.NEWS
		spread = 0
	elif Diary.has_book():
		mode = Mode.DIARY
		spread = -1 if number == 0 else (number - 1) / 2
		_new = number
	else:
		mode = Mode.SHEET
		spread = number
	_rise = 0.0
	_flip = 0.0
	_fly = 1.0 if _new > 0 else 0.0
	_flash_in = randf_range(FLASH_EVERY.x, FLASH_EVERY.y)
	_stood = false
	is_text_shown = false
	visible = true
	_play("paper_unfold" if mode == Mode.NEWS else "paper_take")
	_write()
	opened.emit(id)


func close() -> void:
	if mode == Mode.NONE:
		return
	mode = Mode.NONE
	visible = false
	_closed_at = Time.get_ticks_msec()
	_play("paper_put")
	closed.emit()


func turn(by: int) -> void:
	var to: int = spread + by
	match mode:
		Mode.NEWS:
			to = posmod(to, 2)
		Mode.DIARY:
			to = clampi(to, -1, ceili(Diary.SHEETS / 2.0) - 1)
		Mode.SHEET:
			var found: Array[int] = Diary.found()
			to = found[posmod(found.find(spread) + by, found.size())] if not found.is_empty() else spread
	if to == spread:
		return
	spread = to
	_way = signi(by)
	_flip = 1.0
	_new = 0
	_play("paper_turn_%d" % randi_range(1, 2))
	_write()


func _input(event: InputEvent) -> void:
	if mode == Mode.NONE:
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause"):
		close()
	elif InputMap.has_action(ItemInspect.ACTION) and event.is_action_pressed(ItemInspect.ACTION):
		is_text_shown = not is_text_shown
		_write()
	elif event.is_action_pressed(&"ui_right") or (wheel != null and wheel.pressed and wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		turn(1)
	elif event.is_action_pressed(&"ui_left") or (wheel != null and wheel.pressed and wheel.button_index == MOUSE_BUTTON_WHEEL_UP):
		turn(-1)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if mode == Mode.NONE:
		return
	if not is_instance_valid(_player) or _must_put_away() or _took_a_step():
		close()
		return
	_time += delta
	_rise = minf(_rise + delta / RISE, 1.0)
	_flip = maxf(_flip - delta / FLIP, 0.0)
	if _rise >= 1.0:
		_fly = maxf(_fly - delta / FLY, 0.0)
	_flash_in -= delta
	if _flash_in < -FLASH_SECONDS:
		_flash_in = randf_range(FLASH_EVERY.x, FLASH_EVERY.y)
	queue_redraw()


func _must_put_away() -> bool:
	return (
		_player.is_dead or _player.input_locked or _player.is_asleep or _player.carrier != null or _player.vehicle != null
		or _player.down_left > 0.0 or _player.is_climbing or _player.hiding.is_in_spot() or CutscenePlayer.is_any_running() or _is_hunted()
	)


func _is_hunted() -> bool:
	for node: Node in _player.get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster != null and monster.is_visible_in_tree() and monster.has_method(&"is_hunting") and bool(monster.call(&"is_hunting")) \
				and monster.global_position.distance_to(_player.global_position) < HUNTED_WITHIN:
			return true
	return false


func _took_a_step() -> bool:
	var steps: bool = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > STEP_FROM or Input.is_action_pressed(&"jump")
	_stood = _stood or not steps
	return _stood and steps


func _play(sound: String) -> void:
	_speaker.stream = load(SOUNDS % sound) as AudioStream
	_speaker.play()


# ---- the words -------------------------------------------------------------------------------------------------------

func _write() -> void:
	_hint.text = tr("PAPER_KEYS" if mode != Mode.SHEET or Diary.found().size() > 1 else "PAPER_KEYS_ONE").format({
		"text": ControlBindings.label_of(ItemInspect.ACTION), "close": ControlBindings.label_of(&"interact"),
	})
	_text.text = printed()
	_panel.visible = is_text_shown


## The numbers of the pages that are open.
func pages() -> Array[int]:
	if mode == Mode.SHEET:
		return [spread]
	if mode != Mode.DIARY or spread < 0:
		return []
	return [spread * 2 + 1, spread * 2 + 2]


## What is open, in print.
func printed() -> String:
	if mode == Mode.NEWS:
		return "%s\n\n%s" % [tr("PAPER_%s" % id.to_upper()), tr("PAPER_NEWS_TEXT")]
	var found: Array[int] = Diary.found()
	var lines: PackedStringArray = []
	for number: int in pages():
		if mode == Mode.DIARY:
			lines.append(tr(Diary.top_key(number)))
		lines.append((tr(Diary.bottom_key(number)) if found.has(number) else tr("PAPER_TORN_OFF")) + "\n")
	return "\n".join(lines).strip_edges() if not lines.is_empty() else tr("PAPER_DIARY")


# ---- the picture -----------------------------------------------------------------------------------------------------

func _picture(called: String) -> Texture2D:
	if not _pictures.has(called):
		_pictures[called] = load(PaperMesh.PICTURE % called) as Texture2D
	return _pictures[called]


func _draw() -> void:
	if mode == Mode.NONE:
		return
	var risen: float = 1.0 - pow(1.0 - _rise, 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(BACK, BACK.a * risen))
	var grown: float = size.y * FILL / PAGE.y
	# With the words in print beside it, the page makes room for them.
	var middle: float = (size.x - (TEXT_WIDTH + 68.0 if is_text_shown else 0.0)) / 2.0
	if mode == Mode.DIARY and spread >= 0:
		grown = minf(grown, middle * 2.0 * 0.96 / (PAGE.x * 2.0))
	var centre: Vector2 = Vector2(middle, size.y * 0.48) + Vector2(sin(_time * 0.9), cos(_time * 0.7)) * size.y * 0.003 + Vector2(0.0, (1.0 - risen) * size.y * 0.7)
	# A page that turns gets narrow, darker, and wide again.
	var wide: float = lerpf(0.04, 1.0, absf(2.0 * _flip - 1.0)) if _flip > 0.0 else 1.0
	var shade: Color = Color.WHITE * lerpf(0.55, 1.0, wide)
	shade.a = 1.0
	match mode:
		Mode.NEWS:
			_draw_page(_picture(id + ("_a" if spread == 0 else "_b")), centre, NEWS * Vector2(wide, 1.0) * grown * PAGE.y / NEWS.y, sin(_time * 0.5) * 0.004, shade)
		Mode.SHEET:
			# Only the lower half of the picture is there: it is brought to the middle.
			_draw_page(_picture("diary_%02d_bottom" % spread), centre - Vector2(0.0, PAGE.y * grown * 0.22), PAGE * Vector2(wide, 1.0) * grown, -0.03, shade)
		Mode.DIARY:
			if spread < 0:
				_draw_page(_picture("diary_cover"), centre, PAGE * Vector2(wide, 1.0) * grown, 0.0, shade, COVER_PIECE)
			else:
				_draw_spread(centre, grown, wide, shade)


func _draw_page(picture: Texture2D, centre: Vector2, wide: Vector2, angle: float, tint: Color, piece: Rect2 = Rect2()) -> void:
	var from: Rect2 = piece if piece.has_area() else Rect2(Vector2.ZERO, picture.get_size())
	for shadow: bool in [true, false]:
		draw_set_transform(centre + (Vector2(wide.y * 0.012, wide.y * 0.018) if shadow else Vector2.ZERO), angle)
		draw_texture_rect_region(picture, Rect2(-wide / 2.0, wide), from, Color(0.0, 0.0, 0.0, 0.45) if shadow else tint)
	draw_set_transform(Vector2.ZERO)


func _draw_spread(centre: Vector2, grown: float, wide: float, shade: Color) -> void:
	var page: Vector2 = PAGE * grown
	draw_rect(Rect2(centre - Vector2(page.x, page.y / 2.0) - Vector2(10.0, 8.0) * grown, Vector2(page.x * 2.0, page.y) + Vector2(20.0, 16.0) * grown), LEATHER)
	var found: Array[int] = Diary.found()
	for right: int in 2:
		var number: int = spread * 2 + 1 + right
		var turns: bool = _flip > 0.0 and right == (1 if _way > 0 else 0)
		var share: float = wide if turns else 1.0
		var tint: Color = shade if turns else Color.WHITE
		var left: float = centre.x + (right - 1) * page.x + (page.x * (1.0 - share) if right == 0 else 0.0)
		var place: Rect2 = Rect2(left, centre.y - page.y / 2.0, page.x * share, page.y)
		# Under a torn page the next one shows, empty.
		draw_texture_rect(_picture("paper_back"), place.grow(-3.0 * grown), true, tint * Color(0.62, 0.58, 0.5))
		draw_texture_rect(_picture("diary_%02d_top" % number), place, false, tint)
		if found.has(number):
			_draw_half(number, place, grown, share, tint, right)
		for step: int in 6:
			var depth: float = (6 - step) * 5.0 * grown * share
			draw_rect(Rect2(place.end.x - depth if right == 0 else place.position.x, place.position.y, depth, page.y), Color(0.0, 0.0, 0.0, 0.055))
		if _flash_in < 0.0 and number >= Diary.FIRST_BELOW:
			for half: String in ["top", "bottom"]:
				draw_texture_rect(_picture("diary_%02d_%s" % [FLASH_PAGE, half]), place, false, Color(0.9, 0.25, 0.2))


## The found half with its two strips of tape; the newest one flies in from the side.
func _draw_half(number: int, place: Rect2, grown: float, share: float, tint: Color, right: int) -> void:
	var left_to_fly: float = _fly if number == _new else 0.0
	var side: float = 1.0 if right == 1 else -1.0
	var off: Vector2 = Vector2((1.0 - pow(1.0 - left_to_fly, 3.0)) * place.size.x * 0.9 * side, 5.0 * grown + left_to_fly * place.size.y * 0.3)
	draw_set_transform(place.get_center() + off, 0.007 * side + left_to_fly * 0.4)
	draw_texture_rect(_picture("diary_%02d_bottom" % number), Rect2(-place.size / 2.0, place.size), false, tint)
	if left_to_fly <= 0.0:
		for along: float in [0.24, 0.71]:
			draw_rect(Rect2(place.size.x * (along - 0.5), -place.size.y * 0.035 + 6.0 * grown, 54.0 * grown * share, 24.0 * grown), TAPE * tint)
	draw_set_transform(Vector2.ZERO)
