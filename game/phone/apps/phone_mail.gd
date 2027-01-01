class_name PhoneMail
extends PhoneApp
## The messages: write a new one, the inbox, what was sent.

const LONGEST: int = 160
const SHOWN: int = 6


func key(name: StringName) -> void:
	if name == &"soft_r":
		ui.back()
		return
	match pick(name, 3, 3):
		0: ui.open(Write.new())
		1: ui.open(Box.of(true))
		2: ui.open(Box.of(false))


func draw() -> void:
	sheet(ui.tr("PHONE_MESSAGES"))
	var names: Array[String] = [
		ui.tr("PHONE_WRITE"), "%s (%d)" % [ui.tr("PHONE_INBOX"), ui.memory.inbox.size()], "%s (%d)" % [ui.tr("PHONE_OUTBOX"), ui.memory.sent.size()],
	]
	rows(3, 3, 40.0, 20.0, func(row: int, y: float, ink: Color) -> void:
		Pixel.text(ui, Vector2(10.0, y + 4.0), names[row], ink)
		if row == 1 and ui.memory.unread() > 0:
			Pixel.to_the_right(ui, Vector2(112.0, y + 4.0), "+%d" % ui.memory.unread(), ALARM if ink == INK else Color("ffd0d0")))
	softs("PHONE_SELECT", "PHONE_BACK")


## The received or the sent ones.
class Box:
	extends PhoneApp
	var is_inbox: bool = true

	static func of(inbox: bool) -> Box:
		var box: Box = Box.new()
		box.is_inbox = inbox
		return box

	func messages() -> Array[PhoneMessage]:
		return ui.memory.inbox if is_inbox else ui.memory.sent

	func key(name: StringName) -> void:
		if name == &"soft_r":
			ui.back()
			return
		var row: int = pick(name, messages().size(), SHOWN)
		if row < 0:
			return
		messages()[row].is_read = true
		var page: Read = Read.new()
		page.message = messages()[row]
		ui.open(page)

	func draw() -> void:
		sheet(ui.tr("PHONE_INBOX" if is_inbox else "PHONE_OUTBOX"))
		var list: Array[PhoneMessage] = messages()
		rows(list.size(), SHOWN, 32.0, 19.0, func(row: int, y: float, ink: Color) -> void:
			var message: PhoneMessage = list[row]
			var mark: String = "" if message.is_read else Pixel.MAIL + " "
			Pixel.text(ui, Vector2(6.0, y - 1.0), mark + ui.name_of(message.number), ink)
			Pixel.text(ui, Vector2(6.0, y + 8.0), Pixel.cut(message.words(), 108), Color(ink, 0.7)))
		softs("PHONE_READ", "PHONE_BACK")


## One message.
class Read:
	extends PhoneApp
	const LINES: int = 10
	var message: PhoneMessage

	func key(name: StringName) -> void:
		match name:
			&"up": first = maxi(first - 1, 0)
			&"down": first = mini(first + 1, maxi(_lines().size() - LINES, 0))
			&"call": ui.dial(message.number)
			&"ok", &"soft_l": ui.open(Ready.to(message.number) if message.is_key and PhoneBook.is_friend_sms(message.text) else Write.to(message.number))
			&"soft_r": ui.back()

	func _lines() -> PackedStringArray:
		return Pixel.wrap(message.words(), int(W) - 12)

	func draw() -> void:
		sheet(ui.name_of(message.number))
		Pixel.text(ui, Vector2(6.0, 32.0), "%s  %s" % [message.date, message.time], Color(INK, 0.5))
		var lines: PackedStringArray = _lines()
		for index: int in mini(LINES, lines.size() - first):
			Pixel.text(ui, Vector2(6.0, 43.0 + index * Pixel.LINE), lines[first + index], INK)
		softs("PHONE_REPLY", "PHONE_BACK")


## To a friend at home there are two words ready: nobody has to type with a horror story going on.
class Ready:
	extends PhoneApp

	const WORDS: Array[String] = ["AF_READY_1", "AF_READY_2", "AF_READY_OWN"]

	var number: String = ""

	static func to(whom: String) -> Ready:
		var page: Ready = Ready.new()
		page.number = whom
		return page

	func key(name: StringName) -> void:
		if name == &"soft_r":
			ui.back()
			return
		var row: int = pick(name, WORDS.size(), WORDS.size())
		if row == WORDS.size() - 1:
			ui.open(Write.to(number))
		elif row >= 0:
			ui.send(number, ui.tr(WORDS[row]))

	func draw() -> void:
		sheet(ui.tr("PHONE_TO") % ui.name_of(number))
		rows(WORDS.size(), WORDS.size(), 42.0, 22.0, func(row: int, y: float, ink: Color) -> void:
			Pixel.text(ui, Vector2(8.0, y + 5.0), Pixel.cut(ui.tr(WORDS[row]), 108), ink))
		softs("PHONE_SEND", "PHONE_BACK")


## A new message, typed on the nine keys as in 2006: a key again and again goes through its letters. * changes between
## small and big letters and the two alphabets, # puts a picture in.
class Write:
	extends PhoneApp
	enum Letters { LATIN, LATIN_BIG, CYRILLIC, CYRILLIC_BIG }
	const LATIN: Array[String] = [" 0", ".,?!'-:()1", "abc2", "def3", "ghi4", "jkl5", "mno6", "pqrs7", "tuv8", "wxyz9"]
	const CYRILLIC: Array[String] = [" 0", ".,?!'-:()1", "абвг2", "дежзё3", "ийкл4", "мноп5", "рсту6", "фхцч7", "шщъы8", "ьэюя9"]
	const PICTURES: Array[String] = [":)", ";)", ":(", ":D", Pixel.HEART, Pixel.STAR, Pixel.SKULL, Pixel.MOON, Pixel.COW, Pixel.BOLT]
	## A key pressed again within this time changes its letter; later it adds one.
	const AGAIN_SECONDS: float = 1.0
	const LINES: int = 9

	var number: String = ""
	var text: String = ""
	var letters: Letters = Letters.LATIN

	var _last: StringName = &""
	var _turn: int = 0
	var _again: float = 0.0
	## How much of the text was there before the key that is being pressed.
	var _before: int = 0

	static func to(whom: String) -> Write:
		var page: Write = Write.new()
		page.number = whom
		return page

	func opened() -> void:
		letters = Letters.CYRILLIC if TranslationServer.get_locale().begins_with("ru") else Letters.LATIN

	func tick(delta: float) -> void:
		_again = maxf(_again - delta, 0.0)

	func key(name: StringName) -> void:
		match name:
			&"ok", &"soft_l": _send()
			&"soft_r":
				if text == "":
					ui.back()
				text = text.left(-1)
				_again = 0.0
			&"star": letters = posmod(letters + 1, Letters.size()) as Letters
			&"hash": _type(name, PICTURES)
			_:
				if digit(name) >= 0:
					_type(name, _signs(digit(name)))

	## The signs of a key now, one after another.
	func _signs(number_key: int) -> Array[String]:
		var row: String = (CYRILLIC if letters >= Letters.CYRILLIC else LATIN)[number_key]
		var starts: bool = _start_of(name_of_key(number_key))
		var signs: Array[String] = []
		for sign: String in row:
			signs.append(sign.to_upper() if starts or letters in [Letters.LATIN_BIG, Letters.CYRILLIC_BIG] else sign)
		return signs

	static func name_of_key(number_key: int) -> StringName:
		return StringName(str(number_key))

	## A sentence starts with a big letter by itself.
	func _start_of(name: StringName) -> bool:
		var before: String = text.left(_before) if name == _last and _again > 0.0 else text
		return before == "" or before.ends_with(". ") or before.ends_with("! ") or before.ends_with("? ")

	func _type(name: StringName, signs: Array[String]) -> void:
		var is_again: bool = name == _last and _again > 0.0
		_turn = (_turn + 1) % signs.size() if is_again else 0
		if not is_again:
			_before = text.length()
		var next: String = text.left(_before) + signs[_turn]
		if next.length() > LONGEST:
			return
		text = next
		_last = name
		_again = AGAIN_SECONDS

	## A letter typed on the keyboard goes in as it is.
	func type_sign(sign: String) -> void:
		if sign.length() != 1 or PhonePost.clean("." + sign + ".").length() != 3 or text.length() >= LONGEST:
			return
		_again = 0.0
		text += sign.to_upper() if _start_of(&"") else sign
		_before = text.length()

	## The key of the phone that has this sign, or &"".
	static func key_with(sign: String) -> StringName:
		for number_key: int in LATIN.size():
			if LATIN[number_key].contains(sign.to_lower()) or CYRILLIC[number_key].contains(sign.to_lower()):
				return name_of_key(number_key)
		return &"star"

	func _send() -> void:
		if text.strip_edges() == "":
			return
		if number != "":
			ui.send(number, text)
			return
		var pick_page: Pick = Pick.new()
		pick_page.text = text
		ui.open(pick_page)

	func draw() -> void:
		sheet(ui.tr("PHONE_WRITE"))
		var whom: String = ui.tr("PHONE_TO") % ui.name_of(number) if number != "" else ui.tr("PHONE_TO_LATER")
		Pixel.text(ui, Vector2(6.0, 32.0), Pixel.cut(whom, 90), Color(INK, 0.5))
		Pixel.to_the_right(ui, Vector2(W - 6.0, 32.0), str(LONGEST - text.length()), Color(INK, 0.5))
		var box: Rect2 = Rect2(4.5, 42.5, W - 9.0, 99.0)
		ui.draw_rect(box, Color.WHITE)
		ui.draw_rect(box, BLUE, false, 1.0)
		var lines: PackedStringArray = Pixel.wrap(text + ("|" if ui.blink(1.0, 0.5) else " "), int(W) - 16)
		var from: int = maxi(0, lines.size() - LINES)
		for index: int in lines.size() - from:
			Pixel.text(ui, Vector2(8.0, 46.0 + index * Pixel.LINE), lines[from + index], INK)
		Pixel.to_the_right(ui, Vector2(W - 8.0, 131.0), "* " + ["abc", "ABC", "абв", "АБВ"][letters], BLUE)
		softs("PHONE_SEND", "PHONE_CLEAR" if text != "" else "PHONE_BACK")


## Whom the written message goes to.
class Pick:
	extends PhonePeople
	var text: String = ""

	func take(number: String) -> void:
		ui.send(number, text)

	func title() -> String:
		return ui.tr("PHONE_SEND_TO")
