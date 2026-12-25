class_name PhoneApp
extends RefCounted
## One screen of the phone (128 x 160): gets the keys while it is on top, draws itself on `PhoneUi`. Colours and pieces
## every screen shares are here.

const W: float = 128.0
const H: float = 160.0
const INK: Color = Color("0e1430")
const PAPER: Color = Color("eef4ff")
const BLUE: Color = Color("3f6fe0")
const BAR: Color = Color("22408c")
const EDGE: Color = Color("7aa0ff")
const WARM: Color = Color("ffe9a0")
const ALARM: Color = Color("ff5a4a")

var ui: PhoneUi
## The chosen row and the first one shown, for screens with a list.
var chosen: int = 0
var first: int = 0


func opened() -> void:
	pass


func closed() -> void:
	pass


## A key of the phone (PhoneUi.KEYS).
func key(_name: StringName) -> void:
	pass


func tick(_delta: float) -> void:
	pass


func draw() -> void:
	pass


## The key as a digit, or -1.
static func digit(name: StringName) -> int:
	return String(name).to_int() if String(name).is_valid_int() else -1


# ---- lists -------------------------------------------------------------------------------------------------

## Moves through a list of `count` rows, `shown` at a time; the row that was opened, or -1.
func pick(name: StringName, count: int, shown: int) -> int:
	if count == 0:
		return -1
	match name:
		&"up": chosen = posmod(chosen - 1, count)
		&"down": chosen = posmod(chosen + 1, count)
		&"ok", &"soft_l": return mini(chosen, count - 1)
	first = clampi(clampi(first, chosen - shown + 1, chosen), 0, maxi(count - shown, 0))
	return -1


## `row` draws one: (number, y, ink).
func rows(count: int, shown: int, top: float, height: float, row: Callable, empty_key: String = "PHONE_EMPTY") -> void:
	if count == 0:
		Pixel.centred(ui, Vector2(W * 0.5, 74.0), ui.tr(empty_key), Color(INK, 0.5))
		return
	for index: int in mini(shown, count - first):
		var number: int = first + index
		var y: float = top + index * height
		if number == chosen:
			ui.draw_rect(Rect2(3.0, y - 2.0, W - 10.0, height - 1.0), BLUE)
			ui.draw_rect(Rect2(3.0, y - 2.0, W - 10.0, 1.0), Color("a9c4ff"))
		row.call(number, y, PAPER if number == chosen else INK)
	if count > shown:
		var length: float = shown * height - 2.0
		ui.draw_rect(Rect2(W - 5.0, top - 2.0, 3.0, length), Color(INK, 0.15))
		ui.draw_rect(Rect2(W - 5.0, top - 2.0 + length * first / count, 3.0, length * shown / count), BLUE)


# ---- pieces ------------------------------------------------------------------------------------------------

## A slow change of colour in bands, as on those screens.
func bands(from: Color, to: Color) -> void:
	for index: int in 20:
		ui.draw_rect(Rect2(0.0, index * 8.0, W, 8.0), from.lerp(to, index / 19.0))


func sheet(title_text: String) -> void:
	bands(Color("f4f8ff"), Color("c4d4f4"))
	ui.draw_rect(Rect2(0.0, 0.0, W, 14.0), BAR)
	ui.draw_rect(Rect2(0.0, 14.0, W, 1.0), EDGE)
	status()
	Pixel.centred(ui, Vector2(W * 0.5, 18.0), Pixel.cut(title_text, int(W) - 8), INK)
	ui.draw_rect(Rect2(8.0, 28.0, W - 16.0, 1.0), Color(INK, 0.25))


## The network, the battery, a letter that waits, the lamp, the radio.
func status() -> void:
	for bar: int in 4:
		var height: float = 3.0 + bar * 2.0
		ui.draw_rect(Rect2(3.0 + bar * 4.0, 11.0 - height, 3.0, height), PAPER if bar < ui.bars else Color(PAPER, 0.25))
	if ui.bars == 0:
		ui.draw_line(Vector2(4.0, 4.0), Vector2(17.0, 11.0), ALARM, 1.0)
	ui.draw_rect(Rect2(109.5, 3.5, 14.0, 7.0), PAPER, false, 1.0)
	ui.draw_rect(Rect2(124.0, 5.0, 2.0, 4.0), PAPER)
	for cell: int in 4:
		ui.draw_rect(Rect2(111.0 + cell * 3.0, 5.0, 2.0, 4.0), PAPER)
	if ui.memory.unread() > 0 and ui.blink(1.0, 0.6):
		Pixel.text(ui, Vector2(26.0, 3.0), Pixel.MAIL, Color("ffd86a"))
	if ui.is_lamp_on:
		Pixel.text(ui, Vector2(40.0, 3.0), Pixel.SUN, Color("fff2a0"))
	if ui.radio_state != PhoneUi.RadioState.SILENT:
		Pixel.text(ui, Vector2(54.0, 3.0), "R " + (Pixel.RIGHT if ui.radio_state == PhoneUi.RadioState.TALKS else Pixel.LEFT), Color("8affb0"))


## What the two keys under the screen do.
func softs(left_key: String, right_key: String) -> void:
	ui.draw_rect(Rect2(0.0, H - 13.0, W, 13.0), BAR)
	ui.draw_rect(Rect2(0.0, H - 14.0, W, 1.0), EDGE)
	if left_key != "":
		Pixel.text(ui, Vector2(4.0, H - 10.0), ui.tr(left_key), PAPER)
	if right_key != "":
		Pixel.to_the_right(ui, Vector2(W - 4.0, H - 10.0), ui.tr(right_key), PAPER)
