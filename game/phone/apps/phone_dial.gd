class_name PhoneDial
extends PhoneApp
## A number typed by hand.

const LONGEST: int = 12

var digits: String = ""


static func starting_with(sign: String) -> PhoneDial:
	var dial: PhoneDial = PhoneDial.new()
	dial.digits = sign
	return dial


## The sign a key types, or "".
static func sign_of(name: StringName) -> String:
	match name:
		&"star": return "*"
		&"hash": return "#"
	return String(name) if digit(name) >= 0 else ""


func key(name: StringName) -> void:
	match name:
		&"call", &"soft_l", &"ok": ui.dial(digits)
		&"soft_r":
			digits = digits.left(-1)
			if digits == "":
				ui.back()
		_:
			if digits.length() < LONGEST:
				digits += sign_of(name)


func draw() -> void:
	sheet(ui.tr("PHONE_CALL"))
	var box: Rect2 = Rect2(6.5, 40.5, W - 13.0, 33.0)
	ui.draw_rect(box, Color.WHITE)
	ui.draw_rect(box, BLUE, false, 1.0)
	var scale: int = 2 if Pixel.width_of(digits, 2) < W - 20.0 else 1
	Pixel.to_the_right(ui, Vector2(W - 11.0, 49.0 if scale == 2 else 53.0), digits, INK, scale)
	if PhoneBook.name_key(digits) != "":
		Pixel.centred(ui, Vector2(W * 0.5, 82.0), ui.name_of(digits), BLUE)
	else:
		_draw_hints()
	softs("PHONE_CALL", "PHONE_CLEAR")


func _draw_hints() -> void:
	var known: Array[String] = PhoneBook.contacts_of(ui.memory.character).filter(func(number: String) -> bool: return number.begins_with(digits))
	for index: int in mini(3, known.size()):
		Pixel.text(ui, Vector2(10.0, 82.0 + index * 11.0), "%s  %s" % [ui.name_of(known[index]), known[index]], Color(INK, 0.55))
