extends GutTest
## What the finale asks about: the dog and who is left (EndingFlags), kept in the save.

var _story: ChapterDirector


func before_each() -> void:
	_story = add_child_autofree(ChapterDirector.new())
	_story.profile_path = "user://test_ending_flags.cfg"


func test_the_flags_start_clean_and_survive_a_save() -> void:
	assert_false(EndingFlags.is_dog_fed())
	assert_true(EndingFlags.is_everybody_alive())
	EndingFlags.note_dog_fed()
	EndingFlags.note_lost(2)
	EndingFlags.note_lost(2)
	EndingFlags.note_lost(99)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_story.snapshot())) as Dictionary
	_story.new_game(1)
	assert_false(EndingFlags.is_dog_fed(), "a new game forgets them")
	_story.restore(saved)
	assert_true(EndingFlags.is_dog_fed())
	assert_false(EndingFlags.is_everybody_alive())
	assert_eq(_story.flag(EndingFlags.LOST, []), [PlayerRegistry.CHARACTERS[2]])
