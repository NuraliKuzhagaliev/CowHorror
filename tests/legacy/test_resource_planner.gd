extends GutTest
## Flares, spare batteries and firecrackers per chapter and team size (docs/GDD.md section 10.1):
## the planner's numbers, and what the levels really place.

const CH2: PackedScene = preload("res://levels/ch2_police/ch2_police.tscn")
const CH3: PackedScene = preload("res://levels/ch3_hunt/ch3_hunt.tscn")
const FARM: PackedScene = preload("res://game/ch5/ch5_test_farm.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func after_each() -> void:
	Net.registry.entries.clear()


func _join(count: int) -> void:
	Net.registry.entries.clear()
	for peer: int in range(1, count + 1):
		Net.registry.add(peer)


func test_the_found_flares_add_up_to_the_table_for_every_team_size() -> void:
	var totals: Array[int] = [6, 8, 10, 12]
	for players: int in range(1, 5):
		assert_eq(ResourcePlanner.total_flares(players), totals[players - 1], "%d players" % players)
		assert_eq(ResourcePlanner.total_flares(players), DifficultyTable.for_players(players).flares_in_game)


func test_batteries_and_firecrackers_are_five_and_four_per_player_over_the_game() -> void:
	for players: int in range(1, 5):
		assert_eq(ResourcePlanner.total_batteries(players), 5 * players)
		assert_eq(ResourcePlanner.total_firecrackers(players), 4 * players)


func test_the_planner_matches_each_row_of_the_table() -> void:
	# Chapter: flares for 1 / 2 / 3 / 4 players.
	var flares: Dictionary[int, Array] = {1: [0, 0, 0, 0], 2: [3, 3, 3, 3], 3: [0, 1, 2, 3], 4: [1, 2, 3, 4], 5: [2, 2, 2, 2]}
	for chapter: int in flares:
		for players: int in range(1, 5):
			assert_eq(ResourcePlanner.flares(chapter, players), flares[chapter][players - 1], "ch%d flares for %d" % [chapter, players])
	assert_eq(ResourcePlanner.batteries(4, 3), 6)
	assert_eq(ResourcePlanner.firecrackers(2, 4), 0)
	assert_eq(ResourcePlanner.found(9, 2), {"flares": 0, "batteries": 0, "firecrackers": 0}, "no such chapter")
	assert_eq(ResourcePlanner.flares(3, 99), 3, "more than four players count as four")


func test_the_start_kit_is_on_top_of_the_found_flares() -> void:
	assert_eq(ResourcePlanner.kit_flares(2), 0)
	assert_eq(ResourcePlanner.kit_flares(3), 2)
	assert_eq(ResourcePlanner.kit_flares(4), 1)
	assert_eq(ResourcePlanner.kit_flares(5), 1)


func test_the_difficulty_table_has_the_holdout_and_the_ram_columns() -> void:
	var holdout: Array[float] = [75.0, 75.0, 90.0, 90.0]
	for players: int in range(1, 5):
		var table: DifficultyTable = DifficultyTable.for_players(players)
		assert_eq(table.holdout_seconds, holdout[players - 1])
		assert_eq(table.rams_to_crash, 4)
	assert_eq(DifficultyTable.for_players(9).holdout_seconds, 90.0)


func _count(parent: Node, prefix: String) -> int:
	var count: int = 0
	for node: Node in parent.get_children():
		if node is WorldItem and String(node.name).begins_with(prefix):
			count += 1
	return count


func test_chapter_two_places_what_the_planner_says() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(ChapterDirector.new())
	for players: int in [1, 3]:
		_join(players)
		var level: Node3D = add_child_autofree(CH2.instantiate())
		await wait_physics_frames(2)
		assert_eq(_count(level, "Flare") - _count(level, "FlarePistol"), ResourcePlanner.flares(2, players))
		assert_eq(_count(level, "Battery"), ResourcePlanner.batteries(2, players))
		assert_eq(_count(level, "Firecracker"), ResourcePlanner.firecrackers(2, players))
		level.queue_free()
		await wait_physics_frames(2)


func test_chapter_three_places_what_the_planner_says() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(ChapterDirector.new())
	for players: int in [1, 2, 4]:
		_join(players)
		var level: Node3D = add_child_autofree(CH3.instantiate())
		await wait_physics_frames(2)
		assert_eq(_count(level, "FoundFlare"), ResourcePlanner.flares(3, players), "flares for %d" % players)
		assert_eq(_count(level, "Battery"), ResourcePlanner.batteries(3, players))
		assert_eq(_count(level, "Firecrackers"), ResourcePlanner.firecrackers(3, players))
		level.queue_free()
		await wait_physics_frames(2)


func test_chapter_four_places_what_the_planner_says() -> void:
	for players: int in range(1, 5):
		var counts: Dictionary = Ch4Rules.resources(players)
		assert_eq(counts, ResourcePlanner.found(4, players))
		var holder: Node3D = add_child_autofree(Node3D.new())
		var statics: Node3D = Node3D.new()
		holder.add_child(statics)
		var resources: FarmResources = FarmResources.new()
		holder.add_child(resources)
		resources.build(GrayBuilder.new(holder, statics), players)
		assert_eq(resources.flares.size(), ResourcePlanner.flares(4, players))
		assert_eq(resources.batteries.size(), ResourcePlanner.batteries(4, players))
		assert_eq(resources.firecrackers.size(), ResourcePlanner.firecrackers(4, players))


func test_chapter_five_places_the_trunk_box_and_one_battery_and_firecracker_per_player() -> void:
	SeedService.seed_value = 777
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(CheckpointService.new())
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.chapter = 4
	var farm: Node3D = add_child_autofree(FARM.instantiate())
	var ch5: Ch5Controller = farm.get_node("Ch5") as Ch5Controller
	# Three players, all owned by the host (own holders, so that the node names may repeat).
	for index: int in 3:
		var player: Player = PLAYER.instantiate()
		player.name = "1"
		add_child_autofree(Node3D.new()).add_child(player)
	await wait_physics_frames(3)
	director.collect_evidence(&"E7")
	director.complete_chapter()
	await wait_physics_frames(2)
	assert_eq(_count(ch5, "TrunkFlare"), ResourcePlanner.flares(5, 3), "the box is the same for any team")
	assert_eq(_count(ch5, "Spare_"), ResourcePlanner.batteries(5, 3))
	assert_eq(_count(ch5, "Firecracker_"), ResourcePlanner.firecrackers(5, 3))
