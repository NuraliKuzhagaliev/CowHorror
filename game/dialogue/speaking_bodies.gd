class_name SpeakingBodies
extends Node
## Whoever's line is on the screen moves while it is typed. Every peer does it for itself, from the line it shows: a hero
## through their `CharacterAnimator`, the friend through `RoadFriend`.

var _speaking: Object


func _ready() -> void:
	var director: DialogueDirector = get_parent() as DialogueDirector
	director.line_began.connect(_on_line)
	director.speech_cut.connect(_fall_silent)


func _on_line(speaker_key: String, text_key: String, seconds: float) -> void:
	_fall_silent()
	_speaking = _body_of(speaker_key)
	if _speaking != null:
		_speaking.set(&"speech", SpeechGesture.for_line(text_key, seconds))


func _fall_silent() -> void:
	var before: SpeechGesture = _speaking.get(&"speech") as SpeechGesture if is_instance_valid(_speaking) else null
	if before != null:
		before.end()
	_speaking = null


func _body_of(speaker_key: String) -> Object:
	var character: int = PlayerRegistry.CHARACTERS.find(speaker_key)
	if character >= 0:
		for player: Player in Graybox.players(get_tree()):
			if player.character == character:
				return player.animator
	elif speaker_key == Conversation.FRIEND:
		return get_tree().get_first_node_in_group(RoadFriend.GROUP)
	return null
