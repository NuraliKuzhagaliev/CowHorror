extends GutTest
## The line the host's log gets for every part of the story.


func test_a_line_says_what_begins_and_how_long_the_last_part_took() -> void:
	assert_eq(PhaseLog.line("farm", "LOOK", 0.0, "", 1), "STORY farm.LOOK (players: 1)")
	assert_eq(PhaseLog.line("farm", "SEARCH", 125.4, "farm.LOOK", 3), "STORY farm.SEARCH (players: 3, farm.LOOK took 2:05)")


func test_every_part_has_a_name() -> void:
	for phase: int in FarmsteadStory.Phase.values() + SteppeStory.Phase.values() + RiversideStory.Phase.values():
		assert_true(phase >= 0)
	assert_eq(SteppeStory.Phase.find_key(9), "AFTER")


func test_what_the_player_does_with_the_seconds() -> void:
	assert_eq(PhaseMeter.doing(true, true, 0.0, false), PhaseMeter.Doing.ACTS, "a key that does something")
	assert_eq(PhaseMeter.doing(false, true, 5.0, true), PhaseMeter.Doing.PEDALS)
	assert_eq(PhaseMeter.doing(false, true, 5.0, false), PhaseMeter.Doing.ROLLS)
	assert_eq(PhaseMeter.doing(false, true, 0.0, true), PhaseMeter.Doing.STANDS, "held back with the key down")
	assert_eq(PhaseMeter.doing(false, false, 2.0, true), PhaseMeter.Doing.ACTS, "on foot one goes where one likes")
	assert_eq(PhaseLog.split_line("riverside.RIDE", [1.0, 20.0, 2.5, 3.0]),
		"STORY riverside.RIDE spent 26.5 s: acts 1.0, pedals 20.0, rolls 2.5, stands 3.0")
