class_name ChapterCard
extends Control
## A black card, blood running down over its edge, with the chapter title and subtitle that fades in and out ("Chapter 4: The Barn").
## It never blocks input for long: it ignores the mouse and goes away by itself.

## In this group for as long as it covers the picture.
const GROUP: StringName = &"chapter_cards"
## Whole steps of the camcorder's letters (8 each).
const TITLE_SIZE: int = 48
const SUBTITLE_SIZE: int = 24

var _title: Label
var _subtitle: Label


static func show_on(parent: Node, title: String, subtitle: String, seconds: float) -> ChapterCard:
	var card: ChapterCard = ChapterCard.new()
	parent.add_child(card)
	card.play(title, subtitle, seconds)
	return card


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	GrimTheme.wear(self)
	add_child(GrimTheme.stain())
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(column)
	_title = _make_label(column, TITLE_SIZE, GrimTheme.TITLE)
	_subtitle = _make_label(column, SUBTITLE_SIZE, GrimTheme.INK)
	modulate.a = 0.0


func _make_label(parent: Node, size: int, colour: Color) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	label.custom_minimum_size = Vector2(900.0, 0.0)
	parent.add_child(label)
	return label


func play(title: String, subtitle: String, seconds: float) -> void:
	if _title == null:
		await ready
	_title.text = title
	_subtitle.text = subtitle
	var fade: float = minf(0.8, seconds * 0.25)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade)
	tween.tween_interval(maxf(seconds - fade * 2.0, 0.0))
	tween.tween_property(self, "modulate:a", 0.0, fade)
	tween.tween_callback(queue_free)
