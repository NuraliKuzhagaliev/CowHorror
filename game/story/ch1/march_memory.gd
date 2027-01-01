class_name MarchMemory
extends RefCounted
## Whether they have spoken of the eclipse this evening: "In March the sun went out" - "The birds just stopped"
## (ChapterOneTalks.BREATHER). Whoever rides flat out is in the night before anybody says it, and then Arman's "Like in March."
## in the silence after the locusts would answer nothing: he says it only when this is true.
##
## The host listens by the river; what it has heard goes on into the steppe (static) and into every checkpoint.

## With this line the one about the sun has been read to its end: a line that the cut to the night broke off does not count.
const SAID_WITH: String = "MARCH_BIRDS"

static var _is_shared: bool = false


## Host and guests: only the host's talks say anything.
static func listen(talk: Conversation) -> void:
	talk.said.connect(func(key: String) -> void:
		if key.begins_with(SAID_WITH):
			_is_shared = true)


## A new evening.
static func forget() -> void:
	_is_shared = false


static func is_shared() -> bool:
	return _is_shared


## From a save: an old one, or a broken one, knows nothing of it.
static func restore(saved: Variant) -> void:
	_is_shared = saved is bool and saved as bool
