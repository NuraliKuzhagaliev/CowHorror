class_name CreditsScreen
extends PanelContainer
## Credits and third-party licenses, read from THIRD_PARTY_NOTICES.txt so the screen and the
## file shipped with the game can never disagree.

signal closed

const NOTICES_PATH: String = "res://THIRD_PARTY_NOTICES.txt"


func _ready() -> void:
	custom_minimum_size = Vector2(640.0, 420.0)
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = tr("MENU_CREDITS")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var text: RichTextLabel = RichTextLabel.new()
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(0.0, 340.0)
	text.text = notices_text()
	box.add_child(text)
	var back: Button = Button.new()
	back.text = tr("UI_BACK")
	back.pressed.connect(closed.emit)
	box.add_child(back)


static func notices_text() -> String:
	var file: FileAccess = FileAccess.open(NOTICES_PATH, FileAccess.READ)
	return file.get_as_text() if file != null else "THIRD_PARTY_NOTICES.txt is missing."
