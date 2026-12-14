extends GutTest
## ResourcePlanner of the four-chapter story (docs/story/NEW_MECHANICS.md M18.5): the table and the sums per team size.


func test_the_table_rows() -> void:
	assert_eq(ResourcePlanner.CHAPTERS, 4)
	for players: int in range(1, 5):
		assert_eq(ResourcePlanner.flares(4, players), players + 1, "locker: 2 / 3 / 4 / 5")
		assert_eq(ResourcePlanner.flares(1, players), 0)
		assert_eq(ResourcePlanner.flares(2, players), 0)
		assert_eq(ResourcePlanner.flares(3, players), 0)
		for chapter: int in range(1, 5):
			assert_eq(ResourcePlanner.batteries(chapter, players), players, "one battery each")
		assert_eq(ResourcePlanner.firecrackers(1, players), 0)
		for chapter: int in [2, 3, 4]:
			assert_eq(ResourcePlanner.firecrackers(chapter, players), players)
		assert_eq(ResourcePlanner.total_batteries(players), 4 * players)
		assert_eq(ResourcePlanner.total_firecrackers(players), 3 * players)


func test_bottles_hand_flares_shells_and_rewards() -> void:
	var bottles: Array[int] = []
	var hands: Array[int] = []
	for chapter: int in range(1, 5):
		bottles.append(ResourcePlanner.bottles(chapter))
		hands.append(ResourcePlanner.hand_flares(chapter))
	assert_eq(bottles, [4, 6, 8, 2] as Array[int])
	assert_eq(hands, [1, 1, 1, 2] as Array[int])
	assert_eq(ResourcePlanner.shells(2), 6)
	assert_eq(ResourcePlanner.shells(3), 2)
	assert_eq(ResourcePlanner.shells(3, true), 2 + ResourcePlanner.POLICE_SHELLS)
	assert_eq(ResourcePlanner.shells(1), 0)
	assert_eq(ResourcePlanner.shells(4), 0)
	assert_eq(ResourcePlanner.reward_flares(3), ResourcePlanner.POLICE_FLARES)
	assert_eq(ResourcePlanner.reward_flares(2), 0)


func test_a_chapter_outside_the_table_gives_nothing_and_a_crowd_counts_as_four() -> void:
	for chapter: int in [0, 5, 99, -1]:
		assert_eq(ResourcePlanner.batteries(chapter, 2), 0)
		assert_eq(ResourcePlanner.flares(chapter, 2), 0)
		assert_eq(ResourcePlanner.bottles(chapter), 0)
	assert_eq(ResourcePlanner.flares(4, 99), 5)
	assert_eq(ResourcePlanner.flares(4, 0), 2, "nobody counts as one")


func test_the_found_dictionary_is_consistent_with_the_single_functions() -> void:
	for chapter: int in range(1, 5):
		for players: int in range(1, 5):
			var found: Dictionary = ResourcePlanner.found(chapter, players)
			assert_eq(found["batteries"], ResourcePlanner.batteries(chapter, players))
			assert_eq(found["firecrackers"], ResourcePlanner.firecrackers(chapter, players))
			assert_eq(found["flares"], ResourcePlanner.flares(chapter, players))
	assert_eq(ResourcePlanner.found(9, 2)["batteries"], 0)


func test_the_whole_game_pistol_flares_are_the_locker_of_chapter_four() -> void:
	for players: int in range(1, 5):
		assert_eq(ResourcePlanner.total_flares(players), players + 1)
