class_name PhonePeople
extends PhoneApp
## The contacts, and the card of one of them: call, write.

const SHOWN: int = 6


func numbers() -> Array[String]:
	return PhoneBook.contacts_of(ui.memory.character)


func key(name: StringName) -> void:
	if name == &"soft_r":
		ui.back()
		return
	if name == &"call":
		ui.dial(numbers()[chosen])
		return
	var row: int = pick(name, numbers().size(), SHOWN)
	if row >= 0:
		take(numbers()[row])


## What choosing one does.
func take(number: String) -> void:
	var card: Card = Card.new()
	card.number = number
	ui.open(card)


func title() -> String:
	return ui.tr("PHONE_CONTACTS")


func draw() -> void:
	sheet(title())
	var known: Array[String] = numbers()
	rows(known.size(), SHOWN, 32.0, 19.0, func(number: int, y: float, ink: Color) -> void:
		Pixel.text(ui, Vector2(7.0, y - 1.0), ui.name_of(known[number]), ink)
		Pixel.text(ui, Vector2(7.0, y + 8.0), known[number], Color(ink, 0.7)))
	softs("PHONE_SELECT", "PHONE_BACK")


class Card:
	extends PhoneApp
	var number: String = ""

	func key(name: StringName) -> void:
		if name == &"soft_r":
			ui.back()
			return
		match 0 if name == &"call" else pick(name, 2, 2):
			0: ui.dial(number)
			1: ui.open(PhoneMail.Write.to(number))

	func draw() -> void:
		sheet(ui.tr("PHONE_CONTACT"))
		Pixel.centred(ui, Vector2(64.0, 42.0), ui.name_of(number), INK, 2)
		Pixel.centred(ui, Vector2(64.0, 62.0), number, BLUE)
		rows(2, 2, 88.0, 15.0, func(row: int, y: float, ink: Color) -> void:
			Pixel.text(ui, Vector2(12.0, y + 1.0), "%s %s" % [[Pixel.PHONE, Pixel.MAIL][row], ui.tr(["PHONE_CALL", "PHONE_WRITE"][row])], ink))
		softs("PHONE_SELECT", "PHONE_BACK")
