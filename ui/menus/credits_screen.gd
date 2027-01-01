class_name CreditsScreen
extends PanelContainer
## Credits and third-party licenses, read from THIRD_PARTY_NOTICES.txt so the screen and the
## file shipped with the game can never disagree.

signal closed

const NOTICES_PATH: String = "res://THIRD_PARTY_NOTICES.txt"
const READ: FontFile = preload("res://assets/fonts/pt_mono/PTM55FT.ttf")
const READ_SIZE: int = 15


func _ready() -> void:
	GrimTheme.wear(self)
	custom_minimum_size = Vector2(760.0, 480.0)
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = "MENU_CREDITS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GrimTheme.as_title(title)
	box.add_child(title)
	var text: RichTextLabel = RichTextLabel.new()
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(0.0, 360.0)
	# Much to read: in letters made for it.
	text.add_theme_font_override(&"normal_font", READ)
	text.add_theme_font_size_override(&"normal_font_size", READ_SIZE)
	text.text = notices_text()
	box.add_child(text)
	var back: Button = Button.new()
	back.text = "UI_BACK"
	back.pressed.connect(closed.emit)
	box.add_child(back)


static func notices_text() -> String:
	var file: FileAccess = FileAccess.open(NOTICES_PATH, FileAccess.READ)
	return file.get_as_text() if file != null else "THIRD_PARTY_NOTICES.txt is missing."
