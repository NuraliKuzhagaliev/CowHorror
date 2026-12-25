class_name Pixel
extends RefCounted
## Drawing on a small screen of 2006 (the phone, the camcorder's flip screen): the 5x7 font with its icons, whole pixels
## only. The font is built by tools/fonts/build_pixel_font.py; Latin, Cyrillic, and the icons from U+E000 on.

const FONT: FontFile = preload("res://assets/fonts/pixel/pixel.fnt")
const SIZE: int = 8
const LINE: int = 10
const BASE: int = 7

const STAR: String = "\uE001"
const HEART: String = "\uE002"
const SKULL: String = "\uE007"
const MOON: String = "\uE008"
const COW: String = "\uE00B"
const RIGHT: String = "\uE00C"
const LEFT: String = "\uE00D"
const UP: String = "\uE00E"
const DOWN: String = "\uE00F"
const NOTE: String = "\uE010"
const MAIL: String = "\uE011"
const PHONE: String = "\uE012"
const LOCK: String = "\uE013"
const BOLT: String = "\uE005"
const SMILE: String = "\uE006"
const SUN: String = "\uE009"
const EYE: String = "\uE00A"


static func width_of(text: String, scale: int = 1) -> int:
	return maxi(int(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE).x) - 1, 0) * scale


## `at` is the upper left corner of the text.
static func text(canvas: CanvasItem, at: Vector2, content: String, colour: Color, scale: int = 1) -> void:
	canvas.draw_set_transform(at.round(), 0.0, Vector2(scale, scale))
	canvas.draw_string(FONT, Vector2(0.0, BASE), content, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE, colour)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## `at` is the middle of its upper edge.
static func centred(canvas: CanvasItem, at: Vector2, content: String, colour: Color, scale: int = 1) -> void:
	text(canvas, at - Vector2(floorf(width_of(content, scale) * 0.5), 0.0), content, colour, scale)


## `at` is its upper right corner.
static func to_the_right(canvas: CanvasItem, at: Vector2, content: String, colour: Color, scale: int = 1) -> void:
	text(canvas, at - Vector2(width_of(content, scale), 0.0), content, colour, scale)


## The text in lines no wider than `width` pixels; a word that is longer is cut.
static func wrap(content: String, width: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for paragraph: String in content.split("\n"):
		var line: String = ""
		for word: String in paragraph.split(" "):
			var longer: String = word if line == "" else line + " " + word
			if width_of(longer) <= width:
				line = longer
				continue
			if line != "":
				lines.append(line)
			line = word
			while width_of(line) > width:
				var fits: int = line.length() - 1
				while fits > 1 and width_of(line.left(fits)) > width:
					fits -= 1
				lines.append(line.left(fits))
				line = line.substr(fits)
		lines.append(line)
	return lines


## As much of the text as fits, with dots at its end when it is cut.
static func cut(content: String, width: int) -> String:
	if width_of(content) <= width:
		return content
	var shorter: String = content
	while shorter != "" and width_of(shorter + "\u2026") > width:
		shorter = shorter.left(shorter.length() - 1)
	return shorter + "\u2026"
