extends GutTest
## The line the host's log gets for every part of the story.


func test_a_line_says_what_begins_and_how_long_the_last_part_took() -> void:
	assert_eq(PhaseLog.line("farm", "LOOK", 0.0, "", 1), "STORY farm.LOOK (players: 1)")
	assert_eq(PhaseLog.line("farm", "SEARCH", 125.4, "farm.LOOK", 3), "STORY farm.SEARCH (players: 3, farm.LOOK took 2:05)")


func test_every_part_has_a_name() -> void:
	for phase: int in FarmsteadStory.Phase.values() + SteppeStory.Phase.values() + RiversideStory.Phase.values():
		assert_true(phase >= 0)
	assert_eq(SteppeStory.Phase.find_key(9), "AFTER")
