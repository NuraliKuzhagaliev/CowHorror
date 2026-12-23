class_name CheckpointButton
extends Button
## "Chapter 1: Before the bridge": a place the team can go back to, in the language of the menu.

var _chapter: int = 1
var _key: String = ""


static func create(chapter: int, name_key: String) -> CheckpointButton:
	var button: CheckpointButton = CheckpointButton.new()
	button._chapter = chapter
	button._key = name_key
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return button


func _ready() -> void:
	_write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write()


func _write() -> void:
	text = tr("UI_CP_LINE") % [_chapter, tr(_key)]
