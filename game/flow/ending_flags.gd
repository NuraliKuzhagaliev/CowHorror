class_name EndingFlags
extends RefCounted
## What the last scene asks about the way here (the script of 2026-12-22): was the dog fed, is everybody alive. Story
## flags of the ChapterDirector: saved with every checkpoint and kept from chapter to chapter. The host writes them,
## every peer may read them.

const DOG_FED: StringName = &"dog_fed"
## Whom the story itself took for good.
const LOST: StringName = &"lost_chars"
## Whom permanent death took (DeathDirector; no chapter uses it now).
const DEAD: StringName = &"dead_chars"


## Host only: the dog at the station got its food (AzsStory / StrayDog.fed).
static func note_dog_fed() -> void:
	if ChapterDirector.current != null:
		ChapterDirector.current.set_flag(DOG_FED, true)


static func is_dog_fed() -> bool:
	return ChapterDirector.current != null and bool(ChapterDirector.current.flag(DOG_FED, false))


## Host only: the story itself takes a character for good (`PlayerRegistry.CHARACTERS` index). An ordinary death never
## does: it sends the whole team back.
static func note_lost(character: int) -> void:
	if ChapterDirector.current == null or character < 0 or character >= PlayerRegistry.CHARACTERS.size():
		return
	var taken: Array = _stored(LOST).duplicate()
	if not taken.has(PlayerRegistry.CHARACTERS[character]):
		taken.append(PlayerRegistry.CHARACTERS[character])
		ChapterDirector.current.set_flag(LOST, taken)


static func is_everybody_alive() -> bool:
	return lost().is_empty()


## The characters who do not come home, by name key.
static func lost() -> Array:
	var all: Array = _stored(LOST).duplicate()
	for one: Variant in _stored(DEAD):
		if not all.has(one):
			all.append(one)
	return all


static func _stored(flag: StringName) -> Array:
	var stored: Variant = ChapterDirector.current.flag(flag, []) if ChapterDirector.current != null else []
	return stored if stored is Array else []
