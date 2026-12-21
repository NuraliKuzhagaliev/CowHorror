extends GutTest
## The chapter tables of the hunter: harder with more players, never easier; neutral where there is no row;
## and the Director uses them (docs/chapters/monsters_radio_mechanics.md).


func test_a_chapter_without_a_row_changes_nothing() -> void:
	for chapter: int in [0, 1, 5, 99]:
		var table: CowTable = CowTable.for_chapter(chapter, 4)
		assert_eq(table.dispatch_every, 20.0, "chapter %d dispatch" % chapter)
		assert_eq(table.pace_scale, 1.0)
		assert_eq(table.hearing_scale, 1.0)
		assert_eq(table.pause_scale, 1.0)


func test_every_number_rises_with_the_team_and_never_falls() -> void:
	for chapter: int in [2, 3, 4]:
		var before: CowTable = CowTable.for_chapter(chapter, 1)
		for players: int in range(2, 5):
			var now: CowTable = CowTable.for_chapter(chapter, players)
			assert_lte(now.dispatch_every, before.dispatch_every, "chapter %d dispatch with %d players" % [chapter, players])
			assert_gte(now.pace_scale, before.pace_scale, "pace")
			assert_gte(now.hearing_scale, before.hearing_scale, "hearing")
			assert_lte(now.pause_scale, before.pause_scale, "pause")
			before = now


func test_chapter_four_is_harder_than_chapter_three_for_the_same_team() -> void:
	for players: int in range(1, 5):
		var three: CowTable = CowTable.for_chapter(3, players)
		var four: CowTable = CowTable.for_chapter(4, players)
		assert_lte(four.dispatch_every, three.dispatch_every)
		assert_gte(four.pace_scale, three.pace_scale)
		assert_gte(four.hearing_scale, three.hearing_scale)
		assert_lte(four.pause_scale, three.pause_scale)


func test_solo_is_the_gentlest_and_four_players_the_hardest_of_chapter_four() -> void:
	var solo: CowTable = CowTable.for_chapter(4, 1)
	var four: CowTable = CowTable.for_chapter(4, 4)
	assert_eq(solo.dispatch_every, 18.0)
	assert_eq(four.dispatch_every, 12.0)
	assert_eq(four.pace_scale, 1.08)
	assert_eq(four.hearing_scale, 1.10)
	assert_eq(four.pause_scale, 0.75)


func test_a_team_size_outside_one_to_four_counts_as_the_nearest() -> void:
	assert_eq(CowTable.for_chapter(4, 0).players, 1)
	assert_eq(CowTable.for_chapter(4, 9).players, 4)
	assert_eq(CowTable.for_chapter(4, 9).dispatch_every, 12.0)


func test_the_director_follows_its_chapter_and_its_team() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.escalation.reset(4)
	director.difficulty_for(3)
	assert_eq(director.cow_table().chapter, 4)
	assert_eq(director.cow_table().players, 3)
	assert_eq(director.cow_table().dispatch_every, 14.0)
	director.escalation.reset(3)
	assert_eq(director.cow_table().dispatch_every, 16.0, "the table follows the chapter")


func test_a_pause_is_shorter_in_a_harder_chapter() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.escalation.reset(0)
	director.difficulty_for(4)
	var neutral: float = director.pause_seconds(0.5)
	director.escalation.reset(4)
	assert_almost_eq(director.pause_seconds(0.5), neutral * 0.75, 0.001)


## Monster speed and sight follow the living team: full with four, solo 75 % of the speed and 65 % of the sight.
func test_monster_pace_and_sight_grow_with_the_team() -> void:
	assert_almost_eq(DifficultyTable.pace_for(4), 1.0, 0.001)
	assert_almost_eq(DifficultyTable.sight_for(4), 1.0, 0.001)
	assert_between(DifficultyTable.pace_for(1), 0.75, 0.8, "solo speed")
	assert_between(DifficultyTable.sight_for(1), 0.6, 0.7, "solo sight")
	for count: int in [2, 3, 4]:
		assert_gt(DifficultyTable.pace_for(count), DifficultyTable.pace_for(count - 1))
		assert_gt(DifficultyTable.sight_for(count), DifficultyTable.sight_for(count - 1))
	assert_eq(DifficultyTable.pace_for(0), DifficultyTable.pace_for(1), "nobody counts as one")
	assert_eq(DifficultyTable.pace_for(7), DifficultyTable.pace_for(4), "more counts as four")
	assert_eq(DifficultyTable.for_players(2).monster_pace, DifficultyTable.pace_for(2))
