class_name PhoneCalc
extends PhoneApp
## The calculator: digits, the point on #, the four signs on the four sides of the big key, = in its middle.

const SIGNS: Dictionary[StringName, String] = {&"up": "+", &"down": "-", &"left": "/", &"right": "x"}
const LONGEST: int = 10
const BUTTONS: Dictionary[String, Vector2] = {
	"+": Vector2(0.0, -22.0), "-": Vector2(0.0, 22.0), "/": Vector2(-30.0, 0.0), "x": Vector2(30.0, 0.0), "=": Vector2.ZERO,
}

var shown: String = "0"
var before: String = ""
var sign: String = ""

## The next digit starts a new number.
var _is_fresh: bool = false


func key(name: StringName) -> void:
	if SIGNS.has(name):
		_apply(SIGNS[name])
	elif name in [&"ok", &"soft_l"]:
		_apply("")
	elif name == &"soft_r":
		if shown == "0" and before == "":
			ui.back()
		shown = "0"
		before = ""
		sign = ""
	elif name == &"hash" or digit(name) >= 0:
		_type("." if name == &"hash" else String(name))


func _type(typed: String) -> void:
	if _is_fresh:
		shown = "0"
		_is_fresh = false
	if shown.length() >= LONGEST or (typed == "." and shown.contains(".")):
		return
	shown = typed if shown == "0" and typed != "." else shown + typed


func _apply(next: String) -> void:
	if before != "" and sign != "" and not _is_fresh:
		shown = _result(before.to_float(), shown.to_float())
	sign = next
	before = shown if next != "" else ""
	_is_fresh = true


func _result(left: float, right: float) -> String:
	if sign == "/" and is_zero_approx(right):
		return "0"
	var value: float = {"+": left + right, "-": left - right, "x": left * right}.get(sign, 0.0) if sign != "/" else left / right
	return str(int(value)) if value == floorf(value) and absf(value) < 1e9 else String.num(value, 4).left(LONGEST)


func draw() -> void:
	sheet(ui.tr("PHONE_CALC"))
	var glass: Rect2 = Rect2(6.5, 36.5, W - 13.0, 33.0)
	ui.draw_rect(glass, Color("cfe6b8"))
	ui.draw_rect(glass, Color("5a7a40"), false, 1.0)
	Pixel.text(ui, Vector2(10.0, 40.0), "%s %s" % [before, sign], Color("3a5a20"))
	Pixel.to_the_right(ui, Vector2(W - 11.0, 51.0), shown, Color("1a2a0a"), 2 if Pixel.width_of(shown, 2) < W - 20.0 else 1)
	for button: String in BUTTONS:
		var at: Vector2 = Vector2(64.0, 106.0) + BUTTONS[button]
		ui.draw_circle(at, 9.0, BLUE)
		Pixel.centred(ui, at + Vector2(1.0, -3.0), button, PAPER)
	softs("PHONE_EQUALS", "PHONE_BACK" if shown == "0" and before == "" else "PHONE_CLEAR")
